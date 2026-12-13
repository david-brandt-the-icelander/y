//! An example's purpose, read from its Y files with y-parse: its modules and their declarations, each with its
//! qualified name, its documentation and its sections, and the code declarations the purpose refers to.
use std::path::{Path, PathBuf};
use y_parse::{parse_file, Node, Value};

/// A declaration's documentation: its summary (the first paragraph, or the comment above it when it has no
/// documentation block) and its entries (`goal: …`, `fails x.y: …`), in order.
#[derive(Clone, Debug, Default)]
pub struct Doc {
    pub summary: String,
    pub entries: Vec<(String, String)>,
    /// The type each entry ends with (`… as list<element_type=key>.`): the names in it.
    pub types: Vec<(String, Vec<String>)>,
}

impl Doc {
    pub fn get(&self, key: &str) -> Option<&str> {
        self.entries.iter().find(|(k, _)| k == key).map(|(_, v)| v.as_str())
    }
    /// The failure cases it documents, `fails x.y: …`, with their text.
    pub fn fails(&self) -> Vec<(&str, &str)> {
        self.entries.iter().filter_map(|(k, v)| k.strip_prefix("fails ").map(|c| (c, v.as_str()))).collect()
    }
}

/// One item of a section, as y-parse read its form.
#[derive(Clone, Debug, Default)]
pub struct Item {
    pub form: String,
    pub line: usize,
    pub text: String,
    pub name: Option<String>,
    pub reference: Option<String>,
    pub journey: bool,
    pub planned: bool,
    pub by: Vec<String>,
    pub step: Option<String>,
    pub case: Option<String>,
    pub failure: Option<String>,
    pub value: Option<String>,
    pub doc: Doc,
}

impl Item {
    /// What names the item within its declaration: its name, or the name it refers to.
    pub fn key(&self) -> &str {
        self.name.as_deref().or(self.reference.as_deref()).unwrap_or(&self.text)
    }
}

#[derive(Clone, Debug, Default)]
pub struct Section {
    pub name: String,
    pub value: Option<String>,
    pub items: Vec<Item>,
}

#[derive(Clone, Debug, Default)]
pub struct Param {
    pub name: String,
    pub injected: bool,
    pub mutable: bool,
}

/// A declaration: a purpose construct (`journey`, `use case`, …), or a code declaration (`component`, `capability`,
/// `operation`, `function`, `structure`, `schema`, `type`, …).
#[derive(Clone, Debug, Default)]
pub struct Decl {
    pub construct: String,
    pub name: String,
    /// Its qualified name: a domain's is its module's path; another's is its module's path, its component's name if any,
    /// and its own.
    pub q: String,
    pub planned: bool,
    /// The path of the module it is in.
    pub module: String,
    /// Its file, relative to the example's folder, with `/`.
    pub file: String,
    pub line: usize,
    pub doc: Doc,
    // purpose heads
    pub by: Vec<String>,
    pub turns: Option<(String, String)>,
    pub is: Option<String>,
    pub service: Option<String>,
    pub sections: Vec<Section>,
    // code
    pub component: Option<String>,
    pub params: Vec<Param>,
    pub returns: Option<String>,
    pub fails: Vec<String>,
    /// Whether its body is only `fail not_implemented`.
    pub not_implemented: bool,
    /// A structure's, a schema's or a capability's fields, as `name is type`.
    pub fields: Vec<String>,
    /// A capability's operations.
    pub operations: Vec<Decl>,
    /// A type declaration's cases.
    pub cases: Vec<String>,
    /// The type names its signature, fields, cases and documented entries use.
    pub uses: Vec<String>,
    /// The names its body refers to: the functions it calls, and the constants, types and values it names.
    pub calls: Vec<String>,
    /// The members its body calls on a value, `cockpit.show(…)` as `show`, and the roles it turns a value into,
    /// `x.turned_into(player.pilot)` as `turned_into player.pilot`.
    pub member_calls: Vec<String>,
}

impl Decl {
    pub fn section(&self, name: &str) -> &[Item] {
        self.sections.iter().find(|s| s.name == name).map_or(&[], |s| &s.items)
    }
    pub fn has_section(&self, name: &str) -> bool {
        self.sections.iter().any(|s| s.name == name)
    }
    pub fn value(&self, name: &str) -> Option<&str> {
        self.sections.iter().find(|s| s.name == name).and_then(|s| s.value.as_deref())
    }
    /// A `ranking:` entry: `importance`, `impact` or `frequency`.
    pub fn ranking(&self, key: &str) -> Option<&str> {
        self.section("ranking").iter().find(|i| i.name.as_deref() == Some(key)).and_then(|i| i.value.as_deref())
    }
    /// The words of its source symbol: `planned journey climb_the_table`, `feature best_ten`.
    pub fn symbol(&self) -> String {
        format!("{}{} {}", if self.planned { "planned " } else { "" }, self.construct, self.name)
    }
    pub fn is_purpose(&self) -> bool {
        PURPOSE.contains(&self.construct.as_str())
    }
}

/// The purpose constructs.
pub const PURPOSE: [&str; 14] = [
    "domain", "actor", "property", "journey group", "journey", "use case", "feature", "requirement", "quality requirement",
    "decision", "term", "citation", "steward", "review rule",
];

/// A module: a code module (`module`) or one of purpose (`domain`, `terminology`, `citations`, `stewards`).
#[derive(Clone, Debug, Default)]
pub struct Module {
    pub kind: String,
    pub path: String,
    pub planned: bool,
    pub file: String,
    pub decls: Vec<Decl>,
    /// The names it imports: `random`, `store`, …
    pub imports: Vec<String>,
    /// Each name it imports with the module it is from: `(shatterbelt.game, session.play)`.
    pub imported: Vec<(String, String)>,
}

/// An example's Y files under `y/src`, read.
#[derive(Clone, Debug)]
pub struct Example {
    pub root: PathBuf,
    pub modules: Vec<Module>,
}

impl Example {
    /// Reads every `.y` file under the example's `y/src`, but tests and `main`.
    pub fn load(root: &Path) -> Result<Example, String> {
        let mut files = vec![];
        walk(&root.join("y/src"), &mut files);
        files.sort();
        let mut modules = vec![];
        for f in files {
            let tree = parse_file(&f)?;
            let src = std::fs::read_to_string(&f).map_err(|e| e.to_string())?;
            let rel = f.strip_prefix(root).unwrap().to_string_lossy().replace('\\', "/");
            if let Some(m) = module(&tree, &src, &rel) {
                modules.push(m);
            }
        }
        Ok(Example { root: root.to_path_buf(), modules })
    }

    /// Every declaration, a capability's operations included, in the order of the files.
    pub fn all(&self) -> Vec<&Decl> {
        let mut out = vec![];
        for m in &self.modules {
            for d in &m.decls {
                out.push(d);
                out.extend(d.operations.iter());
            }
        }
        out
    }

    /// The versions declared under a name: the current one and the planned one, in the order written.
    pub fn versions(&self, q: &str) -> Vec<&Decl> {
        self.all().into_iter().filter(|d| d.q == q).collect()
    }
    pub fn current(&self, q: &str) -> Option<&Decl> {
        self.all().into_iter().find(|d| d.q == q && !d.planned)
    }
    pub fn planned(&self, q: &str) -> Option<&Decl> {
        self.all().into_iter().find(|d| d.q == q && d.planned)
    }
    /// The current version, or else the planned one.
    pub fn any(&self, q: &str) -> Option<&Decl> {
        self.current(q).or_else(|| self.planned(q))
    }
    pub fn module(&self, path: &str) -> Option<&Module> {
        self.modules.iter().find(|m| m.path == path)
    }
    pub fn exists(&self, q: &str) -> bool {
        self.all().iter().any(|d| d.q == q)
    }

    /// A name as written in module `module`: qualified, or relative to the module's path or to any path above it.
    pub fn resolve(&self, name: &str, module: &str) -> Option<String> {
        if self.exists(name) {
            return Some(name.to_string());
        }
        let mut base = module.to_string();
        loop {
            let c = format!("{base}.{name}");
            if self.exists(&c) {
                return Some(c);
            }
            base.truncate(base.rfind('.')?);
        }
    }

    /// The domain modules, top first.
    pub fn domains(&self) -> Vec<&Module> {
        let mut ds: Vec<&Module> = self.modules.iter().filter(|m| m.kind == "domain").collect();
        ds.sort_by_key(|m| (m.path.matches('.').count(), m.path.clone()));
        ds
    }

    /// The top domain: the domain module whose path no other domain's is under.
    pub fn top(&self) -> Option<&Module> {
        self.domains().into_iter().next()
    }

    /// The nearest domain module at or above a path.
    pub fn domain_of(&self, path: &str) -> Option<&Module> {
        let mut p = path.to_string();
        loop {
            if let Some(m) = self.modules.iter().find(|m| m.kind == "domain" && m.path == p) {
                return Some(m);
            }
            p.truncate(p.rfind('.')?);
        }
    }
}

fn walk(d: &Path, out: &mut Vec<PathBuf>) {
    let Ok(rd) = std::fs::read_dir(d) else { return };
    for f in rd {
        let p = f.unwrap().path();
        if p.is_dir() {
            walk(&p, out);
        } else if p.extension().is_some_and(|x| x == "y") {
            out.push(p);
        }
    }
}

fn strs(n: &Node, key: &str) -> Vec<String> {
    match n.get(key) {
        Some(Value::List(vs)) => vs.iter().filter_map(|v| if let Value::Str(s) = v { Some(s.clone()) } else { None }).collect(),
        _ => vec![],
    }
}

fn s(n: &Node, key: &str) -> Option<String> {
    n.str(key).map(str::to_string)
}

/// The names a type node holds: `list<element_type=kept_score>` gives `list` and `kept_score`.
fn type_names(t: &Node, out: &mut Vec<String>) {
    t.walk(&mut |n: &Node| {
        if n.kind == "type" {
            if let Some(name) = n.str("name") {
                out.push(name.to_string());
            }
        }
    });
}

/// A doc node's summary and entries. An entry inside the first paragraph is part of the summary, not an entry: a
/// summary may start `Shatterbelt: a ship …`.
fn doc(n: &Node) -> Doc {
    if let Some(d) = n.node("doc") {
        let text = d.str("text").unwrap_or("");
        let first: Vec<&str> = text.lines().take_while(|l| !l.trim().is_empty()).collect();
        let first_end = d.line + first.len();
        let summary = first.iter().map(|l| l.trim()).collect::<Vec<_>>().join(" ");
        let mut out = Doc { summary, ..Doc::default() };
        for e in d.nodes("entries") {
            if e.line <= first_end {
                continue;
            }
            let name = e.str("name").unwrap().to_string();
            out.entries.push((name.clone(), e.str("text").unwrap().to_string()));
            if let Some(t) = e.node("type") {
                let mut names = vec![];
                type_names(t, &mut names);
                out.types.push((name, names));
            }
        }
        out
    } else {
        Doc { summary: n.str("comment").unwrap_or("").lines().map(str::trim).collect::<Vec<_>>().join(" "), ..Doc::default() }
    }
}

fn item(n: &Node) -> Item {
    Item {
        form: s(n, "form").unwrap_or_default(),
        line: n.line,
        text: s(n, "text").unwrap_or_default(),
        name: s(n, "name"),
        reference: s(n, "ref"),
        journey: n.flag("journey"),
        planned: n.flag("planned"),
        by: strs(n, "by"),
        step: s(n, "step"),
        case: s(n, "case"),
        failure: s(n, "failure"),
        value: s(n, "value"),
        doc: doc(n),
    }
}

fn module(tree: &Node, src: &str, file: &str) -> Option<Module> {
    let decls = tree.nodes("decls");
    let first = decls.first().filter(|d| d.kind == "header")?;
    let path = first.str("name")?.to_string();
    let kind = first.str("construct").unwrap_or("component").to_string();
    let mut m = Module { kind, path: path.clone(), planned: first.flag("planned"), file: file.to_string(), decls: vec![], imports: vec![], imported: vec![] };
    let lines: Vec<&str> = src.lines().collect();
    for d in &decls[1..] {
        match d.kind {
            "purpose" => m.decls.push(purpose(d, &m, file)),
            "component" => {
                let component = d.str("name").unwrap().to_string();
                m.decls.push(Decl {
                    construct: "component".into(),
                    name: component.clone(),
                    q: format!("{path}.{component}"),
                    module: path.clone(),
                    file: file.into(),
                    line: d.line,
                    doc: doc(d),
                    ..Decl::default()
                });
                for c in d.nodes("decls") {
                    if c.kind == "imports" {
                        imports(c, &mut m);
                    } else {
                        m.decls.push(code(c, &path, Some(&component), file, &lines));
                    }
                }
            }
            "imports" => imports(d, &mut m),
            "test" | "initializer" => {}
            _ => m.decls.push(code(d, &path, None, file, &lines)),
        }
    }
    Some(m)
}

/// An `import:` block's names, each with the component it comes from.
fn imports(block: &Node, m: &mut Module) {
    for i in block.nodes("imports") {
        let from = s(i, "from").unwrap_or_default();
        m.imported.extend(strs(i, "names").into_iter().map(|n| (from.clone(), n)));
        m.imports.extend(strs(i, "names"));
    }
}

fn purpose(n: &Node, m: &Module, file: &str) -> Decl {
    let construct = s(n, "construct").unwrap();
    let name = s(n, "name").unwrap();
    let q = if construct == "domain" { m.path.clone() } else { format!("{}.{name}", m.path) };
    Decl {
        construct,
        name,
        q,
        planned: n.flag("planned"),
        module: m.path.clone(),
        file: file.into(),
        line: n.line,
        doc: doc(n),
        by: strs(n, "by"),
        turns: s(n, "turns").zip(s(n, "into")),
        is: s(n, "is"),
        service: s(n, "service"),
        sections: n
            .nodes("sections")
            .into_iter()
            .map(|sec| Section { name: s(sec, "name").unwrap(), value: s(sec, "value"), items: sec.nodes("items").into_iter().map(item).collect() })
            .collect(),
        ..Decl::default()
    }
}

fn code(n: &Node, module: &str, component: Option<&str>, file: &str, lines: &[&str]) -> Decl {
    let name = s(n, "name").unwrap_or_default();
    let q = match component {
        Some(f) => format!("{module}.{f}.{name}"),
        None => format!("{module}.{name}"),
    };
    let construct = match n.kind {
        "type_decl" => "type",
        k => k,
    }
    .to_string();
    let mut d = Decl { construct, name, q: q.clone(), module: module.into(), file: file.into(), line: n.line, doc: doc(n), component: component.map(str::to_string), ..Decl::default() };
    callable(n, &mut d);
    for f in n.nodes("members").into_iter().chain(n.nodes("fields")) {
        if let Some(t) = f.node("type") {
            d.fields.push(format!("{} is {}", f.str("name").unwrap_or(""), t.str("text").unwrap_or("")));
            type_names(t, &mut d.uses);
        } else {
            d.fields.push(lines[f.line - 1].trim().to_string());
        }
    }
    for c in n.nodes("cases") {
        d.cases.push(s(c, "name").unwrap_or_default());
        for f in c.nodes("fields") {
            if let Some(t) = f.node("type") {
                type_names(t, &mut d.uses);
            }
        }
    }
    for op in n.nodes("operations") {
        let name = s(op, "name").unwrap();
        let mut o = Decl {
            construct: "operation".into(),
            q: format!("{q}.{name}"),
            name,
            module: module.into(),
            file: file.into(),
            line: op.line,
            doc: doc(op),
            component: component.map(str::to_string),
            ..Decl::default()
        };
        callable(op, &mut o);
        d.operations.push(o);
    }
    d
}

/// A function's or an operation's signature and whether its body is only `fail not_implemented`.
fn callable(n: &Node, d: &mut Decl) {
    if n.get("params").is_none() {
        return;
    }
    d.params = n.nodes("params").into_iter().map(|p| Param { name: s(p, "name").unwrap_or_default(), injected: p.flag("injected"), mutable: p.flag("mutable") }).collect();
    d.returns = s(n, "returns");
    d.fails = strs(n, "fails");
    let body = n.nodes("body");
    d.not_implemented = body.len() == 1 && body[0].kind == "fail" && body[0].node("value").and_then(|v| v.str("name")) == Some("not_implemented");
    d.uses.extend(d.fails.iter().cloned());
    for b in &body {
        b.walk(&mut |x: &Node| match x.kind {
            "name" => d.calls.extend(x.str("name").map(str::to_string)),
            "call" => {
                let Some(callee) = x.node("callee").filter(|c| c.kind == "member") else { return };
                let m = callee.str("name").unwrap_or("").to_string();
                if m == "turned_into" {
                    let role = x.nodes("args").first().map(|a| y_text(a)).unwrap_or_default();
                    d.member_calls.push(format!("turned_into {role}"));
                }
                d.member_calls.push(m);
            }
            _ => {}
        });
    }
    d.calls.sort();
    d.calls.dedup();
    for (_, names) in &d.doc.types {
        d.uses.extend(names.iter().cloned());
    }
}

/// The last part of a qualified name.
pub fn last(q: &str) -> &str {
    q.rsplit('.').next().unwrap()
}

/// A text ending in a full stop.
pub fn sentence(s: &str) -> String {
    if s.ends_with('.') { s.to_string() } else { format!("{s}.") }
}

/// The text of a small expression, `player.pilot`: names joined by their members.
pub fn y_text(n: &Node) -> String {
    let n = n.node("value").filter(|_| n.kind == "arg").unwrap_or(n);
    match n.kind {
        "name" => n.str("name").unwrap_or("").to_string(),
        "member" => format!("{}.{}", n.node("object").map(y_text).unwrap_or_default(), n.str("name").unwrap_or("")),
        _ => String::new(),
    }
}
