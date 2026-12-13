//! `y-purpose zspace`: projects an example's purpose into the repository's zspace (proposal § 16.1). Every document
//! under the example's `domains/` and code areas is written from the Y files, and one no longer written is removed;
//! the example's actors go into the root `actor` document, as this repository keeps its actors (AGENTS.md).
//!
//! Areas: a domain `a.b` is `<example>/domains/a/b`; a code component is its file without `.y`, `<example>/y/src/a/game`
//! for `y/src/a/game.y`, so that the components of one folder have an area each; a terminology, citations or stewards
//! file is its domain's area. A record's id is the path of what it describes: the path is the identity.
use crate::model::{Decl, Example, Item, Module};
use serde_json::{json, Map, Value};
use std::collections::{BTreeMap, BTreeSet};
use std::path::{Path, PathBuf};

pub struct Z<'a> {
    ex: &'a Example,
    /// The example's area, its folder relative to the repository: `examples/shatterbelt`.
    area: String,
    parts: PathBuf,
    pub written: Vec<PathBuf>,
}

fn title(name: &str) -> String {
    let s = name.replace('_', " ");
    let mut c = s.chars();
    c.next().map_or(String::new(), |f| f.to_uppercase().collect::<String>() + c.as_str())
}

fn words(name: &str) -> String {
    name.replace('_', " ")
}

fn sentence(s: &str) -> String {
    if s.ends_with('.') { s.to_string() } else { format!("{s}.") }
}

fn last(q: &str) -> &str {
    q.rsplit('.').next().unwrap()
}

/// `player.pilot` as words: `Player, as a pilot`.
fn role_words(role: &str) -> String {
    match role.split_once('.') {
        Some((a, r)) => format!("{}, as {} {r}", title(a), if r.starts_with(['a', 'e', 'i', 'o', 'u']) { "an" } else { "a" }),
        None => title(role),
    }
}

const IMPORTANCE: [(&str, f64); 3] = [("generic", 1.0), ("supporting", 3.0), ("core", 10.0)];
const IMPACT: [(&str, f64); 5] = [("negligible", 1.0), ("minor", 10.0), ("moderate", 100.0), ("major", 1000.0), ("critical", 10000.0)];
const FREQUENCY: [(&str, f64); 5] = [("rare", 1.0 / 30.0), ("occasional", 1.0 / 7.0), ("regular", 1.0), ("frequent", 100.0), ("constant", 10000.0)];

fn level(t: &[(&str, f64)], k: &str) -> f64 {
    t.iter().find(|(n, _)| *n == k).map_or(0.0, |(_, v)| *v)
}

impl<'a> Z<'a> {
    pub fn new(ex: &'a Example, repo: &Path) -> Result<Z<'a>, String> {
        let root = ex.root.canonicalize().map_err(|e| e.to_string())?;
        let repo = repo.canonicalize().map_err(|e| e.to_string())?;
        let area = root.strip_prefix(&repo).map_err(|_| format!("{} is not inside {}", root.display(), repo.display()))?.to_string_lossy().replace('\\', "/");
        Ok(Z { ex, area, parts: repo.join(".zazzcat-com/parts"), written: vec![] })
    }

    /// A record's id: the path of what it describes, which is its identity (proposal § 2.2).
    fn id(&self, q: &str) -> String {
        q.to_string()
    }

    /// A file's area, by the path its first line names.
    fn area_of(&self, path: &str) -> String {
        let m = self.ex.module(path);
        match m.map(|m| m.kind.as_str()) {
            Some("domain") => format!("{}/domains/{}", self.area, path.replace('.', "/")),
            // a code component's area is its file without `.y`: the components of a folder have one each
            Some("component") => format!("{}/{}", self.area, m.unwrap().file.trim_end_matches(".y")),
            _ => self.ex.domain_of(path).map_or_else(|| format!("{}/domains/{}", self.area, path.replace('.', "/")), |d| self.area_of(&d.path)),
        }
    }

    fn path(&self, file: &str) -> String {
        format!("{}/{file}", self.area)
    }

    fn src(&self, d: &Decl, symbol: Option<String>) -> Value {
        json!([{"path": self.path(&d.file), "symbol": symbol.unwrap_or_else(|| d.symbol())}])
    }

    /// The record of a current declaration in the document of kind `kind`, or of its planned version in `plan`.
    fn record(&self, q: &str, kind: &str, planned: bool) -> String {
        let d = if planned { self.ex.planned(q) } else { self.ex.current(q) }.unwrap_or_else(|| panic!("no version of `{q}`"));
        format!("{}#{}/{}", self.area_of(&d.module), if planned { "plan" } else { kind }, self.id(q))
    }

    fn view_kind(d: &Decl) -> &'static str {
        match d.construct.as_str() {
            "journey" => "user-journey",
            "use case" => "use-case",
            "feature" => "feature",
            "requirement" => "requirements",
            "quality requirement" => "quality-requirements",
            "decision" => "decisions",
            "capability" => "capability",
            "function" | "operation" => "operation",
            _ => "area",
        }
    }

    /// The actor a role or an actor's name refers to, from module `module`.
    fn actor(&self, role: &str, module: &str) -> Option<String> {
        self.ex.resolve(role.split('.').next().unwrap(), module)
    }

    fn actor_ref(&self, role: &str, module: &str) -> String {
        format!(".#actor/{}", self.id(&self.actor(role, module).unwrap()))
    }

    fn weight(&self, d: &Decl) -> Value {
        let imp = self.ex.domain_of(&d.module).and_then(|m| self.ex.any(&m.path)).and_then(|dm| dm.ranking("importance")).unwrap_or("supporting");
        let (impact, freq) = (d.ranking("impact").unwrap_or(""), d.ranking("frequency").unwrap_or(""));
        let w = level(&IMPORTANCE, imp) * level(&IMPACT, impact) * level(&FREQUENCY, freq);
        let class = if w < 1.0 { "very_low" } else if w < 100.0 { "low" } else if w < 10_000.0 { "medium" } else if w < 1_000_000.0 { "high" } else { "very_high" };
        json!({"impact": impact, "frequency": freq, "domainImportance": imp, "weightPerDay": (w * 1000.0).round() / 1000.0, "class": class})
    }

    fn write(&mut self, area: &str, doc: Value) {
        let name = doc["kind"].as_str().unwrap().to_string();
        let p = self.parts.join(area).join(format!("{name}.json"));
        std::fs::create_dir_all(p.parent().unwrap()).unwrap();
        std::fs::write(&p, serde_json::to_string_pretty(&doc).unwrap() + "\n").unwrap();
        self.written.push(p);
    }

    fn decls(&self, module: &str, construct: &str, planned: Option<bool>) -> Vec<&'a Decl> {
        self.ex.all().into_iter().filter(|d| d.module == module && d.construct == construct && planned.is_none_or(|p| d.planned == p)).collect()
    }

    /// The operation a use-case step binds, and its feature.
    fn bound(&self, st: &Item, uc: &Decl) -> Option<(String, String)> {
        let r = st.reference.as_deref()?;
        let (f, op) = r.rsplit_once('.')?;
        let fq = self.ex.resolve(f, &uc.module)?;
        let fd = self.ex.any(&fq)?;
        let opq = fd.section("operations").iter().filter_map(|o| o.reference.clone()).find(|o| last(o) == op)?;
        Some((fq, opq))
    }

    /// Whether every operation a use case binds is written: none ends in `fail not_implemented`.
    fn built(&self, uc: &Decl) -> bool {
        uc.section("steps").iter().filter_map(|s| self.bound(s, uc)).all(|(_, op)| self.ex.current(&op).is_some_and(|o| !o.not_implemented))
    }

    fn module_src(&self, m: &Module) -> Value {
        json!([{"path": self.path(&m.file), "symbol": format!("{}{} {}", if m.planned { "planned " } else { "" }, m.kind, m.path)}])
    }

    // ---------------------------------------------------------------------------------------------- the documents

    pub fn run(&mut self) {
        self.actors();
        for m in self.ex.domains() {
            self.area_doc(m);
            self.journeys(m);
            self.use_cases(m);
            self.features(m);
            self.requirements(m);
            self.qualities(m);
            self.limitations(m);
            self.decisions(m);
            self.plans(m);
        }
        for m in self.ex.modules.iter().filter(|m| m.kind == "terminology") {
            self.glossary(m);
        }
        for m in self.ex.modules.iter().filter(|m| m.kind == "citations") {
            self.references(m);
        }
        for m in self.ex.modules.iter().filter(|m| m.kind == "component") {
            self.code(m);
        }
        self.prune();
    }

    /// Removes the documents under the example's projected areas that this run did not write.
    fn prune(&self) {
        fn walk(d: &Path, out: &mut Vec<PathBuf>) {
            let Ok(rd) = std::fs::read_dir(d) else { return };
            for f in rd {
                let p = f.unwrap().path();
                if p.is_dir() {
                    walk(&p, out);
                } else if p.extension().is_some_and(|x| x == "json") {
                    out.push(p);
                }
            }
        }
        let mut files = vec![];
        walk(&self.parts.join(&self.area).join("domains"), &mut files);
        walk(&self.parts.join(&self.area).join("y"), &mut files);
        for f in files {
            if !self.written.contains(&f) {
                std::fs::remove_file(&f).unwrap();
            }
        }
    }

    fn actors(&mut self) {
        let p = self.parts.join("actor.json");
        let mut doc: Value = serde_json::from_str(&std::fs::read_to_string(&p).unwrap()).unwrap();
        let top = self.ex.top().map(|m| m.path.clone()).unwrap_or_default();
        let top_area = self.area_of(&top);
        let mut ents: Vec<Value> = doc["entities"].as_array().unwrap().iter().filter(|e| !e["x-y-domain"].as_str().is_some_and(|a| a.starts_with(&format!("{}/", self.area)))).cloned().collect();
        let all = self.ex.all();
        for d in all.iter().filter(|d| d.construct == "actor") {
            let kind = if d.is.as_deref() == Some("person") { "person" } else { "external-system" };
            let mut e = Map::new();
            e.insert("id".into(), json!(self.id(&d.q)));
            e.insert("name".into(), json!(title(&d.name)));
            e.insert("description".into(), json!(d.doc.summary));
            e.insert("sources".into(), self.src(d, None));
            e.insert("evidenceStatus".into(), json!("documented"));
            e.insert("actorKind".into(), json!(kind));
            e.insert("x-y-domain".into(), json!(self.area_of(&d.module)));
            e.insert("x-y-name".into(), json!(d.q));
            let mut details = format!("An actor of domain `{top}`, declared in `domain {}`.", d.module);
            let roles = d.section("roles");
            if !roles.is_empty() {
                e.insert("x-y-roles".into(), Value::Array(roles.iter().map(|r| json!({"id": self.id(&format!("{}.{}", d.q, r.key())), "name": r.key(), "summary": r.doc.summary})).collect()));
                let rs: Vec<String> = roles.iter().map(|r| {
                    let s = r.doc.summary.trim_end_matches('.');
                    let mut c = s.chars();
                    let s = c.next().map_or(String::new(), |f| f.to_lowercase().collect::<String>() + c.as_str());
                    format!("**{}**, {s}", r.key())
                }).collect();
                details += &format!(" Its roles: {}.", rs.join("; "));
                for f in all.iter().filter(|f| f.construct == "feature" && !f.planned) {
                    if let Some((a, b)) = &f.turns {
                        if self.actor(a, &f.module).as_deref() == Some(&d.q) {
                            details += &format!(" The feature [{}]({}) turns `{a}` into `{b}`.", words(&f.name), self.record(&f.q, "feature", false));
                        }
                    }
                }
            }
            if !d.section("cannot").is_empty() {
                let cs: Vec<String> = d.section("cannot").iter().map(|c| format!("`{}`", c.key())).collect();
                details += &format!(" It cannot accept {} ([limitations]({}#limitations)).", cs.join(", "), self.area_of(&d.module));
            }
            e.insert("details".into(), json!(details));
            // goals: those of the current journeys and use cases it takes
            let mut goals = vec![];
            let mut plans = BTreeSet::new();
            for j in all.iter().filter(|j| j.construct == "journey" || j.construct == "use case") {
                if j.by.first().and_then(|r| self.actor(r, &j.module)).as_deref() != Some(&d.q) && !j.by.iter().any(|r| self.actor(r, &j.module).as_deref() == Some(&d.q)) {
                    continue;
                }
                if j.planned {
                    if j.by.iter().any(|r| self.actor(r, &j.module).as_deref() == Some(&d.q)) {
                        plans.insert(j.module.clone());
                    }
                    continue;
                }
                if j.by.first().and_then(|r| self.actor(r, &j.module)).as_deref() == Some(&d.q) {
                    if let Some(g) = j.doc.get("goal") {
                        goals.push(json!(format!("{} ([{}]({}))", sentence(g), words(&j.name), self.record(&j.q, Self::view_kind(j), false))));
                    }
                }
            }
            if !goals.is_empty() {
                e.insert("goals".into(), Value::Array(goals));
            } else if let Some(g) = d.doc.get("goals") {
                let mut t = format!("{} No current journey serves this yet", sentence(g));
                if !plans.is_empty() {
                    t += &format!("; the planned ones are in the plans of {}", plans.iter().map(|m| format!("[{}]({}#plan)", last(m), self.area_of(m))).collect::<Vec<_>>().join(", "));
                }
                e.insert("goals".into(), json!([t + "."]));
            }
            if let Some(r) = d.doc.get("reach") {
                e.insert("reach".into(), json!([r]));
            }
            if kind == "person" && !e.contains_key("reach") {
                e.insert("reach".into(), json!(["Not stated: give the actor a `reach:` entry."]));
            }
            ents.push(Value::Object(e));
        }
        doc["entities"] = Value::Array(ents);
        let desc = doc["description"].as_str().unwrap().to_string();
        let tail = format!(", and the actors of the {} example's domains.", title(&top));
        if !desc.ends_with(&tail) {
            doc["description"] = json!(desc.trim_end_matches('.').to_string() + &tail);
        }
        let _ = top_area;
        std::fs::write(&p, serde_json::to_string_pretty(&doc).unwrap() + "\n").unwrap();
    }

    fn area_doc(&mut self, m: &Module) {
        let Some(d) = self.ex.any(&m.path) else { return };
        let mut e = Map::new();
        e.insert("id".into(), json!(self.id(&m.path)));
        e.insert("title".into(), json!(format!("domain {}{}", m.path, if d.planned { " (planned)" } else { "" })));
        e.insert("summary".into(), json!(d.doc.summary));
        e.insert("purpose".into(), json!(d.doc.summary));
        e.insert("sources".into(), self.src(d, None));
        e.insert("evidenceStatus".into(), json!(if d.planned { "proposed" } else { "documented" }));
        e.insert("x-y-importance".into(), json!(d.ranking("importance").unwrap_or("")));
        if d.planned {
            e.insert("status".into(), json!("planned"));
            e.insert("details".into(), json!(format!("A planned domain: it exists only as a planned version, whose gap is in its [plan]({}#plan).", self.area_of(&m.path))));
        } else if !d.section("journeys").is_empty() {
            let js: Vec<String> = d.section("journeys").iter().filter_map(|j| self.ex.resolve(j.key(), &m.path)).map(|q| format!("[{}]({})", words(last(&q)), self.record(&q, "user-journey", false))).collect();
            e.insert("details".into(), json!(format!("Journeys: {}.", js.join(", "))));
        }
        let groups: Vec<Value> = self.decls(&m.path, "journey group", Some(false)).into_iter().map(|g| {
            json!({"id": self.id(&g.q), "name": g.name, "summary": g.doc.summary,
                   "contains": g.section("contains").iter().filter_map(|c| self.ex.resolve(c.key(), &g.module)).map(|q| {
                       let k = Self::view_kind(self.ex.any(&q).unwrap());
                       self.record(&q, if k == "area" { "area" } else { k }, false)
                   }).collect::<Vec<_>>(),
                   "sources": self.src(g, None)})
        }).collect();
        if !groups.is_empty() {
            e.insert("x-y-journey-groups".into(), Value::Array(groups));
        }
        let stewards: Vec<Value> = self.ex.modules.iter().filter(|s| s.kind == "stewards" && self.ex.domain_of(&s.path).map(|x| x.path.as_str()) == Some(m.path.as_str())).flat_map(|s| s.decls.iter().filter(|x| x.construct == "steward")).map(|s| {
            json!({"id": self.id(&s.q), "name": s.name, "summary": s.doc.summary,
                   "topics": s.section("topics").iter().map(|i| i.key()).collect::<Vec<_>>(),
                   "attestedBy": s.section("attested by").iter().map(|i| i.text.clone()).collect::<Vec<_>>(),
                   "sources": self.src(s, None)})
        }).collect();
        if !stewards.is_empty() {
            e.insert("x-y-stewards".into(), Value::Array(stewards));
        }
        if let Some(b) = d.doc.get("boundaries") {
            e.insert("boundaries".into(), json!([b]));
        }
        let area = self.area_of(&m.path);
        self.write(&area, json!({"kind": "area", "title": format!("Domain {}", m.path), "description": format!("A domain of the {} example, as `y-purpose zspace` projects it.", title(&self.ex.top().unwrap().path)), "sources": self.src(d, None), "entities": [Value::Object(e)]}));
    }

    fn journeys(&mut self, m: &Module) {
        let js = self.decls(&m.path, "journey", Some(false));
        if js.is_empty() {
            return;
        }
        let mut ents = vec![];
        let mut related = BTreeSet::new();
        for d in js {
            let start = d.by.first().cloned().unwrap_or_default();
            let mut stages = vec![];
            let mut built = true;
            for st in d.section("stages") {
                let mut action = st.doc.summary.clone();
                if st.form == "uses" {
                    let q = self.ex.resolve(st.reference.as_deref().unwrap(), &d.module).unwrap();
                    let t = self.ex.any(&q).unwrap();
                    if st.journey {
                        action += &format!(" It runs the journey [{}]({}).", words(last(&q)), self.record(&q, "user-journey", false));
                    } else {
                        action += &format!(" ([{}]({}))", words(last(&q)), self.record(&q, "use-case", false));
                        related.insert(format!("{}#use-case", self.area_of(&t.module)));
                        built &= self.built(t);
                    }
                }
                stages.push(json!({"id": self.id(&format!("{}.{}", d.q, st.key())), "context": st.doc.get("context").unwrap_or(""),
                                   "touchpoint": st.doc.get("touchpoint").unwrap_or(""), "action": action, "outcome": st.doc.get("outcome").unwrap_or(""),
                                   "sources": self.src(d, Some(format!("journey {} > {}", d.name, st.key())))}));
            }
            let mut e = json!({"id": self.id(&d.q), "name": title(&d.name), "description": d.doc.summary, "sources": self.src(d, None),
                               "persona": role_words(&start), "goal": d.doc.get("goal").unwrap_or(""), "stages": stages,
                               "actorRef": self.actor_ref(&start, &d.module), "evidenceStatus": "proposed", "x-y-ranking": self.weight(d)});
            if !built {
                e["details"] = json!("Declared; operations its stages bind still end in `fail not_implemented`.");
            }
            ents.push(e);
        }
        if related.is_empty() {
            related.insert(format!("{}#area", self.area_of(&m.path)));
        }
        let area = self.area_of(&m.path);
        let rel: Vec<Value> = related.into_iter().map(|r| json!({"ref": r, "relationship": "The use cases the stages use."})).collect();
        self.write(&area, json!({"kind": "user-journey", "title": format!("Journeys of {}", m.path), "description": "The journeys declared in this domain.",
                                 "sources": self.module_src(m), "entities": ents, "relatedViews": rel}));
    }

    fn use_cases(&mut self, m: &Module) {
        let ucs = self.decls(&m.path, "use case", Some(false));
        if ucs.is_empty() {
            return;
        }
        let mut ents = vec![];
        for d in ucs {
            let role = d.by.first().cloned().unwrap_or_default();
            let (mut flow, mut alts) = (vec![], vec![]);
            let mut bound: BTreeMap<String, (String, String)> = BTreeMap::new();
            for st in d.section("steps") {
                let sid = self.id(&format!("{}.{}", d.q, st.key()));
                let symbol = Some(format!("use case {} > {}", d.name, st.key()));
                if let Some((fq, op)) = self.bound(st, d) {
                    bound.insert(st.key().to_string(), (sid.clone(), op.clone()));
                    flow.push(json!({"id": sid, "actor": "The system", "participantKind": "system",
                                     "action": format!("{} ([{}]({}): `{op}`)", st.doc.summary, words(last(&fq)), self.record(&fq, "feature", false)),
                                     "sources": self.src(d, symbol)}));
                } else {
                    let who = st.by.first().cloned().unwrap_or_default();
                    flow.push(json!({"id": sid, "actor": role_words(&who), "participantKind": "actor", "actorRef": self.actor_ref(&who, &d.module),
                                     "action": st.doc.summary, "sources": self.src(d, symbol)}));
                }
            }
            for a in d.section("alternatives") {
                let step = a.step.clone().unwrap_or_default();
                let Some((sid, op)) = bound.get(&step) else { continue };
                let failure = a.failure.clone().unwrap_or_default();
                let why = self.ex.current(op).and_then(|o| o.doc.fails().into_iter().find(|(k, _)| *k == failure).map(|(_, v)| v.to_string())).unwrap_or_default();
                alts.push(json!({"atStep": sid, "condition": format!("`{failure}`: {why}"), "outcome": a.doc.summary,
                                 "sources": self.src(d, Some(format!("use case {} > {}", d.name, a.key())))}));
            }
            let mut e = json!({"id": self.id(&d.q), "name": title(&d.name), "description": d.doc.summary, "sources": self.src(d, None),
                               "actor": role_words(&role), "actorRef": self.actor_ref(&role, &d.module), "goal": d.doc.get("goal").unwrap_or(""),
                               "preconditions": [d.doc.get("before").unwrap_or("")], "postconditions": [d.doc.get("after").unwrap_or("")],
                               "flow": flow, "alternatives": alts, "evidenceStatus": "proposed", "x-y-ranking": self.weight(d)});
            let mut details = "Every failure case of each bound operation has exactly one alternative.".to_string();
            if !self.built(d) {
                details = format!("Declared; operations it binds still end in `fail not_implemented`. {details}");
            }
            e["details"] = json!(details);
            ents.push(e);
        }
        let area = self.area_of(&m.path);
        self.write(&area, json!({"kind": "use-case", "title": format!("Use cases of {}", m.path), "description": "The use cases declared in this domain.",
                                 "sources": self.module_src(m), "entities": ents, "relatedViews": [
                                     {"ref": format!("{area}#user-journey"), "relationship": "The journeys whose stages use these use cases."},
                                     {"ref": format!("{area}#feature"), "relationship": "The features whose operations the steps bind."}]}));
    }

    fn features(&mut self, m: &Module) {
        let fs = self.decls(&m.path, "feature", Some(false));
        if fs.is_empty() {
            return;
        }
        let mut ents = vec![];
        // the code areas of the capabilities they hold, and of their operations: one module's, or several
        let (mut cap_areas, mut op_areas) = (BTreeSet::new(), BTreeSet::new());
        for d in fs {
            let ops: Vec<String> = d.section("operations").iter().map(|o| o.key().to_string()).collect();
            let caps: Vec<String> = d.section("capabilities").iter().map(|o| o.key().to_string()).collect();
            let held: Vec<String> = caps.iter().map(|c| match self.ex.current(c) {
                Some(x) => {
                    cap_areas.insert(self.area_of(&x.module));
                    format!("[{}]({}#capability/{})", last(c), self.area_of(&x.module), self.id(c))
                }
                None => format!("`{c}` (the system's)"),
            }).collect();
            let mut details = format!("Capabilities it holds: {}.", held.join(", "));
            if let Some((a, b)) = &d.turns {
                details += &format!(" It turns `{a}` into `{b}`: only its operations can make an `acting<role={b}>`.");
            }
            if ops.iter().any(|o| self.ex.current(o).is_none_or(|x| x.not_implemented)) {
                details += " Its operations still end in `fail not_implemented`.";
            }
            let implementation: Vec<Value> = ops.iter().map(|o| {
                let file = self.ex.current(o).map_or(d.file.clone(), |x| x.file.clone());
                if let Some(x) = self.ex.current(o) {
                    op_areas.insert(self.area_of(&x.module));
                }
                json!({"path": self.path(&file), "symbol": o})
            }).collect();
            let constraints: Vec<String> = d.doc.get("constraints").unwrap_or("").split(". ").map(str::trim).filter(|c| !c.is_empty()).map(sentence).collect();
            ents.push(json!({"id": self.id(&d.q), "name": title(&d.name), "description": d.doc.summary, "sources": self.src(d, None),
                             "behavior": d.doc.get("behaviour").unwrap_or(""), "outcome": d.doc.get("outcome").unwrap_or(""),
                             "constraints": constraints, "implementation": implementation, "evidenceStatus": "proposed", "details": details}));
        }
        let area = self.area_of(&m.path);
        let mut rel = vec![json!({"ref": format!("{area}#use-case"), "relationship": "The use cases whose steps bind these features' operations."})];
        for c in cap_areas {
            rel.push(json!({"ref": format!("{c}#capability"), "relationship": "The declared capabilities these features hold."}));
        }
        for c in op_areas {
            rel.push(json!({"ref": format!("{c}#operation"), "relationship": "The operations these features offer."}));
        }
        self.write(&area, json!({"kind": "feature", "title": format!("Features of {}", m.path), "description": "The features declared in this domain.",
                                 "sources": self.module_src(m), "entities": ents, "relatedViews": rel}));
    }

    fn cites_details(&self, d: &Decl) -> Option<String> {
        let c = d.doc.get("cites")?;
        let refs = self.ex.modules.iter().find(|m| m.kind == "citations").map(|m| format!("{}#references", self.area_of(&m.path)))?;
        Some(format!("Cites {c} ([references]({refs}))."))
    }

    fn requirements(&mut self, m: &Module) {
        let rs = self.decls(&m.path, "requirement", Some(false));
        if rs.is_empty() {
            return;
        }
        let mut ents = vec![];
        for d in rs {
            let realised: Vec<Value> = d.section("realised by").iter().filter_map(|r| self.ex.resolve(r.key(), &d.module)).map(|q| {
                json!({"ref": self.record(&q, Self::view_kind(self.ex.current(&q).unwrap()), false)})
            }).collect();
            let crit = d.section("criteria");
            let mut e = json!({"id": self.id(&d.q), "title": title(&d.name), "summary": d.doc.summary, "statement": d.doc.summary,
                               "acceptanceCriteria": crit.iter().map(|c| format!("{}: {}", c.key(), c.doc.summary)).collect::<Vec<_>>(),
                               "realizedBy": realised, "status": "proposed", "evidenceStatus": "proposed", "sources": self.src(d, None),
                               "x-y-criteria": crit.iter().map(|c| json!({"id": self.id(&format!("{}.{}", d.q, c.key())), "name": c.key()})).collect::<Vec<_>>()});
            if let Some(r) = d.doc.get("rationale") {
                e["rationale"] = json!(r);
            }
            if let Some(c) = self.cites_details(d) {
                e["details"] = json!(c);
            }
            ents.push(e);
        }
        let area = self.area_of(&m.path);
        self.write(&area, json!({"kind": "requirements", "title": format!("Requirements of {}", m.path), "description": "The functional requirements declared in this domain, each with named criteria.",
                                 "sources": self.module_src(m), "entities": ents}));
    }

    fn qualities(&mut self, m: &Module) {
        let qs = self.decls(&m.path, "quality requirement", Some(false));
        if qs.is_empty() {
            return;
        }
        let mut ents = vec![];
        for d in qs {
            let bounds: Vec<String> = d.section("bounds").iter().map(|b| format!("`{}`", b.text)).collect();
            let applies: Vec<String> = d.section("applies to").iter().map(|a| format!("`{}`", a.key())).collect();
            let key = d.section("bounds").first().and_then(|b| b.name.clone()).unwrap_or_default();
            let quality = if key == "within" { "latency".to_string() } else { key.clone() };
            ents.push(json!({"id": self.id(&d.q), "title": title(&d.name), "summary": d.doc.summary, "quality": quality,
                             "requirement": format!("{} Bound: {}, applied to {}.", sentence(&d.doc.summary), bounds.join(", "), applies.join(", ")),
                             "measuredBy": format!("A measurement attestation, once the runtime can measure `{key}` (proposal § 7.3); none yet."),
                             "status": "proposed", "evidenceStatus": "proposed", "sources": self.src(d, None)}));
        }
        let area = self.area_of(&m.path);
        self.write(&area, json!({"kind": "quality-requirements", "title": format!("Quality requirements of {}", m.path), "description": "The qualities this domain's constructs are bounded by.",
                                 "sources": self.module_src(m), "entities": ents}));
    }

    fn limitations(&mut self, m: &Module) {
        let mut ents = vec![];
        for a in self.decls(&m.path, "actor", None) {
            for c in a.section("cannot") {
                let Some(q) = self.ex.resolve(c.key(), &a.module) else { continue };
                let p = self.ex.any(&q).unwrap();
                let needle = format!("{} cannot {}", a.name, c.key());
                let blocking: Vec<String> = self.ex.all().into_iter().filter(|d| d.construct == "decision" && d.doc.get("context").is_some_and(|t| t.contains(&needle)))
                    .map(|d| format!("[{}]({})", words(&d.name), self.record(&d.q, "decisions", false))).collect();
                let mut impact = format!("Nothing in domain {} can reach `{}` this way", m.path, a.name);
                impact += &if blocking.is_empty() { ".".to_string() } else { format!(", so the planned constructs that need it wait on {}.", blocking.join(", ")) };
                let mut sources = self.src(a, None).as_array().unwrap().clone();
                sources.extend(self.src(p, None).as_array().unwrap().iter().cloned());
                ents.push(json!({"id": self.id(&q), "title": format!("{} cannot: {}", words(&a.name), words(c.key())), "summary": p.doc.summary,
                                 "sources": sources, "impact": impact, "evidenceStatus": "documented"}));
            }
        }
        if ents.is_empty() {
            return;
        }
        let area = self.area_of(&m.path);
        self.write(&area, json!({"kind": "limitations", "title": format!("Limitations of the outside systems of domain {}", m.path),
                                 "description": "What the outside systems declared in this domain cannot have (`cannot:`).", "sources": self.module_src(m), "entities": ents}));
    }

    fn decisions(&mut self, m: &Module) {
        let ds = self.decls(&m.path, "decision", None);
        if ds.is_empty() {
            return;
        }
        let mut ents = vec![];
        for d in ds {
            let mut e = json!({"id": self.id(&d.q), "title": title(&d.name), "summary": d.doc.summary, "status": d.doc.get("status").unwrap_or("open"),
                               "context": d.doc.get("context").unwrap_or(""), "sources": self.src(d, None), "evidenceStatus": "documented"});
            if let Some(w) = d.doc.get("waiting on") {
                e["waitingOn"] = json!(w);
            }
            if let Some(o) = d.doc.get("options") {
                e["options"] = Value::Array(o.split(';').map(|x| json!({"title": x.trim().trim_end_matches('.')})).collect());
            }
            let blocks: Vec<Value> = d.section("blocks").iter().filter_map(|b| self.ex.resolve(b.key(), &d.module).map(|q| (q, b.planned))).map(|(q, p)| {
                let x = if p { self.ex.planned(&q) } else { self.ex.current(&q) }.unwrap();
                json!({"ref": self.record(&q, Self::view_kind(x), p)})
            }).collect();
            if !blocks.is_empty() {
                e["blocks"] = Value::Array(blocks);
            }
            let gov: Vec<String> = d.section("governs").iter().filter_map(|g| self.ex.resolve(g.key(), &d.module)).map(|g| format!("[{g}]({}#area)", self.area_of(&g))).collect();
            if !gov.is_empty() {
                e["details"] = json!(format!("Governs {}.", gov.join(", ")));
            }
            ents.push(e);
        }
        let area = self.area_of(&m.path);
        self.write(&area, json!({"kind": "decisions", "title": format!("Decisions of {}", m.path), "description": "The decisions declared in this domain.",
                                 "sources": self.module_src(m), "entities": ents}));
    }

    fn plans(&mut self, m: &Module) {
        let mut blocked: BTreeMap<String, &Decl> = BTreeMap::new();
        for d in self.ex.all().into_iter().filter(|d| d.construct == "decision" && d.doc.get("status") != Some("decided")) {
            for b in d.section("blocks") {
                if let Some(q) = self.ex.resolve(b.key(), &d.module) {
                    blocked.insert(q, d);
                }
            }
        }
        let mut ents = vec![];
        for d in self.ex.all().into_iter().filter(|d| d.module == m.path && d.planned) {
            let mut steps = crate::gap(self.ex, d);
            if let Some(b) = blocked.get(&d.q) {
                steps.push(format!("The open decision `{}` is answered (it blocks this; waiting on {}).", b.name, b.doc.get("waiting on").unwrap_or("its steward")));
            }
            let mut e = json!({"id": self.id(&d.q), "title": format!("planned {} {}", d.construct, d.name), "summary": d.doc.summary,
                               "goal": d.doc.get("why").or(d.doc.get("goal")).unwrap_or(&d.doc.summary),
                               "approach": "A planned version, declared beside the current constructs (proposal § 14.4). Its steps are its gap: what is missing before it can land.",
                               "steps": steps.iter().enumerate().map(|(i, t)| json!({"id": format!("{}-{}", self.id(&d.q), i + 1), "title": t, "status": "open"})).collect::<Vec<_>>(),
                               "status": if blocked.contains_key(&d.q) { "blocked" } else { "open" }, "sources": self.src(d, None), "evidenceStatus": "proposed",
                               "x-y-gap": steps.len()});
            e["scope"] = if let Some(c) = self.ex.current(&d.q) {
                let k = Self::view_kind(c);
                let r = if k == "area" { format!("{}#area", self.area_of(&d.module)) } else { self.record(&d.q, k, false) };
                json!([{"ref": r, "description": format!("Changes the current {} {}.", d.construct, d.name)}])
            } else {
                json!([{"path": self.path(&d.file), "description": format!("Adds the {} {}.", d.construct, d.q)}])
            };
            ents.push(e);
        }
        if ents.is_empty() {
            return;
        }
        let area = self.area_of(&m.path);
        self.write(&area, json!({"kind": "plan", "title": format!("Planned changes in {}", m.path), "description": "The planned versions declared in this domain, each with its gap.",
                                 "sources": self.module_src(m), "entities": ents}));
    }

    fn glossary(&mut self, m: &Module) {
        let ents: Vec<Value> = m.decls.iter().filter(|d| d.construct == "term").map(|t| {
            let mut e = json!({"id": self.id(&t.q), "title": words(&t.name), "summary": t.doc.summary, "sources": self.src(t, None)});
            if let Some(n) = t.doc.get("not_to_be_confused_with") {
                e["notToBeConfusedWith"] = json!([n]);
            }
            e
        }).collect();
        let area = self.area_of(&m.path);
        let top = title(&self.ex.top().unwrap().path);
        self.write(&area, json!({"kind": "glossary", "title": format!("Terms of {top}"), "description": format!("The terms of `terminology {}`, which apply in its domain and the domains under it.", m.path),
                                 "sources": self.module_src(m), "entities": ents}));
    }

    fn references(&mut self, m: &Module) {
        let ents: Vec<Value> = m.decls.iter().filter(|d| d.construct == "citation").map(|c| {
            let t = c.value("title").unwrap_or(&c.name).to_string();
            let mut cit = t.clone();
            if let Some(v) = c.value("version") {
                cit += &format!(", version {v}");
            }
            if let Some(r) = c.value("retrieved") {
                cit += &format!(", retrieved {r}");
            }
            json!({"id": self.id(&c.q), "title": t, "summary": c.doc.summary, "url": c.value("url").unwrap_or(""), "citation": format!("{cit}."),
                   "relevance": c.doc.get("relevance").unwrap_or(""), "sources": self.src(c, None),
                   "x-y-parts": c.section("parts").iter().map(|p| json!({"id": self.id(&format!("{}.{}", c.q, p.key())), "name": p.key(), "locator": p.value.clone().unwrap_or_default()})).collect::<Vec<_>>()})
        }).collect();
        let area = self.area_of(&m.path);
        let top = title(&self.ex.top().unwrap().path);
        self.write(&area, json!({"kind": "references", "title": format!("Citations of {top}"), "description": format!("The citations of `citations {}`.", m.path),
                                 "sources": self.module_src(m), "entities": ents}));
    }

    fn code(&mut self, m: &Module) {
        let all = self.ex.all();
        let features: Vec<&Decl> = all.iter().copied().filter(|f| f.construct == "feature" && !f.planned).collect();
        let (mut caps, mut ops) = (vec![], vec![]);
        let mut feature_areas = BTreeSet::new();
        for d in m.decls.iter() {
            if d.construct == "capability" {
                let holders: Vec<&&Decl> = features.iter().filter(|f| f.section("capabilities").iter().any(|c| c.key() == d.q)).collect();
                for h in &holders {
                    feature_areas.insert(self.area_of(&h.module));
                }
                let fields: Vec<String> = d.fields.iter().map(|f| format!("`{f}`")).collect();
                let mut details = format!("Holds {}, which its holders cannot reach.", fields.join(", "));
                if d.operations.iter().any(|o| o.not_implemented) {
                    details += " Its operations still end in `fail not_implemented`.";
                }
                caps.push(json!({"id": self.id(&d.q), "name": title(&d.name), "description": d.doc.summary, "sources": self.src(d, None),
                                 "responsibility": d.doc.summary,
                                 "operations": d.operations.iter().map(|o| json!({"path": self.path(&d.file), "symbol": o.q})).collect::<Vec<_>>(),
                                 "access": holders.iter().map(|h| format!("Held by the feature [{}]({}), and made once, in `main`, from the system's capabilities.", words(&h.name), self.record(&h.q, "feature", false))).collect::<Vec<_>>(),
                                 "evidenceStatus": "proposed", "details": details}));
                for o in &d.operations {
                    ops.push(self.operation(o, None, Some(d)));
                }
            }
            if d.construct == "function" {
                let feature = features.iter().find(|f| f.section("operations").iter().any(|o| o.key() == d.q)).copied();
                // only a feature's operation is an operation record; tools and the program's entry are code
                if let Some(f) = feature {
                    feature_areas.insert(self.area_of(&f.module));
                    ops.push(self.operation(d, Some(f), None));
                }
            }
        }
        let area = self.area_of(&m.path);
        let fsrc = json!([{"path": self.path(&m.file), "symbol": format!("component {}", m.path)}]);
        if !caps.is_empty() {
            let mut rel = vec![json!({"ref": format!("{area}#operation"), "relationship": "The operations through which each capability is reached."})];
            rel.extend(feature_areas.iter().map(|a| json!({"ref": format!("{a}#feature"), "relationship": "The features that hold them."})));
            self.write(&area, json!({"kind": "capability", "title": format!("Declared capabilities of component {}", m.path),
                                     "description": "The capabilities the module declares (proposal § 5): capability values that narrow the system's own.",
                                     "sources": fsrc.clone(), "entities": caps, "relatedViews": rel}));
        }
        if !ops.is_empty() {
            // the module's own capabilities, when it declares any
            let mut rel = vec![];
            if !caps.is_empty() {
                rel.push(json!({"ref": format!("{area}#capability"), "relationship": "The capabilities whose operations these are, in part."}));
            }
            rel.extend(feature_areas.iter().map(|a| json!({"ref": format!("{a}#use-case"), "relationship": "Use cases whose steps bind these operations."})));
            self.write(&area, json!({"kind": "operation", "title": format!("Operations of component {}", m.path),
                                     "description": "The features' operations, which use-case steps bind, and the declared capabilities' operations.",
                                     "sources": fsrc, "entities": ops, "relatedViews": rel}));
        }
    }

    /// An operation record: a function (a feature's operation, or not) or a capability's operation.
    fn operation(&self, d: &Decl, feature: Option<&Decl>, capability: Option<&Decl>) -> Value {
        let failures: Vec<String> = d.doc.fails().iter().map(|(k, v)| format!("`{k}`: {v}")).collect();
        let returned: Vec<String> = d.returns.iter().filter_map(|r| d.doc.get(r).map(|t| format!("`{r}`: {}", t.trim_end_matches('.')))).collect();
        let result = if returned.is_empty() { "Nothing.".to_string() } else { format!("{}.", returned.join("; ")) };
        let turns = feature.is_some_and(|f| f.turns.as_ref().is_some_and(|(a, _)| d.doc.entries.iter().any(|(_, t)| t.contains(&format!("acting<role={a}>")))));
        let query = d.returns.is_some() && !d.params.iter().any(|p| p.mutable) && !turns && d.doc.get("changes").is_none();
        let (name, transport, authorization) = match capability {
            Some(c) => (
                format!("{}.{}", c.name, d.name),
                "A call on the capability's value.".to_string(),
                format!("Holding a `{}`, which only the features that declare it hold.", c.name),
            ),
            None => {
                let role = d.params.iter().filter(|p| p.injected).find_map(|p| d.doc.get(&p.name).and_then(|t| t.find("acting<role=").map(|i| t[i..].split('>').next().unwrap().to_string() + ">")));
                let caps: Vec<String> = d.params.iter().filter(|p| p.injected && !d.doc.get(&p.name).is_some_and(|t| t.contains("acting<"))).map(|p| format!("`{}`", p.name)).collect();
                let auth = match role {
                    Some(r) => format!("The caller holds `{r}`, and the capabilities {}, as injected parameters.", caps.join(", ")),
                    None => "None checked.".to_string(),
                };
                (
                    d.q.strip_prefix(&format!("{}.", d.module)).unwrap_or(&d.q).to_string(),
                    feature.map_or("A function.".to_string(), |f| format!("An operation of the feature {}, bound by use-case steps.", f.name)),
                    auth,
                )
            }
        };
        json!({"id": self.id(&d.q), "name": name, "description": d.doc.summary, "sources": self.src(d, Some(d.q.clone())),
               "entrypoint": {"path": self.path(&d.file), "symbol": d.q}, "action": if query { "query" } else { "command" },
               "transport": transport, "authorization": authorization, "result": result, "failures": failures, "evidenceStatus": "proposed"})
    }
}
