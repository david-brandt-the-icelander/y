# Shatterbelt, in Y with its purpose

The rock shooter from the browser games (turn, thrust, shoot, and the screen wraps), written in Y as a desktop game,
with its purpose declared as [`proposal/behaviour-in-the-language.md`](../../proposal/behaviour-in-the-language.md)
proposes: domains, actors and their roles, journeys and journey groups, use cases, features, capabilities,
requirements, planned versions and decisions. It is a tracer bullet: the first program that tries the purpose chain
end to end, to see how it turns out and what the proposal, the zspace standard and the toolchain need because of it.

The browser game in the retro-games repository is the reference for every rule and number, cited by version in
[`references.y`](y/src/shatterbelt/references.y). It is an original game by the same owner, so its rules and words are
used as they are.

## Where it stands

Step 3 of 6: **the slice is playable, and every path of its code is tested.**

1. **Purpose first** (done). The domain modules, the actors, the journeys, use cases, features and requirements of the
   slice, the planned rest, the terms, citations and stewards, and a code skeleton whose operations end in
   `fail not_implemented`. Pinned identities, and the zspace written from them.
2. **The purpose in the toolchain** (done). [`y-parse`](../../tools/y-parse/) reads the module kinds and the purpose
   declarations; [`y-purpose`](../../tools/y-purpose/) pins identities, checks the purpose rules and writes the zspace.
   The stopgap scripts are gone.
3. **The slice's code** (done). The rules as the toolbox `belt_rules` in `float64`, the declared capabilities, the
   features' operations and `main`; `y-window` gains lines and keys held; a Cargo crate, lowered like the other
   examples. 182 tests, one for each path of the module.
4. **Acceptance tests.** A scenario for every use case's main flow and every alternative, a test along every journey,
   and one for every requirement criterion, with the route checked.
5. **Widening through planned changes.** The planned requirements land one at a time, each gap counted down to zero.
6. **The findings,** written up for the proposal.

The slice is the journeys [fly alone](y/src/shatterbelt/flying.y) and [beat my best](y/src/shatterbelt/standing.y):
one ship, stone rock, waves, three ships and the best ten kept on this computer. Crystal and iron rock, pods, drones,
blink and streaks are planned requirements. The public table and flying with friends are planned journeys, blocked by
open decisions: a desktop program cannot sign in to icelander.net, and Y's standard library has no socket.

## Files

| File | Kind | Holds |
|---|---|---|
| [`y/src/shatterbelt.y`](y/src/shatterbelt.y) | `domain shatterbelt` | The system: actors and roles, journey groups, outside systems and what they cannot do, the open decision on rankings |
| [`y/src/shatterbelt/flying.y`](y/src/shatterbelt/flying.y) | `domain shatterbelt.flying` | The journey *fly alone*, its use cases, the feature `solo_flight`, the rules as requirements (and the planned ones), a quality requirement |
| [`y/src/shatterbelt/standing.y`](y/src/shatterbelt/standing.y) | `domain shatterbelt.standing` | The journey *beat my best*, the best ten; the public table, planned and blocked |
| [`y/src/shatterbelt/together.y`](y/src/shatterbelt/together.y) | `planned domain shatterbelt.together` | Flying with friends, planned and blocked |
| [`y/src/shatterbelt/terms.y`](y/src/shatterbelt/terms.y) | `terminology` | The game's terms |
| [`y/src/shatterbelt/references.y`](y/src/shatterbelt/references.y) | `citations` | The browser game's README and its tuning numbers, by version |
| [`y/src/shatterbelt/stewards.y`](y/src/shatterbelt/stewards.y) | `stewards` | Who answers for meaning, and who for code; one review rule |
| [`y/src/shatterbelt/game.y`](y/src/shatterbelt/game.y) | `module shatterbelt.game` | The code: the toolbox `belt_rules` (the facets `rules` and `ranking`), the declared capabilities `cockpit` and `best_ten_store` (facet `devices`) and what the cockpit draws (`drawing`), the features' operations (`flight`, `scores`), and the program's round of title, game and scores (`session`) |
| [`y/src/shatterbelt/game.test.y`](y/src/shatterbelt/game.test.y) | tests | A test for each path of `game.y` |
| [`y/src/main.y`](y/src/main.y) | `module main` | The entry: makes the capabilities from the system's, the player an onlooker, and plays |
| `bare/`, `src/`, [`Cargo.toml`](Cargo.toml) | generated | What `y-compile` lowers the Y to, and the Rust `bare-rust weave` makes of it |
| `y/src/**/*.identities` | generated | The pinned identities, one line per declaration (proposal § 2.2), written by `y-purpose fix` |

To play, from this folder (on Linux, Macroquad needs `libx11-dev`, `libxi-dev` and `libgl1-mesa-dev`):

```bash
cargo run --release
```

Space or Enter launches a game; Left and Right, or A and D, turn; Up or W thrusts; Space fires. The best ten are kept
in `shatterbelt-best-ten.store`, in the folder it is run from.

The Rust is generated, never edited. After changing the Y, lower and weave it again, from the repository root, and
copy the results over `bare/` and `src/`:

```bash
tools/y-compile/target/release/y-compile examples/shatterbelt --out examples/.y-compile/shatterbelt/bare
```

```bash
tools/bare-rust/target/release/bare-rust weave examples/.y-compile/shatterbelt/bare --out examples/.y-compile-shatterbelt --crate examples/shatterbelt
```

The test `shatterbelt` in `tools/y-compile/tests/examples.rs` does both, runs the tests, and checks with
`tools/paths/trace.py` that every path is claimed by one test and taken by it.

The zspace is written, never edited: change the `.y` files and run, from the repository root,

```bash
cd tools/y-purpose && cargo build --release && cd ../..
```

```bash
tools/y-purpose/target/release/y-purpose fix examples/shatterbelt
```

```bash
tools/y-purpose/target/release/y-purpose zspace examples/shatterbelt --repo .
```

```bash
python3 Meta/Agents/Zspace/check.py .zazzcat-com/zspace.json
```

`fix` pins identities (a rename needs `--renamed old=new`, a removal `--retire name`), and `zspace` checks the purpose
rules first and writes nothing if any is broken; `check` and `status` (each planned version's gap) only report. The
test `the_committed_zspace_is_current` in `tools/y-purpose` fails when the zspace was not written again after a
change. The domains are
under `.zazzcat-com/parts/examples/shatterbelt/domains/`, the code module's capabilities and operations under
`.zazzcat-com/parts/examples/shatterbelt/y/src/shatterbelt/`, and the actors in the root's `actor` document.

## The purpose at a glance

```text
domain shatterbelt                         actors: player (onlooker, pilot), visitor, scores_service, games_hub
├─ journey group playing                   fly_alone, beat_my_best (planned: + climb_the_table, fly_with_friends)
├─ domain flying            core
│   └─ journey fly_alone by player.onlooker
│       ├─ launch ─ use case launch_a_game ─ feature solo_flight.launch   (turns onlooker into pilot)
│       └─ fly    ─ use case fly_a_game    ─ feature solo_flight.fly      ─ capability cockpit
├─ domain standing          supporting
│   └─ journey beat_my_best by player.onlooker
│       ├─ look   ─ use case look_up_the_best_ten ─ feature best_ten.show_best  ─ capability best_ten_store
│       ├─ fly    ─ runs the journey fly_alone
│       └─ keep   ─ use case keep_a_best_score    ─ feature best_ten.keep_score ─ capability best_ten_store
└─ planned domain together  (blocked: match_transport)
```

## How it is checked

`y-purpose check` (see [its README](../../tools/y-purpose/README.md)) checks every reference; P1 to P10; the roles of
every journey and use case in order (Y0910), and that a feature which turns one role into another does it in its code
(`role_not_turned`); L1 (`layer_bypassed`), L3 (`layer_inverted`) and L4 (`tool_holds_capability`); that each system
step's alternatives cover exactly the failure cases its operation documents, and that those are cases of the type its
`fails` names; rankings; citations; and that every declaration has a pinned identity. Its tests break each rule once
in a copy of this example and expect that rule's error; the example itself passes, and its zspace is what `zspace`
writes. It accepts the program's entry, which no rule places (see below), and says so.

The code is checked as every example's is: `y-compile` lowers it, `bare-rust` weaves it and checks its levels and
regions, the tests run, and every path of `game.y` is claimed by exactly one test that takes it.

Step 1 was checked by Python stopgap scripts, now removed; step 2 kept every identity they pinned.

## What step 1 found

Each question that needs an owner's answer is an open record in the example's
[`decisions`](../../.zazzcat-com/parts/examples/shatterbelt/decisions.json):

- **Journey groups have no place in the standard.** § 16.1's group as a user-journey record without stages fails the
  schema, and the domain that declares the groups has no journey of its own. Projected as `x-y-journey-groups`.
- **Actors:** the proposal puts them in their domain's area; this repository keeps them all at the root. Followed the
  repository.
- **Planned capabilities** contradict "code is never planned": a planned feature cannot name a capability that exists.
- **There is no way back to a role.** A pilot whose game is over is an onlooker again, which no feature can express.
- **Nothing establishes the starting role** of a journey in a program without a server's sign-in.
- **A use case open to anyone** must list every role of every actor.
- **Stewards** project into a `teams` kind the standard does not have.

And what is not a question, but worth knowing. From step 1:

- **The game's rules are requirements, not features.** Every rule runs inside one operation, `fly`, so there is one
  feature, `solo_flight`, and the rules are requirements with named criteria that it realises. The engine will be a
  toolbox: it holds no capability.
- **A use case's step may last a whole game.** `fly_a_game`'s step `play` binds `solo_flight.fly`, which loops for
  minutes; the use case sees one call and how it ended. Pause, which would resume the game, is left out: an
  alternative ends its use case.
- **A stage that runs a journey takes that journey's outcome.** The planned *climb the table* needs a game from the
  scores service's seed, so it cannot reuse *fly alone* as it is; its gap says so.
- **Rankings are guesses.** There is no usage data for a desktop example; the open decision `rankings` waits on the
  steward for meaning.

## What step 2 found

- **The stopgap let through code that Y refuses.** `launch` and `keep_score` returned two values (`returns started,
  pilot`); a Y function returns one named value. The real parser refused it, and each now returns a structure
  (`launched`, `standing`). A purpose checker that does not parse the code checks less than it seems to.
- **The projection needs facts the declarations do not hold.** The stopgap wrote some text by hand: where a person
  reaches the system, the top domain's boundaries, which operations change something, what else a planned version
  needs. They are now documentation entries the toolchain reads (`reach:`, `boundaries:`, `changes:`, `needs:`). The
  proposal does not name them; it should say which entries the projection reads, or give them a syntax.
- **Command or query is not in the code.** The zspace wants each operation to be one or the other. A `mutable`
  parameter, or turning a role, says command; otherwise only `changes:` does: `keep_score` writes the best ten
  through a capability, which its signature does not show.
- **A rename moves its members.** Renaming a requirement renames its criteria; `fix` carries their identities over
  with it, and retiring a declaration retires them. Retired identities stay in the file, so none is reused.
- **Rules that had to be read one way.** P7 is checked as: every structure, type and function is reached from a
  feature's operation or a declared capability, through the types they use. P8 is checked as: every module is under a
  domain whose `stewards:` gives a steward for every topic any steward holds. A feature turns a role when an operation
  that takes `acting<role=from>` is bound, and the old role is then gone; a planned operation, not yet declared, is
  taken to turn it.
- **Documentation entries became looser.** `waiting on:` is a two-word entry, so the parser now takes any line of up
  to three lowercase words and `: ` for an entry. A summary such as `Shatterbelt: a ship …` already looked like one;
  `y-purpose` reads no entry from a declaration's first paragraph.
- **A code module's area is its folder**, as the stopgap had it; two code modules in one folder would share their
  capability and operation documents.


## What step 3 found

- **A test caught a compiler bug that would have stopped the game.** `16667us`, the step time, was lowered as 16,667
  *milliseconds*: the game would have stepped once every 16.7 seconds. Only a test that fed `catch_up` an exact time
  saw it. Fixed (`us` and `ns` lower to `Duration::from_micros` and `from_nanos`). The compiler also dropped the lines
  of a fake store given by a function call rather than a list written out; fixed.
- **The program's entry has no place in the chain** (open decision `code-at-the-touchpoint`). `main`, and the round of title screen, game and scores that
  strings the use cases together at the touchpoint (`session`), belong to no feature, capability or toolbox: P7 has
  no answer for 8 declarations. `y-purpose` accepts what only `main` reaches and lists it. The session holds the
  cockpit and calls its `title` and `after` itself, which L2 reserves for the features and capabilities that declare
  it. The proposal needs a construct for the code at a touchpoint, or should say that it belongs to the use cases it
  drives.
- **The capability's code is invisible to the path gate** (open decision `capability-code-and-the-path-gate`). The paths tool walks functions; `title`, `after`, `read` and
  `write`, the operations of declared capabilities, have no paths and need no test. The code with effects is the code
  least tested.
- **The rules fit a toolbox well.** Nothing in `rules` or `ranking` holds a capability, so `L4` holds by construction,
  and the game's randomness is a tool too: a Lehmer generator in the game's state, seeded once from the `random`
  capability at launch. That is also what the requirement "the same seed and the same keys give the same game" needs.
  `P6` and `L3` are checked now, and each is broken once in `y-purpose`'s tests.
- **A toolbox names facets, not a folder.** The compiler takes one code module per program, so `belt_rules` includes
  `facet shatterbelt.game.rules` and `facet shatterbelt.game.ranking`, where the proposal's example includes an area.
- **Roles are carried but never read.** The `onlooker` and `pilot` parameters exist so that only a player in the role
  can call the operation; no body reads them, and Rust warns that they are unused. At run time an `acting` value is a
  plain token: `turned_into` does not use up the old role, so "the old role is gone" is a compile-time reading only.
- **Answers the code had to invent.** The starting role is `system.acting(player.onlooker)` in `main`, its first option,
  taken provisionally for the open decision `starting-role`. A declared capability is made with its fields
  named, `cockpit(window: …, clock: …, forever: …)`; the proposal does not say how one is made.
- **The code changed a use case.** The alternatives of `keep_a_best_score` had promised that an unreadable best ten
  would keep the score as the only one, and an unwritable one would still show it in its place. Keeping the code
  simple made both "the score is shown alone, and the pilot is told why". Nothing linked the two: `y-purpose` checks
  that the alternatives match the failure cases, not what happens in them. Step 4's acceptance tests are what can.
- **The path gate is a lot of tests.** 182 paths, 182 tests. Most are unit tests of the toolbox, which is where the
  branching is; the session's tests fly whole games in a fake window.
- **Smaller frictions.** An `if` needs an `else` with a body, so loops use `continue` and early `return`. A test's
  `when:` holds one call, so reading the store afterwards goes in `then:`. The layout lint takes each field of a
  capability's documentation for a role of its own, and wants blank lines between them. The zspace listed every
  function as an operation; it now lists only features' and capabilities' operations.
