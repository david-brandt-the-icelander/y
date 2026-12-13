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

All six steps are done: **the game flies as the browser game's rules say, every path of its code is tested, every
scenario of its purpose is accepted, and what it found is written up below.**

1. **Purpose first** (done). The domain files, the actors, the journeys, use cases, features and requirements of the
   slice, the planned rest, the terms, citations and stewards, and a code skeleton whose operations end in
   `fail not_implemented`. Pinned identities, and the zspace written from them (identities are paths now: see
   [what the component form changed](#what-the-component-form-changed)).
2. **The purpose in the toolchain** (done). [`y-parse`](../../tools/y-parse/) reads the purpose file kinds and the
   purpose declarations; [`y-purpose`](../../tools/y-purpose/) checks the purpose rules and writes the zspace (it also
   pinned identities, until paths became the identities).
   The stopgap scripts are gone.
3. **The slice's code** (done). The rules as the toolbox `belt_rules` in `float64`, the declared capabilities, the
   features' operations and `main`; `y-window` gains lines and keys held; a Cargo crate, lowered like the other
   examples. 182 tests, one for each path of the module.
4. **Acceptance tests** (done). A test for every use case's main flow and every alternative, a test along every
   journey, and at least one for every requirement criterion: 49 in all, in
   [`flying.test.y`](y/src/shatterbelt/flying.test.y) and [`standing.test.y`](y/src/shatterbelt/standing.test.y).
   `y-purpose` checks that every scenario is claimed and no role is forged; `tools/paths/route.py` checks that each
   use case and journey test takes its route.
5. **Widening through planned changes** (done). The six planned requirements landed one at a time, each its own
   commit, each gap counted down to zero by `y-purpose status`: blink, streaks, crystal rock, iron rock, pods and
   drones. 432 tests now: 339 for the 335 paths of the code, and 93 acceptance tests. Nothing in `flying` is planned
   any more.
6. **The findings** (done): what each step found is below, and
   [what the tracer bullet showed](#what-the-tracer-bullet-showed) sums it up. The questions for an owner are open
   records in the example's [`decisions`](../../.zazzcat-com/parts/examples/shatterbelt/decisions.json).

Since then the code, once one module of 2,650 lines with its 4,000 lines of tests, is fifteen components of one
folder, each with its tests beside it, so that it can be read a part at a time ([reading the code](#reading-the-code),
[what splitting it found](#what-splitting-the-code-found)), and Y's modules and facets became components
([what the component form changed](#what-the-component-form-changed)). Nothing it does changed: the same 432 tests
pass, and the same 335 paths are claimed.

The journeys [fly alone](y/src/shatterbelt/flying.y) and [beat my best](y/src/shatterbelt/standing.y) are current: a
ship that turns, thrusts, fires and blinks; stone, crystal and iron rock; waves; streaks; pods with rapid fire, spread
shot and a shield; drones and hunters; three ships, and the best ten kept on this computer. The public table and flying
with friends stay planned journeys, blocked by open decisions: a desktop program cannot sign in to icelander.net, and
Y's standard library has no socket. Drones fly straight across: the browser game's swerve, collide with rock, and
break rock with their shots, which no criterion asks for (see what step 5 found).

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
| [`y/src/shatterbelt/game/`](y/src/shatterbelt/game/) | 15 components, `component shatterbelt.game.*` | The code, one component per file, each with its tests beside it (`rocks.test.y` beside `rocks.y`): see [Reading the code](#reading-the-code) |
| [`y/src/shatterbelt/flying.test.y`](y/src/shatterbelt/flying.test.y), [`standing.test.y`](y/src/shatterbelt/standing.test.y) | acceptance tests | Each domain's scenarios: its use cases' main flows and alternatives, its journeys, its requirements' criteria (proposal § 12) |
| [`y/src/main.y`](y/src/main.y) | `component main` | The entry: makes the capabilities from the system's, the player an onlooker, and plays |
| `bare/`, `src/`, [`Cargo.toml`](Cargo.toml) | generated | What `y-compile` lowers the Y to, and the Rust `bare-rust weave` makes of it |

## Reading the code

The code is in [`y/src/shatterbelt/game/`](y/src/shatterbelt/game/), one component per file. Each imports only from the
components above it in this table, so it reads from the top down: the field, what a game holds, then the rules one part
at a time, then a step that runs them all, then the window, the flight and the session around them.

| Component | What it makes public | What it holds |
|---|---|---|
| [`space`](y/src/shatterbelt/game/space.y) | Everything: `field`, `vector` and its arithmetic, `wrapped` | The field, vectors and their arithmetic, and how the field wraps around |
| [`state`](y/src/shatterbelt/game/state.y) | Everything: the structures of a game, `summary`, `dice` and its rolls | Everything a game holds (ship, shots, rock, pods, drones, the game itself), what a game ended with, and the dice: every random number a game uses |
| [`piloting`](y/src/shatterbelt/game/piloting.y) | `handling`, `controls`, `steer`, `blink`, `fire`, `flown` | The controls; how the ship turns, thrusts and blinks; how it fires, and how shots fly |
| [`pods`](y/src/shatterbelt/game/pods.y) | `pods`, `drop_pod`, `new_pod`, `pods_on`, `collect_pods`, `wear_off` | How a pod is dropped, drifts, is collected and wears off |
| [`scoring`](y/src/shatterbelt/game/scoring.y) | `score_hit`, `award_ships`, `lives`, `new_ship`, `exposed`, `hurt`, `bring_back` | What hits are worth, streaks and extra ships; how the ship is hurt, lost and brought back |
| [`rocks`](y/src/shatterbelt/game/rocks.y) | `belt`, `drifted`, `shoot_rocks`, `piece`, `kind_of`, `ram_rocks`, `rock_kind` | How rock drifts, is hit, breaks into pieces, and rams the ship |
| [`drones`](y/src/shatterbelt/game/drones.y) | `drones`, `drone_wait`, `kind_of_drone`, `fly_drones`, `shoot_drones`, `ram_drones`, `zap_ship`, `drone_kind` | When drones come, how they fly, fire and are shot down, and what they do to the ship |
| [`waves`](y/src/shatterbelt/game/waves.y) | `clear_wave`, `start_wave_when_due` | When a wave is cleared, when the next comes, and the rock it brings |
| [`step`](y/src/shatterbelt/game/step.y) | `new_game`, `advance` | A new game, and `advance`: one step of 1/60 s, every rule above in order. Also the toolbox `belt_rules`, which includes every component above and `ranking` |
| [`ranking`](y/src/shatterbelt/game/ranking.y) | `kept_score`, `standing`, `placed` | The kept score, and where a score stands among the best ten |
| [`drawing`](y/src/shatterbelt/game/drawing.y) | `screen`, `pressed_go`, `draw_game`, `draw_title`, `draw_standing` | The screen and its colours, and drawing the field, the title screen and the scores |
| [`devices`](y/src/shatterbelt/game/devices.y) | Everything: `pacing`, `best_ten_error`, `cockpit`, `best_ten_store` | The declared capabilities: `cockpit` (the window, the clock and the right to wait) and `best_ten_store` |
| [`flight`](y/src/shatterbelt/game/flight.y) | `launch`, `fly`, `launched`, `flight_end` | The feature `solo_flight`'s operations: `launch` a game, and `fly` it to its end |
| [`scores`](y/src/shatterbelt/game/scores.y) | Everything: `show_best`, `keep_score` | The feature `best_ten`'s operations: `show_best` and `keep_score` |
| [`session`](y/src/shatterbelt/game/session.y) | `play` | The program's round: the title screen, a game, its score, until the window is closed |

Each file has a `public:` section first, then a `private:` one when it keeps anything to itself, and no component
inside it. To follow one step of a game, start at `advance` in `step.y`: each line calls a rule in one of the
components above it. To follow a whole game, start at `play` in `session.y`. A component's tests are in the file
beside it, named for what they
check; a test file copies the few helpers it uses (`flying()`, a game in wave 1), as Y has no way for test files to share
them.

The components lower to one Rust module, `src/game.rs`, and each component's tests to `src/game/<name>_tests.rs`:
y-compile reads a folder's components as one source, and checks their imports first
([y-compile](../../tools/y-compile/README.md#the-components-of-a-folder)).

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

The test `shatterbelt` in `tools/y-compile/tests/examples.rs` does both, runs the tests, checks with
`tools/paths/trace.py` that every path is claimed by one test and taken by it, and with `tools/paths/route.py` that
each acceptance test of a use case or a journey takes its route.

The zspace is written, never edited: change the `.y` files and run, from the repository root,

```bash
cd tools/y-purpose && cargo build --release && cd ../..
```

```bash
tools/y-purpose/target/release/y-purpose zspace examples/shatterbelt --repo .
```

```bash
python3 Meta/Agents/Zspace/check.py .zazzcat-com/zspace.json
```

`zspace` checks the purpose rules first and writes nothing if any is broken; `check`, `status` (each planned version's
gap) and `routes` only report. Each record's id is its declaration's path (`shatterbelt.standing.best_ten_kept`). The
test `the_committed_zspace_is_current` in `tools/y-purpose` fails when the zspace was not written again after a
change. The domains are under `.zazzcat-com/parts/examples/shatterbelt/domains/`, each code component's capabilities
and operations under `.zazzcat-com/parts/examples/shatterbelt/y/src/shatterbelt/game/<component>/` (for those that
have some: `devices`, `flight` and `scores`), and the actors in the root's `actor` document.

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
`fails` names; rankings; and citations. Its tests break each rule once
in a copy of this example and expect that rule's error; the example itself passes, and its zspace is what `zspace`
writes. It accepts the program's entry, which no rule places (see below), and says so.

The code is checked as every example's is: `y-compile` lowers it, `bare-rust` weaves it and checks its levels and
regions, the tests run, and every path of the code is claimed by exactly one test that takes it.

The purpose is held to the code by the acceptance tests, each claiming one scenario: `covers use case fly_a_game`,
`covers use case fly_a_game > play.closed`, `covers journey beat_my_best` or `covers requirement waves > first_wave`.
`y-purpose check` fails when a current scenario has no test (`scenario_untested`), when a claim names none
(`claim_unresolved`), or when a test is given a role its scenario does not start in (`role_forged`). `y-purpose
routes` gives each use case's and journey's route, the features' operations in order with how each must end, and
`route.py` runs the tests with those operations wrapped to record their calls, and fails when one is not taken. The
tests fake the window and its keys, the clock, the source of seeds, the store's medium and the right to wait; § 12
allows only some of these, and `check` lists the rest as accepted (see what step 4 found).

Step 1 was checked by Python stopgap scripts, now removed; step 2 kept every identity they pinned, until paths
became the identities.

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
- **A rename moves its members.** Renaming a requirement renames its criteria; `fix` carried their identities over
  with it, and retiring a declaration retired them. Retired identities stayed in the file, so none was reused. (`fix`
  and the identity files are gone: a path is the identity now.)
- **Rules that had to be read one way.** P7 is checked as: every structure, type and function is reached from a
  feature's operation or a declared capability, through the types they use. P8 is checked as: every module (now every
  component) is under a domain whose `stewards:` gives a steward for every topic any steward holds. A feature turns a
  role when an operation that takes `acting<role=from>` is bound, and the old role is then gone; a planned operation,
  not yet declared, is taken to turn it.
- **Documentation entries became looser.** `waiting on:` is a two-word entry, so the parser now takes any line of up
  to three lowercase words and `: ` for an entry. A summary such as `Shatterbelt: a ship …` already looked like one;
  `y-purpose` reads no entry from a declaration's first paragraph.
- **A code module's area was its folder**, as the stopgap had it; two code modules in one folder would share their
  capability and operation documents (each component now has an area of its own: see what splitting the code found).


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
- **The rules fit a toolbox well.** Nothing in `rules` or `ranking` held a capability, so `L4` holds by construction,
  and the game's randomness is a tool too: a Lehmer generator in the game's state, seeded once from the `random`
  capability at launch. That is also what the requirement "the same seed and the same keys give the same game" needs.
  `P6` and `L3` are checked now, and each is broken once in `y-purpose`'s tests.
- **A toolbox named facets, not a folder.** The compiler took one code module per program, so `belt_rules` included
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

## What step 4 found

- **The window was faked wrong, and the tests had accepted it.** The fake window took a key held over many frames as
  pressed in every frame; the real one reports a press once. A journey test that held Space from the title to the end
  of a game never saw the scores screen, which a player holding Space would. Fixed in `y-window`: a fake key is
  pressed in the frame it goes down. Two of the module's tests, and the journey tests, now let go of Space and press
  it again, as a player does. The code tests had all passed with the wrong fake: only a test that follows a person
  through the screens noticed.
- **A compiler bug the code tests never reached.** `frame(keys: keys)` lowered to a frame with no keys when the keys
  were a variable rather than a list written out, so every frame of a helper was empty. Fixed. And an `acting` value
  can now say its role (`pilot.role()`), so a test can check that `launch` makes a pilot.
- **What § 12 forbids, the tests needed.** Only `clock`, `random` and outside systems may be faked, and every store
  and declared capability must be real. The tests fake the window and keyboard (the player's touchpoint, which no
  actor stands for), the store under `best_ten_store` (`keep.unwritable` needs one whose saves fail), and `forever`.
  `y-purpose` lists them as accepted, for the open decision `faking-at-the-touchpoint`.
- **A journey is tested through the session.** A test's `when:` makes one call, and the journey's stages are several
  use cases, so a journey test needs code that strings them together: `one_game` for *fly alone*, `one_round` for
  *beat my best*. That is the touchpoint code the chain has no place for (open decision `code-at-the-touchpoint`),
  and it calls more than the route: `one_game` also keeps the score. A route is checked as a subsequence of the calls,
  as § 12's rules allow.
- **Criteria are tested by setting the game up by hand.** A rule such as "a medium rock breaks into two small ones"
  needs a medium rock with a shot on it; reaching that by flying from a seed would depend on every other rule. So
  each criterion's test builds a game in `given:` (a rock here, a shot there) and flies it through the fake window, a
  step a frame, until the window closes; `then:` reads the game. The tests go through `fly`, the feature's operation,
  but their state is made by the test, which § 12 does not discuss.
- **One criterion is about the code's form, and no test can cover it.** `replayable > portable_arithmetic` says the
  rules use only the operations every machine computes alike, and only the game's own generator. Its test pins the
  generator to Park and Miller's minimal standard (multiplier 48,271, the 1993 revision: the requirement's wording
  did not say which); the arithmetic half needs a lint over the toolbox. `same_seed_same_game` is tested by flying a
  game through the window and stepping the same seed and keys with the rules alone: the two must be equal.
- **A quality requirement is measured by nothing.** `steady_steps` (each step within 4 ms) has bounds, not criteria;
  `check` now says it was not checked.
- **The route needs the failure's case at run time.** `route.py` wraps each feature operation in the woven Rust and
  records how it ended, taking the case's name from the Rust enum's variant. It works because the lowering keeps the
  names; a runner built into the language would know them from the Y.
- **The use case that step 3 changed is now held.** The alternatives of `keep_a_best_score` are tested for the failure
  each gives back. What the pilot is then shown (the score alone, and why) is drawn by the session, outside the use
  case's bound operation, so only the module's tests see it.

## What step 5 found

Landing a planned requirement was the easy part of the chain: take `planned` off the requirement, write the code, a
test for each new path and one for each criterion, and `y-purpose status` shows the gap at zero; the criteria kept the
identities they had while planned. When the last planned requirement of `flying` landed, the domain's plan document
left the zspace without anyone asking. The rest of what step 5 found is about the rules, the tests and the toolchain.

- **Every rule that rolls the dice changed the recorded game** (open decision `rules-and-replays`). The test that
  flies a whole game from seed 7 scored 315 before crystal, 340 after it (each wave rock now rolls for its material),
  and 1,780 over 244 frames rather than 200 after drones (each wave now rolls for its drone's wait, which moves every
  later roll on by one). Blink, streaks and pods roll nothing new, or roll only when crystal breaks, and left it
  alone. So a replay is a replay of one version of the rules: `replayable > same_seed_same_game` holds within a
  version, and the planned public table, which would check a game by replaying it, needs the version in the record.
- **The criteria said less than the reference does** (open decision `criteria-and-the-reference`). Every criterion is
  tested and passes, and the game still differs from the browser game wherever the criteria are silent: drones there
  swerve up and down, collide with rock and break rock with their shots; two shots that reach an iron rock in the same
  step are two hits there and one here, since "takes two hits" did not say. The criteria were written from the
  browser game's how-to-play text, not from its engine. Matching a reference needs either criteria as complete as the
  engine, or a test that flies both from the same seed.
- **The path gate shaped the code.** A timer in seconds compared with `<= 0.0` has an `eq` path and a `lt` path the
  enumerator thinks reachable, so the blink's recharge, the streak's window and the pods' lives are counts of steps
  (`uint32`), which it knows cannot go below zero; the requirement says 3 s and the code says 180 steps. `hits_left >
  1` had an impossible path for 0 hits, and `hits_left < 2` one for more than 2, so both became `max` or `min` and a
  comparison with zero. A pod's field first called `left` gave an impossible path that renaming it `steps_left`
  removed: the enumerator seems to take a field's type from its name, and a shot's `left` is a `float64`. One more
  condition in `crash`'s `if` added three paths, so it moved into a function, `exposed`. None of this made the code
  worse to read, but each change was made for the tool, not the reader.
- **Y's compiler let through what only rustc refused.** A structure literal missing the new field `made_of`; a
  parameter named `gun` that hid the constants `gun`, and one named `ship` that hid the structure; `game.pods.push(
  new_pod(mutable game, at))`, which takes `game` mutably twice in one statement; a count added to a `uint32`; and a
  test's `mutable x = 40.0` compared with `1200.0`, whose literal became a decimal. Each was fixed in the Y, and each
  is a check Y's own checker could make. The lowering of `to_float64` from a `uint32`, which step 3 added as
  `f64::from`, failed `bare-rust`'s level check, which cannot place a primitive's trait function in the standard
  library: it now lowers to a cast.
- **Criteria about chance are tested by sampling.** "About one rock in six is crystal", "a fifth of the drones in wave
  3 are hunters" and "22% of broken crystal leaves a pod" are tested over 200 to 1,400 rolls, with bounds about three
  standard deviations wide. A first try with 140 rolls from seed 7 got 30% crystal: the first rolls after a small seed
  are low. A criterion's number is an expectation, and its test needs a sample and a tolerance the criterion does not
  give.
- **Y has no trigonometry.** The ship turns by a step's cosine and sine, given as constants; spread shot turns by 0.2
  radians the same way; a hunter's miss, an angle in the browser game, is the tangent of one here, which spreads its
  shots a little differently.
- **The fake window had to see colour.** "Drawn blue" and "drawn rust with a crack" needed the fake to record the
  colour of what is drawn (`drawn_in`); it now does. A test can now say what a player sees in the colours, but still
  not where.
- **More criteria needed the game set up by hand**: an iron rock with one hit left, a gun with rapid fire for 600
  steps, a ship nothing can hurt for 100 s while a drone crosses. As in step 4, § 12 does not say whether that is
  allowed.

## What the tracer bullet showed

Shatterbelt is the first program to declare its whole purpose in Y, check it, project it into the zspace, and hold it to
the code with tests. The chain worked: two journeys, four use cases, two features, two capabilities, thirteen
requirements with their criteria and a quality requirement are current; two journeys, four use cases and two features
are planned, with their gaps counted; and every link from a journey's stage down to a path of the code is checked by a
tool. What it showed, for the proposal:

1. **The purpose is checkable, and checking it caught real errors.** Wrong returns (step 2), a use case the code had
   quietly changed (step 3), and a fake that hid a screen from every test but the journey's (step 4) were all found
   by the chain's checks, not by reading.
2. **The chain has no place for the code at the touchpoint.** `main`, the round of screens that strings use cases
   together, and the devices a player touches belong to no feature, capability or toolbox, and they are what the
   journey tests drive and fake (`code-at-the-touchpoint`, `faking-at-the-touchpoint`).
3. **Roles fit a server better than a desktop.** Nothing establishes the first role, nothing returns a pilot to an
   onlooker, and at run time a role is a token nothing reads (`starting-role`, `returning-to-a-role`).
4. **The rules of a game are requirements, not features**, and live in a toolbox, which fits the layer rules well.
   Their criteria are the specification; where they are silent, the program may differ from its reference
   (`criteria-and-the-reference`), and a rule that rolls dice changes every recorded game (`rules-and-replays`).
5. **The projection needs more than the declarations say**: journey groups, stewards and planned capabilities have no
   place in the zspace standard, and some facts are documentation entries the proposal does not name
   (`journey-groups-in-the-standard`, `stewards-in-the-zspace`, `planned-capabilities`, `entries-the-projection-reads`).
6. **The toolchain checks less than the language promises.** The compiler left five kinds of error to rustc (step 5),
   and two lowering bugs (step 3) and one (step 4) were caught only by tests. The path gate works, at the cost of a test
   for every path, 335 here, and of code shaped to what the enumerator can prove; the capabilities' own code is
   outside it (`capability-code-and-the-path-gate`).
7. **Rankings are guesses** without usage data (`rankings`).

## What splitting the code found

The code was one module, `shatterbelt.game`, because the compiler took one module per program. It is now fifteen
components, `shatterbelt.game.space` to `shatterbelt.game.session`, which y-compile reads together and checks the
imports of. Moving the declarations changed none of them, but the split showed (written when Y had modules and facets;
what the component form changed is in the next section):

1. **One structure holding everything decides the layers.** Most rules take `mutable game`, and `game` holds the ship,
   the rock, the pods and the drones; so every structure a game holds is in `state`, below the rules, and every rule
   that changes a game is in a module above it. A topic cannot keep its types and its rules together, and the dice
   cannot sit with the geometry, as they roll on the game's own state. Y's rule against import cycles is what forces
   this, and it gives a reading order: each module imports only from those before it in the table above.
2. **Lowering the modules together is the prototype's, and costs checks.** y-compile reads a folder's modules as one
   source and writes one Rust module, as it could already lower one module's facets; so it checks first what Y would:
   each import used and from a public facet (now: under a `public:` section), every use imported, no cycle. One Rust
   module also asks what Y does not: that no name or facet (now: component inside a file) is declared twice among the
   modules.
3. **Structures' fields are not private yet.** Y keeps a structure's fields private to its module unless the structure
   declares them in a public facet of its own (Y § 3.1; now a `public:` section of its fields, § 3.2); every rule
   module reads `game`'s fields, so under that rule each structure in `state` would need one. The toolchain does not
   check field privacy, so the structures were left as they were. A note for when it does.
4. **The path enumerator depended on reading order.** It typed a field read by the field's name, the first it met:
   `left` was a `float64` while `shot` came before `controls`, and a boolean once `piloting.y` was read first, which
   dropped two of `flown`'s paths. Both enumerators now type `x.f` by the structure `x` is, when they know it, a
   structure's constructor included.
5. **Paths stuttered.** A facet in a module of the same name gave `shatterbelt.game.flight.flight.launch`, which the
   purpose files named; and the toolbox `belt_rules` included fourteen facets of ten modules, where including the
   folder would say what is meant.
6. **Identities could not move between modules.** `y-purpose fix` carried an identity over a rename within a module
   (`--renamed`), not a move to another; the lines were moved to each module's `.identities` by hand, and the facet
   `rules`, which was gone, was kept retired in `step.identities` so that its identity was never reused.
7. **Test files cannot share helpers.** Each test file belongs to its module, and Y has nothing a test file can import
   from another; so a helper such as `flying()`, a game in wave 1, is copied into each test file that uses it. A test
   file may import from modules above its own (the rock's tests start games with `new_game`, from `step`), so its
   imports are not part of the cycle check.
8. **Two checks looked only inside one module.** y-purpose's `L3` saw a call to a feature's operation only within the
   caller's module, and its zspace gave every code module of a folder the same area, so the last written replaced the
   others' documents. Both now follow the module a name comes from, and each code module has an area of its own.

## What the component form changed

Y's modules and facets became components (proposal § 3.1, § 3.2): each file opens with its documentation and
`component shatterbelt.game.rocks`, imports are one `import:` tree, and what other components may use is under a
`public:` section. Each file of `game/` was flattened: its facets' declarations now sit at the file's own level, under
`public:` and `private:`, with no component inside it. Nothing the game does changed. What it showed:

1. **The stutter is gone.** A declaration's path is its component's and its own name: `launch` is
   `shatterbelt.game.flight.launch`, and the purpose files name it so. The toolbox `belt_rules` includes ten
   components, `component shatterbelt.game.space` to `component shatterbelt.game.ranking`, one per file.
2. **Identities are paths.** The `.identities` files and `y-purpose fix` are gone: a declaration's path is its identity
   (proposal `behaviour-in-the-language.md` § 2.2), and the zspace's record ids are those paths
   (`shatterbelt.standing.best_ten_kept`). Finding 6 above no longer arises: a move changes the path, and the zspace,
   written again, names the new one.
3. **Public means used, and a public signature names only public declarations.** With a facet's whole content no
   longer public at once, each declaration had to be placed. Several types had to go under `public:` because a
   public declaration's signature names them, whether or not another component names them itself: `drone_kind`
   (`kind_of_drone`'s result), `rock_kind` (`kind_of`'s), and `launched` and `flight_end` (what `launch` returns and
   how `fly` fails). A public declaration whose signature named a private one would be an error, and they count as used
   because the signatures of used declarations name them.

