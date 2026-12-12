//! `y-purpose <command> <example folder>`:
//!
//! - `fix [--renamed old=new]… [--retire name]…`: pins identities, writing `<module>.identities` beside each module.
//! - `check`: checks the purpose rules; prints each error, and exits 1 if there is any.
//! - `status`: the planned versions, each with its gap, and the rules not checked.
//! - `routes`: each acceptance test's claim, the scenario it resolves to and the route it must take, as JSON.
//! - `zspace --repo <root>`: checks, then writes the example's zspace documents under `<root>/.zazzcat-com/parts`.
use std::path::PathBuf;
use std::process::exit;
use y_purpose::{check, gap, identity, model::Example, zspace};

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let usage = || {
        eprintln!("usage: y-purpose fix|check|status|routes|zspace <example folder> [--renamed old=new] [--retire name] [--repo <root>]");
        exit(2)
    };
    if args.len() < 2 {
        usage();
    }
    let (cmd, folder) = (args[0].as_str(), PathBuf::from(&args[1]));
    let flag = |name: &str| -> Vec<String> { args.windows(2).filter(|w| w[0] == name).map(|w| w[1].clone()).collect() };
    let ex = Example::load(&folder).unwrap_or_else(|e| {
        eprintln!("error: {e}");
        exit(1)
    });
    match cmd {
        "fix" => {
            let renamed: Vec<(String, String)> = flag("--renamed").iter().filter_map(|r| r.split_once('=').map(|(a, b)| (a.to_string(), b.to_string()))).collect();
            let f = identity::fix(&ex, &renamed, &flag("--retire"));
            if !f.errors.is_empty() {
                f.errors.iter().for_each(|e| eprintln!("{e}"));
                exit(1);
            }
            for (p, text) in &f.files {
                if std::fs::read_to_string(p).ok().as_deref() != Some(text.as_str()) {
                    std::fs::write(p, text).unwrap();
                }
            }
            println!("{} identities pinned, {} new", y_purpose::identity::table(&Example::load(&folder).unwrap()).len(), f.added);
        }
        "check" | "zspace" => {
            let found = check::check(&ex);
            if !found.is_empty() {
                found.iter().for_each(|f| eprintln!("{f}"));
                eprintln!("{} error{}", found.len(), if found.len() == 1 { "" } else { "s" });
                exit(1);
            }
            let names: std::collections::BTreeSet<&str> = ex.all().iter().map(|d| d.q.as_str()).collect();
            let planned = ex.all().iter().filter(|d| d.planned).count();
            if cmd == "check" {
                println!("no errors: {} names, {planned} planned versions", names.len());
                check::not_applicable(&ex).iter().for_each(|n| println!("not checked: {n}"));
                check::notes(&ex).iter().chain(&y_purpose::acceptance::notes(&ex)).for_each(|n| println!("accepted: {n}"));
                return;
            }
            let Some(repo) = flag("--repo").pop() else { usage() };
            let mut z = zspace::Z::new(&ex, &PathBuf::from(repo)).unwrap_or_else(|e| {
                eprintln!("error: {e}");
                exit(1)
            });
            z.run();
            println!("{} documents written", z.written.len() + 1);
        }
        "routes" => match y_purpose::acceptance::routes(&ex) {
            Ok(v) => println!("{}", serde_json::to_string_pretty(&v).unwrap()),
            Err(e) => {
                eprintln!("error: {e}");
                exit(1)
            }
        },
        "status" => {
            let mut total = 0;
            for d in ex.all().into_iter().filter(|d| d.planned) {
                let mut steps = gap(&ex, d);
                for b in ex.all().into_iter().filter(|x| x.construct == "decision" && x.doc.get("status") != Some("decided")) {
                    if b.section("blocks").iter().any(|i| ex.resolve(i.key(), &b.module).as_deref() == Some(&d.q)) {
                        steps.push(format!("The open decision `{}` is answered.", b.name));
                    }
                }
                total += steps.len();
                println!("planned {} {} — gap {}", d.construct, d.q, steps.len());
                steps.iter().for_each(|s| println!("    {s}"));
            }
            println!("{total} steps in all");
            check::not_applicable(&ex).iter().for_each(|n| println!("not checked: {n}"));
            check::notes(&ex).iter().chain(&y_purpose::acceptance::notes(&ex)).for_each(|n| println!("accepted: {n}"));
        }
        _ => usage(),
    }
}
