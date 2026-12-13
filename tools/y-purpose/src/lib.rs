//! The purpose half of Y's prototype toolchain (proposal `behaviour-in-the-language.md`, milestone M1): reads an
//! example's purpose files and code with y-parse, checks the purpose rules (`check`), says what each planned version
//! still lacks (`status`) and projects it all into the zspace (`zspace`). A declaration's identity is its path: nothing
//! is pinned.
pub mod acceptance;
pub mod check;
pub mod model;
pub mod zspace;

use model::{Decl, Example};

/// A planned version's gap (proposal § 14.4): what is missing before it can land, one step a line. The open
/// decisions that block it are added by the caller.
pub fn gap(ex: &Example, d: &Decl) -> Vec<String> {
    let mut steps = vec![];
    let lands = |q: &str| ex.current(q).is_some();
    let kind_of = |q: &str| ex.any(q).map_or("construct".to_string(), |x| x.construct.clone());
    match d.construct.as_str() {
        "journey group" => {
            let old: Vec<String> = ex.current(&d.q).map(|c| c.section("contains").iter().map(|i| i.key().to_string()).collect()).unwrap_or_default();
            for m in d.section("contains") {
                if !old.contains(&m.key().to_string()) && !lands(m.key()) {
                    steps.push(format!("The planned {} `{}` lands, so the group can contain it.", kind_of(m.key()), m.key()));
                }
            }
        }
        "requirement" => {
            for c in d.section("criteria") {
                steps.push(format!("An acceptance test covers `{} > {}`.", d.name, c.key()));
            }
            let by: Vec<String> = d.section("realised by").iter().map(|r| format!("`{}`", r.key())).collect();
            if !by.is_empty() {
                steps.push(format!("{} realise{} it, which the acceptance tests show.", by.join(" and "), if by.len() == 1 { "s" } else { "" }));
            }
            for r in d.section("realised by") {
                if let Some(q) = ex.resolve(r.key(), &d.module).filter(|q| !lands(q)) {
                    steps.push(format!("The planned {} `{}` lands.", kind_of(&q), r.key()));
                }
            }
        }
        "journey" => {
            for st in d.section("stages") {
                if let Some(q) = st.reference.as_deref().and_then(|r| ex.resolve(r, &d.module)).filter(|q| !lands(q)) {
                    steps.push(format!("The planned {} `{}` lands (stage `{}`).", kind_of(&q), model::last(&q), st.key()));
                }
            }
            steps.push(format!("An acceptance test runs `{}` along its stages.", d.name));
        }
        "use case" => {
            for st in d.section("steps").iter().filter(|s| s.form == "uses") {
                let r = st.reference.as_deref().unwrap();
                let (f, op) = r.rsplit_once('.').unwrap_or((r, ""));
                let opq = ex.resolve(f, &d.module).and_then(|fq| ex.any(&fq)).and_then(|fd| fd.section("operations").iter().filter_map(|o| o.reference.clone()).find(|o| model::last(o) == op));
                if opq.as_deref().is_none_or(|q| !lands(q)) {
                    steps.push(format!("The operation `{r}` exists (step `{}`).", st.key()));
                }
            }
            steps.push(format!("An acceptance test covers the main flow of `{}`.", d.name));
            for a in d.section("alternatives") {
                steps.push(format!("An acceptance test covers `{} > {}`.", d.name, a.key()));
            }
        }
        "feature" => {
            for o in d.section("operations") {
                if !lands(o.key()) {
                    steps.push(format!("The operation `{}` is written.", o.key()));
                }
            }
            for c in d.section("capabilities") {
                let imported = ex.modules.iter().any(|m| m.imports.iter().any(|i| i == c.key()));
                if !lands(c.key()) && !imported {
                    steps.push(format!("The capability `{}` is declared and written.", c.key()));
                }
            }
        }
        "domain" => {
            for j in d.section("journeys") {
                if ex.resolve(j.key(), &d.module).is_none_or(|q| !lands(&q)) {
                    steps.push(format!("The planned journey `{}` lands.", j.key()));
                }
            }
        }
        _ => {}
    }
    // what the toolchain cannot compute, said in the planned version's own documentation
    for (k, v) in &d.doc.entries {
        if k == "needs" {
            steps.push(model::sentence(v));
        }
    }
    steps
}
