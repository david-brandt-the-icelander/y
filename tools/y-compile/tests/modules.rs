//! The modules of one folder, which lower together to one Rust module (`y_compile::unit`): what they write names each
//! module's own file and line, and their imports are checked as Y's are.
use std::path::PathBuf;

/// A package whose code is the modules of the folder `y/src/p`, each `(stem, text)`, and a `main` that does nothing.
fn package(name: &str, modules: &[(&str, &str)]) -> PathBuf {
    let dir = std::env::temp_dir().join("y-compile-modules").join(name);
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(dir.join("y/src/p")).unwrap();
    let examples = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../examples").canonicalize().unwrap();
    let e = examples.display();
    std::fs::write(
        dir.join("Cargo.toml"),
        format!("[package]\nname = \"m-{name}\"\nversion = \"0.0.0\"\nedition = \"2021\"\n\n[dependencies]\ny-runtime = {{ path = \"{e}/y-runtime\" }}\ny-string = {{ path = \"{e}/y-string\" }}\ny-collections = {{ path = \"{e}/y-collections\" }}\n\n[workspace]\n"),
    )
    .unwrap();
    for (stem, text) in modules {
        std::fs::write(dir.join(format!("y/src/p/{stem}.y")), text).unwrap();
    }
    std::fs::write(dir.join("y/src/main.y"), "module main\n\n\n-- Does nothing.\nfunction main():\n    return\n").unwrap();
    dir
}

const A: &str = "module p.a


-- Counting up.
public facet counting:
    -------
    One more.

    n: A number, as uint32.

    more: One more, as uint32.
    -------
    function plus_one(n) returns more:
        return more = n + 1


-- What only `p.a` uses.
facet inside:
    -------
    Two more.

    n: A number, as uint32.

    more: Two more, as uint32.
    -------
    function plus_two(n) returns more:
        return more = plus_one(plus_one(n))
";

/// `p.b`, with `imports` after its `module` line and `body` as its function's.
fn b(imports: &str, body: &str) -> String {
    format!(
        "module p.b\n{imports}\n\n-- Adding.\npublic facet adding:\n    -------\n    Three more.\n\n    n: A number, as uint32.\n\n    more: Three more, as uint32.\n    -------\n    function plus_three(n) returns more:\n        {body}\n"
    )
}

/// The error the modules give, which must contain each of `wanted`.
fn refused(name: &str, modules: &[(&str, &str)], wanted: &[&str]) {
    let dir = package(name, modules);
    let opts = y_compile::Options { out: None, rust: Some(dir.join("rust")) };
    let e = y_compile::compile(&dir, &opts).expect_err(&format!("{name}: compiled, and should not have"));
    for w in wanted {
        assert!(e.contains(w), "{name}: the error does not say `{w}`:\n{e}");
    }
}

#[test]
fn the_modules_of_a_folder_lower_to_one_rust_module_and_keep_their_places() {
    let modules = [("a", A), ("b", &b("\nfrom p.a import counting.plus_one\n", "return more = plus_one(plus_one(plus_one(n)))"))];
    let dir = package("together", &modules);
    let opts = y_compile::Options { out: Some(dir.join("bare")), rust: Some(dir.join("rust")) };
    y_compile::compile(&dir, &opts).unwrap_or_else(|e| panic!("{e}"));
    let rust = std::fs::read_to_string(dir.join("rust/src/p.rs")).unwrap();
    assert!(rust.starts_with("//! Lowered from the Y modules in `y/src/p/`"), "{rust}");
    assert!(rust.contains("pub mod counting {") && rust.contains("pub mod adding {") && rust.contains("pub mod inside {"), "{rust}");
    // every place the facts give is in a module's own file: the one source they are read as is in none
    let facts = std::fs::read_to_string(dir.join("bare/y-facts.json")).unwrap();
    assert!(!facts.contains("y/src/p.y"), "{facts}");
    let v: serde_json::Value = serde_json::from_str(&facts).unwrap();
    let ys: Vec<&str> = v["modules"].as_array().unwrap().iter().map(|m| m["y"].as_str().unwrap()).collect();
    assert_eq!(ys, ["y/src/p/a.y", "y/src/p/b.y", "y/src/main.y"]);
    let facet = |f: &str| v["facets"].as_array().unwrap().iter().find(|x| x["facet"] == f).unwrap()["y"].as_str().unwrap().to_string();
    assert_eq!(facet("counting"), "y/src/p/a.y:5");
    assert_eq!(facet("adding"), "y/src/p/b.y:7");
}

#[test]
fn a_name_another_module_declares_is_imported() {
    refused(
        "not_imported",
        &[("a", A), ("b", &b("", "return more = plus_one(n) + 2"))],
        &["y/src/p/b.y:14: `plus_one` is declared in `p.a`; import it: `from p.a import counting.plus_one`"],
    );
}

#[test]
fn only_a_public_facet_is_imported_from() {
    refused(
        "private",
        &[("a", A), ("b", &b("\nfrom p.a import inside.plus_two\n", "return more = plus_two(n) + 1"))],
        &["y/src/p/b.y:3: `inside.plus_two` is in the facet `inside` of `p.a`, which is not public"],
    );
}

#[test]
fn an_import_is_used() {
    refused(
        "unused",
        &[("a", A), ("b", &b("\nfrom p.a import counting.plus_one\n", "return more = n + 3"))],
        &["y/src/p/b.y:3: `plus_one` is imported from `p.a`, but not used"],
    );
}

#[test]
fn an_import_cycle_is_an_error_that_lists_it() {
    let a = A.replacen("module p.a\n", "module p.a\n\nfrom p.b import adding.plus_three\n", 1).replace("return more = n + 1", "return more = plus_three(n) - 2");
    refused(
        "cycle",
        &[("a", &a), ("b", &b("\nfrom p.a import counting.plus_one\n", "return more = plus_one(n) + 2"))],
        &["y/src/p/a.y:1: an import cycle: p.a imports p.b imports p.a"],
    );
}

#[test]
fn a_name_is_declared_once_among_the_modules() {
    let b = b("", "return more = n + 3").replace("plus_three", "plus_one");
    refused("twice", &[("a", A), ("b", &b)], &["`plus_one` is declared in `p.a` too"]);
}

#[test]
fn a_module_line_names_the_file_it_is_in() {
    let b = b("", "return more = n + 3").replace("module p.b", "module p.c");
    refused("named", &[("a", A), ("b", &b)], &["y/src/p/b.y:1: the module is `p.c`, but its file is that of `p.b`"]);
}
