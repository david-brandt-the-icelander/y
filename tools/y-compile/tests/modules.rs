//! The components of one folder, which lower together to one Rust module (`y_compile::unit`): what they write names
//! each component's own file and line, and their imports and sections are checked as Y's are.
use std::path::PathBuf;

/// A package whose code is the components of the folder `y/src/p`, each `(stem, text)`, and a `main` that does nothing.
fn package(name: &str, components: &[(&str, &str)]) -> PathBuf {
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
    for (stem, text) in components {
        std::fs::write(dir.join(format!("y/src/p/{stem}.y")), text).unwrap();
    }
    std::fs::write(dir.join("y/src/main.y"), "-- The program.\ncomponent main\n\n\n-- Does nothing.\nfunction main():\n    pass\n").unwrap();
    dir
}

const A: &str = "-- Counting.
component p.a


public:
    -- Counting up.
    component counting:
        -------
        One more.

        n: A number, as uint32.

        more: One more, as uint32.
        -------
        function plus_one(n) returns more:
            return more = n + 1


private:
    -- What only `p.a` uses.
    component inside:
        -------
        Two more.

        n: A number, as uint32.

        more: Two more, as uint32.
        -------
        function plus_two(n) returns more:
            return more = counting.plus_one(counting.plus_one(n))
";

/// `p.b`, with `imports` (lines of an `import:` block) after its component line and `body` as its function's.
fn b(imports: &str, body: &str) -> String {
    let imports = if imports.is_empty() { String::new() } else { format!("\n\nimport:\n{imports}") };
    format!(
        "-- Adding.\ncomponent p.b{imports}\n\n\npublic:\n    -------\n    Three more.\n\n    n: A number, as uint32.\n\n    more: Three more, as uint32.\n    -------\n    export function plus_three(n) returns more:\n        {body}\n"
    )
}

/// The error the components give, which must contain each of `wanted`.
fn refused(name: &str, components: &[(&str, &str)], wanted: &[&str]) {
    let dir = package(name, components);
    let opts = y_compile::Options { out: None, rust: Some(dir.join("rust")) };
    let e = y_compile::compile(&dir, &opts).expect_err(&format!("{name}: compiled, and should not have"));
    for w in wanted {
        assert!(e.contains(w), "{name}: the error does not say `{w}`:\n{e}");
    }
}

const IMPORT_PLUS_ONE: &str = "    p:\n        a: counting\n";

#[test]
fn the_components_of_a_folder_lower_to_one_rust_module_and_keep_their_places() {
    let components = [("a", A), ("b", &b(IMPORT_PLUS_ONE, "return more = counting.plus_one(counting.plus_one(counting.plus_one(n)))"))];
    let dir = package("together", &components);
    let opts = y_compile::Options { out: Some(dir.join("bare")), rust: Some(dir.join("rust")) };
    y_compile::compile(&dir, &opts).unwrap_or_else(|e| panic!("{e}"));
    let rust = std::fs::read_to_string(dir.join("rust/src/p.rs")).unwrap();
    assert!(rust.starts_with("//! Lowered from the Y components in `y/src/p/`"), "{rust}");
    assert!(rust.contains("pub mod counting {") && rust.contains("\nmod inside {") && rust.contains("pub fn plus_three("), "{rust}");
    // every place the facts give is in a component's own file: the one source they are read as is in none
    let facts = std::fs::read_to_string(dir.join("bare/y-facts.json")).unwrap();
    assert!(!facts.contains("y/src/p.y"), "{facts}");
    let v: serde_json::Value = serde_json::from_str(&facts).unwrap();
    let ys: Vec<&str> = v["modules"].as_array().unwrap().iter().map(|m| m["y"].as_str().unwrap()).collect();
    assert_eq!(ys, ["y/src/p/a.y", "y/src/p/b.y", "y/src/main.y"]);
    let component = |f: &str| v["components"].as_array().unwrap().iter().find(|x| x["component"] == f).unwrap()["y"].as_str().unwrap().to_string();
    assert_eq!(component("counting"), "y/src/p/a.y:7");
    assert_eq!(component("inside"), "y/src/p/a.y:21");
}

#[test]
fn a_name_another_component_declares_is_imported() {
    refused(
        "not_imported",
        &[("a", A), ("b", &b("", "return more = counting.plus_one(n) + 2"))],
        &["y/src/p/b.y:14: `counting` is declared in `p.a`; import it: `a: counting` under `p:` in the `import:` block"],
    );
}

#[test]
fn a_private_component_is_not_imported() {
    refused(
        "private",
        &[("a", A), ("b", &b("    p:\n        a: inside\n", "return more = inside.plus_two(n) + 1"))],
        &["y/src/p/b.y:6: `inside` is private to `p.a`: it is under no `public:` section there"],
    );
}

#[test]
fn an_import_is_used() {
    refused(
        "unused",
        &[("a", A), ("b", &b(IMPORT_PLUS_ONE, "return more = n + 3"))],
        &["y/src/p/b.y:6: `counting` is imported from `p.a`, but not used"],
    );
}

#[test]
fn an_import_cycle_is_an_error_that_lists_it() {
    let a = A.replacen("component p.a\n", "component p.a\n\n\nimport:\n    p:\n        b: plus_three\n", 1).replace("return more = n + 1", "return more = plus_three(n) - 2");
    refused(
        "cycle",
        &[("a", &a), ("b", &b(IMPORT_PLUS_ONE, "return more = counting.plus_one(n) + 2"))],
        &["y/src/p/a.y:2: an import cycle: p.a imports p.b imports p.a"],
    );
}

#[test]
fn a_name_is_declared_once_among_the_components() {
    let b = b("", "return more = n + 3").replace("plus_three", "counting");
    refused("twice", &[("a", A), ("b", &b)], &["`counting` is declared in `p.a` too"]);
}

#[test]
fn a_component_line_names_the_file_it_is_in() {
    let b = b("", "return more = n + 3").replace("component p.b", "component p.c");
    refused("named", &[("a", A), ("b", &b)], &["y/src/p/b.y:2: the component is `p.c`, but its file is that of `p.b`"]);
}

#[test]
fn a_public_declaration_no_other_component_uses_is_an_error_unless_exported() {
    let b = b("", "return more = n + 3").replace("export function", "function");
    refused("unused_public", &[("a", A.replace("return more = counting.plus_one(counting.plus_one(n))", "return more = n + 2").as_str()), ("b", &b)], &[
        "y/src/p/a.y:7: `counting` is public, and no other component uses it: put it under `private:`, or export it (Y § 3.2)",
        "y/src/p/b.y:13: `plus_three` is public, and no other component uses it",
    ]);
}

#[test]
fn a_public_signature_names_only_public_declarations() {
    let a = A.replace("private:\n    -- What only", "    -- A count.\n    type tally is uint32\n\n\nprivate:\n    -- What only")
        .replace("public:\n    -- Counting up.", "private:\n    -- A count.\n    type tally is uint32\n\n\npublic:\n    -- Counting up.")
        .replace("    -- A count.\n    type tally is uint32\n\n\nprivate:\n    -- What only", "private:\n    -- What only")
        .replace("        n: A number, as uint32.\n\n        more: One more, as uint32.", "        n: A number, as tally.\n\n        more: One more, as uint32.");
    refused("signature", &[("a", &a), ("b", &b(IMPORT_PLUS_ONE, "return more = counting.plus_one(n) + 2"))], &["is public, and its signature names `tally`, which is private: put `tally` under `public:`"]);
}
