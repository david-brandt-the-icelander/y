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

Step 1 of 6: **the purpose is declared, and nothing builds.**

1. **Purpose first** (done). The domain modules, the actors, the journeys, use cases, features and requirements of the
   slice, the planned rest, the terms, citations and stewards, and a code skeleton whose operations end in
   `fail not_implemented`. Pinned identities, and the zspace written from them.
2. **The purpose in the toolchain.** `y-parse` reads the module kinds and the purpose declarations, the toolchain pins
   identities, checks the purpose rules (P1–P10, roles in order, alternatives, layers) and writes the zspace. The
   stopgap scripts go.
3. **The slice's code.** The rules as the toolbox `belt_rules` in `float64`, the declared capabilities, the features'
   operations and `main`; `y-window` gains lines and keys held; a Cargo crate, lowered like the other examples.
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
| [`y/src/shatterbelt/game.y`](y/src/shatterbelt/game.y) | `module shatterbelt.game` | The code skeleton: the declared capabilities `cockpit` and `best_ten_store`, and the features' operations, each ending in `fail not_implemented` |
| `y/src/**/*.identities` | generated | The pinned identities, one line per declaration (proposal § 2.2) |
| [`stopgap/`](stopgap/) | Python | Until step 2: reads the modules, pins identities, checks the purpose rules, writes the zspace |

The zspace is written, never edited: change the `.y` files and run, from this folder,

```bash
cd stopgap && python3 identities.py .. && python3 check.py .. && python3 project.py ../../..
```

and then `python3 Meta/Agents/Zspace/check.py .zazzcat-com/zspace.json` from the repository root. The domains are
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

## How step 1 was checked

`stopgap/check.py` checks what can be checked before the toolchain can: every reference resolves; P1 to P5 and P10;
the roles of every journey in order (the proposal's error Y0910); that use-case steps bind only features' operations
(L1); and that each system step's alternatives cover exactly the failure set its operation declares. It was run against
copies broken on purpose (stages swapped, an alternative removed, an operation renamed, a planned journey in a current
group) and reported each. The zspace checker passes. Nothing else is checked yet: the code does not compile, the
purpose rules P6 to P9 need code to check, and no test exists.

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

And what is not a question, but worth knowing:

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
