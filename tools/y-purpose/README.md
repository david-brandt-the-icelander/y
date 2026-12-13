# y-purpose

The purpose half of Y's prototype toolchain: milestone M1 of
[`proposal/behaviour-in-the-language.md`](../../proposal/behaviour-in-the-language.md), as far as one example needs it.
It reads an example's purpose files and code with [`y-parse`](../y-parse/), checks the purpose rules, says what each
planned version still lacks, and projects it all into the repository's zspace. Today one example has purpose files:
[`examples/shatterbelt`](../../examples/shatterbelt/).

```bash
cargo build --release
```

```bash
cargo test --release
```

From the repository root, with the crate built:

| Command | What it does |
|---|---|
| `y-purpose check examples/shatterbelt` | Checks the purpose rules; prints each error as `error[code]: file:line: message` and exits 1 if there is any |
| `y-purpose status examples/shatterbelt` | Each planned version and its gap, step by step |
| `y-purpose routes examples/shatterbelt` | Each acceptance test's claim, the scenario it resolves to and its route, as JSON, for [`tools/paths/route.py`](../paths/route.py) |
| `y-purpose zspace examples/shatterbelt --repo .` | Checks, then writes the example's zspace documents; writes nothing if a rule is broken |

## What it reads

Every `.y` file under the example's `y/src`, parsed by `y-parse` (see its README's *Purpose declarations*). A
declaration's qualified name is its path: its file's path and its name (`shatterbelt.standing.best_ten`); a domain's
is its file's path; a code declaration's is its component's path and its name (`shatterbelt.game.flight.fly`), with a
segment for each component inside the file that holds it; a capability's operation adds its own
(`shatterbelt.game.devices.cockpit.show`). A name written in a declaration is looked up as written, then under its
file's path and under each path above it. The qualified name is the declaration's identity (proposal
`behaviour-in-the-language.md` § 2.2): there is no other, and no file that keeps one.

The documentation entries it reads, besides the summary: `goal`, `goals`, `before`, `after`, `context`, `touchpoint`,
`outcome`, `behaviour`, `constraints`, `rationale`, `why`, `cites`, `stewards`, `status`, `waiting on`, `options`,
`relevance`, `not_to_be_confused_with`, `fails …`, and four the proposal does not name: `reach` (where a person
reaches the system), `boundaries` (a domain's), `changes` (what an operation changes that its signature does not
show), and `needs` (a planned version's step the toolchain cannot compute).

## The checks

| Code | What it means |
|---|---|
| `P1` | A domain holds a journey or a subdomain; a current journey is among its domain's `journeys` |
| `P2` | A journey has an actor in a role and at least two stages |
| `P3`, `P4`, `P5` | A use case is used by a journey's stage, a feature by a use case's step, a declared capability by a feature: a current one by a current user |
| `P6` | A tool, a declaration in a component that a `toolbox` includes, is reached from a feature's operation or a declared capability |
| `P7` | Every structure, type, schema, constant and function is reached from a feature's operation or a declared capability, through the types they use and the names their bodies use, or is a tool. What only `main` reaches is accepted, and listed as such: the proposal gives the program's entry no place |
| `P8` | Every component is under a domain whose `stewards:` names a steward for every topic, each holding the topics it is named for |
| `P9` | A current requirement is realised by a current feature or use case; otherwise it is planned, a gap |
| `P10` | A journey group contains journeys or groups, and is declared in a domain |
| `containment_cycle` | A group contains itself, or a journey runs itself, through any chain |
| `planned_in_current` | A current construct uses one that is only planned |
| `Y0910` | A journey's stage, or a use case's actor step, needs a role the actor does not hold there. Roles change as features turn them: binding an operation that takes `acting<role=from>` of a feature that `turns from into to` |
| `layer_bypassed` | L1: a step binds a capability's operation, or an operation its feature does not have |
| `layer_inverted` | L3: a capability's operation calls a feature's operation, or a tool calls a feature's operation or a capability's |
| `tool_holds_capability` | L4: a tool has an injected parameter, or names a declared capability |
| `role_not_turned` | A feature that `turns from into to` has no operation that takes `acting<role=from>` and calls `turned_into(to)` |
| `alternatives_differ` | A step's alternatives are not exactly the failure cases (`fails x.y:` entries) of the operation it binds |
| `failure_undeclared` | A documented failure case is not a case of a type the function's `fails` names |
| `ranking_missing` | A domain without `importance`, or a journey or use case without `impact` and `frequency`, or a level that is not one of § 7.4's |
| `citation_unresolved` | A `cites:` names no citation or part of one |
| `scenario_untested` | No acceptance test claims a current use case's main flow (`covers use case u`) or one of its alternatives (`covers use case u > step.case`), a current journey (`covers journey j`), or a criterion of a current requirement (`covers requirement r > c`). A quality requirement's bounds are measured, not tested here |
| `claim_unresolved` | An acceptance test's `covers` names no such scenario of a current declaration |
| `role_forged` | An acceptance test is given (`acting.given(r)`) a role its scenario's actor does not start in: a use case's `by` roles, or a journey's; any other role is earned through the stages |
| `unresolved` | Any other name that does not resolve, or resolves to the wrong construct |

A domain's acceptance tests are `<domain>.test.y` beside its file (`flying.test.y` beside `flying.y`); they are tests of
the code, lowered by `y-compile` into a test module of their own, and the names they use are the code's. A route,
which `routes` gives and `route.py` checks, is a use case's bound operations in step order, each ending `ok`; for an
alternative, the steps up to the one that fails, which ends in the failure's case; for a journey, its stages' routes
in turn, a journey stage's included.

`P6`, `L3` and `L4` are about tools and code bodies; while an example declares no toolbox, or every body is `fail
not_implemented`, `check` says they were not checked. A toolbox's `includes:` names components (`component a.b.c`, a
file's or one inside a file) or areas (`area …`), which may be in several files. What a declaration uses, and what it
calls, is followed into the component that declares it: its own, or one it imports from.

## The zspace

`zspace` writes, under `.zazzcat-com/parts/`:

- the example's actors into the root `actor` document, as this repository keeps its actors (AGENTS.md), each with
  `x-y-domain`, `x-y-name` and `x-y-roles`;
- for each domain, at `<example>/domains/<path>`: `area` (with `x-y-journey-groups` and `x-y-stewards`),
  `user-journey`, `use-case`, `feature`, `requirements`, `quality-requirements`, `limitations` (from `cannot:`),
  `decisions`, and `plan` (each planned version with its gap, `x-y-gap`); and the domain's `glossary` and
  `references`, from its terminology and citations files;
- for each code component, at its file without `.y` (`<example>/y/src/shatterbelt/game/devices` for `game/devices.y`),
  so that the components of a folder have an area each: `capability` and `operation` (the features' operations and the
  declared capabilities' operations; tools and the program's entry are not operations), each written only when the
  component has some.

Every record's id is its declaration's path (`shatterbelt.standing.best_ten_kept`), which is its identity, and
journeys and use cases carry `x-y-ranking`, their weight per day (§ 7.4). A document under those areas that the run
did not write is removed.

## What it does not do yet

It checks one example at a time, and only what milestone M1 and part of M3 name: no terminology lints, no reach, no
`acting<role=…>` in the type checker. The proposal's syntax is
illustrative; this tool reads the forms `examples/shatterbelt` writes.
