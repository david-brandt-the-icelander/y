# Hangman, from Y to Rust

The old pencil-and-paper game, written in Y, lowered to bare Rust plus its constraint files, and woven into Rust that
builds, runs and passes its tests.

One step was done by hand: the lowering from Y to bare Rust. It follows the rules in the table below, as a compiler
would. The other steps are the real tools. The Y compiler, [`../../tools/y-compile`](../../tools/y-compile/), now
does that step by the same rules; the hand lowering stays the reference.

```
y/src/*.y  ──lowering (by hand)──▶  bare/src/*.brs + bare/src/*.constraints.json + bare/y-facts.json
                                     ──bare-rust weave (cargo)──▶  src/*.rs  ──cargo──▶  the game
```

## Playing it

```
cargo run          # in this folder
cargo test         # the lowered Y tests, and the check of the one `compile`
```

A game shows the gallows, the word with the unknown letters as underscores, and the misses so far, then asks for a
letter. Six misses hang the man.

## Files

| Stage | Files | Lines | Written by |
|---|---|---|---|
| Y source | `y/src/hangman.y`, `y/src/hangman.test.y`, `y/src/main.y` | 357, 694, 23 | hand |
| Bare bodies | `bare/src/hangman.brs`, `bare/src/hangman/tests.brs`, `bare/src/main.brs`, `bare/src/lib.brs` | 368, 571, 48, 3 | hand, as the Y compiler would lower the source |
| Constraint files | `bare/src/*.constraints.json` (95 subjects, 30 clauses) | 742 | the same, then `bare-rust libfmt` for the canonical form |
| Y facts | `bare/y-facts.json` | 1017 | the same |
| Rust | `src/hangman.rs`, `src/hangman/tests.rs`, `src/main.rs`, `src/lib.rs` | 368, 571, 48, 3 | `bare-rust weave` |
| Y runtime | `../y-runtime/src/lib.rs` | 506 | hand: a small stand-in for the runtime that lowered code calls |
| Y standard types | `../y-string/src/lib.rs`, `../y-collections/src/lib.rs` | — | hand: the native `string`, `rune`, `list` and `set` |

The Y package has two components. `hangman` holds the game, and `main` is the entry point. They lower to one Rust package:
a library crate with the module `hangman`, and a binary crate whose `main` calls it.

## How each Y construct is lowered

| Y | Bare body | Constraint file or `y-facts.json` | Rust |
|---|---|---|---|
| `function f(x, mutable y) returns r fails e`, with `x: …, as t.` and `r: …, as u.` in the documentation above | `fn f(x, y)` | a `function` subject: `params` with the types from the documentation, `result` with `fails` | `fn f(x: &T, y: &mut Y) -> Result<U, E>` |
| `x`, read only (Y's default) | the name | `type` `ref<target_type=t>`, `access` read/readers | `&T`, a shared borrow |
| `x` that the function keeps (`new_game(word)`) | the name | `type` `t` | `T` by value; the caller's last use moves it, and any other use is a copy |
| `mutable x` in the signature, and `mutable x` at the call | the name; `&mut x` at the call | `type` `ref<target_type=t>`, `access` write/exclusive | `&mut T` |
| A copy the compiler had to make (`new_game(words[chosen])`, where `words` is still read) | `.clone()`, marked `// y: a copy` | `y-facts.json` `copies` | the same |
| `return answer = value`, `fail guess_error.empty`, `or fail` | `return Ok(value)` or the last expression, `return Err(E::Case { .. })`, `?` | `result.fails` | the same |
| `or fail` converting through the one case that carries the failure | `?` | an `impl From` subject | `impl From<ConsoleError> for PlayError` |
| A component inside the file, in a section: under `public:`, `component setup:` makes its members visible to other components, and its name is part of their paths (`hangman.setup.parse_word_list`); under `private:`, the components `rounds` and `display`, and `shown_rune` and `part` at the file's own level, stay private to `hangman` | a module `mod setup { use super::*; … }`, so the Rust path keeps the component too; the parent imports the components it uses, `use self::{display::*, rounds::*, setup::*};`, so the members reach one another by their own names, as in Y | a `module` subject per component, and `visible` on each member; `y-facts.json` `components`: each component, its path, its visibility and its members | `pub mod setup`; members `pub`, helpers private to `hangman`, which its component modules can call. The hand lowering has `pub mod rounds` and `pub mod display`; y-compile lowers a private component as a private `mod`, its members `pub(crate)` |
| An `import:` tree: `hangman:`, and under it the leaves `console_play: play, play_error` and `setup: game_rules, parse_word_list` | `use hangman_example::hangman::setup::Word;` and so on | — | the same |
| `lower_snake_case` type and case names (`guess_error`, `guess_error.not_one_letter`) | `GuessError`, `NotOneLetter`: the lowering's one renaming, to Rust's casing | Rust names | the same |
| A constant group, `constants game_rules:` with `allowed_misses is count<unit_type=rune> = 6` | a module `game_rules` holding `const ALLOWED_MISSES = 6;`; uses are `game_rules::ALLOWED_MISSES` | a `module` subject and its `const` subjects | the same |
| `type word is string:` with the block `where letters_only = value.matches(pattern"^[a-z]*$") and long_enough = ...` | `struct Word(_)` and a constructor that checks each constraint in order | two `invariant` clauses, with status `lifted` by the constructor | a newtype with `Word::new(..) -> Result<Word, ConstraintViolation>` |
| `structure` with fields `word is word`, private to the component: `pub(super)` from the component's Rust module; a constant group used as a closed type (`outcome`, `verdict` and the failures `word_list_error`, `guess_error`: named values with no order, so not enumerations); a `type` with `case`s that carry data (`play_error`, `case console(error is console_error)`) | `struct`; `enum` with unit variants; `enum` with named fields | `fields`, `variants` | the same, deriving the structural equality Y always derives |
| Blocks: a colon and indentation | braces, as Rust has | — | the same |
| `conditional checked = word.new(…):` with named conditions, `condition checked.valid = (checked == result.ok):`, the statements beneath | `match`, each arm marked `// y: #checked.valid` | `y-facts.json` `decisions`, with `kind` `conditional`: the label, and each condition's name, Y line and bare line | the same, with the comment |
| No inline lambdas: `masked` builds its list with a `for` loop, and `outcome_of` asks `is_subset_of` | the loop; `.all(|letter| …)`, Rust's form of the subset test | — | the same |
| `rule hanged(game) = (game.miss_count == game_rules.allowed_misses)`, and `rule solved(game)`, used by `outcome_of`'s conditions (`condition judged.hanged = hanged(game):`) | `fn hanged(game) -> bool`, the expression its body | a `function` subject with the `pure` effects clause, at the rule's line | `pub fn hanged(game: &Game) -> bool` |
| `derived miss_count is count<unit_type=rune> = misses.count()` in `structure game`, read as `game.miss_count` | `impl Game { fn miss_count(self) { … } }`, recomputed on every read; a read is the call `game.miss_count()` | a `function` subject for the method, `self` read only, with the `pure` effects clause | `pub fn miss_count(&self) -> usize` |
| No `injected` parameter: the function is pure | — | `effects` clause `pure` | — |
| A `mutable` parameter and no `injected` one | — | `no io`, `no clock`, `no randomness`, `mutates only game.hits, game.misses` | — |
| `injected console, injected random, injected forever` after `words`, each documented by how `play` uses it | the same three parameters | their types and access; `effects only console, random`; the clause also in `y-facts.json` `capabilities` | `&mut Console, &mut Random, &Forever` |
| `injected system` on the entry point | `System::root()` | `y-facts.json` `capabilities` | the same |
| a `where name = p` precondition | `require(p, "hangman::f#name")` | a `require` clause, status `lifted` by that call | a run-time check whose failure is a fault (a panic naming the construct) |
| `invariant name = p` on a structure | `invariant(p, "hangman::Game#name")` after the one write that can break it | an `invariant` clause on the type | the same |
| A decision: `if a = p:` and `else c:`, or a `conditional` (below), every branch on its own line and named | `if p { // y: #a`, `} else { // y: #c` | `y-facts.json` `decisions`: each decision's branches, with the Y line and the bare line of each | the same, with the comment |
| A loop, `while playing = p:` or `for x in e:`, with its `else`, which is taken when the loop never runs (Y § 3.5): `else over_at_once:` with a body, or a bare `else name` | the loop marked `// y: #playing`; for an `else` with a body, `let mut ran = false;` before it, `ran = true;` first in it, and `if !ran { // y: #over_at_once` after it; a bare `else` marks the loop `// y: #x, else #name` | `decisions`, kind `while` or `for` | the same |
| `fail not_reachable`, on a path the facts cannot rule out but the program never takes (a new game is always being played); `fail not_implemented` | `not_reachable("hangman::play#over_at_once")`, which returns `!` | — | a fault, handled as the build's fault setting says (Y § 3.4) |
| A value chosen by a condition, which Y's blocks cannot give: a small function with a named result, `part(misses: misses, needed: 1, mark: "O")`, whose branches `return drawn = mark` and `return drawn = " "` | the same | — | the same |
| A condition that narrows (`if not_one_rune = (letter == optional.none): fail ...`) | `let Some(letter) = letter else { ... }` | — | let-else, so rustc checks the narrowing |
| `forever because "..."` | the `&Forever` argument of the call that waits | `y-facts.json` `claims` | `console.read_line(forever)` |
| `compile parse_word_list(game_rules.word_list)` | the value, as a `const` array, and a `static` built once from it | `y-facts.json` `compiled` | the same, and a generated test that makes the call at run time and compares |
| `count<unit_type=rune>`: the misses, and the letters of a word | — (units are erased) | `y-facts.json` `units` | `usize` |
| `string` (and a read-only `string` parameter), `rune`, `list<element_type=t>`, `set<element_type=t>` | — | `string as 'YString'`, `ref<target_type=string as 'YString'>`, `Rune`, `list<element_type=T> as 'List'`, `set<element_type=T> as 'Set'` | `y_string::YString`, `&YString`, `y_string::Rune`, `y_collections::List<T>`, `y_collections::Set<T>`, which keeps insertion order as Y's `set` does (Y § 3.13); a string literal in a constant group stays a `&'static str` and becomes a `YString` where it is used, and the console, a native boundary, takes and gives host text (`.as_str()`, `YString::from(…)`) |
| Interpolation, `"{name}"` and `"{game.word}"` | `format!("{name}")`, `format!("{}", game.word)` | — | the same |
| A binding, `picture = gallows(…)`; a name that changes, `mutable game = new_game(…)`; a change, `name := value` | `let`; `let` (weave adds `mut`); `name = value` | — | `let`; `let mut`, which `weave` derived through rustc (19 of them); `name = value` |
| `test name` with `covers` and the one path its `when` takes, `covers guess > judged.in_word:` (or `test name:` for a test that claims no path), then the sections `given:`, `inject:`, `when:`, `then:` | `#[test] fn name()`; an `or fail` in `given` or `when` lowers to `expect`; `fake console(input: [...])` to `Console::fake(...)`; each named check of `then`, `name = p`, to `assert!(p, "name")`, with the comment above it, if any, added to the message | `y-facts.json` `tests`: the path each covers, repeated as the test's first line, `// y: covers guess > judged.in_word`; `paths`: every path of the module, and how it ends | the same |
| Documentation: the `--` line, or the block between two rules of dashes, above a declaration, with roles; the types leave it for the signature | `///` with the roles as a list | — | the same |

## What had to be assumed

`Y-proposal.md` does not settle everything a whole program needs. Where it is silent, the example assumes the
following:

- **Standard capabilities and their methods:** a `console` capability with `write_line`, `write` and `read_line`;
  `random.index_below`; and `system.console()`, `system.random()` and `system.forever()`. The proposal lists `clock`,
  `random`, `file_system` and others, but not a terminal.
- **The entry point** is `function main(injected system) fails e:` in the component `main`. It is under no `public:`
  section, so it is private: the runtime calls it, and no component imports it.
- **One `inject(...)` can supply several capabilities:** `inject(console = ..., random = ..., forever = ...):`.
- **Rune literals** are written `'z'`, as in `value.count_of('@')` in the proposal.
- **Library names:** `set.of([...])`, `list.join(separator:)`, `string.single_rune()`, `string.split(...)`, `string.trim()`.
- **Fakes for tests:** `fake console(input: [...], read_fails: ...)`, `fake random(seed: ...)` and `fake forever`.
- **Placement of `forever`:** `forever because "..."` follows the waiting call, as `within 5s` does.

## Where the runtime is simpler than Y

`../y-runtime` is only as large as this example needs, and each shortcut is stated on the item that takes it:

- **`string` and `rune`** come from `../y-string`, and **`list` and `set`** from `../y-collections`, which implement Y's
  semantics: a `YString` is normalised to NFC and counted in runes, a `Rune` is one extended grapheme cluster, and a
  `Set` keeps insertion order. Where they lack an operation the game needs (splitting a string by a separator, joining
  a list of strings, lowercasing a string), `hangman.rs` does it on the host text and makes a `YString` again.
- **`random`** seeds from the clock without recording the seed, so a game cannot be replayed (Y § 4.7).

## Checks

- **`bare-rust weave`** of `bare/` (with `--crate .` and an output folder beside this one, so that the path to
  `../y-runtime` resolves): 4 files woven, 0 weave errors, 56 `mut` derived, 0 holes undetermined, 0 warnings.
- **`cargo test`:** the 55 lowered Y tests and the generated check of the `compile` pass.
- **`cargo clippy --all-targets`:** no warnings, here and in `../y-runtime`.
- **Coverage:** the tests cover all 52 execution paths of the component that need a test, which is what a Y release
  build requires (Y § 3.14). The component's 12 functions have 53 paths through their 13 decisions and their `or fail` calls;
  one ends in `fail not_reachable` and needs none. Each test was also run alone with every decision instrumented, to
  check that it takes each path it declares.
- **One path per test:** each of the 55 tests covers one path, and its `when` is one call of that path's function
  (Y § 3.14). Where two tests cover the same path, each checks something the other does not.
- **`tools/bare-rust/tests/y_examples.rs`** keeps the stages in step without cargo:
  - Weaving the committed bare files gives the committed Rust, apart from the derived `mut`.
  - Stripping the committed Rust gives the committed bare bodies byte for byte, and the same subjects and holes. What
    the lowering adds beyond `strip` is only the clauses and the file status.
  - The constraint files are valid, and their clauses are well formed. Clause texts are checked by the same linter as
    library files.
  - `y-facts.json` agrees with the Y source and the bare bodies.
  - The paths of the component, enumerated from the Y source, are the ones `y-facts.json` lists, and the tests cover every
    one that needs a test. Every loop that may never run has its `else`.
  - The Y source keeps the layout rules: two blank lines between declarations, at a file's own level and in a
    component, and a blank line before each flow-control statement.
- **`bare-rust check` does not run on this crate.** It copies the crate into a work folder, where the relative path
  to `../y-runtime` no longer resolves, so its woven copies cannot build.

## What the example showed

- **The bare form is a workable target for a Y compiler.** The hand lowering was written to the format's rules, and
  stripping the woven Rust gave it back byte for byte. The compiler would write bare bodies and constraint files, and
  `weave` would do the rest, including deriving `mut`, which Y does not have.
- **The constraint file holds the types and contracts, but not everything Y states.** Seven kinds of fact had no
  slot, so they went into `y-facts.json`:
  1. units;
  2. named decisions;
  3. capabilities as Y declares them;
  4. claims;
  5. `compile` sites;
  6. what each test covers, and the module's paths;
  7. components inside a file (then facets), of which Rust keeps only each member's `pub`.

  The constraint language already has units (`quantity`, `unit`) and could hold the others as clauses. The JSON format
  has no place for them yet.
- **The clause linter needed three additions.**
  - It now knows `pure`, `no device` and `devices only`, which § 6.3 added.
  - In a module's file, a clause may name the module's constants, and call its functions that are bound `pure` or
    `effects none`. That is how `require still_playing : outcome_of(game) is Playing` names `outcome_of`.
- **Narrowing costs nothing to lower.** A Y condition that narrows becomes a Rust let-else, so rustc checks the fact
  the Y checker relied on.
- **Paths, not outcomes, are what the tests must cover.** Covering every named branch once let a test of a loop that
  runs many times stand in for the case where it runs once, or never. Under path coverage `play` would have had a path
  for each way its loop and its five-way `conditional` combine, so its turn, its reply and its ending moved into
  `show_turn`, `reply` and `show_end`: each is tested on its own, and `play` keeps only the paths of the loop.
- **A named decision's identity survives only as a comment.** A real backend would also carry it into traces and fault
  reports.
