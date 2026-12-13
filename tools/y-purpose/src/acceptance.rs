//! Acceptance tests (proposal § 12). A domain's acceptance tests are in `<domain>.test.y` beside its file, and each
//! claims one scenario: a use case's main flow (`covers use case launch_a_game`) or one of its alternatives
//! (`covers use case fly_a_game > play.closed`), a journey along its stages (`covers journey fly_alone`), or a
//! requirement's criterion (`covers requirement waves > first_wave`).
//!
//! `check` says which scenarios no test claims, which claims name nothing, and which tests give a role the scenario's
//! actor does not start in. `routes` gives each claim's route: the features' operations its use cases bind, in order,
//! each with how it must end, which `tools/paths/route.py` holds the test's run to.
use crate::check::Finding;
use crate::model::{last, y_text, Decl, Example};
use serde_json::{json, Value};
use y_parse::Node;

/// A test's claim, as written: its test, its file and line, what it covers, and the roles it is given
/// (`acting.given(r)`).
#[derive(Clone, Debug)]
pub struct Claim {
    pub test: String,
    pub file: String,
    pub line: usize,
    pub covers: String,
    pub domain: String,
    pub roles: Vec<String>,
}

/// A scenario that must be covered: its key as a claim resolves to it, where it is declared, the roles a test may
/// be given for it (none: any), and its route, if it has one.
#[derive(Clone, Debug)]
pub struct Scenario {
    pub key: String,
    pub file: String,
    pub line: usize,
    pub roles: Option<Vec<String>>,
    pub route: Option<Vec<(String, String)>>,
}

/// The claims of every domain's acceptance tests.
pub fn claims(ex: &Example) -> Result<Vec<Claim>, String> {
    let mut out = vec![];
    for m in ex.modules.iter().filter(|m| m.kind == "domain") {
        let Some(stem) = m.file.strip_suffix(".y") else { continue };
        let file = format!("{stem}.test.y");
        let path = ex.root.join(&file);
        if !path.exists() {
            continue;
        }
        let tree = y_parse::parse_file(&path)?;
        for t in tree.nodes("decls").into_iter().filter(|d| d.kind == "test") {
            let mut roles = vec![];
            t.walk(&mut |n: &Node| {
                let Some(callee) = n.node("callee").filter(|c| n.kind == "call" && c.kind == "member") else { return };
                let given = matches!(callee.str("name"), Some("given") | Some("as")) && callee.node("object").and_then(|o| o.str("name")) == Some("acting");
                if given {
                    roles.extend(n.nodes("args").first().map(|a| y_text(a)));
                }
            });
            out.push(Claim {
                test: t.str("name").unwrap_or("").to_string(),
                file: file.clone(),
                line: t.line,
                covers: t.node("covers").and_then(|c| c.str("text")).unwrap_or("").to_string(),
                domain: m.path.clone(),
                roles,
            });
        }
    }
    Ok(out)
}

/// The route of a use case's main flow: each step that binds a feature's operation, in order, ending well.
fn main_flow(ex: &Example, u: &Decl) -> Vec<(String, String)> {
    u.section("steps").iter().filter(|s| s.form == "uses").filter_map(|s| bound_op(ex, u, s.reference.as_deref()?)).map(|op| (op, "ok".to_string())).collect()
}

/// The operation a step binds, `solo_flight.fly`, by its qualified name.
fn bound_op(ex: &Example, u: &Decl, r: &str) -> Option<String> {
    let (f, op) = r.rsplit_once('.')?;
    let fq = ex.resolve(f, &u.module)?;
    ex.any(&fq)?.section("operations").iter().filter_map(|o| o.reference.clone()).find(|o| last(o) == op)
}

/// The route of a journey: its stages in order, each use case's main flow, and each journey it runs.
fn journey_route(ex: &Example, j: &Decl, depth: usize) -> Vec<(String, String)> {
    let mut out = vec![];
    if depth > 16 {
        return out;
    }
    for st in j.section("stages").iter().filter(|s| s.form == "uses") {
        let Some(t) = st.reference.as_deref().and_then(|r| ex.resolve(r, &j.module)).and_then(|q| ex.current(&q)) else { continue };
        if st.journey {
            out.extend(journey_route(ex, t, depth + 1));
        } else {
            out.extend(main_flow(ex, t));
        }
    }
    out
}

/// Every scenario a current domain must cover: each current use case's main flow and alternatives, each current
/// journey, and each criterion of each current requirement. Quality requirements are measured, not tested here.
pub fn scenarios(ex: &Example) -> Vec<Scenario> {
    let mut out = vec![];
    for d in ex.all().into_iter().filter(|d| !d.planned) {
        let at = |key: String, roles: Option<Vec<String>>, route: Option<Vec<(String, String)>>| Scenario { key, file: d.file.clone(), line: d.line, roles, route };
        match d.construct.as_str() {
            "use case" => {
                let main = main_flow(ex, d);
                out.push(at(format!("use case {}", d.q), Some(d.by.clone()), Some(main.clone())));
                for a in d.section("alternatives") {
                    let (Some(step), Some(failure)) = (a.step.as_deref(), a.failure.as_deref()) else { continue };
                    // the steps up to the one that fails, the last ending in the failure's case
                    let mut route = vec![];
                    for s in d.section("steps").iter().filter(|s| s.form == "uses") {
                        let Some(op) = s.reference.as_deref().and_then(|r| bound_op(ex, d, r)) else { continue };
                        if s.key() == step {
                            route.push((op, last(failure).to_string()));
                            break;
                        }
                        route.push((op, "ok".to_string()));
                    }
                    let mut s = at(format!("use case {} > {}", d.q, a.key()), Some(d.by.clone()), Some(route));
                    s.line = a.line;
                    out.push(s);
                }
            }
            "journey" => out.push(at(format!("journey {}", d.q), Some(d.by.clone()), Some(journey_route(ex, d, 0)))),
            "requirement" => {
                for c in d.section("criteria") {
                    let mut s = at(format!("requirement {} > {}", d.q, c.key()), None, None);
                    s.line = c.line;
                    out.push(s);
                }
            }
            _ => {}
        }
    }
    out
}

/// What a claim covers, as a scenario's key: its name resolved in the test's domain.
pub fn resolve(ex: &Example, c: &Claim) -> Option<String> {
    let (kind, rest) = ["use case ", "journey ", "requirement "].iter().find_map(|k| c.covers.strip_prefix(k).map(|r| (k.trim(), r)))?;
    let (name, part) = match rest.split_once(" > ") {
        Some((n, p)) => (n.trim(), Some(p.trim())),
        None => (rest.trim(), None),
    };
    let q = ex.resolve(name, &c.domain)?;
    let d = ex.current(&q).filter(|d| d.construct == kind)?;
    Some(match part {
        Some(p) => format!("{kind} {} > {p}", d.q),
        None => format!("{kind} {}", d.q),
    })
}

/// The acceptance findings: scenarios no test claims (`scenario_untested`), claims that name no scenario
/// (`claim_unresolved`), and tests given a role their scenario's actor does not start in (`role_forged`).
pub fn check(ex: &Example) -> Vec<Finding> {
    let mut out = vec![];
    let claims = match claims(ex) {
        Ok(c) => c,
        Err(e) => return vec![Finding { file: String::new(), line: 0, code: "unresolved".into(), message: e }],
    };
    let scenarios = scenarios(ex);
    let mut claimed = std::collections::BTreeSet::new();
    for c in &claims {
        let found = resolve(ex, c).and_then(|k| scenarios.iter().find(|s| s.key == k));
        let Some(s) = found else {
            out.push(Finding { file: c.file.clone(), line: c.line, code: "claim_unresolved".into(), message: format!("test `{}` covers `{}`, which is no use case, alternative, journey or criterion of a current declaration", c.test, c.covers) });
            continue;
        };
        claimed.insert(s.key.clone());
        if let Some(allowed) = &s.roles {
            for r in c.roles.iter().filter(|r| !allowed.contains(r)) {
                out.push(Finding { file: c.file.clone(), line: c.line, code: "role_forged".into(), message: format!("test `{}` is given `{r}`, and `{}` starts in {}: a test earns any other role through the stages", c.test, s.key, allowed.iter().map(|a| format!("`{a}`")).collect::<Vec<_>>().join(", ")) });
            }
        }
    }
    for s in scenarios.iter().filter(|s| !claimed.contains(&s.key)) {
        out.push(Finding { file: s.file.clone(), line: s.line, code: "scenario_untested".into(), message: format!("no acceptance test covers `{}`", s.key) });
    }
    out
}

/// Each claim with its scenario and route, and each bound operation by its component and name: what `route.py` reads.
pub fn routes(ex: &Example) -> Result<Value, String> {
    let scenarios = scenarios(ex);
    let mut tests = vec![];
    for c in claims(ex)? {
        let s = resolve(ex, &c).and_then(|k| scenarios.iter().find(|s| s.key == k));
        tests.push(json!({
            "test": c.test, "file": c.file, "covers": c.covers,
            "scenario": s.map(|s| s.key.clone()),
            "route": s.and_then(|s| s.route.clone()).map(|r| r.into_iter().map(|(op, end)| json!({"operation": op, "ends": end})).collect::<Vec<_>>()),
        }));
    }
    let mut operations = serde_json::Map::new();
    for f in ex.all().into_iter().filter(|d| d.construct == "feature" && !d.planned) {
        for o in f.section("operations") {
            if let Some(d) = ex.current(o.key()) {
                operations.insert(d.q.clone(), json!({"module": d.module, "component": d.component, "name": d.name, "feature": f.q}));
            }
        }
    }
    Ok(json!({"operations": operations, "tests": tests}))
}

/// What the acceptance tests fake that § 12 does not let them: anything but `clock`, `random` and a capability whose
/// service is an outside system's. Accepted, and listed, while the open decision `faking-at-the-touchpoint` waits.
pub fn notes(ex: &Example) -> Vec<String> {
    let outside: Vec<&str> = ex.all().iter().filter(|d| d.construct == "actor" && d.is.as_deref() == Some("external_system")).filter_map(|d| d.service.as_deref()).collect();
    let allowed = |name: &str| {
        name == "clock" || name == "random" || ex.all().iter().any(|d| d.construct == "capability" && d.name == name && d.service.as_deref().is_some_and(|s| outside.contains(&s)))
    };
    let mut faked = std::collections::BTreeSet::new();
    for m in ex.modules.iter().filter(|m| m.kind == "domain") {
        let Some(stem) = m.file.strip_suffix(".y") else { continue };
        let Ok(tree) = y_parse::parse_file(&ex.root.join(format!("{stem}.test.y"))) else { continue };
        tree.walk(&mut |n: &Node| {
            // `fake store(lines: …)`, or `fake forever` with nothing to give it
            let name = n.node("value").filter(|_| n.kind == "fake").and_then(|v| v.node("callee").or(Some(v))).and_then(|c| c.str("name"));
            if let Some(name) = name.filter(|name| !allowed(name)) {
                faked.insert(format!("`{name}`"));
            }
        });
    }
    if faked.is_empty() {
        return vec![];
    }
    vec![format!(
        "§ 12: the acceptance tests fake {}, which are neither `clock`, `random` nor an outside system's; the open decision `faking-at-the-touchpoint` waits on whether they may.",
        faked.into_iter().collect::<Vec<_>>().join(", ")
    )]
}
