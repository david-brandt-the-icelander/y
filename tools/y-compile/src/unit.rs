//! The modules of one folder, which lower together to one Rust module: `y/src/shatterbelt/game/space.y`,
//! `y/src/shatterbelt/game/state.y`, … are the modules `shatterbelt.game.space`, `shatterbelt.game.state`, …, and lower
//! to the Rust module `game`, each component a Rust module inside it, as one module's components are.
//!
//! The compiler reads them as one source: their declarations, one file after another, under one `module` line and the
//! standard library's names they import. What it writes gives a line of that source as the file and the line it came
//! from ([`relocate`]). Before it does, it checks what lowering them together would not: that each module's first line
//! names it, that a module imports what it uses of another and nothing else, only from public components, and with no cycle
//! (Y § 3.1), and that no name or component is declared twice among them, as one Rust module would not allow.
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

/// Every import of a file: those of its `import:` block, and of each component's inside it (Y § 3.1). The prototype
/// lets a component's imports serve the whole file.
pub fn imports(tree: &Node) -> Vec<&Node> {
    let mut out = vec![];
    fn walk<'a>(decls: Vec<&'a Node>, out: &mut Vec<&'a Node>) {
        for d in decls {
            match d.kind {
                "imports" => out.extend(d.nodes("imports")),
                "component" => walk(d.nodes("decls"), out),
                _ => {}
            }
        }
    }
    walk(tree.nodes("decls"), &mut out);
    out
}

/// The lines an `import:` block takes: from its own line to its last leaf.
pub fn import_lines(tree: &Node) -> BTreeSet<usize> {
    let mut out = BTreeSet::new();
    tree.walk(&mut |n: &Node| {
        if n.kind == "imports" {
            let end = n.get("end").and_then(|e| if let Value::Num(x) = e { Some(*x) } else { None }).unwrap_or(n.line);
            out.extend(n.line..=end);
        }
    });
    out
}

/// The `import:` tree of `imports`, each component's path with the names imported from it (Y § 3.1): a branch for each
/// parent path, a leaf for each component.
pub fn import_block(imports: &BTreeMap<String, BTreeSet<String>>) -> Vec<String> {
    let mut branches: BTreeMap<(u8, String), BTreeMap<String, Vec<String>>> = BTreeMap::new();
    for (from, ns) in imports {
        let (parent, leaf) = from.rsplit_once('.').unwrap_or(("", from));
        let rank = if parent.split('.').next() == Some("standard") { 0 } else { 1 };
        branches.entry((rank, parent.to_string())).or_default().insert(leaf.to_string(), ns.iter().cloned().collect());
    }
    let mut out = vec!["import:".to_string()];
    for ((_, parent), leaves) in branches {
        let ind = if parent.is_empty() { "    " } else { "        " };
        if !parent.is_empty() {
            out.push(format!("    {parent}:"));
        }
        for (leaf, ns) in leaves {
            out.push(format!("{ind}{leaf}: {}", ns.join(", ")));
        }
    }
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
        for d in imports(&tree) {
            let from = d.str("from").unwrap_or("");
            if !from.starts_with(&format!("{module}.")) {
                standard.entry(from.to_string()).or_default().extend(names(d));
            }
        }
        texts.push((f.clone(), text, tree));
    }
    let mut lines: Vec<String> = vec![format!("component {module}")];
    if !standard.is_empty() {
        lines.push(String::new());
        lines.push(String::new());
        lines.extend(import_block(&standard));
    }
    let mut parts = vec![];
    for (f, text, tree) in &texts {
        lines.push(String::new());
        lines.push(String::new());
        let start = lines.len() + 1;
        // the component's own first line, with its documentation above it, and its imports, blank: what the one
        // source starts with stands for them
        let header = tree.nodes("decls").into_iter().find(|d| d.kind == "header").map_or(0, |d| d.line);
        let mut blank: BTreeSet<usize> = (1..=header).collect();
        blank.extend(import_lines(tree));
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

/// What each component declares: each name, with the component inside the file that holds it, if any, whether it is
/// public (Y § 3.2), and its line.
pub fn declared(tree: &Node) -> BTreeMap<String, (Option<String>, bool, usize)> {
    let mut out = BTreeMap::new();
    for d in tree.nodes("decls") {
        let public = d.str("visibility") == Some("public");
        if d.kind == "component" {
            out.insert(d.str("name").unwrap().to_string(), (None, public, d.line));
            for m in d.nodes("decls") {
                if let Some(n) = m.str("name") {
                    out.insert(n.to_string(), (Some(d.str("name").unwrap().to_string()), m.str("visibility") == Some("public"), m.line));
                }
            }
        } else if !matches!(d.kind, "header" | "imports" | "purpose" | "initializer") {
            if let Some(n) = d.str("name") {
                out.insert(n.to_string(), (None, public, d.line));
            }
        }
    }
    out
}

/// The checks of the components' imports (Y § 3.1): `trees` are the components' own, each with its file; `tests` the
/// test files, each with the component it belongs to. Every problem, as `file:line: message`.
pub fn check(unit: &Unit, trees: &[(Part, Node)], tests: &[(String, String, Node)]) -> Vec<String> {
    let mut errors = vec![];
    let decls: BTreeMap<&str, BTreeMap<String, (Option<String>, bool, usize)>> = trees.iter().map(|(p, t)| (p.module.as_str(), declared(t))).collect();
    // the component that declares each name, and the components inside them: one Rust module holds them all
    let mut owner: BTreeMap<String, &str> = BTreeMap::new();
    let mut components: BTreeMap<String, &str> = BTreeMap::new();
    for (p, t) in trees {
        // the first line names the component, as its path does
        let header = t.nodes("decls").into_iter().find(|d| d.kind == "header");
        let named = header.and_then(|d| d.str("name")).unwrap_or("");
        if named != p.module {
            errors.push(format!("{}:{}: the component is `{named}`, but its file is that of `{}`", p.y, header.map_or(1, |h| h.line), p.module));
        }
        for (n, (_, _, line)) in &decls[p.module.as_str()] {
            if let Some(other) = owner.insert(n.clone(), &p.module) {
                errors.push(format!("{}:{line}: `{n}` is declared in `{other}` too; the components of {} lower to one Rust module, so each name is declared once among them", p.y, unit.folder));
            }
        }
        for f in t.nodes("decls").into_iter().filter(|d| d.kind == "component") {
            let fname = f.str("name").unwrap();
            if let Some(other) = components.insert(fname.to_string(), &p.module) {
                errors.push(format!("{}:{}: the component `{fname}` is in `{other}` too; each component inside the components of {} lowers to a Rust module of its own, so each has a name of its own", p.y, f.line, unit.folder));
            }
        }
    }
    // each file's imports from the folder's components, by the name they bind
    let imports_of = |file: &str, tree: &Node, errors: &mut Vec<String>| -> BTreeMap<String, (String, usize)> {
        let mut out = BTreeMap::new();
        for d in imports(tree) {
            let from = d.str("from").unwrap_or("");
            if !from.starts_with(&format!("{}.", unit.module)) {
                continue;
            }
            // the file's component, and the component inside it the leaf names, if any
            let (part, inner) = match from.rsplit_once('.') {
                _ if decls.contains_key(from) => (from, None),
                Some((p, c)) if decls.contains_key(p) => (p, Some(c.to_string())),
                _ => {
                    errors.push(format!("{file}:{}: there is no component `{from}` in {}", d.line, unit.folder));
                    continue;
                }
            };
            let their = &decls[part];
            for item in names(d) {
                match their.get(&item) {
                    Some((c, true, _)) if *c == inner => {
                        out.insert(item.to_string(), (part.to_string(), d.line));
                    }
                    Some((c, false, _)) if *c == inner => errors.push(format!("{file}:{}: `{item}` is private to `{part}`: it is under no `public:` section there", d.line)),
                    Some((Some(c), _, _)) => errors.push(format!("{file}:{}: `{item}` is in the component `{part}.{c}`, not `{from}`", d.line)),
                    Some((None, _, _)) => errors.push(format!("{file}:{}: `{item}` is in `{part}` itself, not in a component inside it", d.line)),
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
        for d in tree.nodes("decls").into_iter().filter(|d| !matches!(d.kind, "header" | "imports" | "purpose")) {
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
                        let from = match &decls[module][&n].0 {
                            Some(c) => format!("{module}.{c}"),
                            None => module.to_string(),
                        };
                        let (parent, leaf) = from.rsplit_once('.').unwrap_or(("", &from));
                        errors.push(format!("{file}:{line}: `{n}` is declared in `{module}`; import it: `{leaf}: {n}` under `{parent}:` in the `import:` block"));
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
    // no cycle: each component, followed through what it imports, never comes back to itself
    let by_module: BTreeMap<&str, &Part> = trees.iter().map(|(p, _)| (p.module.as_str(), p)).collect();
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
                        let p = by_module[start.as_str()];
                        let line = trees.iter().find(|(q, _)| q.module == p.module).and_then(|(_, t)| t.nodes("decls").into_iter().find(|d| d.kind == "header")).map_or(1, |h| h.line);
                        errors.push(format!("{}:{line}: an import cycle: {}", p.y, cycle.join(" imports ")));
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

/// The names a declaration's signature uses: the types in its documentation, its fields and its cases, and its
/// failures; not what its body or its values use, which other components never see.
fn signature(d: &Node) -> BTreeSet<String> {
    let mut out = BTreeSet::new();
    fn go(n: &Node, out: &mut BTreeSet<String>) {
        if matches!(n.kind, "type" | "type_arg") {
            out.extend(n.str("text").unwrap_or("").split(|c: char| !(c.is_ascii_alphanumeric() || c == '_')).filter(|w| !w.is_empty()).map(str::to_string));
        }
        if let Some(Value::List(fs)) = n.get("fails") {
            out.extend(fs.iter().filter_map(|f| if let Value::Str(f) = f { f.split('.').next().map(str::to_string) } else { None }));
        }
        out.extend(n.str("fails").and_then(|f| f.split('.').next()).map(str::to_string));
        for c in n.children() {
            if !matches!(c.kind, "body") {
                go(c, out);
            }
        }
    }
    go(d, &mut out);
    out
}

/// *Public means used* (Y § 3.2): each public declaration of `components` (each a file, its path and its tree) that
/// no other component uses, by `users` (each a component's path and a tree of it: its code, its tests, `main`),
/// and that is not exported, as `file:line: message`. A declaration in the signature of a used one is used too.
pub fn unused_public(components: &[(String, String, &Node)], users: &[(String, &Node)]) -> Vec<String> {
    let mut used: BTreeSet<(String, String)> = BTreeSet::new();
    for (who, tree) in users {
        for d in imports(tree) {
            let from = d.str("from").unwrap_or("");
            for (_, path, t) in components {
                if path == who {
                    continue;
                }
                let inner = from.strip_prefix(&format!("{path}.")).filter(|c| !c.contains('.'));
                if from != path && inner.is_none() {
                    continue;
                }
                for n in names(d) {
                    used.insert((path.clone(), n.clone()));
                    if let Some(c) = inner {
                        used.insert((path.clone(), c.to_string()));
                    }
                    // a component imported as a namespace: each member named through it, `counting.plus_one`, is used
                    if t.nodes("decls").iter().any(|c| c.kind == "component" && c.str("name") == Some(n.as_str())) {
                        tree.walk(&mut |e: &Node| {
                            if e.kind == "member" && e.node("object").is_some_and(|o| o.kind == "name" && o.str("name") == Some(n.as_str())) {
                                used.insert((path.clone(), e.str("name").unwrap_or("").to_string()));
                            }
                        });
                    }
                }
            }
        }
    }
    // what the signatures of used declarations name is used, until nothing more is
    loop {
        let before = used.len();
        for (_, path, t) in components {
            let mut all: Vec<&Node> = vec![];
            for d in t.nodes("decls") {
                all.push(d);
                if d.kind == "component" {
                    all.extend(d.nodes("decls"));
                }
            }
            let mut more = vec![];
            for d in &all {
                if d.str("name").is_some_and(|n| used.contains(&(path.clone(), n.to_string()))) {
                    more.extend(signature(d).into_iter().map(|w| (path.clone(), w)));
                }
                // a used component's members are as used as they are named; the component is used with any of them
                if d.kind == "component" && d.nodes("decls").iter().any(|m| m.str("name").is_some_and(|n| used.contains(&(path.clone(), n.to_string())))) {
                    more.push((path.clone(), d.str("name").unwrap().to_string()));
                }
            }
            used.extend(more);
        }
        if used.len() == before {
            break;
        }
    }
    let mut errors = vec![];
    // a public declaration's signature names only public declarations: what other components see, they can name
    for (file, _, t) in components {
        let mut all: Vec<&Node> = vec![];
        for d in t.nodes("decls") {
            all.push(d);
            if d.kind == "component" {
                all.extend(d.nodes("decls"));
            }
        }
        let private: BTreeSet<&str> = all.iter().filter(|d| d.str("visibility") == Some("private")).filter_map(|d| d.str("name")).collect();
        for d in all.iter().filter(|d| d.str("visibility") == Some("public") && d.kind != "component") {
            for w in signature(d) {
                if private.contains(w.as_str()) {
                    errors.push(format!("{file}:{}: `{}` is public, and its signature names `{w}`, which is private: put `{w}` under `public:` (Y § 3.2)", d.line, d.str("name").unwrap_or("")));
                }
            }
        }
    }
    for (file, path, t) in components {
        let exported_all = t.nodes("decls").iter().any(|d| d.kind == "header" && d.flag("export"));
        let mut check = |d: &Node, exported: bool| {
            if d.str("visibility") != Some("public") || exported || d.flag("export") || matches!(d.kind, "implementation") {
                return;
            }
            let Some(n) = d.str("name") else { return };
            if !used.contains(&(path.clone(), n.to_string())) {
                errors.push(format!("{file}:{}: `{n}` is public, and no other component uses it: put it under `private:`, or export it (Y § 3.2)", d.line));
            }
        };
        for d in t.nodes("decls") {
            check(d, exported_all);
            if d.kind == "component" {
                for m in d.nodes("decls") {
                    check(m, exported_all || d.flag("export"));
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
