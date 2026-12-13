//! `y-facts.json`: what the Y source says that neither the bare bodies nor the constraint files hold. The decisions and
//! the paths are found as `tools/paths/pathfacts.py` finds them, the paths by the enumerator `tools/bare-rust/tests/
//! y_paths`; the other facts are made from the Y source and the bare bodies, not carried over.
use crate::bare::Files;
use crate::model::{declarations, Module};
use serde_json::{json, Map, Value};
use std::collections::BTreeSet;
use std::path::Path;
use y_parse::Node;

#[path = "../../bare-rust/tests/y_paths/mod.rs"]
#[allow(dead_code)]
pub mod y_paths;

pub const ABOUT: &str = "What the Y source says that neither the bare bodies nor the constraint files can hold. Nothing in bare-rust reads this file; it is for the Y toolchain (y explain, y review, coverage), and tools/bare-rust/tests/y_examples.rs checks it against the Y source and the bare bodies.";

fn lines(files: &Files, rel: &str) -> Vec<String> {
    files.iter().find(|(p, _)| p.with_extension("brs").to_string_lossy() == rel.trim_start_matches("bare/")).map(|(_, (b, _))| b.lines().map(str::to_string).collect()).unwrap_or_default()
}

/// The Rust path of a function the module declares.
pub fn rust_path(krate: &str, m: &Module, f: &str) -> String {
    match m.component_of(f) {
        Some(component) => format!("{krate}::{}::{component}::{f}", m.name),
        None => format!("{krate}::{}::{f}", m.name),
    }
}

fn fn_head(line: &str) -> Option<String> {
    let t = line.trim_start();
    let t = t.strip_prefix("pub ").unwrap_or(t);
    let t = t.strip_prefix("async ").unwrap_or(t);
    let t = t.strip_prefix("fn ")?;
    let end = t.find(['(', '<'])?;
    Some(t[..end].to_string())
}

#[allow(clippy::too_many_arguments)]
/// The facts of the module `name`. `tests` are its test files: each Y file, the Rust module it lowers to inside the
/// module (`tests`, or `rocks_tests` for a module of a folder, `crate::unit`), and its tree.
pub fn facts(dir: &Path, m: &Module, tree: &Node, tests_of: &[(String, String, &Node)], main_tree: &Node, files: &Files, krate: &str, name: &str, copies: &[(usize, String, String)]) -> Result<Value, String> {
    let y = crate::y_path(name, ".y");
    let bare = format!("bare/src/{name}.brs");
    let mut f = Map::new();
    f.insert("format".into(), json!("y-facts/0"));
    f.insert("about".into(), json!(ABOUT));
    // the Y files: the module's, or each module's of a folder, which lower to the one Rust module; its tests; `main`
    let code: Vec<String> = match crate::unit::current() {
        Some(u) => u.parts.iter().map(|p| p.y.clone()).collect(),
        None => vec![y.clone()],
    };
    let mut modules: Vec<Value> = code.iter().map(|c| json!({"y": c, "module": name, "bare": bare, "rust": format!("src/{name}.rs")})).collect();
    for (ty, rust, _) in tests_of {
        modules.push(json!({"y": ty, "module": name, "bare": format!("bare/src/{name}/{rust}.brs"), "rust": format!("src/{name}/{rust}.rs")}));
    }
    modules.push(json!({"y": "y/src/main.y", "module": "main", "bare": "bare/src/main.brs", "rust": "src/main.rs"}));
    f.insert("modules".into(), Value::Array(modules));
    let components: Vec<Value> = m
        .components
        .iter()
        .map(|(component, line, vis, members)| {
            json!({"module": name, "component": component, "path": format!("{name}.{component}"), "visible": vis, "y": format!("{y}:{line}"), "rust": format!("{krate}::{name}::{component}"), "members": members})
        })
        .collect();
    f.insert("components".into(), Value::Array(components));
    // the units the lowering erases: of each constant, and of each parameter, whose type has one
    let mut units = vec![];
    let unit_of = |t: &Node| t.str("text").filter(|x| x.contains("unit_type=") || *x == "duration").map(str::to_string);
    for (component, d) in declarations(tree) {
        if d.kind == "constants" && !m.types.contains_key(d.str("name").unwrap()) {
            for i in d.nodes("items") {
                if let Some(u) = i.node("type").and_then(unit_of) {
                    let path = match &component {
                        Some(fc) => format!("{krate}::{name}::{fc}::{}::{}", d.str("name").unwrap(), i.str("name").unwrap().to_uppercase()),
                        None => format!("{krate}::{name}::{}::{}", d.str("name").unwrap(), i.str("name").unwrap().to_uppercase()),
                    };
                    units.push(json!({"subject": path, "unit": u, "y": format!("{y}:{}", i.line)}));
                }
            }
        }
        if d.kind == "function" {
            for e in d.node("doc").map(|doc| doc.nodes("entries")).unwrap_or_default() {
                let pname = e.str("name").unwrap_or("");
                if !d.nodes("params").iter().any(|p| p.str("name") == Some(pname)) {
                    continue;
                }
                if let Some(u) = e.node("type").and_then(unit_of) {
                    units.push(json!({"subject": rust_path(krate, m, d.str("name").unwrap()), "param": pname, "unit": u, "y": format!("{y}:{}", d.line)}));
                }
            }
        }
    }
    f.insert("units".into(), Value::Array(units));
    // each function with injected capabilities, in the order of the source; `main` last
    let count = ["", "as the last parameter", "as the last two parameters, in order", "as the last three parameters, in order", "as the last four parameters, in order", "as the last five parameters, in order"];
    let mut caps = vec![];
    for (_, d) in declarations(tree) {
        if d.kind != "function" {
            continue;
        }
        let inj: Vec<String> = d.nodes("params").iter().filter(|p| p.flag("injected")).map(|p| p.str("name").unwrap()).map(|c| format!("{c} as {c}")).collect();
        if !inj.is_empty() {
            caps.push(json!({"subject": rust_path(krate, m, d.str("name").unwrap()), "injected": inj, "lowered": count[inj.len()], "y": format!("{y}:{}", d.line)}));
        }
    }
    for d in main_tree.nodes("decls").into_iter().filter(|d| d.kind == "function") {
        let inj: Vec<String> = d.nodes("params").iter().filter(|p| p.flag("injected")).map(|p| p.str("name").unwrap()).map(|c| format!("{c} as {c}")).collect();
        if !inj.is_empty() {
            caps.push(json!({"subject": format!("{krate}::{}", d.str("name").unwrap()), "injected": inj, "lowered": "System::root(), made by the entry point", "y": format!("y/src/main.y:{}", d.line)}));
        }
    }
    f.insert("capabilities".into(), Value::Array(caps));
    // each claim outside a region, `e forever because "…"`: its Y line, and the bare line its marker is on
    let mut claims = vec![];
    for (yp, t, bp) in [(&y, tree, &bare), (&"y/src/main.y".to_string(), main_tree, &"bare/src/main.brs".to_string())] {
        let bl = lines(files, bp);
        let mut used = BTreeSet::new();
        for n in t.find("forever") {
            let because = n.str("because").unwrap_or("");
            let marker = format!("// y: forever because \"{because}\"");
            let hit = bl.iter().enumerate().find(|(k, l)| l.contains(&marker) && !used.contains(k)).map(|(k, _)| k);
            if let Some(k) = hit {
                used.insert(k);
                claims.push(json!({"claim": "forever", "because": because, "requires": "Forever", "y": format!("{yp}:{}", n.line), "bare": format!("{bp}:{}", k + 1)}));
            }
        }
    }
    f.insert("claims".into(), Value::Array(claims));
    // each point where a function may suspend (Y § 3.7), and the bare line that awaits it, in order
    let mut suspensions = vec![];
    for (yp, t, bp, is_main) in [(&y, tree, &bare, false), (&"y/src/main.y".to_string(), main_tree, &"bare/src/main.brs".to_string(), true)] {
        let awaited: Vec<usize> = lines(files, bp).iter().enumerate().filter(|(_, l)| l.contains(".await")).map(|(k, _)| k + 1).collect();
        let mut points = vec![];
        // the functions, and the operations of the declared capabilities, which lower to methods of their type
        let mut callables: Vec<(String, &Node, Option<String>)> = vec![];
        for (component, d) in declarations(t) {
            if d.kind == "function" {
                callables.push((d.str("name").unwrap().to_string(), d, None));
            } else if d.kind == "capability" {
                for op in d.nodes("operations") {
                    let owner = crate::ty::pascal(d.str("name").unwrap());
                    let path = match &component {
                        Some(fc) => format!("{krate}::{}::{fc}::{owner}::{}", m.name, op.str("name").unwrap()),
                        None => format!("{krate}::{}::{owner}::{}", m.name, op.str("name").unwrap()),
                    };
                    callables.push((op.str("name").unwrap().to_string(), op, Some(path)));
                }
            }
        }
        callables.sort_by_key(|(_, d, _)| d.line);
        for (fname, d, method) in &callables {
            let fname = fname.as_str();
            for b in d.nodes("body") {
                b.walk(&mut |n: &Node| {
                    if n.kind != "call" {
                        return;
                    }
                    if let Some(at) = crate::model::suspends_at(n, &m.suspending) {
                        let point = if n.nodes("args").is_empty() { format!("{at}()") } else { format!("{at}(") };
                        let (because, lowered) = if at.contains('.') {
                            // the capability by its type: `site`, an `http<…>`, is the http capability
                            let holder = at.split('.').next().unwrap();
                            let cap = m.fns.get(fname).and_then(|f| f.params.iter().find(|p| p.name == holder)).and_then(|p| match &p.ty { crate::ty::Ty::Cap(c) => Some(c.clone()), _ => None }).unwrap_or_else(|| holder.to_string());
                            (format!("the {cap} capability may suspend (Y § 3.7)"), "async fn, and .await at the point".to_string())
                        } else if is_main {
                            (format!("{at} may suspend"), "async fn entry, run on the window's executor by y_window::run, and .await at the call".to_string())
                        } else {
                            (format!("{at} may suspend"), ".await at the call".to_string())
                        };
                        let subject = match method {
                            Some(path) => path.clone(),
                            None if is_main => format!("{krate}::{fname}"),
                            None => rust_path(krate, m, fname),
                        };
                        points.push((subject, point, because, lowered, n.line));
                    }
                });
            }
        }
        for ((subject, point, because, lowered, line), b) in points.into_iter().zip(awaited) {
            suspensions.push(json!({"subject": subject, "point": point, "because": because, "lowered": lowered, "y": format!("{yp}:{line}"), "bare": format!("{bp}:{b}")}));
        }
    }
    f.insert("suspensions".into(), Value::Array(suspensions));
    // each `compile`: the call, and where the entry point computes its value
    let mut compiled = vec![];
    for (yp, t, bp) in [(y.clone(), tree, bare.clone()), ("y/src/main.y".to_string(), main_tree, "bare/src/main.brs".to_string())] {
        let ml = lines(files, &bp);
        let mut used = BTreeSet::new();
        for n in t.find("compile") {
            let call = crate::lower::y_text(n.node("value").unwrap());
            let marker = format!("// y: compile {call}");
            if let Some(k) = ml.iter().enumerate().position(|(k, l)| l.contains(&marker) && !used.contains(&k)) {
                used.insert(k);
                compiled.push(json!({"call": call, "value": "evaluated while building, by y-compile's build step, and written as data", "y": format!("{yp}:{}", n.line), "bare": format!("{bp}:{}", k + 1)}));
            }
        }
    }
    f.insert("compiled".into(), Value::Array(compiled));
    // each copy the lowering made: its Y line, and the bare line its marker is on, in order
    let bl = lines(files, &bare);
    let marked: Vec<usize> = bl.iter().enumerate().filter(|(_, l)| l.contains("// y: a copy")).map(|(k, _)| k + 1).collect();
    let cs: Vec<Value> = copies.iter().zip(marked).map(|((line, what, why), b)| json!({"what": what, "why": why, "y": format!("{y}:{line}"), "bare": format!("{bare}:{b}")})).collect();
    f.insert("copies".into(), Value::Array(cs));
    let mut decisions = Map::new();
    for (dname, dtree, dy, dbare) in [(name.to_string(), tree, y.clone(), bare.clone()), ("main".to_string(), main_tree, "y/src/main.y".to_string(), "bare/src/main.brs".to_string())] {
        // the decisions of each function, in the order of the lines that open them
        let mut groups: Vec<(String, Vec<Value>)> = vec![];
        for d in y_paths::callables(dtree) {
            let mut opened: Vec<(usize, Value)> = vec![];
            let branch = |b: &Node| json!({"name": b.str("name").unwrap(), "y": format!("{dy}:{}", b.line)});
            // the lines of the lambdas and nested functions inside it, whose decisions are their own
            let mut inner: Vec<(usize, usize)> = vec![];
            for b in d.nodes("body") {
                b.walk(&mut |n: &Node| {
                    let nested = n.kind == "nested" || (n.kind == "let" && n.node("value").is_some_and(|v| v.kind == "lambda"));
                    if nested {
                        inner.push((n.line, n.num("end").unwrap_or(n.line)));
                    }
                });
            }
            let outside = |n: &Node| !inner.iter().any(|(a, b)| n.line >= *a && n.line <= *b);
            d.walk(&mut |n: &Node| match n.kind {
                _ if !outside(n) => {}
                "if" | "while" | "for" => {
                    let mut bs = vec![branch(n)];
                    bs.extend(n.nodes("else").into_iter().map(branch));
                    opened.push((n.line, json!({"kind": n.kind, "branches": bs})));
                }
                "conditional" | "compare" => {
                    let mut bs: Vec<Value> = n.nodes("conditions").into_iter().map(branch).collect();
                    bs.extend(n.nodes("else").into_iter().map(branch));
                    opened.push((n.line, json!({"kind": n.kind, "label": n.str("label").unwrap(), "y": format!("{dy}:{}", n.line), "branches": bs})));
                }
                "region" if !n.nodes("orelse").is_empty() => {
                    let mut bs = vec![branch(n)];
                    bs.extend(n.nodes("orelse").into_iter().map(branch));
                    opened.push((n.nodes("orelse")[0].line, json!({"kind": "orelse", "branches": bs})));
                }
                _ => {}
            });
            opened.sort_by_key(|o| o.0);
            if !opened.is_empty() {
                groups.push((d.str("name").unwrap().to_string(), opened.into_iter().map(|o| o.1).collect()));
            }
        }
        // where the bare body takes each branch: the next `#name` in the function not yet given to a branch
        let bl = lines(files, &dbare);
        let mut used: BTreeSet<(String, usize)> = BTreeSet::new();
        let mut current = String::new();
        for (i, l) in bl.iter().enumerate() {
            if let Some(h) = fn_head(l) {
                current = h;
            }
            let Some((_, marker)) = l.split_once("// y:") else { continue };
            for cap in marker.split('#').skip(1) {
                let mark: String = cap.chars().take_while(|c| c.is_alphanumeric() || *c == '_' || *c == '.' || *c == '\'').collect();
                let base = mark.split('\'').next().unwrap().to_string();
                for (fname, gs) in groups.iter_mut() {
                    if *fname != current {
                        continue;
                    }
                    'found: for g in gs.iter_mut() {
                        for b in g["branches"].as_array_mut().unwrap() {
                            if b["name"] == base.as_str() && b.get("bare").is_none() && !used.contains(&(mark.clone(), i)) {
                                b["bare"] = json!(format!("{dbare}:{}", i + 1));
                                used.insert((mark.clone(), i));
                                break 'found;
                            }
                        }
                    }
                }
            }
        }
        for (fname, gs) in groups {
            for g in &gs {
                for b in g["branches"].as_array().unwrap() {
                    if b.get("bare").is_none() {
                        return Err(format!("{fname}#{}: no marker in the bare body", b["name"]));
                    }
                }
            }
            decisions.insert(format!("{dname}.{fname}"), Value::Array(gs));
        }
    }
    f.insert("decisions".into(), Value::Object(decisions));
    let (paths, problems) = y_paths::all_paths(&crate::read_y(dir, &y)?);
    if !problems.is_empty() {
        return Err(format!("{y}: {problems:?}"));
    }
    let ends = |k: &str| match k {
        "next" | "return" | "continue" | "break" => "returns",
        "fail" => "fails",
        o => o,
    }
    .to_string();
    f.insert("paths".into(), Value::Array(paths.iter().map(|(p, k)| json!({"path": p, "ends": ends(k)})).collect()));
    let mut tests = Map::new();
    for (ty, rust, test_tree) in tests_of {
        for t in test_tree.nodes("decls").into_iter().filter(|d| d.kind == "test") {
            let n = t.str("name").unwrap();
            let covers: Vec<&str> = t.node("covers").and_then(|c| c.str("text")).into_iter().collect();
            tests.insert(n.to_string(), json!({"y": format!("{ty}:{}", t.line), "rust": format!("{krate}::{name}::{rust}::{n}"), "covers": covers}));
        }
    }
    f.insert("tests".into(), Value::Object(tests));
    Ok(Value::Object(f))
}
