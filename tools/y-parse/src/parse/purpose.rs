//! The purpose declarations (proposal `behaviour-in-the-language.md`): the module kinds that hold them (`domain`,
//! `terminology`, `citations`, `stewards`), the declarations themselves (`journey`, `use case`, `feature`, …), and a
//! code facet's `capability`.
//!
//! A purpose declaration is a head (its construct, its name, whether it is `planned`, and the words its construct
//! takes: `by` roles, `turns … into …`, `is … for service …`) and sections. A section is `name:` with one item per
//! line below it, or `name: value` on one line. Each item is read for its form (`step uses feature.operation`, `step
//! by role`, `step.case = failure`, `key: value`, a name, `planned name`, or words); which forms a section may hold, and
//! what the names refer to, is the purpose checker's to say (tools/y-purpose).
use super::{callable, declared, member, Entry, P};
use crate::lex::Kind;
use crate::tree::Node;
use crate::Error;

/// The purpose constructs, longest first, so that `journey group` is not read as `journey`.
const CONSTRUCTS: [&str; 15] = [
    "journey group",
    "use case",
    "quality requirement",
    "review rule",
    "domain",
    "actor",
    "property",
    "journey",
    "feature",
    "requirement",
    "decision",
    "term",
    "citation",
    "steward",
    "toolbox",
];

/// The kinds of module that hold purpose declarations, as their first line names them.
pub(super) const MODULE_KINDS: [&str; 4] = ["domain", "terminology", "citations", "stewards"];

/// The construct the line starts with, after `planned` if any, and the number of tokens it takes; `None` when it
/// starts with none, or with one whose name does not follow.
pub(super) fn construct_at(p: &P) -> Option<(&'static str, usize)> {
    let skip = usize::from(p.is("planned") && p.ident_at(1));
    CONSTRUCTS.into_iter().find_map(|c| {
        let words: Vec<&str> = c.split(' ').collect();
        let all = words.iter().enumerate().all(|(k, w)| p.is_at(skip + k, w));
        (all && p.ident_at(skip + words.len())).then_some((c, skip + words.len()))
    })
}

/// A purpose module's first line: `domain shatterbelt.flying`, `planned domain together`, `terminology x.terms`.
pub(super) fn module_line(p: &mut P, line: usize) -> Result<Node, Error> {
    let planned = p.eat("planned");
    let kind = p.ident()?;
    let name = p.dotted()?;
    p.finish(false)?;
    let mut n = Node::new("module", line).with("name", name).with("construct", kind);
    if planned {
        n.set("planned", true);
    }
    Ok(n)
}

/// Whether the entry is a purpose module's first line: a module kind and a name, opening no block.
pub(super) fn is_module_line(p: &P, e: &Entry) -> bool {
    let skip = usize::from(p.is("planned") && p.is_at(1, "domain"));
    MODULE_KINDS.iter().any(|k| p.is_at(skip, k)) && !e.line.opens_block() && e.children.is_empty()
}

/// A purpose declaration, from its first token.
pub(super) fn declaration(p: &mut P, e: &Entry, src: &str, line: usize) -> Result<Node, Error> {
    let (construct, _) = construct_at(p).expect("a construct");
    let planned = p.eat("planned");
    p.i += construct.split(' ').count();
    let name = p.ident()?;
    let mut n = Node::new("purpose", line).with("construct", construct).with("name", name).with("planned", planned);
    match construct {
        "actor" => {
            p.expect("is")?;
            n.set("is", p.ident()?);
            if p.eat("for") {
                p.expect("service")?;
                n.set("service", p.dotted()?);
            }
        }
        "journey" | "use case" => {
            p.expect("by")?;
            let mut by = vec![p.dotted()?];
            while p.eat(",") {
                by.push(p.dotted()?);
            }
            n.set("by", by);
        }
        "feature" if p.eat("turns") => {
            n.set("turns", p.dotted()?);
            p.expect("into")?;
            n.set("into", p.dotted()?);
        }
        _ => {}
    }
    p.finish(!e.children.is_empty())?;
    let mut sections = vec![];
    for c in &e.children {
        sections.push(section(c, src)?);
    }
    Ok(n.with("sections", sections))
}

/// A section: `name:` with its items below it, or `name: value` on one line.
fn section(e: &Entry, src: &str) -> Result<Node, Error> {
    let mut p = P::new(e.line, src);
    let line = p.here();
    let mut words = vec![];
    while p.ident_at(0) {
        words.push(p.next().text.clone());
    }
    if words.is_empty() || !p.eat(":") {
        return p.err("a section, `name:`");
    }
    let mut n = Node::new("section", line).with("name", words.join(" ")).with("end", e.end());
    if p.done() {
        let mut items = vec![];
        for c in &e.children {
            items.push(item(c, src)?);
        }
        Ok(n.with("items", items))
    } else {
        n.set("value", value_text(&p, p.i));
        Ok(n)
    }
}

/// The text from token `a` to the end of the line; a lone string or prefixed string without its quotes and prefix.
fn value_text(p: &P, a: usize) -> String {
    if a + 1 == p.t.len() && matches!(p.t[a].kind, Kind::Str | Kind::Prefixed) {
        let t = &p.t[a].text;
        let q = t.find('"').unwrap();
        return t[q + 1..t.len() - 1].to_string();
    }
    p.text(a, p.t.len())
}

/// One item of a section, read for its form.
fn item(e: &Entry, src: &str) -> Result<Node, Error> {
    if let Some(c) = e.children.first() {
        return Err(Error::new(c.line.line, "an item of a section opens no block"));
    }
    let mut p = P::new(e.line, src);
    let line = p.here();
    let text = p.text(0, p.t.len());
    let mut n = Node::new("item", line).with("text", text.clone());
    let ident = |p: &P, k: usize| p.ident_at(k);
    if ident(&p, 0) && p.is_at(1, "uses") {
        // `step uses feature.operation`, `stage uses use_case`, `stage uses journey other`
        n.set("form", "uses");
        n.set("name", p.ident()?);
        p.i += 1;
        let journey = p.is("journey") && p.ident_at(1) && p.eat("journey");
        n.set("journey", journey);
        n.set("ref", p.dotted()?);
        p.finish(false)?;
    } else if ident(&p, 0) && p.is_at(1, "by") {
        // `step by player.pilot`
        n.set("form", "by");
        n.set("name", p.ident()?);
        p.i += 1;
        let mut by = vec![p.dotted()?];
        while p.eat(",") {
            by.push(p.dotted()?);
        }
        n.set("by", by);
        p.finish(false)?;
    } else if ident(&p, 0) && p.is_at(1, ".") && ident(&p, 2) && p.is_at(3, "=") {
        // `step.case = failure.case`
        n.set("form", "alternative");
        n.set("step", p.ident()?);
        p.i += 1;
        n.set("name", format!("{}.{}", n.str("step").unwrap(), p.ident()?));
        n.set("case", n.str("name").unwrap().split('.').nth(1).unwrap().to_string());
        p.i += 1;
        n.set("failure", p.dotted()?);
        p.finish(false)?;
    } else if ident(&p, 0) && p.is_at(1, ":") {
        // `impact: moderate`, `within: 4ms`, `points: "How to play, the table of points"`
        n.set("form", "pair");
        n.set("name", p.ident()?);
        p.i += 1;
        if p.done() {
            return p.err("a value after `:`");
        }
        n.set("value", value_text(&p, p.i));
    } else {
        let planned = p.is("planned") && p.ident_at(1) && p.eat("planned");
        let start = p.i;
        if p.dotted().is_ok() && p.done() {
            n.set("form", "ref");
            n.set("ref", p.text(start, p.t.len()));
            n.set("planned", planned);
        } else {
            // words: `every requirement`, `agent, up to risk low, applying rules_follow_the_reference`
            n.set("form", "words");
        }
    }
    Ok(declared(n, e, None))
}

/// A capability in a code facet: its fields, `name is type`, and its operations, each a function of `me`.
pub(super) fn capability(p: &mut P, e: &Entry, src: &str, line: usize) -> Result<Node, Error> {
    p.i += 1;
    let name = p.ident()?;
    p.finish(true)?;
    let (mut fields, mut operations) = (vec![], vec![]);
    for c in &e.children {
        let mut q = P::new(c.line, src);
        let cline = q.here();
        if q.is("operation") && q.ident_at(1) {
            q.i += 1;
            let op = callable(&mut q, c, src, cline, "operation", false)?;
            if op.nodes("params").first().and_then(|m| m.str("name")) != Some("me") {
                return Err(Error::new(cline, "a capability's operation takes `me` first: the capability it is called on"));
            }
            operations.push(declared(op, c, None));
        } else {
            fields.push(declared(member(c, src)?, c, None));
        }
    }
    Ok(Node::new("capability", line).with("name", name).with("fields", fields).with("operations", operations))
}
