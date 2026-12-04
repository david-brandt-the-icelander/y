# Behaviour in the language: actors, use cases, journeys and what they oblige

**Status:** Draft. Its direction was approved by the language owner on 2026-12-04; the questions in § 13 wait on them.
**Amends:** [`Y-proposal.md`](Y-proposal.md) § 1.4, § 3.2, § 3.7, § 3.14, § 3.16, § 3.19, § 4.4, § 4.5, § 9 and the
appendix (§ 12 lists each change).
**Syntax:** illustrative, as everywhere in Y (working design § 31). The semantics are what this draft proposes.

---

## 0. The proposal on one page

Y already knows a great deal about a program: every declaration and every decision has a stable name (§ 1.4), every
outside effect passes through a capability in the signature (§ 3.7), commands are typed, so the edge from a submitter
to its handler is known, and every path of every function is enumerated and must be tested (§ 3.14). What it does not
know is **what the program is for**: who uses it, what they are trying to do, and which code serves which purpose. That
knowledge lives in documents (the repository's zspace, `.zazzcat-com/`), which drift, and which tools can only guess
how to connect to the code.

This draft moves the part of that knowledge that the compiler can check into the language.

1. **Behaviour is declared in Y.** `actor`, `use case`, `journey`, `feature` and `ability` are declarations, in
   behaviour modules (§ 2) that production code never imports. A use case's steps name the operations that carry them
   out, and its alternatives name the failure cases of those operations. Everything below the operations is computed:
   the **reach** of a use case is every declaration its steps can execute.
2. **Things are grouped by declaration.** `includes: area shop.checkout` makes everything under a folder (a namespace)
   part of a journey, a use case, a feature or an ability. Grouping says what code *exists for*; reach says what code
   *runs for*. The compiler checks one against the other (§ 4).
3. **Every use case and journey is an acceptance test that must exist.** A second coverage tier: each use case's main
   flow, each of its alternatives and each journey needs an end-to-end test that declares it, and the runner checks that
   the test really went that way. A missing one fails the release build, as an untested path does today (§ 5).
4. **The product owner is authoritative.** A behaviour declaration's meaning is approved by a holder of the
   `product_owner` role, in the approvals ledger. An agent cannot change what a use case means to make a test pass
   (§ 6).
5. **Requirements meet limitations.** Use cases, journeys and features state what they `require` (time, throughput,
   availability, cost, named properties). Abilities and outside systems state what they `provide` and what they
   `cannot` do. When the two cannot both hold, the construct is **blocked**, and the compiler names the limitation in
   the way (§ 7).
6. **Every commit names its intent.** A commit says which construct it is for; the toolchain computes which constructs it
   actually affects and checks the two against each other (§ 8).
7. **The zspace becomes an output.** `y zspace` projects the program onto the zspace metadata standard: the structure
   views and every function's flowchart are derived and never written, and the behaviour views come from the
   declarations (§ 9). An agent asks `y slice`, `y reach` and `y affected-by` instead of searching (§ 10).

Code never learns which construct it is running for: there is no value to read and nothing to branch on (§ 11).

---

## 1. What this reverses, and what it keeps

`Y-proposal.md` § 3.2 decided that **"traceability is one role, not an ontology"**: `satisfies:` was all that survived
of ai.lang's five-layer graph, and "the organisational layers (visions, personas, owners, on-call) belong in documents
the links point to, not in the language".

This draft reverses the first half and keeps the second.

- **Moved in:** actors, use cases, journeys, features and abilities, and the requirements and limitations attached to
  them. Each of these has edges to code that the compiler can check, and each produces an obligation the build can
  enforce: a test, an approval, a blocker.
- **Kept out:** vision, stakeholders, risks, roadmap, decisions, teams, runbooks, contacts and every other kind of
  knowledge. They have no edge to code that a compiler could check. They stay zspace documents, and they refer to Y's
  constructs by the references `y zspace` gives them (§ 9).
- **`satisfies:` stays** for links to requirement documents outside the program. A `satisfies:` link to a use case or a
  journey is an error whose fix moves the link into the construct: the construct names the operation, and the operation
  never names the construct.

Tie-break 1 of the proposal (§ 1.5, "gives the compiler more semantic information") is why. A link that lives in prose
and points from code to a document is one the compiler cannot check, and one that rots.

---

## 2. Behaviour modules

**A behaviour module is a file ending `.behaviour.y`.** `src/shop/ordering.behaviour.y` is the module
`shop.ordering`, whose first line is `behaviour module shop.ordering`.

- It holds only behaviour declarations: `actor`, `use case`, `journey`, `feature`, `ability` and `property` (§ 3), and
  constants they use.
- It imports operations, failure types and services from code modules, and constructs from other behaviour modules.
- **Production code never imports a behaviour module.** An import of one from a code module is an error. The
  dependency points one way, from purpose to code, so a change to a journey never rebuilds the program, and code stays
  reusable by any purpose.
- Its level (§ 3.19) is `data`: it declares, and computes nothing.
- Its acceptance tests live at the path computed from it, `src/shop/ordering.behaviour.test.y`, never searched for.
- A package that has no behaviour module is unaffected by this draft. Behaviour modules and their obligations are
  opt-in per package, and the small examples in `examples/` need none.

---

## 3. The declarations

Every behaviour declaration has documentation in the closed grammar of § 3.2. Its summary says what it is, and it has
roles of its own, listed below. It has fixed sections in a fixed order, as a test does; a missing mandatory section
does not compile.

### 3.1 Actor

```y
-----------------------------------------------------------------------------
Someone who buys from the shop, on the site or at the counter.

goals: Get what they wanted, and collect it when they said they would.
reach: The shop's web site; the counter.
-----------------------------------------------------------------------------
actor customer is person


-----------------------------------------------------------------------------
The card processor the shop charges through.
-----------------------------------------------------------------------------
actor payment_gateway is external_system for service shop.payments.gateway:
    provides:
        latency: at least 2s
        throughput: at most 50 per 1s
        availability: 99.5%
    cannot:
        batched_charges
```

- An actor's kind is `person`, `external_system` or `agent`, as in the zspace standard. An actor is a role and never a
  named person.
- **An outside system is the actor of a service.** `for service shop.payments.gateway` names the service that code
  reaches through `http<service=…>`. The link points from the behaviour module to the code, as every link does. The
  compiler derives a use case's supporting actors from the services in its reach.
- An outside system's limits are declared on its actor, in `provides` and `cannot` (§ 7). They are facts about the
  world outside the program, and they are where most limitations come from.
- Roles: `goals:` and `reach:` (both optional), and `not_to_be_confused_with:`.

### 3.2 Use case

```y
-------------------------------------------------------------------------------------------------------
A customer buys an item that is in stock, and pays for it by card.

goal: The item is set aside for the customer and paid for.
before: The item is in the catalogue.
after: One unit is held for the customer, and the card is charged once.
-------------------------------------------------------------------------------------------------------
use case buy_an_item by customer:
    ranking:
        impact: critical
        frequency: 2_000 per 24h
    requires:
        within: 3s
    steps:
        -- Picks an item and asks to buy it.
        choose by customer

        -- Holds one unit and asks for payment.
        hold calls hold_and_charge

        -- Charges the customer's card.
        charge calls charge_card
    alternatives:
        -- The customer is told the item is not sold here. Nothing is held or charged.
        hold.unknown = hold_error.unknown_item

        -- The customer is asked to try again. Nothing is held or charged.
        hold.busy = hold_error.timed_out

        -- The hold is released and the customer is told the card was refused.
        charge.declined = charge_error.declined

        -- The gateway could not be reached for a day: the hold is released and the customer told.
        charge.unreachable = undelivered.abandoned
    includes:
        area shop.checkout
        module shop.payments
```

- **Steps run in the order written.** A step is taken by an actor (`choose by customer`) or by the system (`hold calls
  hold_and_charge`). A system step names one **operation**: a function, a command's handler (`charge_card`) or a
  workflow.
- **Every way a system step can end is named.** The step's operation has a failure set (§ 3.4): each of its cases is
  covered by exactly one alternative, or the use case does not compile, as a `conditional` must cover every member. One
  alternative may take several cases: `hold.unavailable = (hold_error.unknown_item or hold_error.timed_out)`. An
  alternative is named under its step, as a condition is under its label (`hold.busy`), and its comment is its outcome.
- **Alternatives bind to the operation's surface, never to its body.** They name failure cases, not decisions inside
  the function, so a refactoring that keeps the signature keeps the use case.
- A command's handler fails with its own failure set, and also with `undelivered.abandoned` once the command's policy is
  exhausted (§ 3.10). So the use case has to say what the customer experiences when the gateway is unreachable for a
  day. Today, only a reviewer who knows the command's policy would think to ask.
- An alternative ends the use case. A use case whose alternative rejoins the main flow is written as two use cases.
- **A step whose operation is not built yet** names `not_implemented`: `charge calls not_implemented`. The use case is
  then a gap (§ 3.16). `y status` lists it, it needs no acceptance test, and `y zspace` projects it as a requirement
  rather than a use case, because it is not yet true.
- Sections: `ranking` (mandatory), `requires`, `steps` (mandatory), `alternatives`, `includes`. Roles: `goal:`,
  `before:`, `after:` (all mandatory).

### 3.3 Journey

```y
-------------------------------------------------------------------------------------------------------
A customer orders on one day and collects on another.

goal: Leave the shop with what they ordered, without waiting at the counter.
-------------------------------------------------------------------------------------------------------
journey order_and_collect by customer:
    ranking:
        impact: critical
        frequency: 1_500 per 24h
    requires:
        within: 5s
    stages:
        ------------------------------------------------------------------
        Orders an item and pays for it.

        context: At home, deciding what to buy.
        touchpoint: The shop's web site.
        outcome: The item is held and paid for.
        ------------------------------------------------------------------
        order uses buy_an_item


        ------------------------------------------------------------------
        Comes to the shop, on a later day.

        context: On the way to the shop, phone in hand.
        touchpoint: None; the customer is away from the system.
        outcome: The customer is at the counter.
        ------------------------------------------------------------------
        travel by customer


        ------------------------------------------------------------------
        Collects the item at the counter.

        context: At the counter, showing the order.
        touchpoint: The counter's terminal.
        outcome: The customer has the item.
        ------------------------------------------------------------------
        collect uses collect_at_counter
    includes:
        area shop.collection
```

- A stage either uses a use case (`order uses buy_an_item`) or is taken by an actor away from the system (`travel by
  customer`). A journey has at least two stages.
- **A journey's members include its use cases' members.** Grouping is hierarchical: what belongs to `buy_an_item`
  belongs to `order_and_collect`.
- **A journey's `within` bounds the system's time, not the person's.** It covers the system steps of its stages, and not
  the day between ordering and collecting.
- Sections: `ranking` (mandatory), `requires`, `stages` (mandatory), `includes`. Roles: `goal:` (mandatory). A stage's
  summary is what the person does there; its roles are `context:`, `touchpoint:` and `outcome:`, all mandatory.

### 3.4 Feature

```y
-------------------------------------------------------------------------------------------------------
Checkout finishes before the customer looks away.

behaviour: Holding and paying for an item take one round trip.
outcome: The customer sees the item paid for within a second of asking.
constraints: Only cards the gateway already holds.
-------------------------------------------------------------------------------------------------------
feature instant_checkout:
    requires:
        within: 1s
    use cases:
        buy_an_item
```

- A feature is a behaviour a user would name. It is **delivered by** use cases, and every requirement it states applies
  to each of them.
- A feature with no use case is covered by an acceptance test of its own (`covers feature instant_checkout`).
- Sections: `requires`, `use cases`, `includes`. Roles: `behaviour:`, `outcome:` (mandatory), `constraints:`.

### 3.5 Ability

```y
-------------------------------------------------------------------------------------------------------
Takes payment for held items.

access: A customer, for their own holds; the shop's staff, for refunds.
-------------------------------------------------------------------------------------------------------
ability take_payment:
    operations:
        charge_card
        refund
    cannot:
        batched_charges
    includes:
        area shop.payments
```

- An ability is what the zspace standard calls a **capability**: what an area can do for someone, and who may ask. Y
  already uses *capability* for authority values (§ 3.7), so the declaration is called `ability`, and `y zspace`
  projects it as a `capability` view. The name waits on § 13.
- Its `provides` and `cannot` (§ 7) describe the ability as a whole. Those of the outside systems it reaches are
  included in it automatically, through its operations' reach.
- Sections: `operations` (mandatory), `provides`, `cannot`, `includes`. Roles: `access:` (mandatory).

### 3.6 Property

```y
-- Several charges sent to the gateway as one request.
property batched_charges
```

A property is a named quality that is either there or not, and cannot be measured. `needs` and `cannot` refer to it
(§ 7).

---

## 4. Grouping: what code exists for, and what it runs for

Two relations connect a construct to code.

| Relation | Written | Means |
| --- | --- | --- |
| **Reach** | Never; computed | Every declaration a construct can execute: from each step's operation through calls, trait implementations, lambdas passed, commands to their handlers and workflows to what they submit |
| **Membership** | `includes:` | The code that exists for the construct: what belongs to it, whoever else also uses it |

Reach answers "what can this use case touch?". It is exact in the direction that matters, because Y has no reflection,
no ambient state and no untyped queues. It is also an over-estimate: string formatting, collections and every shared
helper are in the reach of everything. Membership answers "what is this use case's code?", and it is the relation a
person can declare in a single line.

**`includes` names code by its stable path, with the scope written out:**

| Line | Takes in |
| --- | --- |
| `area shop.checkout` | The module `shop.checkout` (`src/shop/checkout.y`) and every module below it (`src/shop/checkout/…`): a folder, a namespace, a component |
| `module shop.payments` | That module alone |
| `facet shop.checkout.holds` | The members of one facet |
| `declaration shop.checkout.holds.hold_and_charge` | One declaration |
| `except module shop.checkout.admin` | Takes back what a line above took in |

- **Membership is declared from the construct's side, never from the code's.** "Everything under `shop/checkout` is
  part of `order_and_collect`" is written in the journey, as `includes: area shop.checkout`. Writing it in the code
  would make the code import its purpose. It would also scatter one construct's membership across every folder it
  touches, where no reviewer sees it whole. Code that belongs to several constructs is included by each of them.
- **Membership is engineering's, not the product owner's.** `includes` is outside the meaning that the product owner
  approves (§ 6). Regrouping code needs no product decision.
- **Membership is checked against reach.**
  - An `includes` line none of whose declarations the construct reaches is an error, `stale_membership`. It names the
    line and the construct: the grouping no longer describes the code.
  - A line that is only partly reached is fine. `y reach --members` reports how much of it is.
  - In a package with behaviour modules, a public declaration that belongs to no construct and is reached by none is
    the lint `unowned_declaration`. It is dead, or it is serving a purpose nobody has declared.
- **What membership is for.** Ordering slices (members first, then the rest of the reach by module, with shared library
  code folded; § 10). Attributing commits (§ 8), log entries (§ 10) and coverage. Grouping the review packet (§ 6).
  Placing code in a construct's area when it is drawn (§ 9).

---

## 5. Acceptance tests: the second coverage tier

Y's release gate today is that every path of every function is covered by a test that declares it (§ 3.14). This draft
adds a second tier above it.

**What must be covered.**

- Each use case's **main flow** (`buy_an_item`) and **each alternative** (`buy_an_item > charge.declined`): one scenario
  each, never their combinations, just as a function's paths are its own.
- Each **journey**, along its stages (`order_and_collect`).
- Each **feature** that no use case delivers.

**A release build requires every scenario to be covered by an acceptance test that declares it and that the runner
verified**, or to be a gap (a step that `calls not_implemented`). As with paths, the toolchain reports what nothing
covers, and what is taken only by tests that do not declare it.

**An acceptance test** is a `test` in the behaviour module's test file. It declares the one scenario it covers, and its
`when` may hold several statements, one for each step an actor takes:

```y
-- When the customer's card is refused, the hold is released and the unit goes back on the shelf.
test a_refused_card_releases_the_hold
        covers use case buy_an_item > charge.declined:
    given:
        widget = item_id.parse("widget") or fail
        buyer = any<value_type=buyer>(seed: 7)
    inject:
        inventory = shared.new(inventory.stocked(item: widget, available: 1, price: 1_500isk))
        gateway = fake http<service=shop.payments.gateway>(refuses: every)
    when:
        hold = hold_and_charge(widget, buyer) or fail
    then:
        no_hold_left = inventory.snapshot().holds_of(widget).is_empty()
        back_on_the_shelf = (inventory.snapshot().available_of(widget) == 1)
```

**What makes it end to end.**

- **Only the outside may be faked.** An acceptance test may fake a capability only if its service is an actor of kind
  `external_system`, or if it is `clock` or `random`. Every store, every piece of shared state and every command inside
  the system is real.
- **Commands are delivered.** The runner delivers every enqueued and submitted command to its handler, and runs every
  workflow to an end or a durable wait, before `then`. Its scheduler is the controllable one of § 3.14, so the test is
  deterministic, and `faults` still apply.
- **The runner checks the route, not just the result.** It records each entry into an operation that a system step
  binds, with how that operation ended. A scenario is covered only if:
  - the bound operations were entered in step order (other calls in between are allowed);
  - every one before the scenario's last step succeeded;
  - the last one ended as the scenario says: in success for the main flow, in one of the alternative's failure cases
    for an alternative.

  A test that declares a scenario and goes another way fails, and names the step where it left the route. Without this
  check, an acceptance test could claim a scenario while testing nothing.
- **A journey test** runs its stages in order, as one test. Time passes between them through the fake clock
  (`clock.advance(24h)`), and `crash after commit` between stages checks that a day's wait survives a restart.

**What it does not cover.** An acceptance test runs in Y's deterministic harness, in one process. Smoke tests against
a deployed system are useful and stay outside the gate: they are not deterministic, and a release cannot wait on them.
Performance is not measured here either, because time does not pass on a fake clock while the program computes (§ 7.3).

---

## 6. The product owner, and what they approve

**A behaviour declaration's meaning is the product owner's.**

- Each behaviour declaration has a **meaning hash**, like a function's semantic hash (§ 4.4). It is taken over:
  - its documentation, after formatting;
  - its actor;
  - its `ranking` and `requires`;
  - its steps, their order and their actors;
  - its alternatives and their outcomes;
  - its stages.

  It is **not** taken over the operations steps are bound to, or over `includes`, which are how the system delivers the
  meaning rather than the meaning itself.
- **A release build requires every behaviour declaration's current meaning hash to be approved** in the approvals
  ledger (§ 4.5), by a holder of the `product_owner` role. An unapproved declaration builds and tests for development,
  and blocks a release.
- **An agent cannot approve a meaning, and cannot change one unseen.** Approvals are signed. Who holds the role, and the
  keys they sign with, are the repository's: zizd's `contributors.json` already lists each person's passkey and the
  roles the repository's owners gave them. An agent's key is never accepted for `product_owner`. A change in meaning
  that an agent makes is a proposal, shown to the product owner first, and the test it was made to satisfy keeps
  failing the release until it is approved. This is the rule *AI may not waive failed compiler checks*, one level up.
- **Code can force a product decision, and that is the point.** If a change adds a failure case to an operation that a
  step binds, the use case no longer compiles until it has an alternative for it. A new alternative changes the
  meaning, so the product owner decides what the customer experiences when that failure happens.

**The review packet** gets new sections, shown before all others:

```text
$ y review main..pay-by-card

Behaviour                                       awaits product owner
  ~ shop.ordering.buy_an_item                     alternative added: charge.unreachable = undelivered.abandoned
Reach
  + shop.ordering.buy_an_item                     now reaches http<service=shop.payments.gateway>
Blocked
  ! shop.ordering.instant_checkout                within 1s; payment_gateway takes at least 2s
Intent                                          shop.ordering.buy_an_item
  collateral                                      shop.ordering.collect_at_counter   (shares shop.checkout.holds)
Acceptance                                      buy_an_item 5 of 5 scenarios; order_and_collect 1 of 1
Signatures
  …
```

- **Reach widened** works as *authority widened* does: a construct that now reaches a capability, a store, a command or
  a service it did not reach before is always shown. Each construct's reach signature is pinned in its constraint file
  (inferred, then pinned; § 1.2), so the change shows in the diff as well.
- The rest of the packet is grouped by construct, ordered by `impact`, then by `frequency`. The sampler's chance of
  showing a body rises with the impact of the constructs it belongs to.

---

## 7. Requirements, limitations and performance

### 7.1 The vocabulary

| Quality | `requires` (on a use case, journey or feature) | `provides` (on an ability or an outside system) | How it combines along a route |
| --- | --- | --- | --- |
| `within` / `latency` | `within: 3s`: the system's part finishes in 3s | `latency: at least 2s` (a floor), `at most 5s` (a ceiling) | Adds along steps; the largest among the tasks of one scope |
| `throughput` | `throughput: at least 200 per 1s` | `throughput: at most 50 per 1s` | The smallest along the route |
| `availability` | `availability: 99.9%` | `availability: 99.5%` | Multiplies along serial dependencies |
| `cost` | `cost: at most 5isk` | `cost: at least 3isk` | Adds |
| A property | `needs: batched_charges` | `cannot: batched_charges` | Any `cannot` on the route rules it out |

- Every quantity has a unit (§ 3.3): `within: 3` does not compile.
- **The vocabulary is closed.** Qualities that do not combine along a route, such as "secure" or "consistent", are not
  in it. They stay prose: the `constraints:` role of a feature, or a zspace document.
- `ranking` is not a quality. `impact` (`minor`, `major`, `critical`) is the product owner's judgement of how much a
  failure hurts, and `frequency` is their estimate of how often the construct happens. Together they order the review
  packet, slices and attribution, and § 13 asks whether coverage and approval should depend on them.

### 7.2 Blocked constructs

The compiler combines the `provides` of everything in a construct's reach along its route, and compares the result with
the construct's `requires`.

- **When they cannot both hold, the construct is blocked.** Its diagnostic names the limitation and the route that
  reaches it:

  ```text
  error[Y0901]: requirement cannot be met
    --> src/shop/ordering.behaviour.y:61:9
     |
  61 |         within: 1s
     |         ^^^^^^^^^^ `instant_checkout` must finish within 1s
     |
     = blocked by: `payment_gateway` takes at least 2s (src/shop/payments.behaviour.y:12)
     = along: buy_an_item > charge calls charge_card > gateway.charge
     = to unblock: the product owner relaxes the requirement, or an `enabler` removes the limitation from `take_payment`
  ```

- A blocked construct is an error in a release build and a warning otherwise. `y status` lists it, with what blocks it.
  `y zspace` projects it as a `blockers` record whose `unblockWhen` names the limitation (§ 9). So a feature that needs
  a capability to have something it cannot have is known to wait on that capability before anyone starts building it.
- **Only floors and ceilings prove anything.** A floor that already exceeds a requirement proves the requirement cannot
  be met. That is the robust direction, and the one a product owner most needs to hear. Proving that a requirement
  *will* be met needs a ceiling on everything along the route, including computation, which source rarely has.

### 7.3 Three numbers, kept apart

| Number | Where it lives | Written by |
| --- | --- | --- |
| **Required** | `requires`, in source | The product owner |
| **Estimated** | Computed by the compiler: the floors, and the ceiling of the waits along the route (every wait in Y is bounded, § 3.8) | Nobody |
| **Observed** | A facts file the build is given, never source: readings from a benchmark run or from production | The tool that measured them |

- **`deadline_exceeds_requirement`** is a lint: an operation bound to a step whose own wait bound (`within 30s`) is
  longer than its construct's `within` (`3s`). The code is allowed to make the customer wait longer than the product
  allows, and an agent should tighten the bound or explain why with a `because`.
- **Percentiles are observed, never added up.** The p95 of a route is not the sum of its steps' p95s. Statistical
  requirements (`latency p95: 800ms`) are checked against observed readings, and static reasoning uses only floors and
  ceilings.
- `y explain use case buy_an_item` prints all three, side by side, with the route behind each estimate.

---

## 8. Every commit has an intent

- **Every commit names at least one construct it is for**, in a trailer: `Intent: shop.ordering.buy_an_item`. It may
  name a construct of any kind, a component (an area: `Intent: area shop.checkout`), or a backlog item or task, whose
  anchor (zspace § 8.5) leads to a construct.
- **The toolchain computes what the commit affects.** Semantic diff (§ 4.4) gives the declarations whose meaning
  changed; membership and reach give the constructs they belong to or are reached by. A file that is not Y (a document,
  a build script) affects the area it is in.
- **Then it checks the two against each other.**
  - An intent that the commit does not affect is an error, `intent_not_affected`. The trailer is wrong, or the commit
    is.
  - A construct that the commit affects but does not name is **collateral**. It is not an error, and the review packet
    always shows it.
  - A commit that adds or removes a construct affects it.
- `y intent base..head` runs the check. A pipeline step runs it on every branch, and the review packet's summary
  carries its result.

The chain from a line of code to the person who decides what the system should do is then complete: commit → intent →
construct → meaning hash → the product owner's approval.

---

## 9. The zspace is an output

`y zspace` writes the program's zspace, in the directory form (zspace § 4.3), from the elaborated program. It is an
output of the compiler like the oracle projections (working design § 26), so the language does not follow the
standard's drafts: when the standard changes, the projection changes, and Y's syntax does not.

| Y | zspace | How |
| --- | --- | --- |
| A folder of modules | An area; a component per module and per sub-folder | Derived |
| Structures, types, traits, implementations | `class` | Derived |
| `state` and `transition` | `state`, one per machine | Derived |
| Public functions of entry modules, handlers, workflows | `operation` (command or query, from authority) | Derived |
| Programs, the manifest's root capabilities, services | `deployment` | Derived, where the manifest says |
| Every function | A flowchart: its named decisions as branches, calls as links to the callee's flowchart, coverage per path | Derived; § 13 asks how it enters the standard |
| `actor` | `actor` | Declared |
| `use case` | `use-case`: flow, alternatives (`atStep`), `before:` and `after:` as pre- and postconditions | Declared |
| `journey` | `user-journey`: stages with their context, touchpoint, action and outcome | Declared |
| `feature`, `ability` | `feature`, `capability` | Declared |
| `requires` | `quality-requirements` | Declared |
| `provides` floors and ceilings, `cannot` | `limitations` | Declared |
| A blocked construct | `blockers` | Computed |
| A use case with a `not_implemented` step | `requirements`, with `evidenceStatus: proposed` | Computed |
| `gap:`, `defect:`, `blocked:` | `backlog`, anchored to the constructs whose reach includes the gap | Computed |

- **Every view is `source-verified`,** with its sources the exact declarations it was read from. The standard's warning,
  that a well-formed zspace is not thereby true (§ 10), no longer applies to the views: they cannot drift from code
  that compiles.
- **A construct's reference is derived from its name.** `shop.ordering.buy_an_item` is the record `ordering.buy_an_item`
  of the document `src/shop#use-case`. Hand-written knowledge documents (vision, decisions, risks, runbooks and the
  rest) sit beside the generated ones and refer to them by these references. A generated file carries an extension
  field that marks it as generated. `y zspace` rewrites only files that carry that field, and a hand-written file never
  carries it.
- **Cyberspace can walk a construct's route.** The explorer guesses today which parts a use case touches (*inferred …
  and marked as such*). With reach and membership in the projection, a journey lights exactly its code: members first,
  the rest of the reach dimmer, and the route of each step from its operation down. Every function is a flowchart one
  click away, and every node in it is a link.

---

## 10. What an agent asks instead of searching

| Command | Answers |
| --- | --- |
| `y slice <construct>` | The construct's members, then the rest of its reach by module, with shared library code folded; the tests that cover it; its gaps; its requirements, blockers and approvals. As JSON for agents, and as text |
| `y reach <construct>` | The capabilities, stores, commands, services and actors it can touch, each with the route that reaches it |
| `y affected-by <declaration>` | Every construct the declaration belongs to or is reached by, ordered by impact and frequency |
| `y explain <construct>` | Required, estimated and observed figures; coverage of its scenarios; whether its meaning is approved |

An agent working on `buy_an_item` starts from `y slice` and does not search the repository. What the use case depends
on, and what depends on it, is known.

**Log entries name what they affect.** Every `log` and `metric` entry already carries its stable identity and the trace
context (§ 3.7).

- **Statically:** the build embeds the table that `y affected-by` computes, and the runtime adds to each entry the
  constructs its identity belongs to or is reached by, ranked. An error logged in `charge_card` says that
  `buy_an_item` and `order_and_collect` are affected, and how much they matter.
- **Dynamically:** the trace context crosses processes as W3C Trace Context, through every `http` capability, command
  and workflow, so services not written in Y take part. Offline, the toolchain matches a trace's entry operation and its
  sequence of operations to the scenarios they belong to, which narrows the static over-estimate to what actually
  happened.
- Neither adds anything a program can read. The trace context was already write-only, and it stays so.
- It is not sent to outside services that are not ours (an actor of kind `external_system`), and it carries no identity
  of a person.

---

## 11. What is not in this draft

- **Code never knows which construct it is running for.** There is no construct to read the current journey or use
  case, and nothing to branch on. A function behaves the same for every purpose that reaches it. The assessment
  before this draft explored context-dependent behaviour, and the owner set it aside.
- **No organisational knowledge in source** (§ 1): who owns a construct, who to call, what the roadmap is.
- **No combinations of alternatives** in the coverage gate, and no alternative that rejoins the main flow (§ 3.2).
- **No percentile arithmetic** (§ 7.3).

---

## 12. Changes to `Y-proposal.md`

| Section | Change |
| --- | --- |
| § 1.4 Names are identities | Behaviour constructs, their steps, alternatives and stages have stable identities too: `shop.ordering.buy_an_item > charge.declined` |
| § 3.2 Declarations and documentation | New declaration kinds: `actor`, `use case`, `journey`, `feature`, `ability`, `property`, in behaviour modules only. New roles on them (§ 3). "Traceability is one role, not an ontology" is replaced by § 1 of this draft; `satisfies:` keeps its links to requirement documents |
| § 3.7 Authority and effects | A service may be the service of an actor (`for service …`). Log and metric entries carry the constructs their identity is attributed to (§ 10) |
| § 3.14 Tests | The second coverage tier (§ 5): `covers use case …`, `covers journey …`, `covers feature …`; acceptance tests may hold several statements in `when`, may fake only the outside, and are checked against their route |
| § 3.16 Gaps | A step that `calls not_implemented` makes its construct a gap. Blocked constructs are listed by `y status` with what blocks them |
| § 3.19 Levels | Behaviour modules are at level `data` |
| § 4.4 Compatibility signatures | Each construct has a reach signature, pinned in its constraint file, and a meaning hash |
| § 4.5 The review packet | Sections *Behaviour*, *Reach*, *Blocked*, *Intent* and *Acceptance*, always shown and shown first; the rest grouped and sampled by impact |
| § 9 Milestones | See below |
| Appendix | New words (below) |

**Milestones.** None of this needs a new milestone. It rides on the existing ones:

| # | Adds |
| --- | --- |
| M1 | Behaviour modules and their declarations: names, bindings to operations and failure cases, exhaustiveness of alternatives, `includes`; `y zspace` for the derived structure views and flowcharts (named decisions are M1 already) |
| M3 | Reach through calls and capabilities; acceptance tests, route checking and the second coverage gate; `y slice`, `y reach`, `y affected-by` |
| M4 | `within` along routes: floors, wait ceilings, blocked constructs, `deadline_exceeds_requirement` |
| M5 | Reach through commands, handlers and workflows; `undelivered.abandoned` as an alternative; journey tests across restarts |
| M6 | Meaning hashes, the `product_owner` role and signed approvals; the intent check; the review packet's new sections |
| Later | Attribution of log entries at run time; matching traces to scenarios |

**Reserved words.** Declarations: `actor`, `use` (in `use case`), `journey`, `feature`, `ability`, `property`,
`behaviour` (in `behaviour module`). Contextual, inside behaviour declarations only: `by`, `calls`, `uses`, `for
service`, `ranking`, `impact`, `frequency`, `requires`, `provides`, `needs`, `cannot`, `steps`, `alternatives`,
`stages`, `use cases`, `operations`, `includes`, `area`, `declaration`, `except`, `at least`, `at most`, `per`,
`person`, `external_system`, `agent`, `minor`, `major`, `critical`.

---

## 13. Questions for the owner

Each is a `decisions` record with `status: open` in the root area of this repository's zspace
([`decisions`](../.zazzcat-com/parts/decisions.json)), which the zspace app lists under *Waiting*.

1. **`ability` or `capability`.** The zspace standard's *capability* is Y's `ability` here. Alternatives: rename Y's
   authority values (`authority<…>`) and give *capability* to the behaviour; or accept the clash.
2. **The ranking scale.** Three levels of `impact`, and `frequency` as a rate, both mandatory, as drafted? Or a scale the
   package declares, or ranking only on journeys?
3. **The qualities of v1.** All four quantities and properties (§ 7.1), or `within` and properties first, with
   throughput, availability and cost after the runtime exists to measure them?
4. **The scope of approval.** Must every behaviour declaration be approved before a release, as drafted, or only those
   at or above an impact? Is a product owner's approval signed with the zizd passkey, or recorded some other way?
5. **The scope of the intent rule.** Every commit, as drafted, or only commits that change Y declarations? Is the check
   a pipeline gate, or only a review packet section?
6. **Flowcharts in the zspace.** An extension kind (`x-<id>-flowchart`, which today's explorer skips), or a `flowchart`
   kind proposed to the zspace standard?
