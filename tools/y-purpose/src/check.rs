//! The purpose rules (proposal § 3): names resolve; `P1`–`P10`; the roles of each journey in order (`Y0910`), and each
//! feature that turns one role into another doing so in its code; `L1`, `L3` and `L4`; alternatives that match each
//! bound operation's failure cases exactly; rankings; citations; and every declaration's pinned identity.
//!
//! The program's entry, the `main` module and the code only it reaches, has no place in the chain: it is accepted, and
//! `notes` lists it, as the proposal does not say what it belongs to.
use crate::identity::{members, table};
use crate::model::{Decl, Example, Item};
use std::collections::{BTreeMap, BTreeSet};

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub struct Finding {
    pub file: String,
    pub line: usize,
    pub code: String,
    pub message: String,
}

impl std::fmt::Display for Finding {
    fn fmt(&self, f: &mut std::fmt::Formatter) -> std::fmt::Result {
        write!(f, "error[{}]: {}:{}: {}", self.code, self.file, self.line, self.message)
    }
}

/// The rules not checked, and why.
pub fn not_applicable(ex: &Example) -> Vec<String> {
    let tools = ex.all().iter().any(|d| d.construct == "toolbox");
    let mut out = vec![];
    if !tools {
        out.push("P6, L4: no toolbox is declared, so there is no tool to reach or to hold a capability.".to_string());
    }
    let quality: Vec<String> = ex.all().iter().filter(|d| d.construct == "quality requirement" && !d.planned).map(|d| format!("`{}`", d.name)).collect();
    if !quality.is_empty() {
        out.push(format!("§ 12: the bounds of {} are measured by nothing; acceptance tests cover criteria, not bounds.", quality.join(", ")));
    }
    if ex.all().iter().all(|d| d.not_implemented || d.returns.is_none() && d.params.is_empty()) {
        out.push("L3: every operation's body is `fail not_implemented`, so no capability's code calls anything.".to_string());
    }
    out
}

/// What the checks accepted without a rule to hold it to: the code that belongs to the program's entry alone.
pub fn notes(ex: &Example) -> Vec<String> {
    let r = reach(ex);
    let entry: Vec<String> = r.entry.iter().filter(|q| !r.chain.contains(*q)).map(|q| format!("`{q}`")).collect();
    if entry.is_empty() {
        return vec![];
    }
    vec![format!(
        "P7: {} declarations belong to the program's entry alone, which the proposal gives no place in the chain: {}.",
        entry.len(),
        entry.join(", ")
    )]
}

/// What the code reaches: from the features' operations and capabilities (`chain`), and from the program's entry,
/// `main` (`entry`); and which declarations are tools, by the toolbox whose facets hold them.
struct Reach {
    chain: BTreeSet<String>,
    entry: BTreeSet<String>,
    tools: BTreeMap<String, String>,
}

/// The declarations in code: neither purpose, nor a facet, nor a toolbox.
fn in_code(ex: &Example) -> Vec<&Decl> {
    ex.all().into_iter().filter(|d| !d.is_purpose() && d.construct != "facet" && d.construct != "toolbox").collect()
}

fn reach(ex: &Example) -> Reach {
    let code = in_code(ex);
    // everything reached from `start`, through the names each declaration's signature and body use: a name of its own
    // module, or one it imports from another module of the example
    let from = |start: Vec<&Decl>| -> BTreeSet<String> {
        let mut reached = BTreeSet::new();
        let mut todo = start;
        while let Some(d) = todo.pop() {
            if !reached.insert(d.q.clone()) {
                continue;
            }
            todo.extend(d.operations.iter());
            for u in d.uses.iter().chain(&d.calls) {
                let head = u.split('.').next().unwrap();
                let module = if code.iter().any(|x| x.module == d.module && x.name == head) {
                    Some(d.module.clone())
                } else {
                    ex.module(&d.module).and_then(|m| m.imported.iter().find(|(_, n)| n.rsplit('.').next() == Some(head)).map(|(f, _)| f.clone()))
                };
                if let Some(x) = module.and_then(|m| code.iter().find(|x| x.module == m && x.name == head)) {
                    todo.push(x);
                }
            }
        }
        reached
    };
    let mut start = vec![];
    for d in ex.all().into_iter().filter(|d| d.construct == "feature") {
        for o in d.section("operations").iter().chain(d.section("capabilities")) {
            if let Some(x) = ex.current(o.key()) {
                start.push(x);
            }
        }
    }
    let chain = from(start);
    let entry = from(code.iter().filter(|d| d.module == "main" && d.name == "main").copied().collect());
    // a toolbox's `includes:` names facets, `facet a.b.c`, or modules
    let mut tools = BTreeMap::new();
    for b in ex.all().into_iter().filter(|d| d.construct == "toolbox") {
        for i in b.section("includes") {
            let shelf = i.key().trim_start_matches("facet ").trim_start_matches("area ").trim();
            for d in &code {
                let facet = d.facet.as_ref().map(|f| format!("{}.{f}", d.module));
                if facet.as_deref() == Some(shelf) || d.module == shelf {
                    tools.insert(d.q.clone(), b.q.clone());
                }
            }
        }
    }
    Reach { chain, entry, tools }
}

struct Ck<'a> {
    ex: &'a Example,
    out: Vec<Finding>,
}

impl<'a> Ck<'a> {
    fn err(&mut self, d: &Decl, line: usize, code: &str, message: String) {
        self.out.push(Finding { file: d.file.clone(), line, code: code.to_string(), message });
    }

    fn resolve(&self, name: &str, d: &Decl) -> Option<String> {
        self.ex.resolve(name, &d.module)
    }

    /// The actor of a role, `player.onlooker`, or of an actor without roles, `visitor`; and whether the role exists.
    fn role(&self, role: &str, d: &Decl) -> Result<(), String> {
        let (actor, r) = role.split_once('.').map_or((role, None), |(a, r)| (a, Some(r)));
        let Some(q) = self.resolve(actor, d) else { return Err(format!("no actor `{actor}`")) };
        let a = self.ex.any(&q).unwrap();
        if a.construct != "actor" {
            return Err(format!("`{actor}` is a {}, not an actor", a.construct));
        }
        match r {
            Some(r) if !a.section("roles").iter().any(|i| i.key() == r) => Err(format!("actor `{actor}` has no role `{r}`")),
            None if a.has_section("roles") => Err(format!("actor `{actor}` has roles: name one")),
            _ => Ok(()),
        }
    }

    /// The feature a step's `uses feature.operation` names, the operation's qualified name, and whether it is one of
    /// the feature's operations.
    fn bound(&self, it: &Item, d: &Decl) -> Option<(String, String)> {
        let r = it.reference.as_deref()?;
        let (f, op) = r.rsplit_once('.')?;
        let fq = self.resolve(f, d)?;
        let feature = self.ex.any(&fq)?;
        let opq = feature.section("operations").iter().filter_map(|o| o.reference.clone()).find(|o| o.rsplit('.').next() == Some(op))?;
        Some((fq, opq))
    }
}

/// Runs every check; the findings, sorted by file and line.
pub fn check(ex: &Example) -> Vec<Finding> {
    let mut c = Ck { ex, out: vec![] };
    let all = ex.all();
    let ids = table(ex);

    // identities: every declaration and member has one
    for d in &all {
        if d.construct == "operation" {
            continue;
        }
        let mut names = vec![d.q.clone()];
        names.extend(members(d).into_iter().map(|(_, n)| format!("{}.{n}", d.q)));
        for n in names {
            if !ids.contains_key(&n) {
                c.err(d, d.line, "identity_missing", format!("`{n}` has no pinned identity: run `y-purpose fix`"));
            }
        }
    }

    let mut users: BTreeMap<String, Vec<bool>> = BTreeMap::new(); // name -> the planned flag of each user
    let used_by = |users: &mut BTreeMap<String, Vec<bool>>, q: &str, planned: bool| users.entry(q.to_string()).or_default().push(planned);

    for d in &all {
        match d.construct.as_str() {
            "domain" => {
                let js = d.section("journeys");
                for j in js {
                    match c.resolve(j.key(), d).and_then(|q| ex.any(&q).map(|x| (q, x))) {
                        Some((_, x)) if x.construct == "journey" && x.module == d.module => {}
                        _ => c.err(d, j.line, "P1", format!("domain `{}` lists `{}`, which is no journey of it", d.q, j.key())),
                    }
                }
                let subs = ex.modules.iter().any(|m| m.kind == "domain" && m.path.starts_with(&format!("{}.", d.q)));
                if js.is_empty() && !subs {
                    c.err(d, d.line, "P1", format!("domain `{}` holds no journey and no subdomain", d.q));
                }
                if d.ranking("importance").is_none() {
                    c.err(d, d.line, "ranking_missing", format!("domain `{}` has no `importance`", d.q));
                }
            }
            "journey" => {
                if d.by.is_empty() {
                    c.err(d, d.line, "P2", format!("journey `{}` has no actor in a role", d.q));
                }
                let stages = d.section("stages");
                if stages.len() < 2 {
                    c.err(d, d.line, "P2", format!("journey `{}` has fewer than two stages", d.q));
                }
                for st in stages {
                    if st.form != "uses" {
                        continue;
                    }
                    let r = st.reference.as_deref().unwrap();
                    match c.resolve(r, d).and_then(|q| ex.any(&q).map(|x| (q, x.construct.clone()))) {
                        Some((q, k)) if (st.journey && k == "journey") || (!st.journey && k == "use case") => {
                            if !d.planned && ex.current(&q).is_none() {
                                c.err(d, st.line, "planned_in_current", format!("the current journey `{}` uses `{q}`, which is only planned", d.q));
                            }
                            used_by(&mut users, &q, d.planned);
                        }
                        _ => c.err(d, st.line, "unresolved", format!("stage `{}`: no {} `{r}`", st.key(), if st.journey { "journey" } else { "use case" })),
                    }
                }
                if !d.planned {
                    let listed = ex.current(&d.module).is_some_and(|dm| dm.section("journeys").iter().any(|j| c.resolve(j.key(), dm).as_deref() == Some(&d.q)));
                    if !listed {
                        c.err(d, d.line, "P1", format!("journey `{}` is not among its domain's journeys", d.q));
                    }
                }
                ranked(&mut c, d);
            }
            "use case" => {
                if d.by.is_empty() {
                    c.err(d, d.line, "P3", format!("use case `{}` is taken by no actor role", d.q));
                }
                let mut steps: BTreeMap<String, String> = BTreeMap::new();
                for st in d.section("steps") {
                    if st.form == "by" {
                        continue;
                    }
                    if st.form != "uses" {
                        c.err(d, st.line, "unresolved", format!("step `{}` neither binds an operation nor names a role", st.text));
                        continue;
                    }
                    let r = st.reference.as_deref().unwrap();
                    let target = r.rsplit_once('.').and_then(|(f, _)| c.resolve(f, d)).and_then(|q| ex.any(&q).map(|x| (q, x.construct.clone())));
                    match target {
                        Some((q, k)) if k == "capability" => c.err(d, st.line, "layer_bypassed", format!("step `{}` binds `{r}`, an operation of the capability `{q}`: bind a feature's operation (L1)", st.key())),
                        Some((q, k)) if k == "feature" => match c.bound(st, d) {
                            Some((fq, op)) => {
                                if !d.planned && ex.current(&fq).is_none() {
                                    c.err(d, st.line, "planned_in_current", format!("the current use case `{}` binds `{fq}`, which is only planned", d.q));
                                }
                                used_by(&mut users, &fq, d.planned);
                                steps.insert(st.key().to_string(), op);
                            }
                            None => c.err(d, st.line, "layer_bypassed", format!("step `{}`: `{r}` is not an operation of the feature `{q}` (L1)", st.key())),
                        },
                        _ => c.err(d, st.line, "unresolved", format!("step `{}`: no feature for `{r}`", st.key())),
                    }
                }
                let mut covered: BTreeMap<String, BTreeSet<String>> = BTreeMap::new();
                for a in d.section("alternatives") {
                    let step = a.step.clone().unwrap_or_default();
                    if a.form != "alternative" || !steps.contains_key(&step) {
                        c.err(d, a.line, "alternatives_differ", format!("alternative `{}` is on no step that binds an operation", a.text));
                        continue;
                    }
                    covered.entry(step).or_default().insert(a.failure.clone().unwrap());
                }
                for (st, op) in &steps {
                    match ex.current(op) {
                        Some(f) => {
                            let want: BTreeSet<String> = f.doc.fails().into_iter().map(|(k, _)| k.to_string()).collect();
                            let got = covered.get(st).cloned().unwrap_or_default();
                            if got != want {
                                let line = d.section("steps").iter().find(|s| s.key() == st).map_or(d.line, |s| s.line);
                                c.err(d, line, "alternatives_differ", format!(
                                    "step `{st}` binds `{op}`, which fails with {}; its alternatives cover {}",
                                    list(&want), list(&got)
                                ));
                            }
                        }
                        None if !d.planned => c.err(d, d.line, "unresolved", format!("step `{st}` binds `{op}`, which is not declared")),
                        None => {}
                    }
                }
                ranked(&mut c, d);
            }
            "feature" => {
                for o in d.section("operations") {
                    let r = o.key();
                    match ex.current(r) {
                        Some(f) if f.construct == "function" => {}
                        Some(f) => c.err(d, o.line, "unresolved", format!("`{r}` is a {}, not a function", f.construct)),
                        None if !d.planned => c.err(d, o.line, "unresolved", format!("operation `{r}` is not declared")),
                        None => {}
                    }
                }
                for cap in d.section("capabilities") {
                    let r = cap.key();
                    match ex.current(r) {
                        Some(x) if x.construct == "capability" => used_by(&mut users, r, d.planned),
                        Some(x) => c.err(d, cap.line, "unresolved", format!("`{r}` is a {}, not a capability", x.construct)),
                        None if ex.modules.iter().any(|m| m.imports.iter().any(|i| i == r)) => {}
                        None if !d.planned => c.err(d, cap.line, "unresolved", format!("capability `{r}` is not declared, nor imported from the standard library")),
                        None => {}
                    }
                }
                if let Some((a, b)) = &d.turns {
                    for r in [a, b] {
                        if let Err(e) = c.role(r, d) {
                            c.err(d, d.line, "unresolved", format!("feature `{}` turns `{r}`: {e}", d.q));
                        }
                    }
                }
            }
            "journey group" => {
                let members = d.section("contains");
                if members.is_empty() {
                    c.err(d, d.line, "P10", format!("journey group `{}` contains nothing", d.q));
                }
                for m in members {
                    let r = m.key();
                    match c.resolve(r, d).and_then(|q| ex.any(&q).map(|x| (q, x.construct.clone()))) {
                        Some((q, k)) if k == "journey" || k == "journey group" => {
                            if !d.planned && ex.current(&q).is_none() {
                                c.err(d, m.line, "planned_in_current", format!("the current group `{}` contains `{q}`, which is only planned", d.q));
                            }
                        }
                        _ => c.err(d, m.line, "P10", format!("`{r}` is no journey or journey group")),
                    }
                }
                if ex.module(&d.module).map(|m| m.kind.as_str()) != Some("domain") {
                    c.err(d, d.line, "P10", format!("journey group `{}` is not declared in a domain", d.q));
                }
            }
            "requirement" => {
                let realised = d.section("realised by");
                for r in realised {
                    match c.resolve(r.key(), d).and_then(|q| ex.any(&q).map(|x| (q, x.construct.clone()))) {
                        Some((q, k)) if k == "feature" || k == "use case" => {
                            if !d.planned && ex.current(&q).is_none() {
                                c.err(d, r.line, "P9", format!("the current requirement `{}` is realised by `{q}`, which is only planned: make it a planned requirement, a gap", d.q));
                            }
                        }
                        _ => c.err(d, r.line, "unresolved", format!("`{}` is no feature or use case", r.key())),
                    }
                }
                if realised.is_empty() && !d.planned {
                    c.err(d, d.line, "P9", format!("requirement `{}` is realised by nothing, and is not planned", d.q));
                }
            }
            "quality requirement" => {
                for a in d.section("applies to") {
                    if !ex.exists(a.key()) && c.resolve(a.key(), d).is_none() {
                        c.err(d, a.line, "unresolved", format!("`{}` is not declared", a.key()));
                    }
                }
                if d.section("bounds").is_empty() {
                    c.err(d, d.line, "unresolved", format!("quality requirement `{}` has no bounds", d.q));
                }
            }
            "decision" => {
                for b in d.section("blocks") {
                    match c.resolve(b.key(), d) {
                        Some(q) if b.planned && ex.planned(&q).is_none() => c.err(d, b.line, "unresolved", format!("`{q}` has no planned version")),
                        Some(_) => {}
                        None => c.err(d, b.line, "unresolved", format!("`{}` is not declared", b.key())),
                    }
                }
                for g in d.section("governs") {
                    if c.resolve(g.key(), d).is_none() {
                        c.err(d, g.line, "unresolved", format!("`{}` is not declared", g.key()));
                    }
                }
                if d.doc.get("status").is_none() {
                    c.err(d, d.line, "unresolved", format!("decision `{}` has no `status`", d.q));
                }
            }
            "actor" => {
                for p in d.section("cannot") {
                    match c.resolve(p.key(), d).and_then(|q| ex.any(&q).map(|x| x.construct.clone())) {
                        Some(k) if k == "property" => {}
                        _ => c.err(d, p.line, "unresolved", format!("`{}` is no property", p.key())),
                    }
                }
            }
            "review rule" => {}
            _ => {}
        }
        // the roles that take a journey or a use case, and their actor steps
        if d.construct == "journey" || d.construct == "use case" {
            for r in &d.by {
                if let Err(e) = c.role(r, d) {
                    c.err(d, d.line, "unresolved", format!("`{}` by `{r}`: {e}", d.q));
                }
            }
        }
        cites(&mut c, d);
    }

    // P3, P4, P5: each is used; a current one by a current user
    for d in &all {
        let rule = match d.construct.as_str() {
            "use case" => ("P3", "journey"),
            "feature" => ("P4", "use case"),
            "capability" => ("P5", "feature"),
            _ => continue,
        };
        let us = users.get(&d.q).cloned().unwrap_or_default();
        let ok = if d.planned { !us.is_empty() } else { us.iter().any(|p| !p) };
        if !ok {
            c.err(d, d.line, rule.0, format!("{} `{}` is used by no {}{}", d.construct, d.q, if d.planned { "" } else { "current " }, rule.1));
        }
    }

    roles_in_order(&mut c);
    cycles(&mut c);
    belongs(&mut c);
    turns_in_code(&mut c);
    stewards(&mut c);
    failures(&mut c);

    let mut out = c.out;
    out.extend(crate::acceptance::check(ex));
    out.sort();
    out.dedup();
    out
}

fn list(s: &BTreeSet<String>) -> String {
    if s.is_empty() {
        "nothing".to_string()
    } else {
        s.iter().map(|x| format!("`{x}`")).collect::<Vec<_>>().join(", ")
    }
}

const IMPORTANCE: [&str; 3] = ["generic", "supporting", "core"];
const IMPACT: [&str; 5] = ["negligible", "minor", "moderate", "major", "critical"];
const FREQUENCY: [&str; 5] = ["rare", "occasional", "regular", "frequent", "constant"];

fn ranked(c: &mut Ck, d: &Decl) {
    for (k, levels) in [("impact", &IMPACT[..]), ("frequency", &FREQUENCY[..])] {
        match d.ranking(k) {
            None => c.err(d, d.line, "ranking_missing", format!("{} `{}` has no `{k}`", d.construct, d.q)),
            Some(v) if !levels.contains(&v) => c.err(d, d.line, "ranking_missing", format!("`{k}: {v}` is none of {}", levels.join(", "))),
            _ => {}
        }
    }
    let imp = c.ex.domain_of(&d.module).and_then(|m| c.ex.any(&m.path)).and_then(|dm| dm.ranking("importance"));
    if imp.is_some_and(|i| !IMPORTANCE.contains(&i)) {
        c.err(d, d.line, "ranking_missing", format!("its domain's importance is none of {}", IMPORTANCE.join(", ")));
    }
}

/// Each `cites:` names a citation, or a part of one, of a `citations` module.
fn cites(c: &mut Ck, d: &Decl) {
    let mut texts: Vec<(usize, &str)> = d.doc.get("cites").map(|t| (d.line, t)).into_iter().collect();
    for s in &d.sections {
        for i in &s.items {
            if let Some(t) = i.doc.get("cites") {
                texts.push((i.line, t));
            }
        }
    }
    for (line, t) in texts {
        for r in t.trim_end_matches('.').split(',').map(str::trim) {
            let (name, part) = r.split_once('.').map_or((r, None), |(a, b)| (a, Some(b)));
            let cit = c.ex.all().into_iter().find(|x| x.construct == "citation" && x.name == name);
            let ok = cit.is_some_and(|x| part.is_none_or(|p| x.section("parts").iter().any(|i| i.key() == p)));
            if !ok {
                c.err(d, line, "citation_unresolved", format!("`cites: {r}` names no citation or part of one"));
            }
        }
    }
}

/// `Y0910`: each stage of a journey, and each actor step of a use case, needs a role the actor already holds.
fn roles_in_order(c: &mut Ck) {
    let ex = c.ex;
    for d in ex.all() {
        match d.construct.as_str() {
            "journey" => {
                let mut held: BTreeSet<String> = d.by.iter().cloned().collect();
                let mut errs = vec![];
                run_journey(ex, d, &mut held, &mut errs, 0);
                for (line, m) in errs {
                    c.err(d, line, "Y0910", m);
                }
            }
            "use case" => {
                let mut held: BTreeSet<String> = d.by.iter().cloned().collect();
                for st in d.section("steps") {
                    if st.form == "by" {
                        for r in &st.by {
                            if !held.contains(r) {
                                c.err(d, st.line, "Y0910", format!("step `{}` is taken by `{r}`, which the actor does not hold here (it holds {})", st.key(), roles(&held)));
                            }
                        }
                    } else if st.form == "uses" {
                        turn(ex, d, st, &mut held);
                    }
                }
            }
            _ => {}
        }
    }
}

fn roles(h: &BTreeSet<String>) -> String {
    h.iter().map(|r| format!("`{r}`")).collect::<Vec<_>>().join(", ")
}

/// A step binds an operation of a feature that turns one role into another: the actor's role changes, if the
/// operation takes the role it turns from (or, when it is not declared yet, whichever it is).
fn turn(ex: &Example, uc: &Decl, st: &Item, held: &mut BTreeSet<String>) {
    let Some(r) = st.reference.as_deref() else { return };
    let Some((f, op)) = r.rsplit_once('.') else { return };
    let Some(fd) = ex.resolve(f, &uc.module).and_then(|q| ex.any(&q)) else { return };
    let Some((from, into)) = &fd.turns else { return };
    let opq = fd.section("operations").iter().filter_map(|o| o.reference.clone()).find(|o| o.rsplit('.').next() == Some(op));
    let takes = match opq.as_deref().and_then(|q| ex.current(q)) {
        Some(o) => o.doc.entries.iter().any(|(_, t)| t.contains(&format!("acting<role={from}>"))),
        None => true,
    };
    if takes && held.remove(from) {
        held.insert(into.clone());
    }
}

/// Runs a journey's stages from the roles held, changing them as its use cases' features turn them.
fn run_journey(ex: &Example, j: &Decl, held: &mut BTreeSet<String>, errs: &mut Vec<(usize, String)>, depth: usize) {
    if depth > 16 {
        return; // a cycle, which `containment_cycle` reports
    }
    for st in j.section("stages") {
        match st.form.as_str() {
            "by" => {
                for r in &st.by {
                    if !held.contains(r) {
                        errs.push((st.line, format!("stage `{}` is taken by `{r}`, which the actor does not hold here (it holds {})", st.key(), roles(held))));
                    }
                }
            }
            "uses" => {
                let Some(t) = ex.resolve(st.reference.as_deref().unwrap(), &j.module).and_then(|q| ex.any(&q)) else { continue };
                if !t.by.iter().any(|r| held.contains(r)) {
                    errs.push((st.line, format!("stage `{}` uses `{}`, taken by {}, and the actor holds {}", st.key(), t.q, roles(&t.by.iter().cloned().collect()), roles(held))));
                }
                if st.journey {
                    let mut inner = vec![];
                    run_journey(ex, t, held, &mut inner, depth + 1);
                } else {
                    for s in t.section("steps") {
                        turn(ex, t, s, held);
                    }
                }
            }
            _ => {}
        }
    }
}

/// `P10`'s `containment_cycle`: groups containing themselves, or journeys running themselves, through any chain.
fn cycles(c: &mut Ck) {
    let ex = c.ex;
    let mut edges: BTreeMap<String, BTreeSet<String>> = BTreeMap::new();
    for d in ex.all() {
        let targets: Vec<String> = match d.construct.as_str() {
            "journey group" => d.section("contains").iter().filter_map(|m| ex.resolve(m.key(), &d.module)).collect(),
            "journey" => d.section("stages").iter().filter(|s| s.journey).filter_map(|s| ex.resolve(s.reference.as_deref().unwrap(), &d.module)).collect(),
            _ => continue,
        };
        edges.entry(d.q.clone()).or_default().extend(targets);
    }
    fn reach(edges: &BTreeMap<String, BTreeSet<String>>, from: &str, to: &str, seen: &mut BTreeSet<String>) -> bool {
        for n in edges.get(from).into_iter().flatten() {
            if n == to || (seen.insert(n.clone()) && reach(edges, n, to, seen)) {
                return true;
            }
        }
        false
    }
    for d in ex.all() {
        if edges.contains_key(&d.q) && reach(&edges, &d.q, &d.q, &mut BTreeSet::new()) {
            c.err(d, d.line, "containment_cycle", format!("`{}` contains or runs itself, through a chain of groups and journeys", d.q));
        }
    }
}

/// `P7`: every declaration in code belongs to a feature, a capability or a toolbox: it is a feature's operation, a
/// capability or one of its operations, a tool, or what one of those uses, through any chain of uses. The program's
/// entry, and what only it reaches, are accepted (`notes`).
///
/// `P6`: every tool is reached from a feature or a capability. `L4`: a tool holds no capability: no parameter of it is
/// injected, and it names no declared capability. `L3`: a capability's code calls no feature's operation, and a tool
/// calls neither a feature's operation nor a capability's.
fn belongs(c: &mut Ck) {
    let ex = c.ex;
    let r = reach(ex);
    let code = in_code(ex);
    let features: Vec<&Decl> = ex.all().into_iter().filter(|d| d.construct == "feature").collect();
    let feature_ops: BTreeSet<String> = features.iter().flat_map(|d| d.section("operations").iter().map(|o| o.key().to_string())).collect();
    // a name the code calls is a feature's operation when it names one of the module's own, or one the module imports
    // from another module of the example
    let is_feature_op = |d: &Decl, n: &str| {
        let from = ex.module(&d.module).and_then(|m| m.imported.iter().find(|(_, i)| i.rsplit('.').next() == Some(n)).map(|(f, _)| f.clone()));
        feature_ops.contains(&format!("{}.{n}", d.module))
            || code.iter().any(|x| (x.module == d.module || Some(&x.module) == from.as_ref()) && x.name == n && feature_ops.contains(&x.q))
    };
    let capabilities: Vec<&Decl> = code.iter().filter(|d| d.construct == "capability").copied().collect();
    let cap_ops: BTreeSet<&str> = capabilities.iter().flat_map(|d| d.operations.iter().map(|o| o.name.as_str())).collect();
    for d in &code {
        if d.construct == "operation" {
            continue;
        }
        if let Some(b) = r.tools.get(&d.q) {
            if !r.chain.contains(&d.q) {
                c.err(d, d.line, "P6", format!("tool `{}` of `{b}` is reached from no feature or capability", d.q));
            }
            if d.params.iter().any(|p| p.injected) || d.uses.iter().any(|u| capabilities.iter().any(|k| &k.name == u)) {
                c.err(d, d.line, "tool_holds_capability", format!("L4: tool `{}` of `{b}` holds a capability", d.q));
            }
            for n in d.calls.iter().filter(|n| is_feature_op(d, n)) {
                c.err(d, d.line, "layer_inverted", format!("L3: tool `{}` calls the feature's operation `{n}`", d.q));
            }
            for n in d.member_calls.iter().filter(|n| cap_ops.contains(n.as_str())) {
                c.err(d, d.line, "layer_inverted", format!("L3: tool `{}` calls the capability's operation `{n}`", d.q));
            }
            continue;
        }
        if !r.chain.contains(&d.q) && !r.entry.contains(&d.q) {
            c.err(d, d.line, "P7", format!("{} `{}` belongs to no feature, capability or toolbox: no feature's operation or capability uses it, and it is no tool", d.construct, d.q));
        }
    }
    for k in &capabilities {
        for o in &k.operations {
            for n in o.calls.iter().filter(|n| is_feature_op(o, n)) {
                c.err(o, o.line, "layer_inverted", format!("L3: the code of capability `{}` calls the feature's operation `{n}`", k.q));
            }
        }
    }
    for b in ex.all().into_iter().filter(|d| d.construct == "toolbox") {
        if !r.tools.values().any(|x| x == &b.q) {
            c.err(b, b.line, "P6", format!("toolbox `{}` includes no code", b.q));
        }
    }
}

/// A feature that turns one role into another does so in its code: one of its operations takes a value acting in the
/// first role (`acting<role=from>`, documented) and turns it into the second, `x.turned_into(to)`.
fn turns_in_code(c: &mut Ck) {
    let ex = c.ex;
    for f in ex.all().into_iter().filter(|d| d.construct == "feature" && !d.planned) {
        let Some((from, to)) = &f.turns else { continue };
        let ops: Vec<&Decl> = f.section("operations").iter().filter_map(|o| ex.current(o.key())).collect();
        if ops.iter().all(|o| o.not_implemented) {
            continue;
        }
        let takes = |o: &Decl| o.doc.entries.iter().any(|(_, v)| v.contains(&format!("acting<role={from}>")));
        if !ops.iter().any(|o| takes(o) && o.member_calls.iter().any(|m| m == &format!("turned_into {to}"))) {
            c.err(f, f.line, "role_not_turned", format!("feature `{}` turns `{from}` into `{to}`, and none of its operations takes a value acting as `{from}` and turns it into `{to}`", f.q));
        }
    }
}

/// `P8`: every module is under a domain whose `stewards:` names a steward for each topic, and each steward it names
/// holds the topics it is named for.
fn stewards(c: &mut Ck) {
    let ex = c.ex;
    let all_stewards: Vec<&Decl> = ex.all().into_iter().filter(|d| d.construct == "steward").collect();
    let topics: BTreeSet<String> = all_stewards.iter().flat_map(|s| s.section("topics").iter().map(|i| i.key().to_string())).collect();
    let mut named: BTreeMap<String, BTreeSet<String>> = BTreeMap::new(); // domain -> topics it has a steward for
    for d in ex.all().into_iter().filter(|d| d.construct == "domain") {
        let Some(text) = d.doc.get("stewards") else { continue };
        let mut cur: Option<&Decl> = None;
        let mut have = BTreeSet::new();
        for w in text.split(|ch: char| !(ch.is_ascii_alphanumeric() || ch == '_')).filter(|w| !w.is_empty()) {
            if let Some(s) = all_stewards.iter().find(|s| s.name == w) {
                cur = Some(s);
            } else if w == "for" || w == "and" {
            } else if let Some(s) = cur {
                if !s.section("topics").iter().any(|i| i.key() == w) {
                    c.err(d, d.line, "P8", format!("`stewards:` names `{}` for `{w}`, which is not among its topics", s.name));
                }
                have.insert(w.to_string());
            } else {
                c.err(d, d.line, "P8", format!("`stewards:` names `{w}`, which is no steward"));
            }
        }
        for t in topics.difference(&have) {
            c.err(d, d.line, "P8", format!("domain `{}` names no steward for `{t}`", d.q));
        }
        named.insert(d.q.clone(), have);
    }
    // the program's entry is under no domain: it is accepted (`notes`)
    for m in ex.modules.iter().filter(|m| m.path != "main") {
        let mut p = m.path.clone();
        let covered = loop {
            if named.contains_key(&p) {
                break true;
            }
            match p.rfind('.') {
                Some(i) => p.truncate(i),
                None => break false,
            }
        };
        if !covered {
            if let Some(d) = m.decls.first() {
                c.err(d, 1, "P8", format!("{} `{}` is under no domain that names its stewards", m.kind, m.path));
            }
        }
    }
}

/// Each documented failure case, `fails x.y: …`, is a case of a type the function's `fails` names.
fn failures(c: &mut Ck) {
    let ex = c.ex;
    for d in ex.all() {
        for (case, _) in d.doc.fails() {
            let (ty, k) = case.rsplit_once('.').map_or((case, None), |(t, k)| (t, Some(k)));
            if !d.fails.iter().any(|f| f == ty) {
                c.err(d, d.line, "failure_undeclared", format!("`{}` documents `fails {case}`, and its `fails` names no `{ty}`", d.q));
                continue;
            }
            if let Some(k) = k {
                let t = ex.all().into_iter().find(|x| x.module == d.module && x.name == ty && x.construct == "type");
                if t.is_some_and(|t| !t.cases.iter().any(|x| x == k)) {
                    c.err(d, d.line, "failure_undeclared", format!("`{ty}` has no case `{k}`"));
                }
            }
        }
    }
}
