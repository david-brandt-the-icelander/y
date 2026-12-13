//! The Y compiler: reads an example's Y source and writes what the lowering gives, its bare Rust bodies, its constraint
//! files and its `y-facts.json`, which `bare-rust weave` turns into Rust.
pub mod emit;
pub mod lower;
pub mod model;
pub mod ty;
pub mod ware;
pub mod bare;
pub mod facts;
pub mod library;
pub mod evaluate;
pub mod kinds;
pub mod lint;
pub mod unit;

use std::fs;
use std::path::{Path, PathBuf};

pub struct Options {
    /// Where the bare files and `y-facts.json` go: `<out>/src/*.brs`, `<out>/src/*.constraints.json`, `<out>/y-facts.json`.
    pub out: Option<PathBuf>,
    /// Where the typed Rust the lowering strips goes, for reading.
    pub rust: Option<PathBuf>,
}

thread_local! {
    /// The folder of the code module under `y/src`, with a slash after it: empty when it is `y/src` itself.
    static MODULE_DIR: std::cell::RefCell<String> = const { std::cell::RefCell::new(String::new()) };
}

/// The path of the code module's file, or of its tests, as written in what is generated: `y/src/game.y`, or
/// `y/src/shatterbelt/game.y` for a module in a folder of its own.
pub fn y_path(name: &str, ext: &str) -> String {
    MODULE_DIR.with(|d| format!("y/src/{}{name}{ext}", d.borrow()))
}

/// Whether a file holds code: its first line is `module …`. A purpose module starts with what it is instead
/// (`domain …`, `terminology …`), and is read by `y-purpose`, not compiled.
fn holds_code(p: &Path) -> bool {
    // its first declaration, under its documentation, is `component a.b`
    read(p).ok().and_then(|t| y_parse::parse(&t).ok()).is_some_and(|t| header_name(&t).is_some())
}

/// The acceptance tests under `y/src`: each `<domain>.test.y` whose `<domain>.y` declares a `domain` module, as a path
/// relative to `y/src`, with the name of the Rust test module it lowers to, `<domain>_tests`.
fn acceptance_files(src: &Path) -> Result<Vec<(String, String)>, String> {
    let mut found = vec![];
    let mut dirs = vec![PathBuf::new()];
    while let Some(rel) = dirs.pop() {
        for e in fs::read_dir(src.join(&rel)).map_err(|e| format!("{}: {e}", src.join(&rel).display()))?.filter_map(|e| e.ok()) {
            let f = e.file_name().to_string_lossy().to_string();
            if e.path().is_dir() {
                dirs.push(rel.join(&f));
            } else if let Some(stem) = f.strip_suffix(".test.y") {
                let first = fs::read_to_string(src.join(&rel).join(format!("{stem}.y"))).unwrap_or_default();
                let domain = first.lines().map(str::trim).find(|l| !l.is_empty() && !l.starts_with("--")).is_some_and(|l| l.starts_with("domain ") || l.starts_with("planned domain "));
                if domain {
                    found.push((rel.join(&f).to_string_lossy().replace('\\', "/"), format!("{stem}_tests")));
                }
            }
        }
    }
    found.sort();
    Ok(found)
}

/// The example's code under `y/src`, in a folder below it or in `y/src` itself: each file of code that is neither
/// `main.y` nor a test, with its folder, relative to `y/src`, and its file's name. There is one, or several in one folder:
/// the modules of a folder lower together (`unit`).
fn code_files(src: &Path) -> Result<Vec<(PathBuf, String)>, String> {
    let mut found = vec![];
    let mut dirs = vec![PathBuf::new()];
    while let Some(rel) = dirs.pop() {
        let mut entries: Vec<_> = fs::read_dir(src.join(&rel)).map_err(|e| format!("{}: {e}", src.join(&rel).display()))?.filter_map(|e| e.ok()).collect();
        entries.sort_by_key(|e| e.file_name());
        for e in entries {
            let f = e.file_name().to_string_lossy().to_string();
            if e.path().is_dir() {
                dirs.push(rel.join(&f));
            } else if f.ends_with(".y") && !f.ends_with(".test.y") && !(rel.as_os_str().is_empty() && f == "main.y") && holds_code(&e.path()) {
                found.push((rel.clone(), f));
            }
        }
    }
    found.sort();
    if found.is_empty() {
        return Err("no module in y/src".to_string());
    }
    let folder = &found[0].0;
    if found.len() > 1 && (folder.as_os_str().is_empty() || found.iter().any(|(f, _)| f != folder)) {
        let all: Vec<String> = found.iter().map(|(d, f)| d.join(f).to_string_lossy().to_string()).collect();
        return Err(format!("y/src: modules {}: y-compile lowers one module, or the modules of one folder below y/src", all.join(", ")));
    }
    Ok(found)
}

/// A Y file of the example, by its path from the example (`y/src/shatterbelt/game.y`): the one source of a folder's
/// modules, when the path is its name.
pub fn read_y(dir: &Path, y: &str) -> Result<String, String> {
    match unit::current().filter(|u| u.y == y) {
        Some(u) => Ok(u.source),
        None => read(&dir.join(y)),
    }
}

pub fn read(p: &Path) -> Result<String, String> {
    fs::read_to_string(p).map_err(|e| format!("{}: {e}", p.display()))
}

pub fn write(p: &Path, s: &str) -> Result<(), String> {
    if let Some(d) = p.parent() {
        fs::create_dir_all(d).map_err(|e| format!("{}: {e}", d.display()))?;
    }
    fs::write(p, s).map_err(|e| format!("{}: {e}", p.display()))
}

/// The package's name and version, from its `Cargo.toml`.
fn package(dir: &Path) -> Result<(String, String), String> {
    let toml = read(&dir.join("Cargo.toml"))?;
    let field = |k: &str| toml.lines().find_map(|l| l.strip_prefix(&format!("{k} = \"")).map(|v| v.trim_end_matches('"').to_string()));
    Ok((field("name").ok_or("Cargo.toml has no name")?, field("version").ok_or("Cargo.toml has no version")?))
}

/// The `fails` roles of the functions each `compile` calls, by the site and the case's Rust name: what a failure while
/// building is reported with (Y § 3.17).
fn failure_roles(tree: &y_parse::Node, sites: &[evaluate::Site]) -> std::collections::BTreeMap<String, String> {
    let mut out = std::collections::BTreeMap::new();
    for s in sites {
        let callee = s.call.split('(').next().unwrap_or("").trim();
        for (_, d) in model::declarations(tree) {
            if d.kind != "function" || d.str("name") != Some(callee) {
                continue;
            }
            for en in d.node("doc").map(|doc| doc.nodes("entries")).unwrap_or_default() {
                if let Some(case) = en.str("name").and_then(|n| n.strip_prefix("fails ")).and_then(|c| c.split_once('.')).map(|c| c.1) {
                    out.insert(format!("{}#{}", s.id, ty::pascal(case)), en.str("text").unwrap_or("").to_string());
                }
            }
        }
    }
    out
}

/// Compiles the example in `dir`. A problem names the file and the line it is at.
pub fn compile(dir: &Path, opts: &Options) -> Result<String, String> {
    let done = compile_in(dir, opts).map_err(|e| unit::relocate(&e));
    unit::set(None);
    done
}

/// The name a file's `component` line gives it.
fn header_name(tree: &y_parse::Node) -> Option<String> {
    tree.nodes("decls").into_iter().find(|d| d.kind == "header" && d.str("construct") == Some("component")).and_then(|d| d.str("name")).map(str::to_string)
}

fn compile_in(dir: &Path, opts: &Options) -> Result<String, String> {
    let src = dir.join("y/src");
    let found = code_files(&src)?;
    // one module; or the modules of one folder, as one source named after the folder: `shatterbelt/game/*.y` is
    // `shatterbelt/game.y`, the Rust module `game`
    let (folder, file, the_unit) = if found.len() == 1 {
        (found[0].0.clone(), found[0].1.clone(), None)
    } else {
        let folder = found[0].0.clone();
        let files: Vec<String> = found.iter().map(|(_, f)| f.clone()).collect();
        let u = unit::build(&src, &folder, &files)?;
        let parent = folder.parent().map(Path::to_path_buf).unwrap_or_default();
        (parent, format!("{}.y", folder.file_name().unwrap().to_string_lossy()), Some(u))
    };
    unit::set(the_unit.clone());
    let name = file.trim_end_matches(".y").to_string();
    let dir_text = if folder.as_os_str().is_empty() { String::new() } else { format!("{}/", folder.display()) };
    MODULE_DIR.with(|d| *d.borrow_mut() = dir_text.clone());
    let module_y = format!("{dir_text}{file}");
    let parse = |f: &str| y_parse::parse_file(&src.join(f));
    let (tree, test_tree) = match &the_unit {
        Some(u) => (
            y_parse::parse(&u.source).map_err(|e| format!("{}:{}: {}", u.y, e.line, e.message))?,
            y_parse::parse("").map_err(|e| e.to_string())?,
        ),
        None => (parse(&module_y)?, parse(&format!("{dir_text}{name}.test.y"))?),
    };
    // a folder's modules, each with its own tree, and the tests of each: `rocks.test.y`, the Rust module `rocks_tests`
    let mut part_trees = vec![];
    let mut unit_tests: Vec<(String, String, y_parse::Node)> = vec![];
    if let Some(u) = &the_unit {
        for p in &u.parts {
            let rel = p.y.trim_start_matches("y/src/").to_string();
            part_trees.push((p.clone(), parse(&rel)?));
            let test_rel = format!("{}.test.y", rel.trim_end_matches(".y"));
            if src.join(&test_rel).exists() {
                unit_tests.push((format!("y/src/{test_rel}"), format!("{}_tests", p.stem), parse(&test_rel)?));
            }
        }
    }
    let main_tree = parse("main.y")?;
    // each domain's acceptance tests: `<domain>.test.y` beside a `domain` module's file (proposal § 12)
    let acceptance_files = acceptance_files(&src)?;
    let mut acceptance_trees = vec![];
    for (f, module) in &acceptance_files {
        acceptance_trees.push((f.clone(), module.clone(), parse(f)?));
    }
    // the lints (Y § 3.15): an error stops the build, a warning is reported with it
    let mut lint_errors = vec![];
    let mut warnings = vec![];
    // the words a package allows beyond Y's own: its glossary, and the unit symbols it declares
    let glossary = match std::fs::read_to_string(dir.join("y/glossary")) {
        Ok(text) => lint::Words::read_glossary(&text)?,
        Err(_) => vec![],
    };
    let (mut units, mut unit_names) = (vec![], vec![]);
    for t in [&tree, &test_tree, &main_tree].into_iter().chain(unit_tests.iter().map(|(_, _, t)| t)) {
        for u in t.find("unit") {
            units.extend(u.str("symbol").map(str::to_string));
            unit_names.extend(u.str("name").map(str::to_string));
        }
    }
    let words = lint::Words { glossary, units, unit_names };
    let test_y = format!("{dir_text}{name}.test.y");
    let main_y = "main.y".to_string();
    // a folder's modules are linted each in its own file, as are their tests
    let part_files: Vec<(String, bool, &y_parse::Node)> = part_trees
        .iter()
        .map(|(p, t)| (p.y.trim_start_matches("y/src/").to_string(), true, t))
        .chain(unit_tests.iter().map(|(y, _, t)| (y.trim_start_matches("y/src/").to_string(), false, t)))
        .collect();
    let mut linted: Vec<(String, bool, &y_parse::Node)> = match &the_unit {
        Some(_) => part_files,
        None => vec![(module_y.clone(), true, &tree), (test_y.clone(), false, &test_tree)],
    };
    linted.push((main_y.clone(), false, &main_tree));
    linted.extend(acceptance_trees.iter().map(|(f, _, t)| (f.clone(), false, t)));
    for (f, is_module, t) in linted {
        let (e, w) = lint::lint(&format!("y/src/{f}"), &read(&src.join(&f))?, t, is_module, &words);
        lint_errors.extend(e);
        warnings.extend(w);
    }
    // the imports among a folder's modules: what each uses of another it imports, from a public component, with no cycle
    if let Some(u) = &the_unit {
        let of_module: Vec<(String, String, y_parse::Node)> = unit_tests
            .iter()
            .map(|(y, rust, t)| (y.clone(), u.parts.iter().find(|p| format!("{}_tests", p.stem) == *rust).unwrap().module.clone(), t.clone()))
            .collect();
        lint_errors.extend(unit::check(u, &part_trees, &of_module));
    }
    // public means used (Y § 3.2): by another component's code or tests, or by `main`
    {
        let components: Vec<(String, String, &y_parse::Node)> = match &the_unit {
            Some(_) => part_trees.iter().map(|(p, t)| (p.y.clone(), p.module.clone(), t)).collect(),
            None => vec![(format!("y/src/{module_y}"), header_name(&tree).unwrap_or_else(|| name.clone()), &tree)],
        };
        let mut users: Vec<(String, &y_parse::Node)> = components.iter().map(|(_, p, t)| (p.clone(), *t)).collect();
        if let Some(u) = &the_unit {
            users.extend(unit_tests.iter().map(|(_, rust, t)| (u.parts.iter().find(|p| format!("{}_tests", p.stem) == *rust).unwrap().module.clone(), t)));
        }
        users.push(("main".to_string(), &main_tree));
        users.extend(acceptance_trees.iter().map(|(f, _, t)| (f.clone(), t)));
        lint_errors.extend(unit::unused_public(&components, &users));
    }
    // what the prototype does not lower yet
    for (f, t) in std::iter::once((format!("y/src/{module_y}"), &tree)).chain(part_trees.iter().map(|(p, t)| (p.y.clone(), t))) {
        for d in t.nodes("decls") {
            match d.kind {
                "initializer" => lint_errors.push(unit::relocate(&format!("{f}:{}: the prototype does not lower an `initializer` yet (Y § 3.2)", d.line))),
                "constant" => lint_errors.push(unit::relocate(&format!("{f}:{}: the prototype lowers constants in groups, `constants name:`, and not one alone yet", d.line))),
                "component" if d.nodes("decls").iter().any(|x| x.kind == "component") => lint_errors.push(unit::relocate(&format!("{f}:{}: the prototype lowers one level of components inside a file", d.line))),
                _ => {}
            }
        }
    }
    if !lint_errors.is_empty() {
        return Err(lint_errors.join("\n"));
    }
    let warned = |report: String| if warnings.is_empty() { report } else { format!("{}\n{report}", warnings.iter().map(|w| format!("warning: {w}")).collect::<Vec<_>>().join("\n")) };
    let mut m = model::Module::new(&tree);
    // the names `main` imports: `pricing: line, order` under `warehouse:`
    for d in unit::imports(&main_tree) {
        if let Some(y_parse::Value::List(ns)) = d.get("names") {
            for n in ns {
                if let y_parse::Value::Str(n) = n {
                    m.exported.insert(n.rsplit('.').next().unwrap().to_string());
                }
            }
        }
    }
    let tm = model::Module::new_in(&test_tree, Some(&m));
    // the tests of a folder's modules are test modules of their own, as acceptance tests are
    let mut test_files: Vec<(String, String, &y_parse::Node)> = unit_tests.iter().map(|(y, module, t)| (y.clone(), module.clone(), t)).collect();
    test_files.extend(acceptance_trees.iter().map(|(f, module, t)| (format!("y/src/{f}"), module.clone(), t)));
    let acceptance_models: Vec<model::Module> = test_files.iter().map(|(_, _, t)| model::Module::new_in(t, Some(&m))).collect();
    let acceptance: Vec<emit::Acceptance> = test_files
        .iter()
        .zip(&acceptance_models)
        .map(|((y, module, t), am)| emit::Acceptance { module: module.clone(), tree: t, model: am, y: y.clone() })
        .collect();
    let mm = model::Module::new(&main_tree);
    let (pkg, version) = package(dir)?;
    let lib_crate = pkg.replace('-', "_");
    lower::ERRORS.with(|es| es.borrow_mut().clear());
    lower::SITES.with(|s| s.borrow_mut().clear());
    lower::COMPILED.with(|c| *c.borrow_mut() = None);
    let mut e = emit::emit(&m, &test_tree, &tm, &mm, &lib_crate, &acceptance);
    let errors = lower::ERRORS.with(|es| std::mem::take(&mut *es.borrow_mut()));
    if !errors.is_empty() {
        return Err(errors.join("\n"));
    }
    // each `compile`, evaluated by the build step, and the package lowered again with the values (Y § 3.17)
    let sites = lower::SITES.with(|s| std::mem::take(&mut *s.borrow_mut()));
    if !sites.is_empty() {
        let module_sites: Vec<_> = sites.iter().filter(|s| s.id.starts_with(&format!("{}:", y_path(&name, ".y")))).cloned().collect();
        let main_sites: Vec<_> = sites.iter().filter(|s| s.id.starts_with("y/src/main.y:")).cloned().collect();
        let mut module_text = e.module.clone();
        if !module_sites.is_empty() {
            module_text = format!("{module_text}\n{}\n", evaluate::evaluator(&m, &module_sites));
        }
        let files = vec![
            (PathBuf::from("src/lib.rs"), e.lib.clone()),
            (PathBuf::from(format!("src/{name}.rs")), module_text),
            (PathBuf::from(format!("src/{name}/tests.rs")), e.tests.clone()),
            (PathBuf::from("src/main.rs"), e.main.clone()),
        ];
        let files: Vec<_> = files.into_iter().chain(e.acceptance.iter().map(|(a, t)| (PathBuf::from(format!("src/{name}/{a}.rs")), t.clone()))).collect();
        let roles = failure_roles(&tree, &sites);
        let values = evaluate::run(dir, &files, &evaluate::evaluator(&m, &main_sites), !module_sites.is_empty(), &lib_crate, &name, &sites, &roles)?;
        lower::COMPILED.with(|c| *c.borrow_mut() = Some(values));
        e = emit::emit(&m, &test_tree, &tm, &mm, &lib_crate, &acceptance);
        lower::COMPILED.with(|c| *c.borrow_mut() = None);
        lower::SITES.with(|s| s.borrow_mut().clear());
        let errors = lower::ERRORS.with(|es| std::mem::take(&mut *es.borrow_mut()));
        if !errors.is_empty() {
            return Err(errors.join("\n"));
        }
    }
    // a folder's modules have no tests of the one source's own: each module's are a test module of their own
    let module_text = if the_unit.is_some() { e.module.replacen("#[cfg(test)]\nmod tests;\n", "", 1) } else { e.module.clone() };
    let mut files = vec![(PathBuf::from("src/lib.rs"), e.lib.clone()), (PathBuf::from(format!("src/{name}.rs")), module_text)];
    if the_unit.is_none() {
        files.push((PathBuf::from(format!("src/{name}/tests.rs")), e.tests.clone()));
    }
    files.push((PathBuf::from("src/main.rs"), e.main.clone()));
    let files: Vec<_> = files.into_iter().chain(e.acceptance.iter().map(|(a, t)| (PathBuf::from(format!("src/{name}/{a}.rs")), t.clone()))).map(|(p, t)| (p, unit::relocate(&t))).collect();
    if let Some(r) = &opts.rust {
        for (p, s) in &files {
            write(&r.join(p), s)?;
        }
    }
    let Some(out) = &opts.out else { return Ok(warned(format!("y-compile: wrote the typed Rust of {name}"))) };
    let stripped = bare::strip(&format!("{pkg} {version}"), &files)?;
    let lowered = bare::lower(&m, &tree, &read_y(dir, &format!("y/src/{module_y}"))?, &stripped, &name, &e.invariant_sites, &e.regions, &e.main_regions)?;
    for (p, (brs, js)) in &lowered {
        write(&out.join(p.with_extension("brs")), &unit::relocate(brs))?;
        write(&out.join(p.with_extension("constraints.json")), &bare_rust::json::canonical(&unit::relocate_json(js)))?;
    }
    // the tests whose paths are the module's: its test file's, or each of a folder's modules'
    let test_y = y_path(&name, ".test.y");
    let unit_tests_of: Vec<(String, String, &y_parse::Node)> = match &the_unit {
        Some(_) => unit_tests.iter().map(|(y, module, t)| (y.clone(), module.clone(), t)).collect(),
        None => vec![(test_y, "tests".to_string(), &test_tree)],
    };
    let facts = facts::facts(dir, &m, &tree, &unit_tests_of, &main_tree, &lowered, &lib_crate, &name, &e.copies)?;
    write(&out.join("y-facts.json"), &unit::relocate(&(serde_json::to_string_pretty(&facts).unwrap() + "\n")))?;
    Ok(warned(format!("y-compile: {name}: {} files lowered", lowered.len())))
}
