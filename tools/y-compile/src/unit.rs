//! The modules of one folder, which lower together to one Rust module: `y/src/shatterbelt/game/space.y`,
//! `y/src/shatterbelt/game/state.y`, … are the modules `shatterbelt.game.space`, `shatterbelt.game.state`, …, and lower
//! to the Rust module `game`, each facet a Rust module inside it, as one module's facets are.
//!
//! The compiler reads them as one source: their declarations, one file after another, under one `module` line and the
//! standard library's names they import. What it writes gives a line of that source as the file and the line it came
//! from ([`relocate`]). Before it does, it checks what lowering them together would not: that each module's first line
//! names it, that a module imports what it uses of another and nothing else, only from public facets, and with no cycle
//! (Y § 3.1), and that no name or facet is declared twice among them, as one Rust module would not allow.
use std::collections::{BTreeMap, BTreeSet};
use std::path::Path;
use y_parse::{Node, Value};

/// A module of the folder: its file, as written in what is generated (`y/src/shatterbelt/game/space.y`), its name
/// (`shatterbelt.game.space`), and the lines of the one source its own lines are.
#[derive(Clone, Debug)]
pub struct Part {
    pub y: String,
    pub module: String,
    pub stem: String,
    /// The line of the one source its line 1 is; its lines follow on from there.
    pub start: usize,
    pub lines: usize,
}

/// The folder's modules as one source.
#[derive(Clone, Debug, Default)]
pub struct Unit {
    /// The name of the one source, as a module: `shatterbelt.game`.
    pub module: String,
    /// The path the one source is given in what is generated: `y/src/shatterbelt/game.y`.
    pub y: String,
    /// The folder, as written in what is generated: `y/src/shatterbelt/game/`.
    pub folder: String,
    pub parts: Vec<Part>,
    pub source: String,
}

thread_local! {
    static UNIT: std::cell::RefCell<Option<Unit>> = const { std::cell::RefCell::new(None) };
}

/// The modules being compiled, when they are a folder's.
pub fn current() -> Option<Unit> {
    UNIT.with(|u| u.borrow().clone())
}

pub fn set(unit: Option<Unit>) {
    UNIT.with(|u| *u.borrow_mut() = unit);
}

/// Whether `from`, the module an import names, is one of the folder's: what `main` imports from them lowers to the
/// one Rust module.
pub fn holds(from: &str) -> bool {
    current().is_some_and(|u| from == u.module || from.starts_with(&format!("{}.", u.module)))
}

/// A line of the one source, as the file and the line it came from; a line outside every module's (the `module` line
/// and the imports the one source starts with) is the first module's first.
pub fn place(unit: &Unit, line: usize) -> (String, usize) {
    for p in &unit.parts {
        if line >= p.start && line < p.start + p.lines {
            return (p.y.clone(), line - p.start + 1);
        }
    }
    (unit.parts[0].y.clone(), 1)
}

/// Generated text with every place in the one source, `y/src/shatterbelt/game.y:120`, given as the place it came from,
/// `y/src/shatterbelt/game/rocks.y:14`; and the one source itself, named without a line, as the folder.
pub fn relocate(text: &str) -> String {
    let Some(unit) = current() else { return text.to_string() };
    let mut out = String::with_capacity(text.len());
    let mut rest = text;
    while let Some(k) = rest.find(&unit.y) {
        out.push_str(&rest[..k]);
        let after = &rest[k + unit.y.len()..];
        let digits: String = after.strip_prefix(':').map(|a| a.chars().take_while(char::is_ascii_digit).collect()).unwrap_or_default();
        if digits.is_empty() {
            out.push_str(&unit.folder);
            rest = after;
        } else {
            let (y, line) = place(&unit, digits.parse().unwrap());
            out.push_str(&format!("{y}:{line}"));
            rest = &after[1 + digits.len()..];
        }
    }
    out.push_str(rest);
    out
}

fn names(d: &Node) -> Vec<String> {
    match d.get("names") {
        Some(Value::List(ns)) => ns.iter().filter_map(|n| if let Value::Str(s) = n { Some(s.clone()) } else { None }).collect(),
        _ => vec![],
    }
}

/// The one source of the modules in `folder` (relative to `src`, such as `shatterbelt/game`), each file named.
pub fn build(src: &Path, folder: &Path, files: &[String]) -> Result<Unit, String> {
    let folder_text = folder.to_string_lossy().replace('\\', "/");
    let module = folder_text.replace('/', ".");
    let mut standard: BTreeMap<String, BTreeSet<String>> = BTreeMap::new();
    let mut texts = vec![];
    for f in files {
        let text = crate::read(&src.join(folder).join(f))?;
        let tree = y_parse::parse(&text).map_err(|e| format!("y/src/{folder_text}/{f}:{}: {}", e.line, e.message))?;
        for d in tree.nodes("decls").into_iter().filter(|d| d.kind == "import") {
            let from = d.str("from").unwrap_or("");
            if !from.starts_with(&format!("{module}.")) {
                standard.entry(from.to_string()).or_default().extend(names(d));
            }
        }
        texts.push((f.clone(), text, tree));
    }
    let mut lines: Vec<String> = vec![format!("module {module}"), String::new()];
    for (from, ns) in &standard {
        lines.push(format!("from {from} import {}", ns.iter().cloned().collect::<Vec<_>>().join(", ")));
    }
    let mut parts = vec![];
    for (f, text, tree) in &texts {
        lines.push(String::new());
        lines.push(String::new());
        let start = lines.len() + 1;
        // the module's own `module` line and imports, blank: what the one source starts with stands for them
        let blank: BTreeSet<usize> = tree.nodes("decls").into_iter().filter(|d| matches!(d.kind, "module" | "import")).map(|d| d.line).collect();
        let own: Vec<&str> = text.lines().collect();
        for (k, l) in own.iter().enumerate() {
            lines.push(if blank.contains(&(k + 1)) { String::new() } else { l.to_string() });
        }
        let stem = f.trim_end_matches(".y").to_string();
        parts.push(Part { y: format!("y/src/{folder_text}/{f}"), module: format!("{module}.{stem}"), stem, start, lines: own.len() });
    }
    let name = folder.file_name().unwrap().to_string_lossy().to_string();
    let parent = folder.parent().map(|p| p.to_string_lossy().replace('\\', "/")).unwrap_or_default();
    let y = if parent.is_empty() { format!("y/src/{name}.y") } else { format!("y/src/{parent}/{name}.y") };
    Ok(Unit { module, y, folder: format!("y/src/{folder_text}/"), parts, source: lines.join("\n") + "\n" })
}

/// What a declaration, or a test, uses by name: the names its code reads that are not its own (its parameters, the
/// values it binds, the labels of its `conditional`s), the types it writes, and the failures it declares.
pub fn uses(d: &Node) -> BTreeMap<String, usize> {
    let mut local = BTreeSet::new();
    d.walk(&mut |n: &Node| {
        if matches!(n.kind, "param" | "let" | "for" | "binding") {
            local.extend(n.str("name").map(str::to_string));
        }
        if n.kind == "conditional" {
            local.extend(n.str("label").map(str::to_string));
        }
    });
    let mut used: BTreeMap<String, usize> = BTreeMap::new();
    let mut add = |w: &str, line: usize| {
        used.entry(w.to_string()).or_insert(line);
    };
    let words = |t: &str| t.split(|c: char| !(c.is_ascii_alphanumeric() || c == '_')).filter(|w| !w.is_empty()).map(str::to_string).collect::<Vec<_>>();
    d.walk(&mut |n: &Node| {
        if n.kind == "name" {
            if let Some(w) = n.str("name").filter(|w| !local.contains(*w)) {
                add(w, n.line);
            }
        }
        if matches!(n.kind, "type" | "type_arg") {
            for w in words(n.str("text").unwrap_or("")) {
                add(&w, n.line);
            }
        }
        if matches!(n.kind, "function" | "operation") {
            if let Some(Value::List(fs)) = n.get("fails") {
                for f in fs {
                    if let Value::Str(f) = f {
                        add(f.split('.').next().unwrap(), n.line);
                    }
                }
            }
        }
    });
    used
}

/// What each module declares where other modules can name it: each member of its facets, with the facet and whether
/// the facet is public; and what it declares outside every facet.
fn declared(tree: &Node) -> BTreeMap<String, (Option<String>, bool, usize)> {
    let mut out = BTreeMap::new();
    for d in tree.nodes("decls") {
        if d.kind == "facet" {
            let public = d.str("visibility") == Some("public");
            for m in d.nodes("decls") {
                if let Some(n) = m.str("name") {
                    out.insert(n.to_string(), (Some(d.str("name").unwrap().to_string()), public, m.line));
                }
            }
        } else if !matches!(d.kind, "module" | "import" | "purpose") {
            if let Some(n) = d.str("name") {
                out.insert(n.to_string(), (None, false, d.line));
            }
        }
    }
    out
}

/// The checks of the modules' imports (Y § 3.1): `trees` are the modules' own, each with its file; `tests` the test
/// files, each with the module it belongs to. Every problem, as `file:line: message`.
pub fn check(unit: &Unit, trees: &[(Part, Node)], tests: &[(String, String, Node)]) -> Vec<String> {
    let mut errors = vec![];
    let by_module: BTreeMap<&str, (&Part, &Node)> = trees.iter().map(|(p, t)| (p.module.as_str(), (p, t))).collect();
    let decls: BTreeMap<&str, BTreeMap<String, (Option<String>, bool, usize)>> = trees.iter().map(|(p, t)| (p.module.as_str(), declared(t))).collect();
    // the module that declares each name, and the facets: one Rust module holds them all
    let mut owner: BTreeMap<String, &str> = BTreeMap::new();
    let mut facets: BTreeMap<String, &str> = BTreeMap::new();
    for (p, t) in trees {
        // the first line names the module, as its path does
        let named = t.nodes("decls").into_iter().find(|d| d.kind == "module").and_then(|d| d.str("name")).unwrap_or("");
        if named != p.module {
            errors.push(format!("{}:1: the module is `{named}`, but its file is that of `{}`", p.y, p.module));
        }
        for (n, (_, _, line)) in &decls[p.module.as_str()] {
            if let Some(other) = owner.insert(n.clone(), &p.module) {
                errors.push(format!("{}:{line}: `{n}` is declared in `{other}` too; the modules of {} lower to one Rust module, so each name is declared once among them", p.y, unit.folder));
            }
        }
        for f in t.nodes("decls").into_iter().filter(|d| d.kind == "facet") {
            let fname = f.str("name").unwrap();
            if let Some(other) = facets.insert(fname.to_string(), &p.module) {
                errors.push(format!("{}:{}: the facet `{fname}` is in `{other}` too; each facet of the modules of {} lowers to a Rust module of its own, so each has a name of its own", p.y, f.line, unit.folder));
            }
        }
    }
    // each file's imports from the folder's modules, by the name they bind
    let imports_of = |file: &str, tree: &Node, errors: &mut Vec<String>| -> BTreeMap<String, (String, usize)> {
        let mut out = BTreeMap::new();
        for d in tree.nodes("decls").into_iter().filter(|d| d.kind == "import") {
            let from = d.str("from").unwrap_or("");
            if !from.starts_with(&format!("{}.", unit.module)) {
                continue;
            }
            let Some(their) = decls.get(from) else {
                errors.push(format!("{file}:{}: there is no module `{from}` in {}", d.line, unit.folder));
                continue;
            };
            for n in names(d) {
                let (facet, item) = n.rsplit_once('.').unwrap_or(("", &n));
                match their.get(item) {
                    Some((Some(f), true, _)) if f == facet => {
                        out.insert(item.to_string(), (from.to_string(), d.line));
                    }
                    Some((Some(f), false, _)) if f == facet => errors.push(format!("{file}:{}: `{n}` is in the facet `{facet}` of `{from}`, which is not public", d.line)),
                    Some((Some(f), _, _)) => errors.push(format!("{file}:{}: `{item}` is in the facet `{f}` of `{from}`, not `{facet}`", d.line)),
                    Some((None, _, _)) => errors.push(format!("{file}:{}: `{item}` is outside every facet of `{from}`, and so private to it", d.line)),
                    None => errors.push(format!("{file}:{}: `{from}` declares no `{item}`", d.line)),
                }
            }
        }
        out
    };
    // what a file uses of the other modules: each is imported, and each import is used
    let check_uses = |file: &str, own: &str, tree: &Node, mut local: BTreeSet<String>, errors: &mut Vec<String>| -> BTreeSet<String> {
        let imported = imports_of(file, tree, errors);
        let mut used_imports = BTreeSet::new();
        let mut from_modules = BTreeSet::new();
        local.extend(decls.get(own).map(|d| d.keys().cloned().collect::<Vec<_>>()).unwrap_or_default());
        for d in tree.nodes("decls").into_iter().filter(|d| !matches!(d.kind, "module" | "import" | "purpose")) {
            for (n, line) in uses(d) {
                if local.contains(&n) {
                    continue;
                }
                let Some(module) = owner.get(&n) else { continue };
                match imported.get(&n) {
                    Some((from, _)) => {
                        used_imports.insert(n.clone());
                        from_modules.insert(from.clone());
                    }
                    None => {
                        let facet = decls[module][&n].0.clone().unwrap_or_default();
                        errors.push(format!("{file}:{line}: `{n}` is declared in `{module}`; import it: `from {module} import {facet}.{n}`"));
                    }
                }
            }
        }
        for (n, (from, line)) in &imported {
            if !used_imports.contains(n) {
                errors.push(format!("{file}:{line}: `{n}` is imported from `{from}`, but not used"));
            }
        }
        from_modules
    };
    let mut graph: BTreeMap<String, BTreeSet<String>> = BTreeMap::new();
    for (p, t) in trees {
        let deps = check_uses(&p.y, &p.module, t, BTreeSet::new(), &mut errors);
        graph.insert(p.module.clone(), deps);
    }
    for (file, module, t) in tests {
        // a test file's own functions are its helpers; its module's names are its own (Y § 3.14)
        let helpers: BTreeSet<String> = t.nodes("decls").into_iter().filter_map(|d| d.str("name").map(str::to_string)).collect();
        check_uses(file, module, t, helpers, &mut errors);
    }
    // no cycle: each module, followed through what it imports, never comes back to itself
    let mut done: BTreeSet<String> = BTreeSet::new();
    for start in graph.keys() {
        let mut stack: Vec<(String, Vec<String>)> = vec![(start.clone(), vec![start.clone()])];
        while let Some((m, path)) = stack.pop() {
            for next in graph.get(&m).into_iter().flatten() {
                if next == start {
                    let mut cycle = path.clone();
                    cycle.push(next.clone());
                    let first = cycle.iter().min().unwrap().clone();
                    if *start == first && !done.contains(start) {
                        let p = by_module[start.as_str()].0;
                        errors.push(format!("{}:1: an import cycle: {}", p.y, cycle.join(" imports ")));
                        done.insert(start.clone());
                    }
                } else if !path.contains(next) {
                    let mut p = path.clone();
                    p.push(next.clone());
                    stack.push((next.clone(), p));
                }
            }
        }
    }
    errors
}

/// A JSON value with every string relocated, as [`relocate`] does text: to put in canonical form after, as relocating
/// may change the order canonical form gives.
pub fn relocate_json(v: &serde_json::Value) -> serde_json::Value {
    use serde_json::Value as J;
    match v {
        J::String(s) => J::String(relocate(s)),
        J::Array(a) => J::Array(a.iter().map(relocate_json).collect()),
        J::Object(o) => J::Object(o.iter().map(|(k, v)| (relocate(k), relocate_json(v))).collect()),
        other => other.clone(),
    }
}
