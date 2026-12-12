//! Pinned identities (proposal § 2.2): one per declaration and per named member, kept in a file beside each module,
//! `<module>.identities`, and never reused. A name keeps its identity for as long as it is declared; a rename keeps it
//! only when it is said to be one (`--renamed old=new`), and a removed name's identity is retired (`--retire name`):
//! an edit that removes one name and adds another of the same kind is `identity_unclear` until one of them is given.
use crate::model::{Decl, Example, Module};
use std::collections::{BTreeMap, BTreeSet, HashSet};
use std::path::PathBuf;

const ALPHABET: &[u8] = b"abcdefghjkmnpqrstuvwxyz23456789";

/// The kind of identity a section's items get, by the section's name.
pub fn item_kind(section: &str) -> Option<&'static str> {
    Some(match section {
        "roles" => "role",
        "stages" => "stage",
        "steps" => "step",
        "alternatives" => "alternative",
        "criteria" => "criterion",
        "parts" => "part",
        _ => return None,
    })
}

/// The named members of a declaration that get identities: its operations, roles, stages, steps, alternatives,
/// criteria and citation parts, as `(kind, name)`.
pub fn members(d: &Decl) -> Vec<(&'static str, String)> {
    let mut out: Vec<(&'static str, String)> = d.operations.iter().map(|o| ("operation", o.name.clone())).collect();
    for sec in &d.sections {
        if let Some(k) = item_kind(&sec.name) {
            out.extend(sec.items.iter().map(|i| (k, i.key().to_string())));
        }
    }
    out
}

/// What a module's identities file names: each qualified name with its kind.
pub fn entries(m: &Module) -> BTreeMap<String, String> {
    let mut out = BTreeMap::new();
    for d in &m.decls {
        out.insert(d.q.clone(), d.construct.replace(' ', "-"));
        for (k, n) in members(d) {
            out.insert(format!("{}.{n}", d.q), k.to_string());
        }
    }
    out
}

pub fn file_of(ex: &Example, m: &Module) -> PathBuf {
    ex.root.join(&m.file).with_extension("identities")
}

/// A file's pinned identities, `name -> (identity, kind)`; retired ones have the kind `retired`.
pub fn load(path: &std::path::Path) -> BTreeMap<String, (String, String)> {
    let mut out = BTreeMap::new();
    if let Ok(text) = std::fs::read_to_string(path) {
        for l in text.lines() {
            if l.starts_with('#') || l.trim().is_empty() {
                continue;
            }
            let w: Vec<&str> = l.split_whitespace().collect();
            if w.len() >= 3 {
                out.insert(w[2].to_string(), (w[0].to_string(), w[1].to_string()));
            }
        }
    }
    out
}

/// Every identity pinned for the example: `name -> identity`, retired ones left out.
pub fn table(ex: &Example) -> BTreeMap<String, String> {
    let mut out = BTreeMap::new();
    for m in &ex.modules {
        for (n, (i, k)) in load(&file_of(ex, m)) {
            if k != "retired" {
                out.insert(n, i);
            }
        }
    }
    out
}

fn random_id(taken: &mut HashSet<String>) -> String {
    use std::collections::hash_map::RandomState;
    use std::hash::{BuildHasher, Hasher};
    loop {
        let mut h = RandomState::new().build_hasher();
        h.write_u128(std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap().as_nanos());
        let mut x = h.finish();
        let id: String = (0..8)
            .map(|_| {
                let c = ALPHABET[(x % ALPHABET.len() as u64) as usize] as char;
                x /= ALPHABET.len() as u64;
                c
            })
            .collect();
        if taken.insert(id.clone()) {
            return id;
        }
    }
}

/// What `fix` found: the files it would write, and the errors that stop it.
pub struct Fix {
    pub files: Vec<(PathBuf, String)>,
    pub added: usize,
    pub errors: Vec<String>,
}

/// Pins identities: keeps every pinned one, gives each new name a new identity, carries one over a declared rename,
/// and retires those of names that are gone. `renamed` holds `(old, new)` qualified names, whose members are renamed
/// with them; `retire`, names to retire, whose members are retired with them.
pub fn fix(ex: &Example, renamed: &[(String, String)], retire: &[String]) -> Fix {
    let mut taken: HashSet<String> = HashSet::new();
    let pinned: Vec<BTreeMap<String, (String, String)>> = ex.modules.iter().map(|m| load(&file_of(ex, m))).collect();
    for p in &pinned {
        taken.extend(p.values().map(|(i, _)| i.clone()));
    }
    // a renamed declaration's members are renamed with it
    let mut renamed: Vec<(String, String)> = renamed.to_vec();
    for (old, new) in renamed.clone() {
        for p in &pinned {
            for n in p.keys().filter(|n| n.starts_with(&format!("{old}."))) {
                renamed.push((n.clone(), format!("{new}{}", &n[old.len()..])));
            }
        }
    }
    let renamed = &renamed[..];
    let mut out = Fix { files: vec![], added: 0, errors: vec![] };
    for (m, pinned) in ex.modules.iter().zip(&pinned) {
        let now = entries(m);
        let gone: BTreeSet<&String> = pinned.iter().filter(|(n, (_, k))| k != "retired" && !now.contains_key(*n)).map(|(n, _)| n).collect();
        let new: BTreeSet<&String> = now.keys().filter(|n| !pinned.contains_key(*n)).collect();
        let mut lines = vec![];
        let mut retired = vec![];
        for g in &gone {
            let (id, kind) = &pinned[*g];
            let renamed_to = renamed.iter().find(|(o, _)| o == *g).map(|(_, n)| n);
            if renamed_to.is_some() {
                continue;
            }
            if retire.iter().any(|r| *g == r || g.starts_with(&format!("{r}."))) {
                retired.push(format!("{id} retired {g}"));
                continue;
            }
            let rivals: Vec<&&String> = new.iter().filter(|n| now[**n] == *kind && !renamed.iter().any(|(_, r)| r == **n)).collect();
            if rivals.is_empty() {
                // a removal with no addition of its kind is clear: its identity is retired
                retired.push(format!("{id} retired {g}"));
            } else {
                out.errors.push(format!(
                    "error[identity_unclear]: {} lost the {kind} `{g}` and gained {}: say whether it is a rename (--renamed {g}=<new>) or a removal (--retire {g})",
                    m.file,
                    rivals.iter().map(|r| format!("`{r}`")).collect::<Vec<_>>().join(", ")
                ));
            }
        }
        for (name, kind) in &now {
            let id = if let Some((i, _)) = pinned.get(name).filter(|(_, k)| k != "retired") {
                i.clone()
            } else if let Some((old, _)) = renamed.iter().find(|(_, n)| n == name) {
                match pinned.get(old) {
                    Some((i, _)) => i.clone(),
                    None => {
                        out.errors.push(format!("error: --renamed {old}={name}: `{old}` has no identity in {}", m.file));
                        continue;
                    }
                }
            } else {
                out.added += 1;
                random_id(&mut taken)
            };
            lines.push(format!("{id} {kind} {name}"));
        }
        // retired identities stay, so that none is reused
        retired.extend(pinned.iter().filter(|(_, (_, k))| k == "retired").map(|(n, (i, _))| format!("{i} retired {n}")));
        retired.sort();
        let header = format!(
            "# Identities of {} {}: pinned, one per declaration, never reused (proposal § 2.2).\n# Written by the toolchain, never by hand: <identity> <kind> <name>.\n",
            m.kind, m.path
        );
        let mut text = header + &lines.join("\n") + "\n";
        if !retired.is_empty() {
            text += &(retired.join("\n") + "\n");
        }
        out.files.push((file_of(ex, m), text));
    }
    out
}
