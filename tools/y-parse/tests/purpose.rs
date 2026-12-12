//! The purpose declarations (proposal `behaviour-in-the-language.md`): the module kinds, each construct with the tree
//! it makes, a capability in a facet, and the malformed forms with their errors. Then every file of the Shatterbelt
//! example, which is written in them.
use std::fs;
use std::path::{Path, PathBuf};
use y_parse::{parse, parse_file, Node};

fn tree(src: &str) -> Node {
    parse(src).unwrap_or_else(|e| panic!("{e}\n{src}"))
}

fn decls(src: &str) -> Vec<Node> {
    tree(src).nodes("decls").into_iter().cloned().collect()
}

fn s<'a>(n: &'a Node, key: &str) -> &'a str {
    n.str(key).unwrap_or_else(|| panic!("no {key} in {n:?}"))
}

fn refused(src: &str, line: usize, says: &str) {
    let e = parse(src).expect_err(src);
    assert_eq!(e.line, line, "{src}: {e}");
    assert!(e.message.contains(says), "{src}: {e}");
}

#[test]
fn the_module_kinds() {
    for (first, kind) in [("domain a.b", "domain"), ("terminology a.terms", "terminology"), ("citations a.refs", "citations"), ("stewards a.stewards", "stewards")] {
        let d = decls(&format!("{first}\n"));
        assert_eq!((d[0].kind, s(&d[0], "construct")), ("module", kind));
        assert!(!d[0].flag("planned"));
    }
    let d = decls("planned domain together\n");
    assert_eq!((s(&d[0], "name"), d[0].flag("planned")), ("together", true));
    // a code module's first line is as it was: no construct
    assert!(decls("module a.b\n")[0].get("construct").is_none());
}

#[test]
fn a_domain_and_its_sections() {
    let d = decls("domain a\n\ndomain a:\n    ranking:\n        importance: core\n    journeys:\n        fly\n");
    let a = &d[1];
    assert_eq!((a.kind, s(a, "construct"), s(a, "name"), a.flag("planned")), ("purpose", "domain", "a", false));
    let sections = a.nodes("sections");
    assert_eq!((s(sections[0], "name"), s(sections[1], "name")), ("ranking", "journeys"));
    let pair = sections[0].nodes("items")[0];
    assert_eq!((s(pair, "form"), s(pair, "name"), s(pair, "value")), ("pair", "importance", "core"));
    let r = sections[1].nodes("items")[0];
    assert_eq!((s(r, "form"), s(r, "ref")), ("ref", "fly"));
}

#[test]
fn an_actor_with_roles_and_a_service() {
    let d = decls("domain a\n\nactor player is person:\n    roles:\n        -- Not flying.\n        onlooker\n        pilot\n\nactor hub is external_system for service a.relay:\n    cannot:\n        signed_out\n\nactor visitor is person\n");
    assert_eq!((s(&d[1], "is"), d[1].get("service").is_none()), ("person", true));
    let roles = d[1].nodes("sections")[0].nodes("items");
    assert_eq!((s(roles[0], "ref"), s(roles[0], "comment")), ("onlooker", "Not flying."));
    assert_eq!((s(&d[2], "is"), s(&d[2], "service")), ("external_system", "a.relay"));
    assert!(d[3].nodes("sections").is_empty());
    refused("domain a\n\nactor player person\n", 3, "expected `is`");
}

#[test]
fn a_journey_and_its_stages() {
    let src = "domain a\n\n---\nA journey.\n\ngoal: Fly.\nwaiting on: someone\n---\njourney fly_alone by player.onlooker:\n    stages:\n        ---\n        Starts.\n\n        context: At the title.\n        ---\n        launch uses launch_a_game\n        again uses journey a.b.other\n        look by player.pilot\n";
    let j = &decls(src)[1];
    assert_eq!((s(j, "construct"), j.get("by").cloned()), ("journey", Some(vec!["player.onlooker".to_string()].into())));
    let entries = j.node("doc").unwrap().nodes("entries");
    assert_eq!((s(entries[0], "name"), s(entries[1], "name"), s(entries[1], "text")), ("goal", "waiting on", "someone"));
    let st = j.nodes("sections")[0].nodes("items");
    assert_eq!((s(st[0], "form"), s(st[0], "name"), s(st[0], "ref"), st[0].flag("journey")), ("uses", "launch", "launch_a_game", false));
    assert_eq!(s(st[0].node("doc").unwrap().nodes("entries")[0], "text"), "At the title.");
    assert_eq!((s(st[1], "ref"), st[1].flag("journey")), ("a.b.other", true));
    assert_eq!((s(st[2], "form"), s(st[2], "name")), ("by", "look"));
    refused("domain a\n\njourney fly_alone:\n    stages:\n        a by b\n", 3, "expected `by`");
}

#[test]
fn a_planned_use_case_with_alternatives() {
    let src = "domain a\n\nplanned use case look by visitor, player.pilot:\n    steps:\n        show uses table.show_table\n    alternatives:\n        show.unreachable = table_error.unreachable\n";
    let u = &decls(src)[1];
    assert_eq!((s(u, "construct"), u.flag("planned")), ("use case", true));
    assert_eq!(u.get("by").cloned(), Some(vec!["visitor".to_string(), "player.pilot".to_string()].into()));
    let alt = u.nodes("sections")[1].nodes("items")[0];
    assert_eq!((s(alt, "form"), s(alt, "step"), s(alt, "case"), s(alt, "failure")), ("alternative", "show", "unreachable", "table_error.unreachable"));
    assert_eq!(s(alt, "name"), "show.unreachable");
}

#[test]
fn a_feature_that_turns_a_role() {
    let f = &decls("domain a\n\nfeature solo turns player.onlooker into player.pilot:\n    operations:\n        a.game.flight.launch\n")[1];
    assert_eq!((s(f, "turns"), s(f, "into")), ("player.onlooker", "player.pilot"));
    let plain = &decls("domain a\n\nfeature best:\n    operations:\n        a.b.c\n")[1];
    assert!(plain.get("turns").is_none());
    refused("domain a\n\nfeature solo turns a.b:\n    operations:\n        x\n", 3, "expected `into`");
}

#[test]
fn requirements_decisions_and_the_rest() {
    let d = decls("domain a\n\nquality requirement steady:\n    applies to:\n        a.game.fly\n    bounds:\n        within: 4ms\n\ndecision d:\n    blocks:\n        planned climb\n\nproperty signed_out\n\njourney group playing:\n    contains:\n        a.fly\n");
    assert_eq!((s(&d[1], "construct"), s(d[1].nodes("sections")[0], "name")), ("quality requirement", "applies to"));
    assert_eq!(s(d[1].nodes("sections")[1].nodes("items")[0], "value"), "4ms");
    let b = d[2].nodes("sections")[0].nodes("items")[0];
    assert_eq!((s(b, "ref"), b.flag("planned")), ("climb", true));
    assert_eq!((s(&d[3], "construct"), s(&d[4], "construct")), ("property", "journey group"));
}

#[test]
fn citations_and_stewards() {
    let d = decls("citations a.refs\n\ncitation game:\n    title: \"The game\"\n    url: url\"https://example.com/x\"\n    retrieved: 2026-12-11\n    parts:\n        rules: \"How to play\"\n");
    let sec = d[1].nodes("sections");
    assert_eq!((s(sec[0], "value"), s(sec[1], "value"), s(sec[2], "value")), ("The game", "https://example.com/x", "2026-12-11"));
    assert_eq!((s(sec[3].nodes("items")[0], "name"), s(sec[3].nodes("items")[0], "value")), ("rules", "How to play"));
    let d = decls("stewards a.s\n\nsteward owner:\n    attested by:\n        agent, up to risk low, applying r\n\nreview rule r:\n    applies to:\n        every requirement\n");
    let w = d[1].nodes("sections")[0].nodes("items")[0];
    assert_eq!((s(d[1].nodes("sections")[0], "name"), s(w, "form"), s(w, "text")), ("attested by", "words", "agent, up to risk low, applying r"));
    assert_eq!(s(&d[2], "construct"), "review rule");
    refused("domain a\n\nterm belt:\n    sees:\n        x:\n            y\n", 6, "opens no block");
}

#[test]
fn a_capability_in_a_facet() {
    let src = "module a\n\nfacet devices:\n    capability cockpit:\n        window is window\n\n        ---\n        Keys.\n\n        held: The keys, as list<element_type=key>.\n        ---\n        operation keys_held(me) returns held:\n            fail not_implemented\n";
    let c = tree(src).nodes("decls")[1].nodes("decls")[0].clone();
    assert_eq!((c.kind, s(&c, "name")), ("capability", "cockpit"));
    assert_eq!(s(c.nodes("fields")[0], "name"), "window");
    let op = c.nodes("operations")[0];
    assert_eq!((op.kind, s(op, "name"), s(op, "returns")), ("operation", "keys_held", "held"));
    refused("module a\n\nfacet d:\n    capability c:\n        operation f(x):\n            fail no\n", 5, "takes `me` first");
    // outside a facet, `capability` is no declaration
    refused("module a\n\ncapability c:\n    x is y\n", 3, "expected a declaration");
}

fn shatterbelt() -> Vec<PathBuf> {
    fn walk(d: &Path, out: &mut Vec<PathBuf>) {
        for f in fs::read_dir(d).unwrap() {
            let p = f.unwrap().path();
            if p.is_dir() {
                walk(&p, out);
            } else if p.extension().is_some_and(|x| x == "y") {
                out.push(p);
            }
        }
    }
    let mut out = vec![];
    walk(&PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../examples/shatterbelt/y/src"), &mut out);
    out.sort();
    out
}

/// Every file of the Shatterbelt example parses; each named node starts on a line that has its name.
#[test]
fn every_shatterbelt_file_parses() {
    let files = shatterbelt();
    assert!(files.len() >= 7, "{files:?}");
    for f in files {
        let src = fs::read_to_string(&f).unwrap();
        let lines: Vec<&str> = src.lines().collect();
        let tree = parse_file(&f).unwrap_or_else(|e| panic!("{}: {e}", f.display()));
        tree.walk(&mut |n: &Node| {
            if let Some(name) = n.str("name").filter(|_| !matches!(n.kind, "doc_entry" | "item")) {
                let last = name.rsplit('.').next().unwrap();
                assert!(lines[n.line - 1].contains(last), "{}:{}: a {} named {name}", f.display(), n.line, n.kind);
            }
        });
    }
}
