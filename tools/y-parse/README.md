# y-parse

A parser for Y ([`proposal/Y-proposal.md`](../../proposal/Y-proposal.md)), as far as the repository's examples and the
compiler's test programs use it. It parses every `.y` file of the seven examples under [`../../examples`](../../examples/)
and of [`../y-compile/tests/programs`](../y-compile/tests/programs/) (each component, its tests and its `main`) into a tree whose every node carries the line it starts on. It also parses the purpose declarations of
[`proposal/behaviour-in-the-language.md`](../../proposal/behaviour-in-the-language.md) (domains, journeys, use cases,
features, capabilities and the rest), which the Shatterbelt example writes; [`../y-purpose`](../y-purpose/) checks
them. It checks the form of the source, not its meaning: it resolves no names and infers no types.

```text
cargo run --release -- ../../examples/nim/y/src/nim.y          # the tree, as JSON
cargo run --release -- --check ../../examples/*/y/src/*.y      # only report errors
cargo test --release                                           # the parser's tests
```

The command prints one JSON object that maps each file, as given, to its tree. A file that does not parse is reported
as `file:line: message`, and the exit status is 1.

## Why Rust

The tools that read Y are of two kinds: the checks in [`../bare-rust/tests`](../bare-rust/tests/), which are Rust, and
the scripts in [`../paths`](../paths/), which are Python. A Rust library serves the first directly, as a
dev-dependency of `bare-rust`, and the second through the command's JSON, which [`../paths/ytree.py`](../paths/ytree.py)
reads. A Python parser would serve only the scripts, and the checks would go on reading Y their own way. The crate has
no dependencies, so it builds in a second, and every tool that needs it can build it with cargo, which they already
need.

## The tree

Every node is an object with a `kind`, a `line` (from 1), and the fields of its kind. A node that takes several lines
has an `end`, its last line. A declaration also has its `visibility`: `public` or `private`, from the `public:` or
`private:` section it is in (at a file's own level under no section, `private`; in a nested component under none, the
component's own), or null for a purpose declaration and a trait's or an implementation's member. A declaration marked
`export` has `export`, true. A declaration also has its `doc` (the documentation block above it, with the `blank` lines
above that) and its `comment` (the `--` lines right above it). A section (`public:`, `private:`) has no node: its
declarations take its place in the block that holds it. A
declaration and a statement have their `blank`, the blank lines right above their first line, and their `gap`, the
blank lines above the comment lines right above them (their `blank` when there are none), for the layout rules of
§ 3.1. In Rust a node is a [`Node`](src/tree.rs), whose `str`, `flag`, `node`, `nodes`, `walk` and `find` read it; in
Python a node is a dict, and `ytree.walk` and `ytree.nodes` read it.

| Kind | Fields |
|---|---|
| `file` | `decls`; `comments`, every comment of the file as `comment` nodes with their `text`; `alone`, whether no code is before it on its line; `indent`; `blank`, the blank lines right above it; and `after`, what the nearest line above that is not blank is: `comment`, `head` (code that ends in `:`), `doc` (the rule that closes a documentation block), `code`, or null for none |
| `header` | The file's first line: `construct`, `component` for `component a.b.c` or a purpose file's kind (below); `name`, the path; `export`, true for `export component a.b`; `planned` for a planned domain. A test file has none |
| `imports`, `import` | The `import:` block, right after the header (in a test file, first): `imports`, an `import` node for each leaf of its tree, and `end`; an `import`'s `from` is the leaf's whole path, the branches above it and its own name, and its `names` are what it takes from there, declarations or components |
| `component` | `name`, `decls`, `visibility`: a component inside the file's, `component name:` |
| `initializer` | `body`: the file's `initializer:`, at its own level |
| `constant` | `name`, `type` (or null), `value` (or null, when the initializer sets it): `name is constant type = value` |
| `constants`, `service` | `name`, `items`: `constant` or `setting` nodes with `name`, `type` (or null) and `value` |
| `type_decl` | `name`, `type` (what it refines, or null), `where` (clauses), `cases` (`case` nodes with `name` and `fields`); `native`, the reason of `type t native because "…"`; `collection`, the `collection_clause` nodes of `type t is collection:` or `is mapping:`, each with its `word` (`ordered`, `unique`, `unordered`, `offers`, `count`, `costs` or `values`), its `text`, and for some words more: `ordered` has `by` and `using` (or none), `offers` the words offered, `count` `fixed` or `at_most` |
| `enumeration` | `name`, `type` (`is string`, or null), `items`: `constant` nodes with `name` and `value` (or null) |
| `state` | `name`, `members` (the shared `field`s), `cases` (`case` nodes with `name` and `fields`) |
| `trait`, `implementation` | `name`, `decls` (method signatures: `function` nodes without a body); `trait`, `type`, `decls` |
| `unit` | `name`, `symbol`, and either `type` (a base unit) or `factor` and `of` (`unit kilometre symbol km is 1000 metre`) |
| `command` | `name`, `members` (`field`s), `policy`: a `policy` node whose `entries` are `policy_entry` nodes with `name` and `value`; `on_abandon`'s value is a `compensate` node (`value`, the command it builds) or the name `park` |
| `allow` | `code`, `because`; as a declaration or a statement |
| `structure`, `schema` | `name`, `members`: `field` (`name`, `key`, `type`, and `transient` when it is), `derived` (`name`, `type`, `value`), `invariant` (`name`, `condition`); a schema has its `version` |
| `migrate` | `name`, `from`, `to`, `body` |
| `function`, `transition`, `handler`, `workflow`, `lambda` | `name`, `params` (`param` nodes: `name`, `injected`, `mutable`, `type`), `returns`, `fails` (a list of names), `where` and `ensures` (clauses: `name`, `condition`), `body`; `captures` (`capture` nodes: `name`, `mutable`) when it lists any; `native`, the reason, in place of a body; `mutable`, a trait's or an implementation's `mutable function` |
| `rule` | `name`, `params`, `value` |
| `test` | `name`, `covers` (a `path` node with its `text` and its `steps`, or null), `sections` (`section` nodes: `name` is `given`, `inject`, `faults`, `when` or `then`, and `body`); a `faults` section's body is `fault` nodes with `fault` (`conflict`, `expire`, `crash` or `cancel`), `at` (`function#name`) and `times` (or null) |
| `capability` | `name`, `fields` (`field` nodes), `operations` (`operation` nodes, with a `function`'s fields; the first parameter is `me`): a capability in a component (proposal `behaviour-in-the-language.md` § 5) |
| `purpose`, `section`, `item` | See [Purpose declarations](#purpose-declarations) |
| `doc` | `text`, its lines without the rules' indentation; `entries`: a line that starts with a name and `: ` (`game: The game, as game.`, `fails guess_error.empty: …`, `waiting on: …`), with the indented lines that continue it, as `doc_entry` nodes with `name`, `text`, `end`, and `type`, the type after its last word `as`, or null when it does not end in `as type.` |
| `let` | `name`, `mutable`, `value`: `a = …`, `mutable a = …`, and a test's `then:` condition; a lambda is a `let` whose `value` is the `lambda` |
| `nested` | `function`: a `nested function` in a body |
| `assert`, `assume` | `name`, `condition`; an `assume` has its `because` |
| `log`, `metric` | `level` (`debug`, `info`, `warning` or `error`) and `value`; `name` and `value` |
| `enqueue` | `value`, the command's call |
| `assign`, `expr` | `target` and `value` (`a.b := …`); `value` (a statement that is an expression) |
| `if`, `while` | `name`, `condition`, `body`, `else` |
| `for` | `name`, `iterable`, `body`, `else` |
| `else` | `name`, `body` (empty when the block is `pass`) |
| `conditional` | `label`, `subject` (or null), `conditions` (`condition` nodes: `name` such as `judged.hanged`, `test`, `body`), `else` |
| `compare` | `label`, `left`, `right`, `conditions` (each `test` is `equal`, `less` or `greater`), `else` |
| `region` | `name`, `constraints`, `body`, `orelse` (the regions of its `orelse region` lines) |
| `constraint` | `word`, its first word; `text`, as written; and for some words more: `waits` has `name` and `condition`, `within` has `bound` and `or_fail`, `detach` has `because`, `isolation` has `level`, a call such as `supervise(…)` has `args` |
| `arena`, `task`, `inject` | `name`, `body`; `name`, `value`; `bindings` (`binding` nodes: `name`, `value`), `body` |
| `return`, `fail` | `name` and `value`, both optional; `value`, optional |
| `continue`, `break`, `retry` | none |
| `name`, `member`, `call`, `index` | `name`; `object`, `name`; `callee`, `args` (`arg` nodes: `name` or null, `value`); `object`, `index` |
| `binary`, `unary` | `op`, `left`, `right`; `op` (`not` or `-`), `operand` |
| `literal` | `type` (`integer`, `decimal`, `duration`, `string`, `character`, `boolean`, `path`, `pattern`, `url`, `quantity`), `text` as written, and for a string or a character its `value`, the text between the quotes; a quantity (`5km`, of a unit the component declares, or for a test file the component it tests) has its `number` and `unit` |
| `list` | `items` |
| (any expression) | `parens`, true when it is written in brackets, `(a or b)`; the tree has no node for brackets |
| `or_fail`, `forever` | `value` (`e or fail`); `value`, `because` (`e forever because "…"`) |
| `mutable`, `fake`, `compile`, `submit`, `old` | `value`: an argument `mutable g`, a test's `fake store(…)` or `fake enqueue<command_type=c>` (a `type`), `main`'s `compile f(…)`, a workflow's `submit c(…)`, an `ensures`'s `old(x)` |
| `reveal` | `value`, `because`: `reveal(x) because "…"` |
| `type` | `name`, `args` (`type_arg` nodes: `name`, `value`, a type or a literal, and `text`, the value as written), `text` as written |

## Purpose declarations

A file whose first line is `domain a.b`, `planned domain a.b`, `terminology a.terms`, `citations a.refs` or `stewards
a.stewards` is a purpose file: its `header` node has that word as its `construct`, and `planned` when it is. A purpose
file holds no code: sections, components, imports and capabilities are errors in it. At a file's own level, a line that
starts with a purpose construct, after `planned` if any, is a `purpose` node: `domain`, `actor`, `property`, `journey
group`, `journey`, `use case`, `feature`, `requirement`, `quality requirement`, `decision`, `term`, `citation`,
`steward` or `review rule`. Its fields:

| Field | What it holds |
|---|---|
| `construct`, `name`, `planned` | The construct's words, its name, and whether it is a planned version |
| `is`, `service` | An actor's kind (`actor scores_service is external_system for service a.b.scores`) |
| `by` | The roles of a journey or a use case, `by player.onlooker` or `by visitor, player.pilot`; a list |
| `turns`, `into` | A feature's change of role, `feature solo turns player.onlooker into player.pilot` |
| `sections` | `section` nodes: `name` (one or more words: `realised by`), and either `items` (the lines below `name:`) or `value` (the rest of `name: value`; a lone string without its quotes or its prefix) |

Each line of a section is an `item` node with its `text`, its `doc` and `comment`, and its `form`:

| Form | Written | Fields |
|---|---|---|
| `uses` | `launch uses launch_a_game`, `play uses solo_flight.fly`, `fly uses journey a.fly_alone` | `name`, `ref`, `journey` |
| `by` | `steer by player.pilot` | `name`, `by` |
| `alternative` | `play.closed = flight_end.window_closed` | `name` (`play.closed`), `step`, `case`, `failure` |
| `pair` | `impact: major`, `within: 4ms`, `rules: "How to play"` | `name`, `value` |
| `ref` | `onlooker`, `shatterbelt.game.flight.fly`, `planned climb_the_table` | `ref`, `planned` |
| `words` | `every requirement`, `agent, up to risk low, applying r` | only `text` |

Which sections a construct has, which forms they hold and what their names refer to is not the parser's to say:
`tools/y-purpose` checks them. An item opens no block. A documentation entry's name may be up to three lowercase words
(`waiting on: …`); in a purpose declaration the first paragraph is its summary, and `tools/y-purpose` reads no entry
from it.

## How lines become a tree

Lines nest by their indentation into blocks; a line that ends in `:` opens one. A line goes on over the next lines
while a bracket is open, and also while it does not end in `:` and the next line that is not blank or a comment is
indented deeper than its first line. So a function's `where` and `ensures` lines belong to its head, and a condition
broken after `and` belongs to its line. A line of three or more dashes opens a documentation block, and the next such
line closes it; the block belongs to the declaration below it. A `--` outside a string starts a comment.

A statement is known by its first word. An `else` joins the `if`, `for` or `while` before it in the same block, and an
`orelse region` the region before it; a `conditional` or a `compare` holds its own `condition` and `else` lines, each
named after its label. Where a keyword is used as a name (`forever = system.forever()`, `random.index_below(…)`), the
word after it decides: a keyword followed by `=`, `:=`, `.`, `(` or `[` starts no statement, except `inject(…):`.

## Forms the proposal does not fix

The examples and the compiler's test programs write these, and the parser accepts them as written:

- `unit name symbol s is type` and `unit name symbol s is n other`, `trait name:`, `implementation trait for type:`,
  `log level "…"` and `metric name = value`: the proposal names these declarations and statements without their form
  (the compiler's README records each decision).

- `service openmoji:` and its settings, `address = url"…"` (memory): the proposal has `http<service=…>` and the
  prefix `url"…"`, but no declaration of a service, and `service` is not among its reserved words.
- A test's `covers` path is kept as its text and its steps split at `>`; a step such as `row'many'1lt` is not parsed
  further. The proposal says a test covers at most one path, and a second is an error.
- A string's `value` is its text between the quotes: escapes and `{…}` interpolations are not interpreted.
- A region's constraints are kept as written, besides the parts listed above: `regen.py` makes the region subject's
  clauses from that text.
- A `rule` is one expression after `=`.
- A documentation entry is any line of a documentation block that starts with one name and `: `, with `fails` and
  one name and `: `, or with up to three lowercase words and `: `; other lines are prose. A prose line that starts that
  way is taken for an entry.

## What it does not handle yet

It reads every declaration and statement of the proposal that the compiler takes. It does not check that a name is a
reserved word used where only that word may stand, nor the layout and lint rules of § 3.1, § 3.2 and § 3.5, which
`tools/bare-rust/tests/y_examples.rs` checks on the tree. It does refuse forms the language forbids, each with an error
of its own: an `else if` ladder, an `else` without a name or without a block (`else name:` and `pass` in it when there
is nothing to do), a `pass` that is not the whole of its block, a command without a `policy:`, a trait's method with a
body, an `assume` or a `reveal` without `because`, a lambda bound to another name than its own, a `log` severity that is
not one of the four, a fault that is not one of the four, a collection clause that is not one of § 3.13's, an `import:`
block that is not first in its component, a section inside a section, an `export` outside `public:`, and an
`initializer` inside a nested component. The forms Y had before components are refused with an error that names what
replaced them: `module a.b`, `facet name:`, `from a.b import …` and `public function …`.

A quantity literal's unit is known by its symbol: the parser collects the component's `unit` declarations before it
reads expressions, and a test file also sees the units of the component it tests. A literal such as `12parsecs` whose
suffix is neither a duration nor a declared unit is an error.

## Who uses it

- `tools/y-purpose` reads every file of an example with purpose files (today `examples/shatterbelt`): the purpose
  declarations, the components, capabilities, functions, structures and types, and the documentation entries.

- `tools/bare-rust/tests/y_levels/mod.rs`, which infers each component's level from the Y source to check the pinned
  levels, reads the tree.
- `tools/bare-rust/tests/y_examples.rs` reads the tree for the regions (each has its subject, and the bare body marks
  the end of one that statements follow) and for the decisions a component names.
- `tools/paths/regen.py` reads it, through `tools/paths/ytree.py`, for the functions, rules and derived values and
  their components, their `where` and `ensures` clauses, invariants, `injected` parameters, and regions.
- `tools/paths/pathfacts.py` reads it for the decisions of each function, the functions with injected capabilities,
  and the tests and the path each covers; `tools/paths/places.py` finds the Y places of the other facts in it (a
  component, a function's head, a claim, a call that may suspend, a `compile`, a unit's constant or constraint).
- The path enumerator, `tools/paths/yp.py`, and its Rust port `tools/bare-rust/tests/y_paths/mod.rs`, read every
  declaration, statement and expression of a component from the tree. They keep facts on expressions by a text they
  write from the nodes, `game.misses.count()`, and the brackets the source writes (`parens`) decide how `and` and
  `or` split.
- `tools/bare-rust/tests/y_examples.rs` checks the layout rules of § 3.1 on the blank lines and comments the tree
  records, and its lint rules on the tree: the roles of a documentation block grouped by kind, no brackets around a
  single element, a name changed only when it is `mutable`. It reads each test's `when` from the tree, to check that
  the test calls the function whose path it covers, and finds there the node at each place a fact in `y-facts.json`
  gives.
- `tools/paths/trace.py` reads the tests and the path each claims to cover from the test file's tree.
- The lint `type_argument_name`, `tools/paths/ylint.py` and its twin `tools/bare-rust/tests/y_lint/mod.rs`, reads the
  type arguments in the code and in the types documentation entries end with, the declarations, and the comments that
  suppress it.

No tool reads Y as lines any more. Where a fact must be found again and no finder places it, `pathfacts.py` and
`regen.py` parse the file as git's `HEAD` has it, and find the node that started on the fact's old line again in the
current tree (`places.same_node`).
