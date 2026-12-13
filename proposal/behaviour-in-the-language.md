# Purpose in the language: domains, journeys, use cases, features, capabilities, and what they oblige

**Status:** Draft, sixth revision. The language owner approved its direction on 2026-12-04, the purpose chain on
2026-12-10, and on 2026-12-11 the changes of the third revision and this one:
- one meaning of *capability*;
- subdomains;
- requirements, citations and knowledge as declarations;
- stewards (the name is settled), and signed attestations as the only way through a gate, kept in git notes and in
  zizd;
- agent review for low-risk changes;
- work records (items, tasks, findings) as Y declarations;
- signed commits, whose history holds signatures rather than email addresses;
- `operation` as the one word for a call;
- a lint for unseparated words, and layered dictionaries of common words;
- requirements on imports;
- planned versions of constructs, in place of plans; no epics or sprints in the language;
- approval windows in the tracker;
- derived diagrams;
- the ranking scheme of § 7.4;
- journey groups above journeys, identified, like everything else, by their paths.

No question waits on the owner (§ 18).
**Amends:** [`Y-proposal.md`](Y-proposal.md) § 1.4, § 3.1, § 3.2, § 3.7, § 3.14, § 3.16, § 3.19, § 4.4, § 4.5, § 9 and
the appendix (§ 17 lists each change).
**Syntax:** illustrative, as everywhere in Y (working design § 31). The semantics are what this draft proposes.
**References:** a bare section number (§ 7) is this draft's; *proposal § 3.7* is a section of `Y-proposal.md`.

---

## 0. The proposal on one page

Y already knows a great deal about a program:
- Every declaration and every decision has a stable name (proposal § 1.4).
- Every outside effect passes through a capability that the code holds (proposal § 3.7).
- Commands are typed, so the edge from a submitter to its handler is known.
- Every path of every function is enumerated, and must be tested (proposal § 3.14).

What Y does not know is **what the program is for**, **what is required of it**, and **who answers for it**. That
knowledge lives in documents and tickets, which drift, and which no tool can check against the code.

This draft brings it into the repository, as Y, and makes it the frame that code hangs from.

1. **Everything written about the system is Y, in the repository** (§ 1, § 2). Each kind of file declares what it is
   on its first line (`component`, `domain`, `terminology`, `dictionary`, `citations`, `stewards`, `document`, `work`).
   Everything is identified by its path, which a rename carries everywhere it is used (§ 2.2), and the compiler checks whatever can be checked. Whatever lives outside the repository is cited (§ 8).
   The zspace is generated from all of it (§ 16).
2. **Purpose is one chain, with no loose ends and no shortcuts** (§ 3, § 4):

   ```text
   domain ─▶ journey ─▶ use case ─▶ feature ─▶ capability ─▶ code ─▶ toolboxes of tools
       └─ subdomains    actors take part, in roles that features establish

   journey groups gather journeys and groups, with any number of parents, and give no order
   ```

   Every journey is in a domain. Every use case has an actor and is used by a journey. Every feature is used by a use
   case. Every capability is used by a feature. Every tool is reached from a feature or a capability. Every declaration
   belongs somewhere. Above journeys, domains say who answers for them, and journey groups say how they are organised
   (§ 4.4).
3. **A capability is one thing** (§ 5). It is an unforgeable value that grants authority. The system's capabilities
   (`clock`, `http<…>`, `store<…>`) and the capabilities a program declares (`take_payment`) are the same kind of
   value, so the layers of the chain are enforced by authority.
4. **Requirements are declarations** (§ 7). Functional and quality requirements have named acceptance criteria. They
   are realised by use cases and features, and enforced by constraints. They meet the limitations of capabilities,
   outside systems and imported code.
5. **Every gate is passed by a signed attestation about a commit** (§ 11). A test run, a build, a measurement, a review
   and an approval each produce one. CI/CD computes which attestations a change needs, from its risk.
6. **Stewards answer for things** (§ 10). A steward is a responsible party for a set of topics: meaning, code,
   security, licences, privacy, operations. Stewardship attaches to anything with an identity, and cascades. A change
   cannot reach production until each steward it touches has attested it, either by a person or, where the risk is low
   enough, by a review agent.
7. **The runtime knows the purpose** (§ 13). Every log entry and trace carries the domain, actor role, journey, use
   case, feature and capability that were being exercised. No code can read them.
8. **Every unit of work is a ticket, declared in Y** (§ 14). Items, tasks and findings are declarations in work
   files. Every commit is signed and names a task, and a pull request is one item and its tasks. A finding is
   resolved by deleting it.
9. **A planned change is a second version of a construct** (§ 14.4): the journey, use case or feature as it should
   be, declared beside the one that is. The compiler counts the gap between them, so progress is measured, not
   estimated. Epics and sprints are not part of the language; time is read from the history afterwards.
10. **The zspace is an output** (§ 16), and an agent asks the compiler instead of searching (§ 15).

Code never learns *why* it is running. It may hold *who* is acting, as a capability. It can never read the journey,
use case or feature that the purpose trace records, and nothing can branch on them.

---

## 1. What changes, and the principle behind it

`Y-proposal.md` § 3.2 decided that **"traceability is one role, not an ontology"**. Under that decision, `satisfies:`
was all that survived of ai.lang's five-layer graph, and "the organisational layers (visions, personas, owners,
on-call) belong in documents the links point to, not in the language".

This draft replaces that decision with one principle:

> **Everything written about the system lives in its repository, as Y, with an identity. The compiler checks whatever
> can be checked, a review agent looks for what cannot, and whatever lives outside the repository is cited.**

- **Declared in Y** (§ 4 to § 10):
  - domains and subdomains, actors and their roles, journeys and journey groups, use cases, features, capabilities and
    toolboxes;
  - requirements and quality requirements;
  - decisions, risks, runbooks, documents and diagrams;
  - terminology, and the dictionaries of common words;
  - citations, imported packages among them;
  - stewards;
  - planned versions of any of these (§ 14.4);
  - work: items, tasks and findings.
- **Each kind has at least one edge the compiler checks.** At the least, its references resolve. Most kinds have more:
  coverage, approvals, blockers, layers or acceptance. A kind with no checkable edge would only be prose with an id.
- **Kept in the tracker, and cited:** vision and roadmap. They are about direction and time, not about the system, and
  they live in zeerah.
- **Work is declared, but kept apart.** Items, tasks and findings are declarations in work files (§ 14). They
  name the constructs they change; nothing in code or purpose names them. The tracker (zeerah) reads and writes them,
  and Y depends on no tracker.
- **`satisfies:` is retired.** A requirement is a declaration that names what realises it (§ 7), so a link from code to
  a requirement is never needed. Links in documentation to anything outside the repository are citations (§ 8).

Tie-break 1 of the proposal (proposal § 1.5) is why: "gives the compiler more semantic information". A link that lives
in prose, and points from code to a document, is one the compiler cannot check, and one that rots.

---

## 2. Every file is `.y`, and declares its kind

### 2.1 File kinds

**Every Y file ends in `.y`.** Its first line declares the kind of file it is, and its path, which must match the
file. A code file's first line, `component`, comes under the component's documentation (proposal § 3.1):

| First line | Holds |
| --- | --- |
| `component shop.checkout` | Code: functions, types, declared capabilities (§ 5), toolboxes (§ 4.8) |
| `domain shop.ordering` | A domain: its journeys, use cases, features, requirements, decisions, risks, runbooks and diagrams; and actors (§ 4) |
| `terminology shop.ordering.terms` | Terms (§ 9.2) |
| `dictionary shop.words` | Common words, abbreviations and words to avoid (§ 9.3) |
| `citations shop.references` | Citations, imported packages among them (§ 8) |
| `stewards shop.stewards` | Stewards, and the review rules they apply (§ 10) |
| `document shop.ordering.how_checkout_works` | Prose: constrained CommonMark, whose links and citations are checked (§ 9.1) |
| `work shop.ordering.work.faster_checkout` | One item, with its tasks and findings (§ 14) |

- **Domains share the file tree.** `domain shop.ordering.returns` is a subdomain of `domain shop.ordering`, because
  its path is inside it. The domain at the top of a package (`domain shop`) is the system as a whole. Actors are
  usually declared there.
- **Code imports only code.** A `component` that imports a file of any other kind is an error. The dependency points one
  way, from purpose to code, so a change to a journey never rebuilds the program, and code stays free of the purposes
  that use it.
- **Code may cite and use terms without importing them.** A `cites:` role names a citation (§ 8), and identifiers use
  terms (§ 9.2). The compiler resolves both by name, and neither makes the code depend on what it names.
- **Files other than code are at level `data`** (proposal § 3.19). They declare, and compute nothing.
- **Tests stay where they are computed to be.** `src/shop/ordering.test.y` holds the acceptance tests of
  `domain shop.ordering`.
- **A file may be generated.** A requirement edited in another tool, for example, is still a `.y` file in the
  repository, compiled and approved like any other. The generator must be deterministic. Its output carries a
  `generated by "…"` mark, so a hand edit to a generated file is reported.
- A package that declares no domain is unaffected by this draft. The obligations are opt-in per package, and the small
  examples in `examples/` need none.

### 2.2 Identity is the path

**Every named declaration is identified by its path,** as proposal § 1.4 has it: its file's kind and name, then each
declaration that holds it, then its own name (`shop.ordering.order_and_collect`, `shop.checkout.hold_and_charge`, a
stage `shop.ordering.order_and_collect.collect`). There is no other identity, and no file that keeps one.

- **Everything outside source refers by path:** coverage, the purpose trace, attestations, meaning approvals, the
  tracker's records and the zspace's record ids. People, source, diagnostics and records all use the same name.
- **Renaming or moving is a refactoring.** `y rename` and `y move` change the name and every reference to it, in source
  and in the records the repository keeps, and the commit shows it as a rename. A journey moved into another group
  keeps its path, since groups only refer to it (§ 4.4); a journey moved to another domain gets that domain's path, and
  its records go with it.
- **A rename made by hand is `identity_unclear`.** A commit that removes one path and adds another of the same kind
  could be a rename or a replacement. The fix asks which, offers *rename* when the two meaning hashes are equal, and
  carries the old path's records over if it was.
- **Records outside the repository** (signed attestations, an external tracker) name the path and the meaning hash, so
  a rename does not lose them.

This keeps proposal § 1.4, *Names are identities*, as it was. An earlier draft of this section pinned an opaque
identity per declaration in a generated `.identities` file beside each module. The file named every declaration a
second time, under synonyms that no person read, and looked like build output in the source tree, so it was dropped.
Containment by several parents (§ 4.4) needs no such identity: a journey contained by several groups is declared once,
and its path is where it is declared.

---

## 3. The purpose rules

### 3.1 No loose ends

| Rule | The construct must… |
| --- | --- |
| `P1` | A **domain** holds at least one journey or subdomain. Every **journey** belongs to exactly one domain |
| `P2` | A **journey** has an actor in a role, and at least two stages. Each stage's role is established before it (§ 6) |
| `P3` | A **use case** is taken by at least one actor role, and is used by at least one journey |
| `P4` | A **feature** is used by at least one use case: a step binds one of its operations |
| `P5` | A **declared capability** is used by at least one feature |
| `P6` | A **tool** is reached from a feature or a capability, through any chain of tools |
| `P7` | Every **declaration in code** belongs to a feature, a capability or a toolbox; tests aside |
| `P8` | Every **declaration** has a steward for each topic, directly or by cascade (§ 10) |
| `P9` | Every **requirement** is realised, or is a gap (§ 7) |
| `P10` | A **journey group** contains at least one journey or group, and is declared in one domain. Containment, and journeys run by stages, form no cycle (§ 4.4) |

Together, the rules leave no code without a purpose and no purpose without someone who answers for it. Purpose flows
down the chain: each link takes its purpose from the link above it, and a tool takes its purpose from whatever reaches
it.

Removing a purpose leaves something unused, and the rules then say what else can go. Retire a journey, and the build
reports every use case, feature, capability and tool that only it reached.

### 3.2 No shortcuts

| Rule | Meaning | Error |
| --- | --- | --- |
| `L1` | A use case's step binds a **feature's operation**, never a capability's | `layer_bypassed` |
| `L2` | A **declared capability's operations** are called only through its value, which only the features and capabilities that declare it hold (§ 5) | Authority: the call does not compile without the value |
| `L3` | Code of a capability never calls a **feature's operation**, and a tool never calls either | `layer_inverted` |
| `L4` | A **tool holds no capability** of any kind, so its level is `data`, `calculations` or `structured` | `tool_holds_capability` |

`L2` needs no rule of its own: Y's authority model already enforces it (§ 5). `L4` makes the tool boundary a compiler
check. Code that holds a capability has effects someone could observe, so it serves an actor, and must belong to a
feature or a capability.

### 3.3 When the rules are enforced

The purpose rules are **errors in every build of the main branch**, and so in every merge. On any other branch they are
warnings, so that work can go bottom-up while it is explored. A spike may build a capability before any feature uses
it. It cannot merge until the chain above it exists.

A planned construct (§ 14.4) counts as a user for these rules: a feature that only a planned use case uses is not a
loose end, and a planned feature may be used only by planned use cases. Retiring the planned use case brings the rules
back.

A construct that is declared but not built is not a loose end. A step, an operation or a requirement that is
`not_implemented` is a gap (proposal § 3.16): `y status` lists it, and the rules hold around it.

---

## 4. The declarations of the purpose chain

Every declaration has documentation in the closed grammar of proposal § 3.2. Its summary says what it is, and it has
roles of its own. Its sections come in a fixed order, as a test's do, and a missing mandatory section does not compile.

### 4.1 Domain

```y
domain shop.ordering

-------------------------------------------------------------------------------------------------------
Buying from the shop and getting what was bought.

stewards: ordering_product for meaning.
-------------------------------------------------------------------------------------------------------
domain ordering:
    ranking:
        importance: core
    journeys:
        order_and_collect
```

- **The file is the domain.** Its one `domain` declaration, named after the file's last segment, carries the
  domain's documentation and sections. Everything else in the file belongs to that domain.
- **A domain is permanent.** It is part of what the system is, as its journeys are.
- **Subdomains** are the domains whose paths lie inside it (`shop.ordering.returns`). They form a tree, so a subdomain
  has exactly one parent, and stewardship and terms cascade down it unless a subdomain names its own (§ 10, § 9.2).
- **Its importance ranks it** (§ 7.4).
- Journeys belong to exactly one domain. Use cases, features and capabilities may serve several. Each is declared in
  one domain, which owns it.
- Sections: `ranking` and `journeys` (`journeys` may be empty when the domain has subdomains).

### 4.2 Actor and roles

```y
-------------------------------------------------------------------------------------------------------
Someone who buys from the shop, on the site or at the counter.

goals: Get what they wanted, and collect it when they said they would.
-------------------------------------------------------------------------------------------------------
actor shopper is person:
    roles:
        -- Anyone on the site, signed in or not.
        visitor

        -- A shopper who has signed in, and may buy.
        customer


-------------------------------------------------------------------------------------------------------
The card processor that the shop charges through.

cites: gateway_terms.service_levels
-------------------------------------------------------------------------------------------------------
actor payment_gateway is external_system for service shop.payments.gateway:
    provides:
        latency: at least 2s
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

- An actor's kind is `person`, `external_system` or `agent`, as in the zspace standard. An actor is a role-holder, and
  never a named person.
- **Everything with effects that someone could observe serves an actor:** the operator, a scheduler (an `agent`) and
  outside systems included.
  - Observability is the operator's, and so has journeys, use cases, features, capabilities and acceptance tests like
    anything else. Example: the journey *diagnose a failure*, with the use case *find what failed, by journey*, the
    feature *structured log entries* and the capability *emit log entries*.
- **An outside system is the actor of a service** that code reaches through `http<service=…>`. Its limits are declared
  on it, and cite where they come from.
- **A role is written `actor.role`** (`shopper.customer`). An actor with no `roles` has one role, its own name.
- People who answer for the system without using it (teams, contacts, stakeholders) are not actors. They are stewards
  (§ 10).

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

        context: On the way to the shop.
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

- `by shopper.visitor` is the role the journey starts in.
- A stage uses a use case (`order uses buy_an_item`), runs a whole journey (`verify uses journey verify_identity`), or
  is taken by an actor away from the system (`travel by shopper.customer`). A journey that a stage runs starts in a
  role established before that stage, and the stage's outcome is that journey's.
- A journey may also **contain** journeys and journey groups, which gives no order (§ 4.4).
- Sections: `ranking` (mandatory), `stages` (mandatory, at least two), `contains`. Roles: `goal:` (mandatory). A stage's summary is
  what the person does there. Its roles are `context:`, `touchpoint:` and `outcome:`, all mandatory.

### 4.4 Journey group

**A journey is a progression towards an objective. A journey group gathers journeys and journey groups that belong
together, and implies no progression and no order.** These are the only two kinds above the use case: a portfolio, a
family, a macro journey or a sub-journey is a group or a journey, and the way they contain each other.

```y
-------------------------------------------------------------------------------------------------------
Everything a shopper does to get an item into their hands.
-------------------------------------------------------------------------------------------------------
journey group getting_the_item:
    contains:
        order_and_collect
        order_for_delivery
        shop.ordering.returns.return_an_item


-------------------------------------------------------------------------------------------------------
What a shopper can do from the phone app.
-------------------------------------------------------------------------------------------------------
journey group on_the_phone:
    contains:
        order_and_collect
        track_an_order
```

- **Both kinds contain any number of journeys and groups,** to any depth. A journey's `contains` is structure; its
  `stages` are its progression. Order comes only from stages, and a stage that runs a journey (§ 4.3) is the way to
  put one journey inside the progression of another.
- **A journey or group may have any number of parents.** `order_and_collect` is in both groups above, and is the same
  journey in each, unchanged. Several parents are for reuse; a context that needs the journey to go differently needs
  a different journey.
- **Containment forms no cycle,** directly or through any number of steps, and neither do journeys that stages run.
  Either is the error `containment_cycle`, which names the cycle. The whole structure is a directed acyclic graph.
- **Containment is written by the parent, and never by the member.** Moving a journey edits the groups it leaves and
  joins, and never the journey: its path (§ 2.2) and its meaning hash stay as they were. Adding or removing a
  member changes the parent's meaning, and its steward for meaning attests that.
- **Groups organise; domains answer.** The two structures do different jobs:

  | | Domain | Journey group |
  | --- | --- | --- |
  | Shape | A tree: one parent | A directed acyclic graph: any number of parents |
  | Says | Who answers for it, what its words mean, how important it is | How people find, report on and talk about journeys |
  | Cascades | Stewards, terms, importance | Nothing |
  | A journey has | Exactly one | Any number, or none |

  Nothing flows down a group, so several parents never conflict over who answers or what a word means. A group is
  declared in one domain, which answers for the group, and may contain journeys of any domain.
- **A group adds up what it contains.** Its weight is the sum of the journeys under it, each counted once however many
  paths reach it (§ 7.4). Gaps of planned changes, acceptance, findings and attestations add up the same way, and
  `y slice` takes a group like any construct.
- **A journey in no group is allowed.** A package that wants every journey grouped turns on the lint
  `ungrouped_journey`.
- Sections: `contains` (mandatory, at least one member). The summary of its documentation is mandatory; `goal:` is
  optional.

### 4.5 Use case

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
  system through **a feature's operation** (`hold uses card_checkout.hold_and_charge`). It is never a capability's
  operation (`L1`).
- **Every way a system step can end is named.** Each case of the operation's failure set is covered by exactly one
  alternative, or the use case does not compile, as a `conditional` must cover every member.
  - One alternative may take several cases: `hold.unavailable = (hold_error.unknown_item or hold_error.timed_out)`.
  - Alternatives name failure cases, never decisions inside a function, so a refactoring that keeps the signature keeps
    the use case.
- A command's handler also fails with `undelivered.abandoned` once its policy is exhausted (proposal § 3.10). So the
  use case has to say what the customer experiences when the gateway is unreachable for a day.
- An alternative ends the use case. A use case whose alternative rejoins the main flow is written as two use cases.
- Sections: `ranking` (mandatory), `steps` (mandatory), `alternatives`. Roles: `goal:`, `before:`, `after:` (all
  mandatory).

### 4.6 Feature

```y
-------------------------------------------------------------------------------------------------------
Buying with a card the shop already holds, in one round trip.

behaviour: An item is held and its charge queued in one transaction; the charge is made outside it.
outcome: The customer sees the item paid for, or is told why not.
-------------------------------------------------------------------------------------------------------
feature card_checkout:
    operations:
        shop.checkout.hold_and_charge
        shop.checkout.charge_card
    capabilities:
        hold_stock
        take_payment


-------------------------------------------------------------------------------------------------------
Signing in with a passkey.

behaviour: The shopper proves who they are with a passkey; the shop gives them a session.
outcome: The shopper acts as a customer until the session ends.
-------------------------------------------------------------------------------------------------------
feature passkey_sign_in turns shopper.visitor into shopper.customer:
    operations:
        shop.accounts.sign_in
    capabilities:
        verify_passkeys
```

- **A feature is a behaviour that a user would name.** Its **operations** are the functions, handlers and workflows
  that use-case steps bind. *Operation* is the one word this draft uses for something called: a feature's, a
  capability's, or a step's.
- **It declares the capabilities it uses**, inferred, then pinned (proposal § 1.2). Its operations hold those values as
  `injected` parameters, and the compiler checks the declared list against the authority they hold.
- **A feature says something.** `behaviour:` and `outcome:` are mandatory, and part of its meaning (§ 11.4). A feature
  that only passes a call through to one capability, and adds no constraint, requirement or step of its own, is the
  lint `pass_through_feature`.
- **`turns … into …`** makes the feature a transition between roles (§ 6).
- Sections: `operations` and `capabilities` (mandatory), `includes` (§ 12). Roles: `behaviour:` and `outcome:`
  (mandatory), `constraints:`.

### 4.7 Capability

A declared capability is code: a capability value, declared in a `component` (§ 5).

### 4.8 Toolbox

```y
-- Text the shop formats for people: prices, dates, quantities.
component shop.text


-- Every component of the folder `shop/text`, which holds no capability.
toolbox shop_text:
    includes:
        area shop.text
```

- A toolbox includes an `area` (a folder, with every component in it) or a `component` (one file, or a component
  inside one): `component shop.text.money`.

- **A tool is code with no purpose of its own.** Lists, maps, sorting, and text and date arithmetic are tools.
  - It holds no capability (`L4`), so nothing it does can be observed from outside, and it has no actor.
  - It takes its purpose from whatever reaches it (`P6`).
- **A toolbox is a declared shelf of tools**, usually a folder. Its level is pinned at `structured` or below, so the
  compiler checks that nothing in it holds a capability.
- *Component* is the unit code is divided into (proposal § 3.1), and keeps its meaning in component diagrams, where a
  toolbox is drawn like any other. *Tool* says what code is for, and *component* says how it is divided.
- Imported packages are toolboxes from outside, cited as dependencies (§ 8.2). One that holds effects (an HTTP client,
  for example) is reached through a capability, and is not a tool.
- In an AI-oriented language, *tool* also means an agent's tools. The specification defines the word once, here.

### 4.9 Property

```y
-- Several charges sent to the gateway as one request.
property batched_charges
```

A property is a named quality that is either there or not, and cannot be measured. Requirements may `need` it, and
capabilities and outside systems may declare that they `cannot` have it (§ 7.3).

---

## 5. One meaning of *capability*

**In Y, a capability is an unforgeable value that names something outside a function and grants the authority to use
it** (proposal § 3.7). A function can affect nothing outside itself except through the capabilities it holds as
`injected` parameters. Every capability descends from the program's root, `system`. A capability can be narrowed, and
never widened.

The zspace standard's *capability* ("what an area can do for someone, and who may ask") becomes the same thing. **A
declared capability is a capability value** that holds other capabilities, and offers its holders a narrower set of
operations. It is the object-capability pattern of wrapping authority in a narrower interface:

```y
-- Payments: taking them, and nothing else.
component shop.payments


------------------------------------------------------------------------------------------------
Takes payment for held items, and nothing else, through the card processor.

gateway: The card processor, as http<service=shop.payments.gateway>.
------------------------------------------------------------------------------------------------
capability take_payment:
    gateway is http<service=shop.payments.gateway>
    cannot:
        batched_charges


-------------------------------------------------------------------------
Charges a card for a hold.

hold: The hold being paid for, as hold_id.
amount: What to charge, as money<currency=isk>.

receipt: The processor's receipt, as charge_receipt.

fails charge_error.declined: The processor refused the charge.
-------------------------------------------------------------------------
operation charge(me, hold, amount) returns receipt fails charge_error:
    ...
```

- **The system's capabilities** (`clock`, `random`, `http<…>`, `file_system`, `store<…>`, `shared<…>`, `enqueue`,
  `submit`, …) and **declared capabilities** are the same kind of value. Roles are capabilities too
  (`acting<role=…>`, § 6). *Everything that grants authority is a capability*, and nothing else is.
- **A declared capability's operations are its surface.** Its fields are the capabilities it holds, which its holders
  cannot reach. It may hold other declared capabilities, and use them as a feature would.
- **It is made once, where the program is put together**, from the system's capabilities it holds:
  `take_payment.new(gateway: system.http(service: shop.payments.gateway))`. The compiler checks that this wiring is the
  only place it is made, as it checks every capability's derivation.
- **The layers become authority** (`L2`). A feature can call `take_payment.charge` only if it holds a `take_payment`.
  It holds one only if it declares the capability. The authority checks Y already has enforce the layering, and
  *authority widened* in the review packet covers declared capabilities with no extra work.
- **"Who may ask" is checkable.** It is the set of holders, which the compiler knows, together with the roles that
  their operations require (§ 6). `y zspace` projects a declared capability as the zspace `capability` view, with
  `access` computed from them.
- A declared capability may state what it `provides` and what it `cannot` have (§ 7.3), and its documentation may cite
  where those limits come from.

The word *ability*, from the earlier revisions, is gone.

---

## 6. Actors act in roles

**A role is a state of an actor, and a feature can change it.** `passkey_sign_in` turns `shopper.visitor` into
`shopper.customer`. This is typestate (working design § 17) applied to the actor.

- **A journey's roles are checked in order.** A journey starts in the role after `by`. Each stage's use case requires
  its role, and that role must hold when the stage begins. A role holds if it is the journey's starting role, or if an
  earlier stage used a feature that turns into it. A journey that pays before it signs in does not compile:

  ```text
  error[Y0910]: the actor is not yet in the role this stage needs
    --> src/shop/ordering.y:24:9
     |
  24 |         order uses buy_an_item
     |         ^^^^^^^^^^^^^^^^^^^^^^ `buy_an_item` is taken by `shopper.customer`
     |
     = the journey starts as `shopper.visitor`, and no stage before `order` turns it into `shopper.customer`
     = fix: add a stage that uses a use case with `passkey_sign_in` before `order`
  ```

- **A role is held at run time as a capability**, `acting<role=shopper.customer>`. Like every capability, it cannot be
  made from nothing.
  - Only the operations of a feature that `turns … into shopper.customer` may create one, from the authority of the
    capabilities they hold (`verify_passkeys`).
  - A feature's operation bound to a step of a `by shopper.customer` use case takes it as an `injected` parameter.
  - Where an operation does not take it, the lint `role_not_required` asks whether anyone may really call it, and a
    `because` answers.
- **Who is acting is authority; why is observability.** Code may hold the actor's role, because the server
  establishes it, and it can be trusted. Code may never read the journey, use case or feature it is running for
  (§ 13).

---

## 7. Requirements

### 7.1 Functional requirements

```y
-------------------------------------------------------------------------------------------------------
Stock is never sold twice.

rationale: A customer who paid for an item must be able to collect it.
cites: shop_policy.stock_promise
-------------------------------------------------------------------------------------------------------
requirement no_oversell:
    criteria:
        -- No item's available count is ever below zero.
        never_negative

        -- Every paid hold has a unit set aside for it.
        paid_means_held
    realised by:
        buy_an_item
        card_checkout
    enforced by:
        shop.inventory.stock.available_never_negative
```

- **A requirement says what the system must do, and how anyone can tell.** Each acceptance criterion is named, in Y's
  style, and must be met before the requirement's code reaches production.
- **`realised by`** names the use cases and features that deliver it. A requirement realised by nothing is a gap
  (`P9`): `y status` lists it, and `y zspace` projects it as a requirement that is not yet true.
- **`enforced by`** names the constraints that hold it: an `invariant` on a schema, a `where` or `ensures` clause, a
  region's `within` (proposal § 3.11, and the constraint language).
- **A criterion is met by proof or by test.**
  - If the compiler proves a constraint that enforces the criterion, the criterion is met, and the build's attestation
    says so (§ 11).
  - Otherwise an acceptance test must cover it: `covers requirement no_oversell > never_negative`.
  - A constraint demoted to a run-time check (proposal § 3.11) still needs the test.
- Sections: `criteria` (mandatory), `realised by`, `enforced by`. Roles: `rationale:`, `cites:`.

### 7.2 Quality requirements

```y
-------------------------------------------------------------------------------------------------------
Checkout finishes before the customer looks away.
-------------------------------------------------------------------------------------------------------
quality requirement instant_checkout:
    applies to:
        buy_an_item
    bounds:
        within: 1s
```

- **A quality requirement bounds a quality** of the constructs it applies to: a journey, use case, feature, capability
  or operation. It replaces the inline `requires:` sections of the earlier revisions.
- **It is checked twice:**
  - Against limitations, by the compiler. It can be **blocked** (§ 7.3).
  - Against observed readings, for acceptance. A performance test's recorded figure is the quality requirement's
    acceptance test, and its attestation is a measurement (§ 11.1).
- **Both kinds of requirement are part of the definition of done.** No code reaches production while a requirement it
  realises or touches has an unmet criterion.

### 7.3 Qualities, limitations and blocked constructs

| Quality | A quality requirement bounds it | A capability or outside system `provides` | How it combines along a route |
| --- | --- | --- | --- |
| `within` / `latency` | `within: 3s` | `latency: at least 2s` (a floor), `at most 5s` (a ceiling) | Adds along steps; the largest among the tasks of one scope |
| `throughput` | `throughput: at least 200 per 1s` | `throughput: at most 50 per 1s` | The smallest along the route |
| `availability` | `availability: 99.9%` | `availability: 99.5%` | Multiplies along serial dependencies |
| `cost` | `cost: at most 5isk` | `cost: at least 3isk` | Adds |
| A property | `needs: batched_charges` | `cannot: batched_charges` | Any `cannot` on the route rules it out |

- **All five are in v1's vocabulary, and the compiler checks them against limitations from the start.** Acceptance by
  observed readings comes for each quality as the runtime becomes able to measure it: `within` first, and throughput,
  availability and cost after it.
- Every quantity has a unit (proposal § 3.3). Qualities that do not combine along a route, such as "secure", are not in
  the vocabulary. They are requirements, met by review (§ 10) or by test.
- **When a bound and a limitation cannot both hold, the construct is blocked.** The diagnostic names the limitation,
  and the route that reaches it:

  ```text
  error[Y0901]: requirement cannot be met
    --> src/shop/ordering.y:88:9
     |
  88 |         within: 1s
     |         ^^^^^^^^^^ `instant_checkout` bounds `buy_an_item` to 1s
     |
     = blocked by: `payment_gateway` takes at least 2s (src/shop.y:31; cites gateway_terms.service_levels)
     = along: buy_an_item > charge uses card_checkout.charge_card > take_payment.charge
     = to unblock: the steward for meaning relaxes the requirement, or an `enabler` removes the limitation
  ```

  A blocked construct is an error in a release build, and a warning otherwise. `y status` lists it, with what blocks
  it.
- **Only floors and ceilings prove anything.** A floor that already exceeds a bound proves that it cannot be met.
  Proving that a bound *will* be met needs a ceiling on everything along the route, computation included, which source
  rarely has.
- **Three numbers are kept apart:**
  - the *required* number is in source;
  - the *estimated* number is computed from floors and wait ceilings (every wait in Y is bounded, proposal § 3.8);
  - the *observed* number is a reading, in a measurement attestation, and never in source.

  Percentiles are observed, never added up.
- **`deadline_exceeds_requirement`** is a lint. It reports an operation whose own wait bound (`within 30s`) is longer
  than a bound that applies to it (`1s`).

### 7.4 Ranking

**People rank in words; the toolchain computes in numbers.** The owner chose this scheme on 2026-12-11.

| Scale | Levels, lowest first | Ranks | Default value of each level |
| --- | --- | --- | --- |
| `importance` | `generic`, `supporting`, `core` | A domain | 1, 3, 10 |
| `impact` | `negligible`, `minor`, `moderate`, `major`, `critical` | A journey, a use case, a risk | 1, 10, 100, 1_000, 10_000 |
| `frequency` | `rare`, `occasional`, `regular`, `frequent`, `constant`; or a rate | A journey, a use case | 1 per 30d, 1 per 7d, 1 per 24h, 100 per 24h, 10_000 per 24h |
| `likelihood` | `rare`, `unlikely`, `possible`, `likely`, `almost_certain` | A risk | 0.001, 0.01, 0.1, 0.5, 0.9 per year |

- **Levels are written, never numbers.** A person can tell *major* from *critical*, but not 0.7 from 0.8, and a number
  invites an argument about its second digit. Levels are names, so they can be searched and checked like any other.
  Importance has DDD's three levels (core, supporting and generic subdomains); the others have five.
- **Each impact level is a step of ten.** Harm grows by orders of magnitude: a critical failure is not five times a
  negligible one. The levels are fixed; their values are defaults that a package may change, in one `ranking`
  declaration at the top of the package, which is pinned and touches the topic `meaning`.
- **A frequency is a quantity, so it is written as one when it is known** (`1_500 per 24h`). Once the runtime measures
  it (§ 13), the observed rate is shown beside the declared one.
- **A construct's weight is its expected harm per day:** its domain's importance × its impact × its frequency. A
  product is right, because these are quantities rather than ranks: a rare critical journey and a constant minor one
  can weigh the same, and should.
  - A feature or capability weighs the sum of the use cases that use it, so a capability under everything is heavy.
  - A journey group weighs the sum of the journeys under it, each counted once (§ 4.4).
  - Code weighs the sum of what reaches it. A declared risk adds its domain's importance × its impact × its likelihood
    (per day) to what it threatens.
- **Weights are shown as five classes**, one for each two orders of magnitude: `very_low` (below 1), `low` (below 100),
  `medium` (below 10_000), `high` (below 1_000_000), `very_high`. The review packet, the purpose trace, `y slice` and
  stewards' limits use classes; the numbers are there for whoever asks.
- **A change's risk is in the same classes** (§ 11.3): the weight of what it affects, times the chance that a change of
  its kind breaks it.
- **Nothing is normalised against anything else.** A construct's weight depends only on its own ranking and on what
  uses it. Adding a journey in one domain never changes whether a change in another may be attested by an agent alone.

**Why not 0..1, and why not 1–5.** Both were considered:
- 0..1 gives false precision. Normalising a rate to it against the package's other rates makes every weight move
  whenever a construct is added, and a product of three numbers below one shrinks towards zero.
- 1–5 says what five named levels say, but hides which end is worse. It also invites arithmetic that treats the steps
  as equal: 3 × 4 in a risk matrix, averages. That is the known failure of risk matrices; a step of ten per level
  avoids it.

---

## 8. Citations

### 8.1 Citing outside documents

```y
citations shop.references

-------------------------------------------------------------------------------------------------------
The card processor's terms, including its service levels.

relevance: Where the gateway's latency floor and availability come from.
-------------------------------------------------------------------------------------------------------
citation gateway_terms:
    title: "Merchant service terms"
    url: url"https://gateway.example/terms"
    version: "2026-03"
    retrieved: 2026-12-11
    parts:
        service_levels: "Section 7, Service levels"
```

- **A citation has an identity like anything else.** Its parts can be cited one by one: `gateway_terms.service_levels`.
- **Documentation cites by role**, in the style of every semantic comment: `cites: gateway_terms.service_levels,
  pci_dss`. The compiler checks that every id resolves.
- **A link in prose to anything outside the repository is the lint `uncited_link`.** Every outside dependency then has
  an id, a reason and a version, and the review packet shows new and changed citations.
- **Whether a target is still reachable, and unchanged, is a reading** made by a tool on a schedule, never by the
  build. A build stays deterministic.
- **Vision and roadmap are citations** of where they live, in the tracker. A roadmap there is the order in which
  planned changes (§ 14.4) are meant to land, with dates only where they are deadlines.
- `y zspace` projects citations as the `references` kind, whose fields (relevance, url, citation) are these.

### 8.2 Imports are citations with requirements

**Every imported package is a citation** of where it comes from, with the version and content hash the build uses, and
its licence:

```y
-------------------------------------------------------------------------------------------------------
Parsing and formatting of dates in the shop's time zones.

relevance: Collection days are shown in the customer's time zone.
-------------------------------------------------------------------------------------------------------
dependency calendar_kit:
    source: url"https://packages.example/calendar_kit"
    version: "3.2.1"
    hash: "sha256:…"
    licence: mit
```

- **Requirements apply to dependencies as to anything else.** A quality requirement may bound what every dependency
  must have:

  ```y
  -- Code we ship is under a licence we can ship.
  quality requirement shippable_dependencies:
      applies to:
          every dependency
      bounds:
          licence: one of (mit, apache_2_0, mpl_2_0)
          needs: security_reviewed
  ```

- **`security_reviewed` is met by an attestation, not a claim.** The security steward attests that exact version and
  hash (§ 10, § 11). Changing the version or the hash changes the citation, and the attestation no longer covers it.
- **A dependency is a toolbox from outside, or reached through a capability** (§ 4.8). The package manifest's root
  capabilities (proposal § 3.7) still say what authority it may ask for, and an upgrade that widens it is shown in the
  review packet, as it is today.

---

## 9. Knowledge as declarations

### 9.1 Decisions, risks, runbooks, documents and diagrams

| Kind | Declared in | What the compiler checks |
| --- | --- | --- |
| `decision` | A domain | What it governs exists. An `open` decision that `blocks` a construct blocks that construct's release, and `y status` lists it with who it waits on |
| `risk` | A domain | What it threatens exists, and what mitigates it resolves: a constraint, a test, a runbook. Its likelihood and impact (§ 7.4) add to the weight of what it threatens, and so to the risk of every change to it (§ 11.3). A risk above a threshold with no mitigation is a lint |
| `runbook` | A domain | A runbook is **a use case for the operator**. Its system steps bind features' operations, so it compiles, it has acceptance tests, and it stops compiling when it goes stale |
| `document` | Its own file | Its links and citations resolve, and its terms are defined (§ 9.2). A document that documents a construct (`documents: card_checkout`) is projected as that construct's zspace `details`, so the documentation and the record are one text |
| `diagram` | A domain or a document | Every node that names a Y identity resolves (§ 16.2) |

```y
-------------------------------------------------------------------------------------------------------
The gateway may start refusing charges from one region.

likelihood: unlikely
impact: major
-------------------------------------------------------------------------------------------------------
risk regional_refusals:
    threatens:
        take_payment
    mitigated by:
        runbook switch_payment_region
        test a_refused_card_releases_the_hold
```

### 9.2 Terminology

```y
terminology shop.ordering.terms

---------------------------------------------------------------------------------------------
An item set aside for one customer until it is paid for or released.

not_to_be_confused_with: A reservation, which holds a time slot, not stock.
cites: retail_glossary.holds
---------------------------------------------------------------------------------------------
term hold
```

- **A term belongs to the domain whose path it is in**, and applies there and in its subdomains. The same word may mean
  different things in two domains, as bounded contexts allow.
- **The compiler checks the words of every identifier.** Y identifiers are `lower_snake_case` and spelled in full, and
  abbreviations are only those a dictionary allows (§ 9.3). Each word must be one of:
  - common: in a dictionary that applies (`horse`);
  - a term defined where the word is used;
  - an abbreviation a dictionary allows.

  Anything else is the lint `undefined_term`.
- **"Where the word is used" comes from membership.** Code belongs to features and capabilities, which belong to
  domains, so the compiler knows which domains' terms apply to a line of code. Code that belongs to two domains that
  define a word differently is `ambiguous_term`, and says which meaning it intends.
- **`unseparated_words`** is a warning: an identifier that is not a word or a term, but splits into several
  (`holdandcharge`), separates them with underscores (`hold_and_charge`).
- **What a word list cannot see is for the review agent:** a defined word used in the wrong sense, in identifiers or in
  prose (documentation, use-case text, tickets). It is a review rule (§ 10.3).
- `y zspace` projects terminology as `glossary` documents.

### 9.3 Dictionaries

**Which words are common is decided by an ordered list of dictionaries.** Each later one overrides what the earlier
ones say about the same word:

1. **Global dictionaries,** in the order the package manifest lists them. Each is a dependency (§ 8.2), pinned by
   version and hash, so the check is deterministic.
2. **Dictionary files in the repository,** from the root down to the folder of the file being checked. A dictionary
   applies to its own folder and those below it, as stewardship cascades.
3. **The terms of the domains the code belongs to** (§ 9.2), which come last, so a domain's meaning of a word wins.

```y
dictionary shop.words

-- A preorder is ordering an item before it is in the catalogue.
word preorder

-- Stock keeping unit: the code for one kind of item.
abbreviation sku

-- Says nothing a reader can act on.
avoid misc, use the name of what it holds
```

- **An entry gives a word one of three values:** a common `word`; an `abbreviation`, which replaces the proposal's
  glossary of abbreviations (proposal § 3.1); or a word to `avoid`, with what to use instead. A later dictionary can
  change any of them: it can allow a word an earlier one avoids, or avoid one it allows.
- **A word to avoid is the lint `avoided_word`**, with the replacement in its fix.
- **A dictionary file touches the topic `terminology`** (§ 10), so its steward attests changes to it, as for terms.

---

## 10. Stewards: who answers for what

### 10.1 Stewards and topics

A **steward** is a responsible party: a role that answers for some **topics** of the things it is attached to, and
whose attestation a change needs before it reaches production.

```y
stewards shop.stewards

-------------------------------------------------------------------------------------------------------
Those who maintain how the shop takes payment.

cites: paging.payments_on_call
-------------------------------------------------------------------------------------------------------
steward payments_maintainers:
    topics:
        code
        operations
    attested by:
        person
        agent, up to risk low, applying payments_review


-------------------------------------------------------------------------------------------------------
Those who decide what ordering is for.
-------------------------------------------------------------------------------------------------------
steward ordering_product:
    topics:
        meaning
    attested by:
        person
```

- **A steward is a role, never a person.** Who holds it, and the keys they sign with, are the repository's: zizd's
  `contributors.json` lists each person and each agent by user id, with their keys and the roles they hold. A citation
  to the outside system that names the people behind a role (a paging schedule, a directory) keeps personal details
  out of the repository.
- **Teams, contacts, stakeholders, product owners and code owners are stewards** for different topics:

| Topic | A change touches it when… |
| --- | --- |
| `meaning` | The meaning hash of a domain, journey, use case, feature, requirement or decision changes (§ 11.4) |
| `code` | Any declaration in code changes |
| `security` | Authority or reach widens, a dependency is added or changed, or a `sensitive` value's reach widens |
| `licence` | A dependency is added or changed |
| `privacy` | A schema with personal data changes, or its reach widens |
| `operations` | A runbook, an observability capability or the deployment changes |
| `terminology` | A terminology file changes |

  The topics are a closed set, and the toolchain computes which ones each change touches. A package may add topics,
  each with the condition that triggers it.

### 10.2 Attaching stewards, and cascading

- **A steward is attached to anything with an identity**, by the `stewards:` role in its documentation:
  `stewards: payments_maintainers for code and operations, security_team for security.`
- **Stewardship cascades:**
  - from a domain to its subdomains and everything declared in them;
  - from a file to its declarations;
  - from a feature or a capability to its members;
  - from whatever reaches a tool to the tool.

  For each topic, the nearest attachment wins, so a stewardship can be narrowed deeper down. Nothing cascades through
  journey groups (§ 4.4): a journey's stewards come from its domain, whatever groups contain it.
- **Every declaration has a steward for every topic** (`P8`), usually through a domain at the top of the package. A
  declaration with no steward for a topic it can touch is an error.

### 10.3 Review rules

What the compiler cannot check is written down as **review rules**, owned by stewards. Examples:
- a feature that only passes a call through;
- a term used in the wrong sense;
- prose that contradicts behaviour;
- a commit that does not serve its task;
- a dependency's licence text that differs from what its citation says.

```y
-- A step's alternative tells the customer what happened, in words a customer would use.
review rule alternatives_speak_to_customers:
    applies to:
        every use case
```

A review agent applies the rules of every steward a change touches. What it finds, and what it attests, are § 11.

---

## 11. Attestations: how anything gets through a gate

### 11.1 Every gate is a signed attestation about a commit

An **attestation** is a signed statement that something was done to an exact commit. *Runner R ran test T on commit C,
and T passed along its declared route* is one. *Steward S's holder H reviewed commit C for topic `security`* is
another.

| Attestation | Made by | Says |
| --- | --- | --- |
| **Build** | The compiler, on the pipeline | Commit C compiles on the main branch: the purpose rules, layers, roles and terms hold; which criteria are met by proof |
| **Test run** | The test runner | Test T passed on commit C, and took its declared route (§ 12) |
| **Measurement** | A benchmark runner | The readings of quality Q on commit C, and whether they meet its bounds |
| **Review** | A person, or a review agent | Commit C was reviewed for a steward's topics, and what was found |
| **Approval** | A person holding the role | The meaning hashes in commit C are approved (§ 11.4) |
| **Deferral** | Whoever releases | Step D is deferred in the release of commit C, and why (§ 14.3) |

- **Every attestation is signed** with the key of whoever made it: a person's passkey, an agent's key, or a runner's
  key. Those keys are listed in `contributors.json`.
- **An attestation is a reading, not source.** It is kept outside the commits it attests, twice:
  - as a git note on the commit (under `refs/notes/attestations`), so it travels with every clone and can be checked
    offline;
  - in zizd's store, which answers queries across repositories and keeps what a lost note would lose.

  Both copies are signed, so either can be checked alone. A note and a stored copy that disagree are reported by the
  pipeline as an error.
- **It names the commit exactly**, so a later commit is not covered by an earlier one's attestations, except where the
  toolchain shows that nothing an attestation depends on has changed. A body-only change does not invalidate a
  meaning approval, for example.
- Existing formats for this (in-toto statements and SLSA provenance) are used, not invented again.
- **Commits are signed too** (§ 14.1), with the same keys, so the history and the attestations about it name their
  makers in one way.

### 11.2 The definition of done is the set of attestations a release needs

**CI/CD computes, for every change, which attestations it needs.** The inputs are the topics the change touches, the
stewards of what it touches, its risk, and the requirements and scenarios involved. **The change reaches production
when every one exists, and no finding is open** (§ 14.2).

- Steps that a machine can do are made by machines: builds, test runs, measurements.
- Steps that need judgement are reviews and approvals. They are tasks only when no one has made them yet, and the
  toolchain creates those tasks itself, assigned to the steward's role.
- Every acceptance scenario (§ 12), every requirement's criteria (§ 7.1), and every quality requirement that applies
  (§ 7.2) is met by an attestation on the commit being released.

### 11.3 Risk decides who may attest

**Every change has a risk, in the classes of § 7.4, computed by CI/CD.** It combines:
- the weights of the constructs the change affects (§ 7.4);
- the declared risks that threaten them (§ 9.1);
- the topics it touches;
- what kind of change it is: a body-only change under an unchanged, fully covered signature is the least risky.

The weights are the language's; the chance that each kind of change breaks something is CI/CD's configuration.

**A steward says who may attest for it, and up to what risk.** `attested by: agent, up to risk low, applying
payments_review` lets a review agent's attestation stand alone for that steward's topics when the change's risk is
`low` or below. Above that, a person holding the role must attest.

- **A review agent's attestation records how it was made:**
  - which agent made it;
  - its model and effort, by the tier the steward requires;
  - the review rules it applied, by their hashes;
  - the commit it reviewed;
  - what it found.

  An agent run below the required tier, or without the steward's rules, does not count.
- **Low-risk changes go through on agent review alone.** Relying on people to read agent-written code does not scale,
  even by sampling. People's attention goes where the risk is: high-risk changes, meanings and decisions.
- **This does not let an agent waive anything deterministic.** A compiler error, a failed test or a missing proof is
  not a judgement, and no attestation passes it. The working design's rule *AI may not waive failed compiler checks*
  stands. What an agent may now attest is review: the judgement a person would otherwise have made.

### 11.4 Meaning, and who approves it

- **Every domain, journey, use case, feature, requirement, quality requirement and decision has a meaning hash.** It is
  taken over:
  - its documentation, after formatting;
  - its actors and roles;
  - its ranking and bounds;
  - its steps, alternatives, stages and criteria;
  - its status.

  It is not taken over the `operations`, `capabilities`, `includes`, `realised by` or `enforced by` that deliver the
  meaning.
- **A change in meaning touches the topic `meaning`**, so it needs the attestation of the steward for meaning. Usually
  that is a person.
- **Code can force a product decision.** A change that adds a failure case to an operation that a step binds leaves
  the use case uncompiled until it has an alternative for it. The new alternative changes the meaning, so the steward
  for meaning decides what the customer experiences.

---

## 12. Acceptance tests

Y's release gate today is that every path of every function is covered by a test that declares it (proposal § 3.14).
This draft adds a second tier above it.

**What must be covered:**
- each use case's **main flow** (`buy_an_item`) and **each alternative** (`buy_an_item > charge.declined`), one
  scenario each, never their combinations;
- each **journey**, along its stages;
- each **requirement criterion** not met by proof (`no_oversell > never_negative`);
- each **runbook**, as the operator's use case it is.

**A release needs a test-run attestation for every scenario, on the commit being released.** The test runner takes
commit C, runs test T, and signs an attestation that T passed on C along its declared route.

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
- **Only the outside may be faked.** A test may fake a system capability only if its service is an `external_system`
  actor, or if it is `clock` or `random`. Every store, piece of shared state, declared capability and command inside the
  system is real.
- **Roles are given, not forged.** `acting.as` exists only in tests. A journey test starts in its journey's starting
  role, and earns the others through its stages.
- **Commands are delivered.** The runner delivers every enqueued and submitted command to its handler, and runs every
  workflow to an end or a durable wait, before `then`. Its scheduler is the controllable one, so the test is
  deterministic.
- **The runner checks the route, not just the result.** It records each call into a feature's operation that a step
  binds, with how it ended. A scenario is covered only if:
  - the bound operations were called in step order;
  - every one before the last step succeeded;
  - the last ended as the scenario says.

  Otherwise the test fails, and names the step where it left the route.
- **A journey test** runs its stages in order. Time passes between them through the fake clock, and `crash after
  commit` between stages checks that a day's wait survives a restart.

---

## 13. The purpose trace

**Every log entry, metric and trace span names the purpose it was produced for:**

```text
error  shop.payments.take_payment.charge#declined_unexpectedly
  purpose   shop.ordering › shopper.customer › order_and_collect › buy_an_item › card_checkout › take_payment
  weight    very_high
```

| Level | Comes from | Trust |
| --- | --- | --- |
| Capability, operation | The code that is running: every operation belongs to one feature or capability | Exact |
| Feature | The feature's operation at the bottom of the stack, by membership | Exact |
| Actor and role | The `acting<role=…>` capability the operation holds (§ 6) | Exact, because the server established it |
| Use case, journey | Stated by the touchpoint where the actor acts, and carried across processes | Claimed. Checked against the feature: a use case whose steps do not bind the called feature is recorded as *unattributed* |
| Domain | The journey's domain, with its subdomain path | As the journey's |

- **No program needs code for it.** Every process boundary in Y is a capability, so the runtime carries the trace
  across every one, as W3C Trace Context and Baggage. Services not written in Y take part.
- **It is write-only.** No program can read it, so nothing can branch on it. That is also why a claimed journey from a
  client is harmless: a client that lies about its journey only mislabels telemetry.
- **It names roles, never people,** and it is not sent to outside systems.
- **It closes the loop.** An error in production arrives already ranked, and already anchored to the use case it
  broke. It can open an item anchored there (§ 14), which an agent takes with `y slice` (§ 15).

---

## 14. Work

This section is how work on a Y program is recorded and gated, using what the language makes computable. **Work
records are Y declarations**, in work files, like everything else written about the system. They follow zspace's work
kinds (zspace draft 7 § 8.5), into which `y zspace` projects them (§ 16). The tracker (zeerah, for zazz) reads and
writes them; Y depends on no tracker.

### 14.1 Items, tasks, commits and pull requests

```text
planned version         of a construct, beside its current one; accepted by its steward for meaning (§ 14.4)
  └─ item               a work file of its own; accepted by a person; anchored to a construct
       └─ task          created by an agent or a person; part of the item, or of another task
            └─ commits  each signed, each names its task; squashed to one commit per task when merged
pull request = one item and its tasks
```

```y
work shop.ordering.work.faster_checkout

-------------------------------------------------------------------------------------------------------
Checkout takes three seconds at busy times, and should take one.

expected: Checkout finishes within a second at 200 orders a minute.
observed: Measured at 2.8s at the 95th percentile on Saturday mornings.
-------------------------------------------------------------------------------------------------------
item faster_checkout is defect:
    changes:
        instant_checkout
    tasks:
        -- Find where the time goes.
        task find_the_slow_step:
            state: doing
            assignee: agent coding_agent

        -- Keep prices for a minute instead of asking for each order.
        task cache_prices:
            state: ready
            depends on: find_the_slow_step
    comments:
        by 7f3c… at 2026-12-11T09:14Z: "Saturday mornings only, or every busy hour?"
```

- **One item per work file**, named after the item, in a `work` folder under the domain that owns its anchor. Two
  people working on two items never edit the same file.
- **An item names the construct it changes** (`changes:`), by stable name: zspace's anchor rule, extended to every
  construct in this draft. The anchor must resolve, so renaming a construct renames it in the work that changes it.
  Nothing in code or purpose names an item, so work never makes the program depend on it.
- **People accept items; agents create tasks.** An agent may write an item, and it counts once a person accepts it.
  Acceptance is an attestation (§ 11), signed by a holder of the steward for the anchor's `meaning`. An item anchored
  to a planned version that was accepted is accepted with it: the person accepted the *what*, and the items are the
  agents' *how*. People decide what
  is worth doing; agents decide how.
- **Assignees, and comment authors, are roles or user ids,** never names (§ 10.1).
- **Work changes go straight to the main branch.** A commit that changes only work files is a *work commit*: it needs
  its signature and the build's attestation that its references resolve, and nothing else. It names the item it
  changes (`Item:`) instead of a task. A task that moves to
  `doing` is then visible to everyone at once, not only on the branch where the work happens.
- **Done work is deleted, in the commit that finishes it.** A task's last commit deletes the task; the commit that
  finishes an item's last task deletes the item. Ids are never reused, and done records then resolve only through git's
  history.
- **The ticket is the agent's memory.** Agent sessions are ephemeral. An item's text, comments, tasks and findings are
  where the *why* survives from one session to the next, and now it is in the repository, beside the code.

**Commits:**
- **Every commit is signed**, with a key listed in zizd's `contributors.json`: a person's passkey-backed key, an agent's
  Ed25519 key. The pipeline rejects an unsigned commit, and one signed by a key that is not listed.
- **The history holds signatures, not email addresses.** A commit's author and committer fields carry the contributor's
  user id, never a name or an email address. The signature is the identity; zeedentity says who is behind a user id,
  to those allowed to know. Personal details never enter a history that cannot later be rewritten to remove them.
- **Every commit carries a `Task:` trailer** naming its task by its Y reference
  (`Task: shop.ordering.work.faster_checkout > cache_prices`). The pipeline rejects a commit with none, with a task
  that does not exist, or with a task that is not `doing` or `review`.
- **The toolchain helps the reviewer check that the commit serves its task.** A commit that affects nothing under its
  item's anchor is `work_not_affected`. What it affects outside the anchor is **collateral**, always shown.
- **A pull request is one item and its tasks.** Each task's commits are squashed into one, signed by whoever did the
  work, before the merge. The main branch only fast-forwards, so every commit on it is a unit of work, signed by its
  maker.

### 14.2 Findings

A **finding** is what a review turns up that must be dealt with before the change can go on.

```y
    findings:
        -- Cached prices are kept after a price change.
        finding stale_price_after_change:
            blocks: cache_prices
            resolved when: a price change empties the cache, and a test covers it
            accepted by: payments_maintainers
```

- **A finding is declared in its item's work file.** It names the task it stops (`blocks`), what would resolve it,
  and which steward may accept the resolution. `y zspace` projects it as a `blockers` record.
- **A finding is resolved by deleting it,** in a commit that names its task, as any work is. If the resolution is to
  do the work later, the finding becomes an item (a `defect` or `debt`) anchored to the construct, and the finding is
  deleted.
- **A merge needs no open finding on its tasks.** A review attestation records the findings it raised, so a change
  that was reviewed, and found wanting, cannot go through on that review.

### 14.3 Emergencies

An emergency release may defer the attestations it does not yet have.
- **Each deferral is an attestation** (§ 11.1): who deferred what, and why, in the style of a claim (`because "…"`,
  proposal § 3.15). The toolchain turns each deferral into a task on the item.
- **A deferral lasts until the next non-emergency release.** That release needs the deferred attestations, or defers
  them again, which is recorded again.
- **Every deferral stays visible.** `y status` lists each deferred step with how many releases it has been deferred
  over, and since when.

### 14.4 Planned change

**A planned change is a second version of a construct: the construct as it should be, declared beside the construct
as it is.**

```y
journey order_and_collect by shopper.visitor:
    ...

-------------------------------------------------------------------------------------------------------
A shopper orders on one day and collects from a locker, at any hour.

why: Most collections are missed because the counter has closed.
deadline: Before the locker contract starts (cites locker_contract.start_date).
-------------------------------------------------------------------------------------------------------
planned journey order_and_collect by shopper.visitor:
    stages:
        sign_in uses sign_in_with_a_passkey
        order uses buy_an_item
        collect uses collect_from_a_locker
```

- **Any construct of the purpose chain can be planned,** and so can requirements, quality requirements and actors'
  roles: `planned domain`, `planned journey`, `planned journey group`, `planned use case`, `planned feature`, `planned capability`,
  `planned requirement`. Code is never planned; it is written.
  - A planned version with the name of an existing construct changes it.
  - One with a new name adds a construct.
  - `planned removal of journey order_by_phone` retires one.
- **A construct has at most one planned version at a time.** A second change to it waits until the first lands, or
  builds on it by changing the planned version.
- **The planned version is checked, but obliges nothing.** Its references resolve, to current or planned constructs;
  its roles are established before they are needed; its layers hold. It needs no acceptance test and no code yet.
- **The gap is computed.** The compiler compares the two versions: stages, steps, alternatives, criteria, bounds and
  roles that are added, changed or removed. For each difference it lists what is missing before the planned version
  can be true: an operation that does not exist, a feature no capability serves, a scenario no acceptance test covers,
  a bound a limitation blocks (§ 7.3). Each is a gap, and `y gap order_and_collect` counts them.
- **Progress is measured, not estimated.** "7 of 12 gaps closed" is a count the compiler makes on every commit. It
  cannot be argued with, and it cannot be gamed by closing things early.
- **People decide what; agents decide how.** Declaring a planned version changes meaning, so it needs the attestation
  of the steward for meaning (§ 11.4). Agents then derive items and tasks from the gap, anchored to the planned
  version, and those are accepted with it (§ 14.1).
- **Code for a planned version is written and merged as it goes.** It compiles and its own tests run on the main
  branch, but no current journey reaches it, so no actor can use it: the planned version works as a feature flag at
  the level of the specification. Its acceptance tests cover the planned scenarios (`covers planned order_and_collect
  > collect`).
- **Landing it is one commit.** When the gap is zero, the planned version replaces the current one: the old
  declaration is deleted and `planned` is removed from the new. That commit is a change of meaning, which the steward
  attests, and the release that contains it needs every acceptance attestation of the new version (§ 11.2).
- **Abandoning it is deleting it.** The history still shows what was intended, and the purpose rules report whatever
  only it used.
- **A planned change that stops moving is the lint `planned_change_stalled`:** its gap has not shrunk for as many
  approval windows as the package allows. The steward renews it, splits it, or deletes it.
- **Large changes are split into a series.** A planned version cannot land in part, so a change too large to review
  in one landing is several planned changes, each landing before the next is declared.
- **A deadline is a fact, never a prediction.** A planned change may carry one, cited from where it comes from: a
  contract, a regulation, an event. Whether it will be met is a reading the tracker makes from the gap and the measured
  pace of earlier changes, labelled as an estimate, and never kept in source.

There is a well-known precedent: enterprise architecture's baseline, target and gap analysis. It mostly failed because
the target was a document, which drifted from the system. Here the target compiles, and so cannot drift.

### 14.5 Time: approval windows, and no epics or sprints

- **Epics and sprints are not part of the language.** A planned change says *what* will be true. *When* is read from
  the history after the fact: a planned change took from the commit that declared it to the commit that landed it.
  A team may tag those commits, but the tags are not Y, and nothing checks them.
- **Forecasts are readings, never source.** The tracker can project the gap of a planned change against the measured
  pace of earlier ones of similar weight, and give a range ("85% within 3 to 6 weeks"), always labelled as an
  estimate.
- **The unit of time is the approval window:** a regular time when stewards approve meanings and planned changes,
  accept items and answer decisions. With agents writing the code, people's decisions are the scarce resource, so the
  window paces the work, and it is where stakeholders see which planned changes moved and which landed.
- **Windows are the tracker's, not the language's** (zeerah and zeehub). The tracker sets how often they come round,
  and limits the work waiting at each person's gates.
  - When a person is over their limit, agents start no new work that would need that person.
  - A project manager can see the queues.

### 14.6 Where each rule is held

| Rule | Held by |
| --- | --- |
| The purpose rules, layers, roles, terms and stewards (§ 3 to § 10) | The Y compiler |
| What a change needs, and its risk (§ 11) | CI/CD, from what the compiler computes |
| Builds, test runs and measurements | The pipeline's runners, as attestations |
| Reviews and approvals | People and review agents, as attestations, within each steward's limits |
| The purpose trace (§ 13) | The Y runtime, write-only |
| Items, tasks and findings: that their references resolve; planned versions and their gaps | The Y compiler |
| Signed commits, `Task:` trailers, work commits to the main branch | The pipeline (zizd) |
| Approval windows | The tracker |

---

## 15. What an agent asks instead of searching

| Command | Answers |
| --- | --- |
| `y slice <construct>` | Its members, then the rest of its reach by component, with tools folded; its tests, requirements, risks, decisions, documents and terms; its gaps, blockers and open items. As JSON for agents, and as text |
| `y reach <construct>` | The capabilities, stores, commands, services and actors it can touch, each with the route that reaches it |
| `y affected-by <declaration>` | Every construct it belongs to or is reached by, up to the domains, with their stewards, ordered by weight |
| `y explain <construct>` | Required, estimated and observed figures; coverage; meaning approval; stewards |
| `y needs <commit>` | The attestations the commit needs to reach production, which exist, and who may make the rest |
| `y gap <construct>` | What its planned version still needs, item by item, and how many gaps are closed |
| `y status` | Gaps, blocked constructs, unmet criteria, open decisions, deferred steps, planned changes and their gaps |

An agent given a task starts from its item's anchor, and runs `y slice`. It does not search the repository.

---

## 16. The zspace, and diagrams, are output

### 16.1 The zspace

`y zspace` writes the program's zspace in the directory form, from the elaborated program. It is an output of the
compiler, like the oracle projections (working design § 26), so the language does not follow the standard's drafts.

| Y | zspace |
| --- | --- |
| A folder of components | An area; a zspace component per Y component and per sub-folder |
| Types, `state` and `transition` | `class`, `state` |
| Feature and capability operations | `operation` |
| Programs, the manifest's root capabilities, services | `deployment` |
| A domain | An area of its own, `domains/<path>`, nested as subdomains nest, with its `area` document |
| Actors, journeys, journey groups, use cases, features | `actor`, `user-journey`, `use-case`, `feature`, in their domain's area |
| A declared capability | `capability`, with `access` computed from its holders |
| Requirements, quality requirements | `requirements`, `quality-requirements` |
| Limitations (`provides`, `cannot`) | `limitations` |
| A blocked construct | `blockers` |
| Decisions, risks, runbooks | `decisions`, `risks`, `runbooks` |
| A document that documents a construct | That construct's `details` |
| Terminology | `glossary` |
| Citations and dependencies | `references` |
| Stewards | `teams` (their roles; members stay in `contributors.json`) and `contacts` (their cited channels) |
| Items, tasks, findings | `backlog`, `tasks`, `blockers` |
| A planned version | A `plan`: its goal from the documentation, its scope the construct, its steps the gap. The views keep describing the current version |
| Every function's decisions, and every scenario's route | Flow data (§ 16.2) |

- **Every view is `source-verified`,** and it cannot drift from code that compiles.
- **Work documents are generated too.** The tracker reads them from the zspace, and writes work back as work files,
  through signed work commits (§ 14.1).
- **A record's id is the construct's path** (§ 2.2); its title is the name. `y rename` rewrites the ids it changes,
  and a construct moved to another domain moves to that domain's area, under its new path.
- **Journey groups need an extension of the standard.** Until it has a kind for them, a group is a record in its
  domain's `user-journey` document with no stages, and containment is the field `x-y-contains` on groups and
  journeys. This draft proposes a `journey-group` kind with a `contains` relation upstream, since the explorer will
  want to draw it.

### 16.2 Diagrams are derived, and more can be declared

**Flowcharts, sequence diagrams and component diagrams are drawn from the zspace's metadata**, never stored as
drawings:
- a function's flowchart from its named decisions;
- a scenario's sequence diagram from its route;
- a component diagram from areas and membership.

The zspace carries the data, as extension kinds until the standard has kinds for it, and viewers draw it.

**More diagrams can be declared**, where a person needs one that cannot be derived:

```y
-- How a charge travels, for the operator.
diagram charge_flow:
    """
    sequence
        shopper.customer -> card_checkout.hold_and_charge: buy
        card_checkout.charge_card -> take_payment.charge: charge
        take_payment.charge -> payment_gateway: request
    """
```

- A declared diagram uses a text notation, as Mermaid does, so the same text shows in the zspace app and in any
  Markdown viewer that draws it.
- **Every node that names a Y identity must resolve**, so a declared diagram breaks the build when what it shows is
  renamed or removed.
- Most diagrams should be derived. A declared diagram that duplicates a derived one is a review rule's to find.

---

## 17. Changes to `Y-proposal.md`

| Section | Change |
| --- | --- |
| § 1.4 Names are identities | Unchanged: the path is the identity (§ 2.2). Constructs, roles, steps, alternatives, stages, criteria, terms, citations and stewards have paths, and `y rename` carries the records that use them |
| § 3.1 Source form | Every file is `.y`, and its first line declares its kind (§ 2). The lints `undefined_term`, `ambiguous_term`, `unseparated_words` (§ 9.2) and `avoided_word` (§ 9.3). Dictionaries replace the glossary of abbreviations (§ 9.3). A link in prose outside the repository is `uncited_link` |
| § 3.2 Declarations and documentation | New declarations: `domain`, `actor`, `journey`, `journey group`, `use case`, `feature`, `capability`, `operation`, `toolbox`, `property`, `requirement`, `quality requirement`, `citation`, `dependency`, `decision`, `risk`, `runbook`, `diagram`, `term`, `steward`, `review rule`, `ranking`, `item`, `task`, `finding`, and a dictionary's entries. The modifier `planned` on any construct of the purpose chain, requirements included (§ 14.4). New roles: `cites:`, `stewards:`, and those of each declaration. "Traceability is one role, not an ontology" is replaced by § 1, and `satisfies:` is retired |
| § 3.7 Authority and effects | A declared capability is a capability value (§ 5). Roles are capabilities (§ 6). Dependencies are citations with requirements (§ 8.2). Log, metric and span entries carry the purpose trace (§ 13) |
| § 3.14 Tests | The second coverage tier (§ 12); test runs produce signed attestations |
| § 3.16 Gaps | Requirements realised by nothing, and steps or operations `not_implemented`, are gaps. `y status` also lists blocked constructs, unmet criteria, open decisions and deferrals |
| § 3.19 Levels | Files other than code are at level `data`; a toolbox is pinned at `structured` or below |
| § 4.4 Compatibility signatures | Constructs have reach signatures and meaning hashes |
| § 4.5 The review packet | Approvals become attestations, signed by people or review agents within each steward's limits (§ 11). New sections: *Work*, *Meaning*, *Reach*, *Blocked*, *Collateral*, *Acceptance*, *Attestations* |
| § 9 Milestones | See below |
| Appendix | New words (§ 17.2) |

### 17.1 Milestones

| # | Adds |
| --- | --- |
| M1 | File kinds; paths as identities and `identity_unclear`; journey groups and `containment_cycle`; every declaration of § 4, § 7 to § 10 and § 14, with names, references and citations; ranking and weights; the purpose rules `P1`–`P10`; roles in journeys; terminology lints; `y zspace` and derived diagram data |
| M3 | Reach; declared capabilities and the layers `L1`–`L4`; `acting<role=…>`; acceptance tests and route checking; `y slice`, `y reach`, `y affected-by` |
| M4 | `within` along routes; floors, ceilings and blocked constructs |
| M5 | Reach through commands and workflows; journey tests across restarts |
| M6 | Planned versions, their gaps, `y gap` and `planned_change_stalled`; meaning hashes; attestations and their signatures, in git notes and zizd; signed commits and work commits; risk; stewards' limits; findings; `y needs`; the review packet's new sections |
| Later | The purpose trace at run time; measurements of throughput, availability and cost |

### 17.2 Reserved words

- **File kinds:** `domain`, `terminology`, `dictionary`, `citations`, `stewards`, `document`, `work`.
- **Declarations:** `actor`, `journey`, `use` (in `use case`), `feature`, `capability`, `operation`, `toolbox`,
  `property`, `requirement`, `quality` (in `quality requirement`), `citation`, `dependency`, `decision`, `risk`,
  `runbook`, `diagram`, `term`, `steward`, `review` (in `review rule`), `ranking`, `item`, `task`, `finding`, `group` (in
  `journey group`); the modifier `planned`.
- **Inside a dictionary only:** `word`, `abbreviation`, `avoid`.
- **Contextual, inside those declarations only:** `by`, `uses`, `turns`, `into`, `for service`, `roles`, `ranking`,
  `importance`, `impact`, `frequency`, `steps`, `alternatives`, `stages`, `journeys`, `operations`, `capabilities`,
  `includes`, `area`, `declaration`, `except`, `criteria`, `realised by`, `enforced by`, `applies to`, `bounds`,
  `provides`, `needs`, `cannot`, `at least`, `at most`, `per`, `one of`, `every`, `threatens`, `mitigated by`,
  `topics`, `attested by`, `up to risk`, `applying`, `person`, `external_system`, `agent`, `changes`, `tasks`,
  `findings`, `comments`, `state`, `assignee`, `depends on`, `blocks`, `resolved when`, `accepted by`, `likelihood`,
  `removal of`, `contains`.

---

## 18. Questions for the owner

None is open. Settled on 2026-12-11: the name `steward`; work records as Y declarations; attestations kept both in git
notes and in zizd; signed commits whose history holds signatures rather than email addresses; dictionaries as an
ordered list of global dictionaries followed by the repository's own; and the ranking scheme of § 7.4, chosen over
numbers from 0 to 1 and levels numbered 1 to 5; planned versions in place of plans, with epics and
sprints left out of the language; journeys and journey groups above use cases, beside domains. Settled on
2026-12-13: paths as identities, with no `.identities` files (§ 2.2).

A new question is recorded as a `decisions` record with `status: open` in the root area of this repository's zspace,
which the zspace app lists under *Waiting*.
