# `.zazzle/zizd/`: y's zizd pipelines

The steps zazzle's builders run for this repository, written against zazzle's step-pipeline spec
(`src/macos/zazzle-pipeline/pipeline-spec.md`, sections 1–4). One pipeline, `checks`; each step is a folder
`.zazzle/zizd/PIPELINE/STEP/` with a `Dockerfile` and a `run.sh`. The pipeline files themselves live in the
orchestrator (`continuous_integration_and_delivery`, `.zazzle/zizd/pipelines/david-brandt-the-icelander/y/PIPELINE.json`);
the copy below is what goes there.

## `checks`: the validators and the tests

| Step | Phase | Image | What it does | Leaves in `/zazzle/output` |
|---|---|---|---|---|
| `check` | build | `python:3.13.9-slim`, jsonschema 4.26.0 | the zspace checker, as `AGENTS.md` says | nothing |
| `test` | build | `rust:1.97.0-trixie` with rustfmt, rust-src and the cross targets of `corpora/fetch.sh`, Node 26.13.1 (tree-sitter, for bare-rust's generated parser), python3, libasound2-dev | `tools/bare-rust/corpora/fetch.sh`, then `cargo test --release` in `tools/y-parse`, `tools/y-compile` and `tools/bare-rust` (whose tests also check every example's paths against its tests) except bare-rust's `tests/corpora.rs`, then `cargo test` in every crate of `examples/`, as `README.md` says; one shared target folder | nothing |
| `corpora` | build | the `test` image | `tools/bare-rust/corpora/fetch.sh`, then bare-rust's `tests/corpora.rs` (proposal 9's checks over the tool's own source, the golden file and six pinned crates, each built with cargo) | nothing |

```json
{
  "id": "david-brandt-the-icelander/y:checks",
  "repos": ["https://github.com/david-brandt-the-icelander/y.git"],
  "paths": ["tools/**", "examples/**", "Meta/**", ".zazzcat-com/**", ".zazzle/zizd/checks/**"],
  "steps": [
    { "name": "check", "path": ".zazzle/zizd/checks/check" },
    { "name": "test", "path": ".zazzle/zizd/checks/test" },
    { "name": "corpora", "path": ".zazzle/zizd/checks/corpora" }
  ],
  "supersede": true
}
```

**Rust 1.97.0, on purpose.** bare-rust's library checks read the description of the standard library for the running
`rustc` (`tools/bare-rust/libraries/std-1.97.0.constraints.json`, `host-rust-1.97.0.json`); with any other version
they find nothing and three tests fail. Move the image's Rust when those files move.

**`corpora` is its own step** because it is slow: 2744 s on a builder slot of 3 CPUs, close to the default
`builder.timeout` of 3600 s. With the default 2 CPUs it may pass that, so builders taking this pipeline want a
longer `builder.timeout`.

Not in it: `tools/paths/trace.py`, which `examples/README.md` asks for after changing an example. It is a check for the
person changing an example (it instruments the tests and reports a test that does not take the path it claims), and
the paths the tests claim are already checked by bare-rust's tests.

## Config keys

None. No step needs a key: the repository is public. The builder's own `GITHUB_TOKEN` and z3 keys (`shared.json`)
are zazzle's and reach no step.

## Trying it by hand

Each step was run with the spec's "Trying a step by hand" recipe. `check` was green. `test`
was green on a builder slot (3 CPUs) in 509 s: 921 tests in the three tools and twelve examples. `corpora` was
green in 2744 s: 9 of 9.

## GitHub Pages

Not used, and nothing builds the documentation site any more. `.github/workflows/pages.yml` was removed (3da97e8),
and on 2026-11-30 the `pages` pipeline, its steps (`.zazzle/zizd/pages/`), the staging files (`.github/pages/`) and its
key `Y_PAGES_GITHUB_TOKEN` were removed too. The documentation is read in the repository. There is no legacy runner
for this repository in `continuous_integration_and_delivery`.
