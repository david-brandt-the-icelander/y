# Agent instructions

This is the repository of the Y programming language. It holds the language design (`Y-current-language-design.md`, `documentation/`, `proposal/`), a prototype toolchain in `tools/` and worked programs in `examples/`; each Rust crate builds and tests with `cargo test` from its own folder (see `README.md`). The licence is Mozilla Public License 2.0.

## The zspace: this repository's description of itself

This repository describes itself in its zspace, `.zazzcat-com/zspace.json`, in the directory form: one document per file at `.zazzcat-com/parts/<area>/<id>.json` (the root area's files are directly in `parts/`, a state diagram's is its machine's name). The format is [the zspace metadata standard](https://zazzcat.com/pearls/zspace-metadata-standard.md), and its JSON Schema is `Meta/Agents/Zspace/zspace.schema.json`. The standard's section 6 says which kind of document to write for what, and sections 7 and 8 say when to use each and what to use instead. The skills in `Meta/Agents/Skills/` say how to write each kind, and `populate-dev` decides what an area needs.

Documented today: the root (its parts, actors, vision, limitations, runbooks and the documentation site's deployment), each tool under `tools/` (`y-parse`, `y-compile`, `y-purpose`, `bare-rust`, `paths`: their commands, contracts and checks), `examples` (its crates and how they are checked; for `examples/shatterbelt`, its domains, journeys, use cases, features, capabilities, requirements, plans and open decisions, written by `tools/y-purpose` from its `.y` files, never by hand: run `y-purpose fix` and `y-purpose zspace` after changing them, as its README says), `documentation` (its journey and the decisions it waits on), `.zazzle/zizd` (the pipelines) and `Meta/Agents`. As code changes, the documents are:

- `component`: the folder is a cohesive capability, adapter, boundary or subsystem (the repository root, and each such folder of the language's source); the root's component document lists its direct children.
- `class`: the folder itself declares more than one class.
- `state`: the folder implements a state machine, one document per machine, named after the class or type it belongs to.
- `deployment`: the folder holds something independently deployable or published on its own.

What an area does, offers and exposes goes in its views (`use-case`, `user-journey`, `capability`, `feature`, `operation`). What it intends, promises and needs (requirements, backlog items, decisions, blockers, contracts, verification, delivery, configuration, runbooks, limitations and the rest) goes in knowledge documents. Wanted work is a `backlog` record in the area that will own it, and a question only the owner can answer is a `decisions` record with `status: open`.

Actors are records of the root's `actor` document, and other documents refer to them (`.#actor/<name>`): today the coding agent, the human reviewer and the toolchain developer, and the Shatterbelt example's player, visitor, scores service and games hub. References are `<area>#<document>[/<record>]`, as in the standard; a path to the repository's own files is a locator. Your own fields are `x-<id>-<name>`; nothing else outside the standard's names is allowed. Update the documents in the same commit as the code they describe, and delete one that stops applying. Before finishing, run the checker from the repository root, with the `jsonschema` package installed:

```bash
python3 Meta/Agents/Zspace/check.py .zazzcat-com/zspace.json
```

The skills, the rules, the checker with the schemas and the fictional example in `Meta/Agents/` (`Skills`, `Knowledge`, `Zspace`, `Examples`) come from <https://github.com/david-brandt-the-icelander/human-assisted-software-development> (`Agents/Skills`, `Agents/Knowledge`, `Agents/Zspace`, `Agents/Examples`). Change them there and copy them here, so there is one version. Every file in `Meta/Agents/Examples` is fictional; never document it as part of this repository.
