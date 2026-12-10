# Behaviour in the language: domains, actors, journeys, use cases, features, abilities and tools

**Status:** Draft, second revision. The language owner approved its direction on 2026-12-04 and its revisions on
2026-12-10: the purpose rules and strict layering, tools and toolboxes, domains, actor roles, the purpose trace, and work
bound to tickets with a computed definition of done. The questions in § 15 wait on them.
**Amends:** [`Y-proposal.md`](Y-proposal.md) § 1.4, § 3.2, § 3.7, § 3.14, § 3.16, § 3.19, § 4.4, § 4.5, § 9 and the
appendix (§ 14 lists each change).
**Syntax:** illustrative, as everywhere in Y (working design § 31). The semantics are what this draft proposes.
**References:** a bare section number (§ 7) is this draft's; *proposal § 3.7* is a section of `Y-proposal.md`.

---

## 0. The proposal on one page

Y already knows a great deal about a program. Every declaration and every decision has a stable name (proposal § 1.4). Every
outside effect passes through a capability in the signature (proposal § 3.7). Commands are typed, so the edge from a submitter
to its handler is known. Every path of every function is enumerated, and must be tested (proposal § 3.14).

What Y does not know is **what the program is for**: who uses it, what they are trying to do, and which code serves
which purpose. That knowledge lives in documents (the repository's zspace, `.zazzcat-com/`), and in tickets. Both
drift, and no tool can check them against the code.

This draft makes purpose the frame that code hangs from, and every piece of work answer to it.

1. **Purpose is declared in Y**, in behaviour modules that production code never imports (§ 2). There are seven
   declarations, in one chain:

   ```text
   domain ─▶ journey ─▶ use case ─▶ feature ─▶ ability ─▶ code ─▶ toolboxes of tools
                 actors take part, in roles that features establish
   ```

2. **The chain has no loose ends** (§ 3). Every journey is in a domain. Every use case has an actor and is used by a
   journey. Every feature is used by a use case. Every ability is used by a feature. Every tool is reached from a
   feature or an ability. Every declaration belongs somewhere.
3. **The chain has no shortcuts** (§ 3). A use case reaches an ability only through a feature. The compiler checks
   every call against the layers.
4. **Actors act in roles.** A role is a state of an actor, and it is held at run time as authority: a capability value.
   A feature such as signing in turns one role into another, and a journey that needs a role before it is established
   does not compile (§ 5).
5. **Every use case and journey is an acceptance test that must exist** (§ 7). The product owner of each domain approves
   what its journeys and use cases mean, and an agent cannot change a meaning unseen (§ 8).
6. **Requirements meet limitations** (§ 9). Constructs `require` time, throughput, availability, cost and named
   properties. Abilities and outside systems `provide` floors and ceilings, and declare what they `cannot` do. When the
   two cannot both hold, the construct is blocked, and the compiler names the limitation in the way.
7. **The runtime knows the purpose** (§ 10). Every log entry and trace carries the domain, actor role, journey, use
   case, feature and ability that were being exercised. No code can read them.
8. **Every unit of work is a ticket** (§ 11). A ticket names a construct. Every commit names a task, and a pull request
   is one ticket and its tasks. Nothing reaches production until its definition of done is met, and that definition is
   computed: machines check what machines can, and only the steps that need a person are tickets.
9. **The zspace becomes an output** (§ 12), and an agent asks the compiler instead of searching (§ 13).

Code never learns *why* it is running. It may hold *who* is acting, as authority, but it can never read the journey,
use case or feature that the purpose trace records, and nothing can branch on them.

---

## 1. What this reverses, and what it keeps

`Y-proposal.md` § 3.2 decided that **"traceability is one role, not an ontology"**. `satisfies:` was all that survived
of ai.lang's five-layer graph, and "the organisational layers (visions, personas, owners, on-call) belong in documents
the links point to, not in the language".

This draft reverses the first half and keeps the second.

- **Moved in:** domains, actors and their roles, journeys, use cases, features, abilities, toolboxes, and the
  requirements and limitations attached to them. Each has edges to code that the compiler can check, and each produces
  an obligation that the build enforces: a test, an approval, a blocker, a layer.
- **Kept out:** vision, stakeholders, risks, roadmap, decisions, teams, runbooks, contacts and every other kind of
  knowledge. They have no edge to code that a compiler could check. They stay zspace documents, and they refer to Y's
  constructs by the references that `y zspace` gives them (§ 12).
- **Work is neither.** Tickets, tasks and pull requests are kept where they are kept today: as zspace work documents in
  git, edited by a work tracker. They refer to constructs by stable name. The compiler supplies what a change affects,
  and the pipeline holds the gates (§ 11). Y does not depend on any tracker.
- **`satisfies:` stays** for links to requirement documents outside the program. A `satisfies:` link to a construct is
  an error whose fix moves the link into the construct. The construct names the code, and the code never names the
  construct.

Tie-break 1 (proposal § 1.5, "gives the compiler more semantic information") is why. A link that lives in prose,
and points from code to a document, is one the compiler cannot check, and one that rots.

---

## 2. Behaviour modules

**A behaviour module is a file ending `.behaviour.y`.** `src/shop/ordering.behaviour.y` is the module
`shop.ordering`, whose first line is `behaviour module shop.ordering`.

- It holds only behaviour declarations: `domain`, `actor`, `journey`, `use case`, `feature`, `ability`, `toolbox` and
  `property` (§ 4), and the constants they use.
- It imports code (operations, failure types, services) and other behaviour modules.
- **Production code never imports a behaviour module.** An import of one from a code module is an error. The
  dependency points one way, from purpose to code, so a change to a journey never rebuilds the program, and code stays
  free of the purposes that use it.
- Its level (proposal § 3.19) is `data`. It declares, and computes nothing.
- Its acceptance tests live at the path computed from it, `src/shop/ordering.behaviour.test.y`, never searched for.
- A package with no behaviour module is unaffected by this draft. Behaviour modules and their obligations are opt-in per
  package, and the small examples in `examples/` need none.

---

## 3. The purpose rules

### 3.1 The chain has no loose ends

| Rule | The construct must… |
| --- | --- |
| `P1` | A **domain** holds at least one journey. Every **journey** belongs to exactly one domain |
| `P2` | A **journey** has an actor in a role, and at least two stages. Each stage's role is established before it (§ 5) |
| `P3` | A **use case** is taken by at least one actor role, and is used by at least one journey |
| `P4` | A **feature** is used by at least one use case: a step binds one of its entries |
| `P5` | An **ability** is used by at least one feature |
| `P6` | A **tool** is reached from a feature or an ability, through any chain of tools |
| `P7` | Every **declaration** of the package belongs to a feature, an ability or a toolbox, except tests and behaviour modules |

Together, these leave no code without a purpose. Purpose is traced down the chain:
- A tool takes its purpose from the abilities and features that reach it.
- An ability takes its purpose from the features that use it.
- A feature takes its purpose from its use cases.
- A use case takes its purpose from its journeys.
- A journey takes its purpose from its domain.

Removing a purpose leaves something unused, and the rules then say what else can go. Retire a journey, and every use
case, feature, ability and tool that only it reached is reported in the same build.

### 3.2 The chain has no shortcuts

| Rule | Meaning | Error |
| --- | --- | --- |
| `L1` | A use case's step binds a **feature's entry**, never an ability's operation | `layer_bypassed` |
| `L2` | An **ability's operation** is called only by code of a feature or an ability that declares the ability it uses | `layer_bypassed` |
| `L3` | Code of an ability never calls a **feature's entry**, and a tool never calls either | `layer_inverted` |
| `L4` | A **tool holds no authority**: no `injected` parameter, so its level is `data`, `calculations` or `structured` | `tool_holds_authority` |

`L4` makes the tool boundary a compiler check rather than a judgement. Code that holds a capability has effects someone
could observe, so it serves an actor, and must belong to a feature or an ability. Logging, for example, is not a tool:
it serves the operator (§ 4.2).

### 3.3 When the rules are enforced

The purpose rules are **errors in every build of the main branch**, and so in every merge. On any other branch they are
warnings, so that work can go bottom-up while it is being explored. A spike on a branch may build an ability before
there is a feature to use it. It cannot merge until the chain above it exists.

A construct that is declared but not built is not a loose end. A step, an entry or an operation that names
`not_implemented` is a gap (proposal § 3.16): `y status` lists it, and the rules hold around it.

---

## 4. The declarations

Every behaviour declaration has documentation in the closed grammar of proposal § 3.2. Its summary says what it is, and it has
roles of its own, listed with each declaration. It has fixed sections in a fixed order, as a test does, and a missing
mandatory section does not compile.

### 4.1 Domain

```y
-------------------------------------------------------------------------------------------------------
Buying from the shop and getting what was bought.

owner: The product owner of ordering.
-------------------------------------------------------------------------------------------------------
domain ordering:
    importance: core
    journeys:
        order_and_collect
        return_an_item
    terms:
        -- An item set aside for one customer until it is paid for or released.
        hold

        -- The place in the shop where customers pick up what they ordered.
        counter
```

- **A domain is permanent.** It is part of what the system is, as its journeys are. Work on a domain (an epic) is a
  plan anchored to it, and ends by being deleted (§ 11).
- **It scopes approval.** Its owner role approves the meaning of everything in it (§ 8).
- **It scopes the vocabulary.** `terms` are the domain's glossary. `y zspace` projects them as a `glossary` document.
- **Its importance** is `core`, `supporting` or `generic`, as in domain-driven design. It orders domains, as `impact`
  and `frequency` order the journeys inside one (§ 9.1).
- Journeys belong to exactly one domain. Use cases, features and abilities may serve several. Each is declared in the
  behaviour module of one domain, which owns it, and approves its meaning.
- Sections: `importance` and `journeys` (mandatory), `terms`. Roles: `owner:` (mandatory; a role, never a person).

### 4.2 Actor and roles

```y
-------------------------------------------------------------------------------------------------------
Someone who buys from the shop, on the site or at the counter.

goals: Get what they wanted, and collect it when they said they would.
reach: The shop's web site; the counter.
-------------------------------------------------------------------------------------------------------
actor shopper is person:
    roles:
        -- Anyone on the site, signed in or not.
        visitor

        -- A shopper who has signed in, and may buy.
        customer


-------------------------------------------------------------------------------------------------------
The card processor that the shop charges through.
-------------------------------------------------------------------------------------------------------
actor payment_gateway is external_system for service shop.payments.gateway:
    provides:
        latency: at least 2s
        throughput: at most 50 per 1s
        availability: 99.5%
    cannot:
        batched_charges


-------------------------------------------------------------------------------------------------------
Whoever keeps the shop running, and is told when it is not.
-------------------------------------------------------------------------------------------------------
actor operator is person:
    roles:
        on_call
```

- An actor's kind is `person`, `external_system` or `agent`, as in the zspace standard. An actor is a role-holder and
  never a named person.
- **Everything with effects that someone could observe serves an actor**, including the operator, a scheduler (an
  `agent`) and outside systems. Observability is the operator's: a journey such as *diagnose a failure*, with a use case
  *find what failed, by journey*, a feature *structured log entries* and an ability *emit log entries*. Observability
  then has acceptance tests like everything else.
- **An outside system is the actor of a service.** `for service shop.payments.gateway` names the service that code
  reaches through `http<service=…>`. Its limits are declared on it, in `provides` and `cannot` (§ 9).
- **A role is written `actor.role`** (`shopper.customer`). An actor with no `roles` section has one role, its own name.
- Roles: `goals:`, `reach:` and `not_to_be_confused_with:`, all optional.

### 4.3 Journey

```y
-------------------------------------------------------------------------------------------------------
A shopper orders on one day and collects on another.

goal: Leave the shop with what they ordered, without waiting at the counter.
-------------------------------------------------------------------------------------------------------
journey order_and_collect by shopper.visitor:
    ranking:
        impact: critical
        frequency: 1_500 per 24h
    requires:
        within: 5s
    stages:
        ------------------------------------------------------------------
        Signs in.

        context: On the shop's site, ready to buy.
        touchpoint: The shop's web site.
        outcome: The shopper is a customer.
        ------------------------------------------------------------------
        sign_in uses sign_in_with_a_passkey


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
        travel by shopper.customer


        ------------------------------------------------------------------
        Collects the item at the counter.

        context: At the counter, showing the order.
        touchpoint: The counter's terminal.
        outcome: The customer has the item.
        ------------------------------------------------------------------
        collect uses collect_at_counter
```

- `by shopper.visitor` is the role the journey starts in. A stage either uses a use case (`order uses buy_an_item`), or
  is taken by an actor away from the system (`travel by shopper.customer`).
- **A journey's `within` bounds the system's time, not the person's.** It covers the system's steps in its stages, and
  not the day between ordering and collecting.
- Sections: `ranking` (mandatory), `requires`, `stages` (mandatory, at least two). Roles: `goal:` (mandatory). A stage's
  summary is what the person does there. Its roles are `context:`, `touchpoint:` and `outcome:`, all mandatory.

### 4.4 Use case

```y
-------------------------------------------------------------------------------------------------------
A customer buys an item that is in stock, and pays for it by card.

goal: The item is set aside for the customer and paid for.
before: The item is in the catalogue.
after: One unit is held for the customer, and the card is charged once.
-------------------------------------------------------------------------------------------------------
use case buy_an_item by shopper.customer:
    ranking:
        impact: critical
        frequency: 2_000 per 24h
    requires:
        within: 3s
    steps:
        -- Picks an item and asks to buy it.
        choose by shopper.customer

        -- Holds one unit and asks for payment.
        hold uses card_checkout.hold_and_charge

        -- Charges the customer's card.
        charge uses card_checkout.charge_card
    alternatives:
        -- The customer is told the item is not sold here. Nothing is held or charged.
        hold.unknown = hold_error.unknown_item

        -- The customer is asked to try again. Nothing is held or charged.
        hold.busy = hold_error.timed_out

        -- The hold is released, and the customer is told the card was refused.
        charge.declined = charge_error.declined

        -- The gateway could not be reached for a day: the hold is released and the customer is told.
        charge.unreachable = undelivered.abandoned
```

- **Steps run in the order written.** A step is taken by an actor in a role (`choose by shopper.customer`), or by the
  system through **a feature's entry** (`hold uses card_checkout.hold_and_charge`), never an ability's operation
  (`L1`).
- **Every way a system step can end is named.** Each case of the entry's failure set is covered by exactly one
  alternative, or the use case does not compile, as a `conditional` must cover every member. One alternative may take
  several cases: `hold.unavailable = (hold_error.unknown_item or hold_error.timed_out)`. An alternative is named under
  its step, and its comment is its outcome.
- **Alternatives bind to the entry's surface, never to its body.** They name failure cases, not decisions inside the
  function, so a refactoring that keeps the signature keeps the use case.
- A command's handler fails with its own failure set, and also with `undelivered.abandoned` once the command's policy is
  exhausted (proposal § 3.10). So the use case has to say what the customer experiences when the gateway is unreachable for a
  day.
- An alternative ends the use case. A use case whose alternative rejoins the main flow is written as two use cases.
- Sections: `ranking` (mandatory), `requires`, `steps` (mandatory), `alternatives`. Roles: `goal:`, `before:`, `after:`
  (all mandatory).

### 4.5 Feature

```y
-------------------------------------------------------------------------------------------------------
Buying with a card the shop already holds, in one round trip.

behaviour: An item is held and its charge queued in one transaction; the charge is made outside it.
outcome: The customer sees the item paid for, or is told why not.
constraints: Only cards the gateway already holds.
-------------------------------------------------------------------------------------------------------
feature card_checkout:
    entries:
        hold_and_charge
        charge_card
    abilities:
        hold_stock
        take_payment
    includes:
        area shop.checkout


-------------------------------------------------------------------------------------------------------
Signing in with a passkey.

behaviour: The shopper proves who they are with a passkey; the shop gives them a session.
outcome: The shopper acts as a customer until the session ends.
-------------------------------------------------------------------------------------------------------
feature passkey_sign_in turns shopper.visitor into shopper.customer:
    entries:
        sign_in
    abilities:
        verify_passkeys
    includes:
        module shop.accounts.sessions
```

- **A feature is a behaviour a user would name.** Its **entries** are the operations (functions, handlers, workflows)
  that use-case steps bind. Its code is its entries and everything it `includes` (§ 6).
- **It declares the abilities it uses**, and only those. A call from its code into an ability it does not declare is
  `layer_bypassed` (`L2`). A declared ability that it never reaches is `stale_membership`.
- **A feature says something.** `behaviour:` and `outcome:` are mandatory, and they are part of the meaning that the
  product owner approves (§ 8). A feature whose entries only pass a call through to one ability, and that adds no
  constraint, requirement or step of its own, is the lint `pass_through_feature`: the layer exists only on paper.
- **`turns … into …`** makes the feature a transition between roles (§ 5).
- Sections: `entries` and `abilities` (mandatory), `requires`, `includes`. Roles: `behaviour:`, `outcome:` (mandatory),
  `constraints:`.

### 4.6 Ability

```y
-------------------------------------------------------------------------------------------------------
Takes payment for held items.

access: A customer, for their own holds; the shop's staff, for refunds.
-------------------------------------------------------------------------------------------------------
ability take_payment:
    operations:
        shop.payments.cards.charge
        shop.payments.cards.refund
    cannot:
        batched_charges
    includes:
        area shop.payments
```

- An ability is what the zspace standard calls a **capability**: what an area can do for someone, and who may ask. Y
  already uses *capability* for authority values (proposal § 3.7), and § 5 uses them for roles too, so the declaration is called
  `ability`, and `y zspace` projects it as a `capability` view. The name waits on § 15.
- **Its operations are its surface.** Features call them, and nothing else does (`L2`). Every operation belongs to
  exactly one ability.
- An ability may use other abilities (`uses:`), on the same terms as a feature. It never calls up into a feature (`L3`).
- Its `provides` and `cannot` (§ 9) describe the ability as a whole. Those of the outside systems it reaches are included
  in it automatically, through its operations' reach.
- Sections: `operations` (mandatory), `uses`, `provides`, `cannot`, `includes`. Roles: `access:` (mandatory).

### 4.7 Toolbox

```y
-- Text the shop formats for people: prices, dates, quantities.
toolbox shop_text:
    includes:
        area shop.text
```

- **A tool is code with no purpose of its own**: lists, maps, sorting, text and date arithmetic. It holds no authority
  (`L4`), so it has no effect that anyone outside could observe, and it has no actor. It takes its purpose from whatever
  reaches it (`P6`).
- **A toolbox is a declared shelf of tools**, usually a folder. Everything it includes must hold no authority. Its level
  is pinned at `structured` or below (proposal § 3.19), so the compiler checks the promise.
- *Component* keeps its meaning from component diagrams: a toolbox is drawn there as a component like any other. *Tool*
  says what code is for, and *component* says how it is built.
- The standard library and third-party packages are toolboxes from outside. One that holds effects (an HTTP client, for
  example) is an outside system, reached through a capability, not a tool.
- In an AI-oriented language, *tool* also means an agent's tools. The specification defines the word once, here.

### 4.8 Property

```y
-- Several charges sent to the gateway as one request.
property batched_charges
```

A property is a named quality that is either there or not, and cannot be measured. `needs` and `cannot` refer to it
(§ 9).

---

## 5. Actors act in roles

**A role is a state of an actor, and a feature can change it.** `passkey_sign_in` turns `shopper.visitor` into
`shopper.customer`. This is typestate (working design § 17) applied to the actor.

- **A journey's roles are checked in order.** A journey starts in the role after `by`. Each stage's use case requires
  its role (`buy_an_item by shopper.customer`), and that role must hold when the stage begins. A role holds if it is the
  journey's starting role, or if an earlier stage used a feature that turns into it. A journey that pays before it signs
  in does not compile:

  ```text
  error[Y0910]: the actor is not yet in the role this stage needs
    --> src/shop/ordering.behaviour.y:24:9
     |
  24 |         order uses buy_an_item
     |         ^^^^^^^^^^^^^^^^^^^^^^ `buy_an_item` is taken by `shopper.customer`
     |
     = the journey starts as `shopper.visitor`, and no stage before `order` turns it into `shopper.customer`
     = fix: add a stage that uses a use case with `passkey_sign_in` before `order`
  ```

- **A role is held at run time as authority.** It is a capability value, `acting<role=shopper.customer>`, and like
  every capability it cannot be made from nothing (proposal § 3.7).
  - Only the entries of a feature that `turns … into shopper.customer` may return one. The compiler checks that only
    they create it, from the authority of the abilities they use (`verify_passkeys`).
  - A feature entry bound to a step of a `by shopper.customer` use case takes it as an `injected` parameter. Where an
    entry does not, the lint `role_not_required` asks whether anyone may really call it. A `because` answers it, for
    public reading such as browsing the catalogue.
  - So "this use case is for customers" is no longer a convention: the authority to call its steps is the role.
- **Who is acting is authority; why is observability.** Code may hold the actor's role, because the server establishes
  it and it can be trusted. Code may never read the journey, use case or feature it is running for (§ 10).

---

## 6. Grouping: what code exists for, and what it runs for

Two relations connect a construct to code.

| Relation | Written | Means |
| --- | --- | --- |
| **Reach** | Never; computed | Every declaration a construct can execute: from each step's entry, through calls, trait implementations, lambdas passed, commands to their handlers, and workflows to what they submit |
| **Membership** | `entries`, `operations`, `includes` | The code that belongs to the construct: what it exists for, whoever else also reaches it |

Reach answers "what can this use case touch?". It is exact in the direction that matters, because Y has no reflection,
no ambient state and no untyped queues. It is also an over-estimate, because every tool is in the reach of everything.
Membership answers "what is this feature's code?", and a person can declare it in a single line.

**`includes` names code by its stable path, with the scope written out:**

| Line | Takes in |
| --- | --- |
| `area shop.checkout` | The module `shop.checkout` (`src/shop/checkout.y`), and every module below it (`src/shop/checkout/…`): a folder, a namespace |
| `module shop.payments` | That module alone |
| `facet shop.checkout.holds` | The members of one facet |
| `declaration shop.checkout.holds.hold_and_charge` | One declaration |
| `except module shop.checkout.admin` | Takes back what a line above took in |

- **Code belongs to features, abilities and toolboxes.** Journeys and use cases own no code. They own their features,
  and through them the code (`P7`). "Everything under `shop/checkout` is part of `order_and_collect`" is written as
  `includes: area shop.checkout` on a feature that the journey's use cases use.
- **Membership is declared from the construct's side, never from the code's.** Writing it in the code would make the
  code import its purpose. It would also scatter one construct's membership across every folder it touches, where no
  reviewer sees it whole.
- **Membership is engineering's, not the product owner's.** `includes`, `entries` and `operations` are outside the
  meaning that the product owner approves (§ 8). Regrouping code needs no product decision.
- **Membership is checked against reach.** An `includes` line none of whose declarations its construct reaches is an
  error, `stale_membership`: the grouping no longer describes the code. A line that is only partly reached is fine, and
  `y reach --members` reports how much of it is.
- **What membership is for:**
  - ordering slices: members first, then the rest of the reach by module, with tools folded (§ 13);
  - attributing changes, log entries and coverage to constructs (§ 10, § 11);
  - grouping the review packet (§ 8);
  - placing code in a construct's area when it is drawn (§ 12).

---

## 7. Acceptance tests: the second coverage tier

Y's release gate today is that every path of every function is covered by a test that declares it (proposal § 3.14). This draft
adds a second tier above it.

**What must be covered:**
- each use case's **main flow** (`buy_an_item`) and **each alternative** (`buy_an_item > charge.declined`), one scenario
  each, never their combinations, just as a function's paths are its own;
- each **journey**, along its stages (`order_and_collect`).

**A release build requires every scenario to be covered by an acceptance test that declares it, and that the runner
verified**, or to be a gap (a step whose entry is `not_implemented`). As with paths, the toolchain reports what nothing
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
        customer = acting.as(shopper.customer, buyer: buyer)
        inventory = shared.new(inventory.stocked(item: widget, available: 1, price: 1_500isk))
        gateway = fake http<service=shop.payments.gateway>(refuses: every)
    when:
        hold = hold_and_charge(widget, buyer) or fail
    then:
        no_hold_left = inventory.snapshot().holds_of(widget).is_empty()
        back_on_the_shelf = (inventory.snapshot().available_of(widget) == 1)
```

**What makes it end to end:**
- **Only the outside may be faked.** An acceptance test may fake a capability only if its service is an actor of kind
  `external_system`, or if it is `clock` or `random`. Every store, every piece of shared state and every command inside
  the system is real.
- **Roles are given, not forged.** `acting.as` exists only in tests, and gives the test the role the scenario's use case
  is taken by. A journey test starts in its journey's starting role, and earns the others through its stages.
- **Commands are delivered.** The runner delivers every enqueued and submitted command to its handler, and runs every
  workflow to an end or a durable wait, before `then`. Its scheduler is the controllable one of proposal § 3.14, so the test is
  deterministic, and `faults` still apply.
- **The runner checks the route, not just the result.** It records each entry into a feature entry that a step binds,
  with how that entry ended. A scenario is covered only if:
  - the bound entries were entered in step order (other calls in between are allowed);
  - every one before the scenario's last step succeeded;
  - the last one ended as the scenario says: in success for the main flow, or in one of the alternative's failure cases
    for an alternative.

  A test that declares a scenario and goes another way fails, and names the step where it left the route. Without this,
  an acceptance test could claim a scenario while testing nothing.
- **A journey test** runs its stages in order, as one test. Time passes between them through the fake clock
  (`clock.advance(24h)`), and `crash after commit` between stages checks that a day's wait survives a restart.

**What it does not cover.** An acceptance test runs in Y's deterministic harness, in one process. Smoke tests against a
deployed system are useful, and stay outside the gate. Performance is not measured here either, because time does not
pass on a fake clock while the program computes (§ 9.3).

---

## 8. The product owner, and what they approve

**A behaviour declaration's meaning belongs to the product owner of its domain.**

- **Each behaviour declaration has a meaning hash**, like a function's semantic hash (proposal § 4.4). It is taken over:
  - its documentation, after formatting;
  - its actor and roles, and the role transitions of a feature;
  - its `ranking` and `requires`;
  - its steps, their order and their actors;
  - its alternatives and their outcomes;
  - its stages;
  - a domain's importance, journeys and terms.

  It is **not** taken over `entries`, `operations`, `abilities` or `includes`. Those are how the system delivers the
  meaning, not the meaning itself.
- **A release build requires every behaviour declaration's current meaning hash to be approved** in the approvals ledger
  (proposal § 4.5), by a holder of its domain's owner role. A domain's own meaning is approved by the holder of the package's
  `product_owner` role. An unapproved declaration builds and tests for development, and blocks a release.
- **An agent cannot approve a meaning, and cannot change one unseen.** Approvals are signed. Who holds a role, and the
  keys they sign with, are the repository's: zizd's `contributors.json` lists each person's passkey and the roles the
  repository's owners gave them. An agent's key is never accepted for an owner role.
  - A change in meaning that an agent makes is a proposal, shown to the domain's owner first.
  - The test the change was made to satisfy keeps failing the release until the owner approves it.
  - This is the rule *AI may not waive failed compiler checks*, one level up.
- **Code can force a product decision, and that is the point.** A change that adds a failure case to a feature entry
  that a step binds leaves the use case uncompiled until it has an alternative for it. The new alternative changes the
  meaning, so the domain's owner decides what the customer experiences when that failure happens.

**The review packet** gets new sections, shown before all others:

```text
$ y review main..pay-by-card

Work                                            item src/shop#backlog/pay-by-card   tasks 3 of 3
Behaviour                                       awaits the owner of ordering
  ~ shop.ordering.buy_an_item                     alternative added: charge.unreachable = undelivered.abandoned
Reach
  + shop.ordering.card_checkout                   now reaches http<service=shop.payments.gateway>
Blocked
  ! shop.ordering.instant_checkout                within 1s; payment_gateway takes at least 2s
Collateral                                      shop.ordering.collect_at_counter   (shares shop.checkout.holds)
Acceptance                                      buy_an_item 5 of 5 scenarios; order_and_collect 1 of 1
Done                                            4 of 5 gates passed; waiting: security review (reach widened)
Signatures
  …
```

- **Reach widened** works as *authority widened* does. A construct that now reaches a capability, a store, a command or
  a service that it did not reach before is always shown. Each construct's reach signature is pinned in its constraint
  file (inferred, then pinned; proposal § 1.2), so the change shows in the diff as well.
- The rest of the packet is grouped by construct, ordered by domain importance, then impact, then frequency. The
  sampler's chance of showing a body rises with the impact of the constructs it belongs to.

---

## 9. Requirements, limitations and performance

### 9.1 The vocabulary

| Quality | `requires` (journey, use case, feature) | `provides` (ability, outside system) | How it combines along a route |
| --- | --- | --- | --- |
| `within` / `latency` | `within: 3s`: the system's part finishes in 3s | `latency: at least 2s` (a floor), `at most 5s` (a ceiling) | Adds along steps; the largest among the tasks of one scope |
| `throughput` | `throughput: at least 200 per 1s` | `throughput: at most 50 per 1s` | The smallest along the route |
| `availability` | `availability: 99.9%` | `availability: 99.5%` | Multiplies along serial dependencies |
| `cost` | `cost: at most 5isk` | `cost: at least 3isk` | Adds |
| A property | `needs: batched_charges` | `cannot: batched_charges` | Any `cannot` on the route rules it out |

- Every quantity has a unit (proposal § 3.3): `within: 3` does not compile.
- **The vocabulary is closed.** Qualities that do not combine along a route, such as "secure" or "consistent", are not
  in it. They stay prose: the `constraints:` role of a feature, or a zspace document.
- **`ranking` is not a quality.** It is the domain owner's judgement:
  - `impact` (`minor`, `major`, `critical`) says how much a failure hurts;
  - `frequency` estimates how often the construct happens.

  With the domain's importance, ranking orders the review packet, slices, attribution, and the tiers of the definition
  of done (§ 11.3).

### 9.2 Blocked constructs

The compiler combines the `provides` of everything in a construct's reach along its route, and compares the result with
the construct's `requires`.

- **When they cannot both hold, the construct is blocked.** Its diagnostic names the limitation, and the route that
  reaches it:

  ```text
  error[Y0901]: requirement cannot be met
    --> src/shop/ordering.behaviour.y:88:9
     |
  88 |         within: 1s
     |         ^^^^^^^^^^ `instant_checkout` must finish within 1s
     |
     = blocked by: `payment_gateway` takes at least 2s (src/shop/payments.behaviour.y:12)
     = along: buy_an_item > charge uses card_checkout.charge_card > take_payment: shop.payments.cards.charge
     = to unblock: the owner of ordering relaxes the requirement, or an `enabler` removes the limitation from `take_payment`
  ```

- A blocked construct is an error in a release build, and a warning otherwise. `y status` lists it, with what blocks it.
  `y zspace` projects it as a `blockers` record whose `unblockWhen` names the limitation (§ 12). So a feature that needs
  an ability to have something it cannot have is known to wait on that ability before anyone starts building it.
- **Only floors and ceilings prove anything.** A floor that already exceeds a requirement proves the requirement cannot
  be met. That is the robust direction, and the one an owner most needs to hear. Proving that a requirement *will* be
  met needs a ceiling on everything along the route, computation included, which source rarely has.

### 9.3 Three numbers, kept apart

| Number | Where it lives | Written by |
| --- | --- | --- |
| **Required** | `requires`, in source | The domain's owner |
| **Estimated** | Computed by the compiler: the floors, and the ceiling of the waits along the route (every wait in Y is bounded, proposal § 3.8) | Nobody |
| **Observed** | A facts file the build is given, never source: readings from a benchmark run or from production | The tool that measured them |

- **`deadline_exceeds_requirement`** is a lint. It reports a feature entry bound to a step whose own wait bound
  (`within 30s`) is longer than its construct's `within` (`3s`). The code is allowed to make the customer wait longer
  than the product allows. An agent should tighten the bound, or explain why with a `because`.
- **Percentiles are observed, never added up.** The p95 of a route is not the sum of its steps' p95s. Statistical
  requirements (`latency p95: 800ms`) are checked against observed readings. Static reasoning uses only floors and
  ceilings.
- `y explain use case buy_an_item` prints all three side by side, with the route behind each estimate.

---

## 10. The purpose trace

**Every log entry, metric and trace span names the purpose it was produced for:**

```text
error  shop.payments.cards.charge#declined_unexpectedly
  purpose   ordering › shopper.customer › order_and_collect › buy_an_item › card_checkout › take_payment
  ranking   core · critical · ~1 500 per 24h
```

Each level of the trace comes from the place that can know it, and the trace says how far each level can be trusted:

| Level | Comes from | Trust |
| --- | --- | --- |
| Ability, operation | The code that is running: every operation belongs to one ability (§ 4.6) | Exact |
| Feature | The feature entry at the bottom of the stack, by membership (§ 6) | Exact |
| Actor and role | The `acting<role=…>` capability the entry holds (§ 5) | Exact, because the server established it |
| Use case, journey | Stated by the touchpoint where the actor acts, and carried across processes | Claimed. Checked against the feature: a use case whose steps do not bind the entered feature is recorded as *unattributed* |
| Domain | The journey's domain | As the journey's |

- **No program needs code for it.** Every process boundary in Y is a capability (`http`, commands, workflows), so the
  runtime carries the trace across every one, as W3C Trace Context and Baggage. Services not written in Y take part.
  Where the touchpoint states nothing, the toolchain names the use cases whose steps bind the entered feature: one is
  exact, and several are listed as candidates.
- **It is write-only.** No program can read the purpose trace, so nothing can branch on it. That is also why a claimed
  journey from a client is harmless: a client that lies about its journey only mislabels telemetry.
- **It names roles, never people.** A person's identity, if a log needs one, is a separate field with its own rules.
  The trace is not sent to outside systems that are not ours.
- **It closes the loop.** An error in production arrives already ranked, and already anchored to the use case it
  broke. It can open an item anchored there (§ 11), which an agent takes with `y slice` (§ 13).

---

## 11. Work: tickets, commits and pull requests

This section is not the language. It is how work on a Y program is recorded and gated, using what the language makes
computable. Work lives in the repository's zspace work documents (zspace draft 7 § 8.5: `plan`, `backlog`, `tasks`),
in git, and a work tracker (zeerah, for zazz) edits them. Y depends on no tracker.

### 11.1 Every unit of work is a ticket

```text
roadmap milestone                (a date, for stakeholders)
  └─ plan, the epic              anchored to a domain or a journey
       └─ item                   a backlog record; created or accepted by a person; anchored to a construct
            └─ task              created by an agent or a person; part of the item, or of another task
                 └─ commits      each names its task; squashed to one commit per task when merged
pull request = one item and its tasks
```

- **An item names the construct it changes.** This is zspace's anchor rule (every backlog item `affects` a capability,
  feature, journey, use case, operation, component or requirement), extended to domains and toolboxes, and resolved by
  stable name. An item about something that has no construct yet anchors to a requirement, or to the domain it will
  belong to.
- **People create items; agents create tasks.** An agent may propose an item, and it counts once a person accepts it.
  This keeps the rule honest: an agent able to create items would create one per commit, and the rule would hold
  without meaning anything. People decide what is worth doing. Agents decide how to do it.
- **An epic is a plan anchored to a domain or a journey.** Domains are permanent; epics end.
- **The ticket is the agent's memory.** Agent sessions are ephemeral. An item's comments, and its tasks with their
  branches and commits, are where the *why* survives from one session to the next. They are the context a new agent
  reads first.
- **Ids are never reused.** Done items and tasks are deleted from the zspace (work ends by being deleted), so a commit's
  trailer resolves through git's history. That works only if an id is never given to anything else.

### 11.2 Every commit names a task

- **A commit carries at least one `Task:` trailer**, naming a task by its zspace reference:
  `Task: src/shop#tasks/release-hold-on-decline`. The task's item, through its anchor, leads to the construct, and so to
  its domain's owner.
- **The pipeline rejects a commit that names no task**, or a task that does not exist, or one that is not in `doing` or
  `review`. That check belongs to a machine. A reviewer's attention goes to what a machine cannot judge: whether this
  commit really serves this task.
- **The toolchain helps the reviewer with that.** Semantic diff (proposal § 4.4) gives the declarations whose meaning changed.
  Membership and reach give the constructs they belong to, or are reached by.
  - A commit that affects nothing under its item's anchor is the error `work_not_affected`: the trailer is wrong, or the
    commit is.
  - Constructs that it affects outside the anchor are **collateral**, always shown in the review packet.
  - A file that is not Y (a document, a build script) affects the area it is in.
- **A pull request is one item and its tasks.** It merges as one commit per task, each with its trailer, so on the main
  branch a commit is a unit of work. Fix-up and review commits disappear into their task's squash.

### 11.3 The definition of done is computed

Nothing reaches production until its item is done. **Steps that a machine can verify are gates. Only steps that need a
person are tasks.** A machine-checkable step written as a task would be ticked off mechanically, and would hide which
steps carry real judgement.

| Step | Kind | Required for |
| --- | --- | --- |
| Builds on the main branch: the purpose rules (§ 3), layers, roles | Gate | Every item |
| Paths covered (proposal § 3.14); acceptance scenarios covered (§ 7) | Gate | Every item |
| `work_not_affected` clear; the zspace output up to date (§ 12) | Gate | Every item |
| Review of the work against its anchor | Task, for a person | Every item |
| The owner approves each changed meaning (§ 8) | Task, for the domain's owner | Every item that changes a meaning |
| Security review | Task, for a person | An item that widens reach or authority |
| Observed figures within `requires` (§ 9.3) | Gate, on a benchmark's readings | An item on a construct that has `requires` and impact `major` or `critical` |
| The operator's journey sees the new failure cases | Gate, on acceptance tests | An item that adds an alternative to a `critical` construct |

- **The toolchain creates the person-tasks.** When a change widens reach, it adds the security-review task to the item.
  When a meaning changes, it adds the approval task, assigned to the domain's owner role. A person-task can only be
  closed by a person holding the role it names.
- **An item is done when every step its tier requires is met.** Its anchored scenarios pass, its meanings are approved,
  and its person-tasks are closed. Then it is deleted, as zspace knowledge rules say: "work ends by being deleted".
- **The emergency path.** An incident can release with steps deferred. Each deferral is a claim (`because "…"`, proposal § 3.15),
  shown in the release record, and becomes a task on the item with a deadline (`claimedUntil`). The item is not done,
  and is listed as overdue once the deadline passes.

### 11.4 Cadence: no sprints, an approval window

A sprint exists to plan against limited capacity, to protect a team's focus, to give stakeholders a rhythm, and to
batch reviews and decisions.
- **The first two do not apply to agents.** Their capacity scales on demand, and is measured in cost and time, not
  points. They do not lose focus when priorities change.
- **The last two are about people, and matter more than before.** People's attention is now the bottleneck.

zspace already decided that a time box is not a kind: work is grouped by `plan`, placed in time by `roadmap`, and moves
by its state. This draft keeps that, and adds:

- **An approval window**, a regular time when the domains' owners:
  - approve the changed meanings;
  - accept done items;
  - answer open decisions;
  - review what the roadmap's next milestone needs.
- **Limits on work in progress at the human gates**, not on agents' work. Items awaiting review, and meanings awaiting an
  owner, are capped. Agents can produce far more than people can take in, and an unlimited queue turns review into
  rubber-stamping.
- **Planning chooses purposes.** It chooses which journeys, use cases and features change next. Agents pull tasks
  continuously.
- **Estimates are ranges of cost and duration** (zspace's `estimation`), not points.
- **Stand-ups are generated** from task states, and blockers from the zspace app's *Waiting* list.
- **Retrospectives end in changes to the process:** lints, gates, skills and tiers. Improvements are written where a
  machine applies them, not resolved and remembered.

Agents are never given sprint goals. An agent aiming to be done by a date would close items early, or split them to
fit. The computed definition of done prevents the first, and having no date prevents the second.

### 11.5 Where each rule is held

| Rule | Held by |
| --- | --- |
| The purpose rules, the layers, roles (§ 3, § 5) | The Y compiler |
| Acceptance coverage, approved meanings, no blocked constructs (§ 7, § 8, § 9) | The Y release build |
| The purpose trace (§ 10) | The Y runtime, write-only |
| Items anchored to constructs; people create items, agents create tasks | The zspace work documents, and the tracker that edits them |
| Every commit names a task; one commit per task on the main branch; the definition of done | The pipeline (zizd), with what `y review` and `y status` compute |
| The work really does what its task says | The reviewer, shown the collateral |

---

## 12. The zspace is an output

`y zspace` writes the program's zspace in the directory form (zspace § 4.3), from the elaborated program. It is an
output of the compiler, like the oracle projections (working design § 26), so the language does not follow the
standard's drafts. When the standard changes, the projection changes, and Y's syntax does not.

| Y | zspace | How |
| --- | --- | --- |
| A folder of modules | An area; a component per module and per sub-folder | Derived |
| A toolbox | Its components, marked as a toolbox | Declared |
| Structures, types, traits, implementations | `class` | Derived |
| `state` and `transition` | `state`, one per machine | Derived |
| Feature entries, ability operations | `operation` (command or query, from authority) | Derived |
| Programs, the manifest's root capabilities, services | `deployment` | Derived, where the manifest says |
| Every function | A flowchart: its named decisions as branches, calls as links to the callee's flowchart, coverage per path | Derived; § 15 asks how it enters the standard |
| `domain` | An area of its own, `domains/<name>`, holding its behaviour views; its `area` and `glossary` documents | Declared |
| `actor` and its roles | `actor` | Declared |
| `journey`, `use case` | `user-journey`, `use-case`, in their domain's area | Declared |
| `feature`, `ability` | `feature`, `capability`, in their owning domain's area, linked to each other and to the use cases by `relatedViews` | Declared |
| `requires` | `quality-requirements` | Declared |
| `provides` floors and ceilings, `cannot` | `limitations` | Declared |
| A blocked construct | `blockers` | Computed |
| A use case with a `not_implemented` step | `requirements`, with `evidenceStatus: proposed` | Computed |
| `gap:`, `defect:`, `blocked:` | `backlog`, anchored to the constructs whose reach includes the gap | Computed |

- **A domain is an area, though not a folder.** The standard allows that: "an area is a named part of the described
  system … the standard does not say which". Behaviour views then sit in the domain that owns them, and code views in
  the folders that hold the code.
- **Every view is `source-verified`,** with its sources the exact declarations it was read from. The standard's warning,
  that a well-formed zspace is not thereby true (§ 10 of the standard), no longer applies to the views: they cannot
  drift from code that compiles.
- **A construct's reference is derived from its name.** `shop.ordering.buy_an_item` in the domain `ordering` is the
  record `buy_an_item` of the document `domains/ordering#use-case`.
  - Hand-written knowledge documents (vision, decisions, risks, runbooks and the rest) and work documents sit beside the
    generated ones, and refer to them by these references.
  - A generated file carries an extension field that marks it as generated. `y zspace` rewrites only files that carry
    that field, and a hand-written file never carries it.
- **Cyberspace can walk a construct's route.** The explorer guesses today which parts a use case touches (*inferred …
  and marked as such*). With reach and membership in the projection, a journey lights exactly its code:
  - its features' and abilities' members first;
  - the rest of the reach dimmer, and tools dimmest;
  - the route of each step, from its entry down.

  Every function is a flowchart one click away, and every node in it is a link.

---

## 13. What an agent asks instead of searching

| Command | Answers |
| --- | --- |
| `y slice <construct>` | The construct's members, then the rest of its reach by module, with tools folded; the tests that cover it; its gaps; its requirements, blockers and approvals; the open items anchored to it. As JSON for agents, and as text |
| `y reach <construct>` | The capabilities, stores, commands, services and actors it can touch, each with the route that reaches it |
| `y affected-by <declaration>` | Every construct the declaration belongs to or is reached by, up the chain to the domains, ordered by importance, impact and frequency |
| `y explain <construct>` | Required, estimated and observed figures; coverage of its scenarios; whether its meaning is approved |
| `y status` | Gaps, blocked constructs, unapproved meanings, items not done, deferred steps past their deadline |

An agent given a task starts from its item's anchor, and runs `y slice`. It does not search the repository: what the
construct depends on, and what depends on it, is known.

---

## 14. Changes to `Y-proposal.md`

| Section | Change |
| --- | --- |
| § 1.4 Names are identities | Behaviour constructs, roles, steps, alternatives and stages have stable identities too: `shop.ordering.buy_an_item > charge.declined` |
| § 3.2 Declarations and documentation | New declaration kinds: `domain`, `actor`, `journey`, `use case`, `feature`, `ability`, `toolbox`, `property`, in behaviour modules only, with their roles (§ 4). "Traceability is one role, not an ontology" is replaced by § 1 of this draft; `satisfies:` keeps its links to requirement documents |
| § 3.7 Authority and effects | Roles are capabilities, `acting<role=…>`, created only by features that turn into them (§ 5). A service may be an actor's (`for service …`). Log, metric and span entries carry the purpose trace (§ 10) |
| § 3.14 Tests | The second coverage tier (§ 7): `covers use case …` and `covers journey …`. Acceptance tests may hold several statements in `when`, may fake only the outside, get roles only from `acting.as`, and are checked against their route |
| § 3.16 Gaps | A step, entry or operation that is `not_implemented` makes its construct a gap. `y status` also lists blocked constructs, unapproved meanings and deferred steps |
| § 3.19 Levels | Behaviour modules are at level `data`; a toolbox is pinned at `structured` or below |
| § 4.4 Compatibility signatures | Each construct has a reach signature, pinned in its constraint file, and a meaning hash |
| § 4.5 The review packet | Sections *Work*, *Behaviour*, *Reach*, *Blocked*, *Collateral*, *Acceptance* and *Done*, always shown and shown first; the rest grouped and sampled by importance, impact and frequency. The ledger records approvals by role and domain |
| § 9 Milestones | See below |
| Appendix | New words (below) |

**Milestones.** None of this needs a new milestone. It rides on the existing ones:

| # | Adds |
| --- | --- |
| M1 | Behaviour modules and their declarations: names, bindings, exhaustiveness of alternatives, `includes`, the purpose rules `P1`–`P7`, roles in journeys; `y zspace` for the derived structure views and flowcharts (named decisions are M1 already) |
| M3 | Reach through calls and capabilities; the layers `L1`–`L4`; `acting<role=…>`; acceptance tests, route checking and the second coverage gate; `y slice`, `y reach`, `y affected-by` |
| M4 | `within` along routes: floors, wait ceilings, blocked constructs, `deadline_exceeds_requirement` |
| M5 | Reach through commands, handlers and workflows; `undelivered.abandoned` as an alternative; journey tests across restarts |
| M6 | Meaning hashes, owner roles and signed approvals; `work_not_affected` and collateral; the computed definition of done; the review packet's new sections |
| Later | The purpose trace at run time |

**Reserved words.**
- Declarations: `domain`, `actor`, `journey`, `use` (in `use case`), `feature`, `ability`, `toolbox`, `property`,
  `behaviour` (in `behaviour module`).
- Contextual, inside behaviour declarations only: `by`, `uses`, `turns`, `into`, `for service`, `importance`, `core`,
  `supporting`, `generic`, `terms`, `roles`, `ranking`, `impact`, `frequency`, `minor`, `major`, `critical`,
  `requires`, `provides`, `needs`, `cannot`, `steps`, `alternatives`, `stages`, `journeys`, `entries`, `abilities`,
  `operations`, `includes`, `area`, `declaration`, `except`, `at least`, `at most`, `per`, `person`,
  `external_system`, `agent`.

---

## 15. Questions for the owner

Each is a `decisions` record with `status: open` in the root area of this repository's zspace
([`decisions`](../.zazzcat-com/parts/decisions.json)), which the zspace app lists under *Waiting*.

1. **`ability` or `capability`.** The zspace standard's *capability* is Y's `ability` here, because Y's authority values
   are capabilities, and roles now are too. Alternatives: rename Y's authority values (`authority<…>`) and give
   *capability* to the behaviour; or accept the clash.
2. **The ranking scale.** Is the scale the drafted one or another? The draft has the domain's importance as `core`,
   `supporting` or `generic`, a construct's `impact` on three levels, and `frequency` as a rate, all mandatory.
   Alternatives: a scale each package declares, or ranking on journeys only.
3. **The qualities of v1.** All four quantities and properties (§ 9.1), or `within` and properties first, with
   throughput, availability and cost after the runtime exists to measure them?
4. **The scope of approval.** Must every behaviour declaration be approved by its domain's owner before a release, as
   drafted, or only those at or above an impact? Is an approval signed with the zizd passkey, or recorded another way?
5. **The tiers of the definition of done.** Which steps does each tier require (§ 11.3)? May an emergency release defer
   steps, and for how long?
6. **The approval window.** How often does the window come round, and what are the limits on work in progress at the
   human gates?
7. **Flowcharts in the zspace.** An extension kind (`x-<id>-flowchart`, which today's explorer skips), or a `flowchart`
   kind proposed to the zspace standard?
