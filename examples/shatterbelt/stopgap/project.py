"""Projects the Shatterbelt example's purpose modules into the y repository's zspace, as `y zspace` would (§ 16.1).

A stopgap until the toolchain does it (step 2). Run from anywhere: python3 project.py <repository root>. Writes JSON under .zazzcat-com/parts/examples/shatterbelt/...
and adds the example's actors to the root actor document.
"""
import json, pathlib, re, sys
from purpose import read_all, qualified, items

REPO = pathlib.Path(sys.argv[1])
EX = REPO / "examples" / "shatterbelt"
PARTS = REPO / ".zazzcat-com" / "parts"
mods = read_all(EX)

A_EX = "examples/shatterbelt"
A_TOP = f"{A_EX}/domains/shatterbelt"
AREA = {"shatterbelt": A_TOP, "shatterbelt.flying": f"{A_TOP}/flying", "shatterbelt.standing": f"{A_TOP}/standing",
        "shatterbelt.together": f"{A_TOP}/together"}
A_CODE = f"{A_EX}/y/src/shatterbelt"

# identities
IDS = {}
for p in EX.rglob("*.identities"):
    for line in p.read_text().splitlines():
        if line and not line.startswith("#"):
            i, k, n = line.split()[:3]
            IDS[n] = i

D = {}
for m in mods:
    for d in m["decls"]:
        d["q"] = qualified(m, d)
        d["src"] = f"{A_EX}/{m['file']}"
        D.setdefault(d["q"], []).append(d)


def cur(q):
    return next((d for d in D.get(q, []) if not d["planned"]), None)


def planned(q):
    return next((d for d in D.get(q, []) if d["planned"]), None)


def resolve(name, module_path):
    for c in (name, f"{module_path}.{name}", f"shatterbelt.{name}"):
        if c in D:
            return c
    return None


def domain_of(d):
    mp = d["module"]
    return mp if mp in AREA else None


def src(d, symbol=None):
    return [{"path": d["src"], "symbol": symbol or f'{"planned " if d["planned"] else ""}{d["kind"]} {d["name"]}'}]


def sentence(s):
    return s if s.endswith(".") else s + "."


# ranking (§ 7.4)
IMPORTANCE = {"generic": 1, "supporting": 3, "core": 10}
IMPACT = {"negligible": 1, "minor": 10, "moderate": 100, "major": 1_000, "critical": 10_000}
FREQUENCY = {"rare": 1 / 30, "occasional": 1 / 7, "regular": 1, "frequent": 100, "constant": 10_000}


def ranking(d):
    r = {}
    for it in d["sections"].get("ranking", []):
        k, v = [x.strip() for x in it["text"].split(":")]
        r[k] = v
    return r


def weight(d):
    r = ranking(d)
    dom = cur(d["module"]) or planned(d["module"])
    imp = ranking(dom)["importance"]
    w = IMPORTANCE[imp] * IMPACT[r["impact"]] * FREQUENCY[r["frequency"]]
    cls = "very_low" if w < 1 else "low" if w < 100 else "medium" if w < 10_000 else "high" if w < 1_000_000 else "very_high"
    return {"impact": r["impact"], "frequency": r["frequency"], "domainImportance": imp,
            "weightPerDay": round(w, 3), "class": cls}


def ref_record(q, kindfile, planned_=False):
    d = planned(q) if planned_ else cur(q)
    area = AREA[d["module"]] if d["module"] in AREA else A_CODE
    return f"{area}#{'plan' if planned_ else kindfile}/{IDS[q]}"


def write(area, doc):
    p = PARTS / area / f"{doc['kind'] if 'id' not in doc else doc['id']}.json"
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(json.dumps(doc, indent=2, ensure_ascii=False) + "\n")


def actor_ref(role_or_actor):
    actor = role_or_actor.split(".")[0]
    return f".#actor/{IDS['shatterbelt.' + actor]}"


def role_words(role):
    a, _, r = role.partition(".")
    return f"{a.capitalize()}, as {'an' if r[:1] in 'aeiou' else 'a'} {r}" if r else a.capitalize()


# failure cases of functions, with their documentation
FAILS = {}
for q, ds in D.items():
    for d in ds:
        if d["kind"] == "function":
            FAILS[q] = {k[len("fails "):]: v for k, v in d["roles"].items() if k.startswith("fails ")}

# -------------------------------------------------------------------- actors (root actor document, AGENTS.md)
actors_doc = json.loads((PARTS / "actor.json").read_text())
actors_doc["entities"] = [e for e in actors_doc["entities"] if not e.get("x-y-domain")]
top = cur("shatterbelt")
goals_by_actor = {}
for q, ds in D.items():
    for d in ds:
        if d["kind"] in ("journey", "use case") and not d["planned"]:
            who = d["rest"].replace(" by ", "", 1).rstrip(":").split(",")[0].strip().split(".")[0]
            kindfile = "user-journey" if d["kind"] == "journey" else "use-case"
            goals_by_actor.setdefault(who, []).append(
                f'{sentence(d["roles"]["goal"])} ([{d["name"].replace("_", " ")}]({ref_record(q, kindfile)}))')
for d in [x for x in D.values() for x in x if x["kind"] == "actor"]:
    kind = "person" if " is person" in d["rest"] or d["rest"].strip() == "is person" else "external-system"
    e = {"id": IDS[d["q"]], "name": d["name"].replace("_", " ").capitalize(),
         "description": d["summary"], "sources": src(d), "evidenceStatus": "documented", "actorKind": kind,
         "x-y-domain": AREA["shatterbelt"], "x-y-name": d["q"]}
    roles = [it for k, n, it in items(d) if k == "role"]
    if roles:
        e["x-y-roles"] = [{"id": IDS[f'{d["q"]}.{it["text"]}'], "name": it["text"], "summary": it["summary"]} for it in roles]
        e["details"] = ("A Shatterbelt actor, declared in `domain shatterbelt`. Its roles: " + "; ".join(
            f'**{it["text"]}**, {it["summary"][0].lower()}{it["summary"][1:].rstrip(".")}' for it in roles) +
            ". The feature [solo flight](" + ref_record("shatterbelt.flying.solo_flight", "feature") +
            ") turns an onlooker into a pilot.")
    else:
        e["details"] = "A Shatterbelt actor, declared in `domain shatterbelt`."
    g = goals_by_actor.get(d["name"])
    if g:
        e["goals"] = g
    elif "goals" in d["roles"]:
        e["goals"] = [sentence(d["roles"]["goals"]) + " No current journey serves this yet; the planned ones are in the plans of [standing](" + AREA["shatterbelt.standing"] + "#plan)."]
    if d["sections"].get("cannot"):
        e["details"] += " It cannot accept " + ", ".join(f'`{c["text"]}`' for c in d["sections"]["cannot"]) + \
            " ([limitations](" + A_TOP + "#limitations))."
    if kind == "person":
        e["reach"] = ["The game's window and the keyboard, on their own computer."] if d["name"] == "player" else \
            ["The public scores page (planned)."]
    actors_doc["entities"].append(e)
if "Shatterbelt" not in actors_doc["description"]:
    actors_doc["description"] = actors_doc["description"].rstrip(".") + \
        ", and the actors of the Shatterbelt example's domains."
(PARTS / "actor.json").write_text(json.dumps(actors_doc, indent=2, ensure_ascii=False) + "\n")

# -------------------------------------------------------------------- domain areas
def area_doc(dq, extra=None):
    d = cur(dq) or planned(dq)
    e = {"id": IDS[dq], "title": f"domain {dq}" + (" (planned)" if d["planned"] else ""), "summary": d["summary"],
         "purpose": d["summary"], "sources": src(d), "evidenceStatus": "proposed" if d["planned"] else "documented",
         "x-y-importance": ranking(d)["importance"]}
    if d["planned"]:
        e["status"] = "planned"
        e["details"] = f"A planned domain: it exists only as a planned version, whose gap is in its [plan]({AREA[dq]}#plan)."
    js = [j["text"] for j in d["sections"].get("journeys", [])]
    if js and not d["planned"]:
        e["details"] = "Journeys: " + ", ".join(f'[{j.replace("_", " ")}]({ref_record(resolve(j, dq), "user-journey")})' for j in js) + "."
    if extra:
        e.update(extra)
    write(AREA[dq], {"kind": "area", "title": f"Domain {dq}", "description": "A domain of the Shatterbelt example, as `y zspace` projects it.",
                     "sources": src(d), "entities": [e]})


groups = []
g = cur("shatterbelt.playing")
groups.append({"id": IDS["shatterbelt.playing"], "name": "playing", "summary": g["summary"],
               "contains": [ref_record(c["text"], "user-journey") for c in g["sections"]["contains"]],
               "sources": src(g)})
stewards = [d for x in D.values() for d in x if d["kind"] == "steward"]
area_doc("shatterbelt", {
    "x-y-journey-groups": groups,
    "x-y-stewards": [{"id": IDS[s["q"]], "name": s["name"], "summary": s["summary"],
                      "topics": [t["text"] for t in s["sections"]["topics"]],
                      "attestedBy": [t["text"] for t in s["sections"]["attested by"]], "sources": src(s)} for s in stewards],
    "boundaries": ["Journeys belong to the subdomains flying, standing and together; this domain holds the actors, the journey groups, the terms, the citations and the stewards."],
})
for dq in ("shatterbelt.flying", "shatterbelt.standing", "shatterbelt.together"):
    area_doc(dq)

# -------------------------------------------------------------------- journeys
for dq in ("shatterbelt.flying", "shatterbelt.standing"):
    ents = []
    for d in [x for q, xs in D.items() for x in xs if x["module"] == dq and x["kind"] == "journey" and not x["planned"]]:
        start = d["rest"].replace(" by ", "", 1).rstrip(":").strip()
        stages, related = [], []
        for it in d["sections"]["stages"]:
            name = it["text"].split()[0]
            t = it["text"]
            mj = re.match(r"\w+ uses journey ([\w.]+)", t)
            mu = re.match(r"\w+ uses ([\w.]+)$", t)
            action = it["summary"]
            if mj:
                jq = resolve(mj.group(1), dq)
                action += f" It runs the journey [{jq.split('.')[-1].replace('_', ' ')}]({ref_record(jq, 'user-journey')})."
            elif mu:
                uq = resolve(mu.group(1), dq)
                action += f" ([{uq.split('.')[-1].replace('_', ' ')}]({ref_record(uq, 'use-case')}))"
                related.append(f"{AREA[cur(uq)['module']]}#use-case")
            stages.append({"id": IDS[f'{d["q"]}.{name}'], "context": it["roles"]["context"],
                           "touchpoint": it["roles"]["touchpoint"], "action": action, "outcome": it["roles"]["outcome"],
                           "sources": src(d, f"journey {d['name']} > {name}")})
        ents.append({"id": IDS[d["q"]], "name": d["name"].replace("_", " ").capitalize(), "description": d["summary"],
                     "sources": src(d), "persona": role_words(start), "goal": d["roles"]["goal"], "stages": stages,
                     "actorRef": actor_ref(start), "evidenceStatus": "proposed", "x-y-ranking": weight(d),
                     "details": "Declared; not built yet. Its acceptance test runs its stages in order (proposal § 12)."})
    rel = sorted({r for r in [f"{AREA[x]}#use-case" for x in ("shatterbelt.flying", "shatterbelt.standing")]})
    write(AREA[dq], {"kind": "user-journey", "title": f"Journeys of {dq}", "description": "The journeys declared in this domain.",
                     "sources": [{"path": f"{A_EX}/y/src/shatterbelt/{dq.split('.')[-1]}.y", "symbol": f"domain {dq}"}],
                     "entities": ents, "relatedViews": [{"ref": r, "relationship": "The use cases the stages use."} for r in rel]})

# -------------------------------------------------------------------- use cases
for dq in ("shatterbelt.flying", "shatterbelt.standing"):
    ents = []
    for d in [x for q, xs in D.items() for x in xs if x["module"] == dq and x["kind"] == "use case" and not x["planned"]]:
        role = d["rest"].replace(" by ", "", 1).rstrip(":").strip()
        flow, alts, bound = [], [], {}
        for it in d["sections"]["steps"]:
            t = it["text"]
            name = t.split()[0]
            sid = IDS[f'{d["q"]}.{name}']
            mu = re.match(r"\w+ uses ([\w.]+)\.(\w+)$", t)
            if mu:
                fq = resolve(mu.group(1), dq)
                op = next(o["text"] for o in cur(fq)["sections"]["operations"] if o["text"].endswith("." + mu.group(2)))
                bound[name] = (sid, op)
                flow.append({"id": sid, "actor": "The system", "participantKind": "system",
                             "action": f'{it["summary"]} ([{fq.split(".")[-1].replace("_", " ")}]({ref_record(fq, "feature")}): `{op}`)',
                             "sources": src(d, f"use case {d['name']} > {name}")})
            else:
                who = t.split(" by ")[1]
                flow.append({"id": sid, "actor": role_words(who), "participantKind": "actor", "actorRef": actor_ref(who),
                             "action": it["summary"], "sources": src(d, f"use case {d['name']} > {name}")})
        for it in d["sections"].get("alternatives", []):
            step, case = re.match(r"(\w+)\.\w+ = ([\w.]+)$", it["text"]).groups()
            sid, op = bound[step]
            why = FAILS[op].get(case, "")
            alts.append({"atStep": sid, "condition": f"`{case}`: {why}", "outcome": it["summary"],
                         "sources": src(d, f"use case {d['name']} > {it['text'].split(' = ')[0]}")})
        ents.append({"id": IDS[d["q"]], "name": d["name"].replace("_", " ").capitalize(), "description": d["summary"],
                     "sources": src(d), "actor": role_words(role), "actorRef": actor_ref(role), "goal": d["roles"]["goal"],
                     "preconditions": [d["roles"]["before"]], "postconditions": [d["roles"]["after"]], "flow": flow,
                     "alternatives": alts, "evidenceStatus": "proposed", "x-y-ranking": weight(d),
                     "details": "Declared; its operations end in `fail not_implemented` until step 3. Every failure case of each bound operation has exactly one alternative."})
    write(AREA[dq], {"kind": "use-case", "title": f"Use cases of {dq}", "description": "The use cases declared in this domain.",
                     "sources": [{"path": f"{A_EX}/y/src/shatterbelt/{dq.split('.')[-1]}.y", "symbol": f"domain {dq}"}],
                     "entities": ents, "relatedViews": [
                         {"ref": f"{AREA[dq]}#user-journey", "relationship": "The journeys whose stages use these use cases."},
                         {"ref": f"{AREA[dq]}#feature", "relationship": "The features whose operations the steps bind."}]})

# -------------------------------------------------------------------- features
for dq in ("shatterbelt.flying", "shatterbelt.standing"):
    ents = []
    for d in [x for q, xs in D.items() for x in xs if x["module"] == dq and x["kind"] == "feature" and not x["planned"]]:
        ops = [o["text"] for o in d["sections"]["operations"]]
        caps = [c["text"] for c in d["sections"]["capabilities"]]
        turns = re.search(r"turns ([\w.]+) into ([\w.]+)", d["rest"])
        details = "Capabilities it holds: " + ", ".join(
            f"[{c.split('.')[-1]}]({A_CODE}#capability/{IDS[c]})" if c in IDS else f"`{c}` (the system's)" for c in caps) + "."
        if turns:
            details += f" It turns `{turns.group(1)}` into `{turns.group(2)}`: only its operations can make an `acting<role={turns.group(2)}>`."
        details += " Its operations end in `fail not_implemented` until step 3."
        ents.append({"id": IDS[d["q"]], "name": d["name"].replace("_", " ").capitalize(), "description": d["summary"],
                     "sources": src(d), "behavior": d["roles"]["behaviour"], "outcome": d["roles"]["outcome"],
                     "constraints": [c.strip() + ("" if c.strip().endswith(".") else ".") for c in d["roles"].get("constraints", "").split(". ") if c.strip()],
                     "implementation": [{"path": f"{A_EX}/y/src/shatterbelt/game.y", "symbol": o} for o in ops],
                     "evidenceStatus": "proposed", "details": details})
    write(AREA[dq], {"kind": "feature", "title": f"Features of {dq}", "description": "The features declared in this domain.",
                     "sources": [{"path": f"{A_EX}/y/src/shatterbelt/{dq.split('.')[-1]}.y", "symbol": f"domain {dq}"}],
                     "entities": ents, "relatedViews": [
                         {"ref": f"{AREA[dq]}#use-case", "relationship": "The use cases whose steps bind these features' operations."},
                         {"ref": f"{A_CODE}#capability", "relationship": "The declared capabilities these features hold."},
                         {"ref": f"{A_CODE}#operation", "relationship": "The operations these features offer."}]})

# -------------------------------------------------------------------- requirements
def criteria(d):
    return [it for k, n, it in items(d) if k == "criterion"]


for dq in ("shatterbelt.flying", "shatterbelt.standing"):
    ents = []
    for d in [x for q, xs in D.items() for x in xs if x["module"] == dq and x["kind"] == "requirement" and not x["planned"]]:
        realised = []
        for r in d["sections"].get("realised by", []):
            rq = resolve(r["text"], dq)
            k = "feature" if cur(rq)["kind"] == "feature" else "use-case"
            realised.append({"ref": ref_record(rq, k)})
        e = {"id": IDS[d["q"]], "title": d["name"].replace("_", " ").capitalize(), "summary": d["summary"],
             "statement": d["summary"], "acceptanceCriteria": [f'{c["text"]}: {c["summary"]}' for c in criteria(d)],
             "realizedBy": realised, "status": "proposed", "evidenceStatus": "proposed", "sources": src(d),
             "x-y-criteria": [{"id": IDS[f'{d["q"]}.{c["text"]}'], "name": c["text"]} for c in criteria(d)]}
        if "rationale" in d["roles"]:
            e["rationale"] = d["roles"]["rationale"]
        if "cites" in d["roles"]:
            e["details"] = f"Cites {d['roles']['cites']} ([references]({A_TOP}#references)). No acceptance test covers a criterion yet."
        ents.append(e)
    write(AREA[dq], {"kind": "requirements", "title": f"Requirements of {dq}", "description": "The functional requirements declared in this domain, each with named criteria.",
                     "sources": [{"path": f"{A_EX}/y/src/shatterbelt/{dq.split('.')[-1]}.y", "symbol": f"domain {dq}"}],
                     "entities": ents})

d = cur("shatterbelt.flying.steady_steps")
write(AREA["shatterbelt.flying"], {"kind": "quality-requirements", "title": "Quality requirements of shatterbelt.flying",
      "description": "The qualities this domain's constructs are bounded by.", "sources": src(d),
      "entities": [{"id": IDS[d["q"]], "title": "Steady steps", "summary": d["summary"], "quality": "latency",
                    "requirement": "Each call's step of the game is computed within 4 ms (`within: 4ms`), applied to `shatterbelt.game.flight.fly`.",
                    "measuredBy": "A measurement attestation of the step time, once the runtime can measure `within` (proposal § 7.3); none yet.",
                    "status": "proposed", "evidenceStatus": "proposed", "sources": src(d)}]})

# -------------------------------------------------------------------- glossary, references, limitations, decisions
terms = [d for x in D.values() for d in x if d["kind"] == "term"]
write(A_TOP, {"kind": "glossary", "title": "Terms of Shatterbelt", "description": "The terms of `terminology shatterbelt.terms`, which apply in domain shatterbelt and its subdomains.",
              "sources": [{"path": f"{A_EX}/y/src/shatterbelt/terms.y", "symbol": "terminology shatterbelt.terms"}],
              "entities": [dict({"id": IDS[t["q"]], "title": t["name"].replace("_", " "), "summary": t["summary"], "sources": src(t)},
                                **({"notToBeConfusedWith": [t["roles"]["not_to_be_confused_with"]]} if "not_to_be_confused_with" in t["roles"] else {}))
                           for t in terms]})
cits = [d for x in D.values() for d in x if d["kind"] == "citation"]


for c in cits:
    raw = pathlib.Path(EX / pathlib.Path(c["src"]).relative_to(A_EX)).read_text()
    block = raw[raw.index(f"citation {c['name']}:"):]
    c["url"] = re.search(r'url: url"([^"]+)"', block).group(1)
    c["version"] = re.search(r'version: "([^"]+)"', block).group(1)
    c["title_"] = re.search(r'title: "([^"]+)"', block).group(1)
write(A_TOP, {"kind": "references", "title": "Citations of Shatterbelt", "description": "The citations of `citations shatterbelt.references`.",
              "sources": [{"path": f"{A_EX}/y/src/shatterbelt/references.y", "symbol": "citations shatterbelt.references"}],
              "entities": [{"id": IDS[c["q"]], "title": c["title_"], "summary": c["summary"], "url": c["url"],
                            "citation": f'{c["title_"]}, version {c["version"]}, retrieved 2026-12-11.', "relevance": c["roles"]["relevance"],
                            "sources": src(c),
                            "x-y-parts": [{"id": IDS[f'{c["q"]}.{n}'], "name": n, "locator": it["text"].split(": ", 1)[1].strip('"')}
                                          for k, n, it in items(c) if k == "part"]} for c in cits]})
lims = []
for a in [d for x in D.values() for d in x if d["kind"] == "actor" and d["sections"].get("cannot")]:
    for cn in a["sections"]["cannot"]:
        p = cur(f'shatterbelt.{cn["text"]}')
        lims.append({"id": IDS[p["q"]], "title": f'{a["name"].replace("_", " ")} cannot: {cn["text"].replace("_", " ")}',
                     "summary": p["summary"], "sources": src(a) + src(p),
                     "impact": f'Nothing in Shatterbelt can reach `{a["name"]}` without a signed-in session, so the planned constructs that need it are blocked ({"desktop sign-in" if "submission" in p["name"] else "match transport"}).',
                     "evidenceStatus": "documented"})
write(A_TOP, {"kind": "limitations", "title": "Limitations of the outside systems Shatterbelt would reach",
              "description": "What the outside systems declared in domain shatterbelt cannot have (`cannot:`).",
              "sources": [{"path": f"{A_EX}/y/src/shatterbelt.y", "symbol": "domain shatterbelt"}], "entities": lims})


def options(s):
    return [{"title": o.strip().rstrip(".")} for o in s.split(";")]


def decision_doc(dq):
    ents = []
    for d in [x for q, xs in D.items() for x in xs if x["module"] == dq and x["kind"] == "decision"]:
        blocks = []
        for b in d["sections"].get("blocks", []):
            n = b["text"].replace("planned ", "")
            bq = resolve(n, dq)
            blocks.append({"ref": ref_record(bq, "", planned_=True)})
        e = {"id": IDS[d["q"]], "title": d["name"].replace("_", " ").capitalize(), "summary": d["summary"],
             "status": d["roles"]["status"], "context": d["roles"]["context"], "waitingOn": d["roles"]["waiting on"],
             "sources": src(d), "evidenceStatus": "documented"}
        if "options" in d["roles"]:
            e["options"] = options(d["roles"]["options"])
        if blocks:
            e["blocks"] = blocks
        gov = [g["text"] for g in d["sections"].get("governs", [])]
        if gov:
            e["details"] = "Governs " + ", ".join(f"[{g}]({AREA[g]}#area)" for g in gov) + "."
        ents.append(e)
    write(AREA[dq], {"kind": "decisions", "title": f"Decisions of {dq}", "description": "The decisions declared in this domain.",
                     "sources": [{"path": f"{A_EX}/y/src/{dq.replace('.', '/')}.y" if dq != "shatterbelt" else f"{A_EX}/y/src/shatterbelt.y", "symbol": f"domain {dq}"}],
                     "entities": ents})


for dq in ("shatterbelt", "shatterbelt.standing", "shatterbelt.together"):
    decision_doc(dq)

# -------------------------------------------------------------------- plans: planned versions and their gaps (§ 14.4)
BLOCKED = {}
for x in D.values():
    for d in x:
        if d["kind"] == "decision":
            for b in d["sections"].get("blocks", []):
                BLOCKED[resolve(b["text"].replace("planned ", ""), d["module"])] = d


def gap(d):
    q, k, steps = d["q"], d["kind"], []
    def s(t): steps.append(t)
    if k == "journey group":
        old = {c["text"] for c in (cur(q) or {"sections": {"contains": []}})["sections"]["contains"]}
        for c in d["sections"]["contains"]:
            if c["text"] not in old:
                if not cur(c["text"]):
                    s(f'The planned journey `{c["text"]}` lands, so the group can contain it.')
    elif k == "requirement":
        for c in criteria(d):
            s(f'An acceptance test covers `{d["name"]} > {c["text"]}`.')
        s("`solo_flight`'s operations realise it, which the acceptance tests show.")
    elif k == "journey":
        for st in d["sections"]["stages"]:
            m = re.match(r"(\w+) uses (?:journey )?([\w.]+)$", st["text"])
            if m:
                tq = resolve(m.group(2), d["module"])
                if tq and not cur(tq):
                    s(f'The planned use case `{tq.split(".")[-1]}` lands (stage `{m.group(1)}`).')
        s(f'An acceptance test runs `{d["name"]}` along its stages.')
        if d["name"] == "climb_the_table":
            s("The stage `fly` needs a game from a seed the scores service issued, with every change of keys recorded; `launch_a_game` starts from a seed of this computer's own, so it needs a planned version too.")
    elif k == "use case":
        for st in d["sections"]["steps"]:
            m = re.match(r"(\w+) uses ([\w.]+)\.(\w+)$", st["text"])
            if m:
                s(f'The operation `{m.group(2)}.{m.group(3)}` exists (step `{m.group(1)}`).')
        s(f'An acceptance test covers the main flow of `{d["name"]}`.')
        for a in d["sections"].get("alternatives", []):
            s(f'An acceptance test covers `{d["name"]} > {a["text"].split(" = ")[0]}`.')
    elif k == "feature":
        for o in d["sections"]["operations"]:
            if o["text"] not in D:
                s(f'The operation `{o["text"]}` is written.')
        for c in d["sections"]["capabilities"]:
            if c["text"] not in D and c["text"] not in ("random",):
                s(f'The capability `{c["text"]}` is declared and written.')
    elif k == "domain":
        for j in d["sections"]["journeys"]:
            s(f'The planned journey `{j["text"]}` lands.')
    if q in BLOCKED:
        b = BLOCKED[q]
        s(f'The open decision `{b["name"]}` is answered (it blocks this; waiting on {b["roles"]["waiting on"]}).')
    return steps


for dq in ("shatterbelt", "shatterbelt.flying", "shatterbelt.standing", "shatterbelt.together"):
    ents = []
    for d in [x for q, xs in D.items() for x in xs if x["module"] == dq and x["planned"]]:
        steps = gap(d)
        e = {"id": IDS[d["q"]], "title": f'planned {d["kind"]} {d["name"]}', "summary": d["summary"],
             "goal": d["roles"].get("why") or d["roles"].get("goal") or d["summary"],
             "approach": "A planned version, declared beside the current constructs (proposal § 14.4). Its steps are its gap: what is missing before it can land.",
             "steps": [{"id": f"{IDS[d['q']]}-{i + 1}", "title": t, "status": "open"} for i, t in enumerate(steps)],
             "status": "blocked" if d["q"] in BLOCKED else "open", "sources": src(d), "evidenceStatus": "proposed",
             "x-y-gap": len(steps)}
        if cur(d["q"]):
            kindfile = {"journey group": "area", "requirement": "requirements"}.get(d["kind"], d["kind"].replace(" ", "-"))
            e["scope"] = [{"ref": f'{AREA[dq]}#area' if d["kind"] == "journey group" else ref_record(d["q"], kindfile),
                           "description": f'Changes the current {d["kind"]} {d["name"]}.'}]
        else:
            e["scope"] = [{"path": d["src"], "description": f'Adds the {d["kind"]} {d["q"]}.'}]
        ents.append(e)
    if ents:
        write(AREA[dq], {"kind": "plan", "title": f"Planned changes in {dq}", "description": "The planned versions declared in this domain, each with its gap.",
                         "sources": [{"path": f"{A_EX}/y/src/{dq.replace('.', '/')}.y" if dq != "shatterbelt" else f"{A_EX}/y/src/shatterbelt.y", "symbol": f"domain {dq}"}],
                         "entities": ents})

# -------------------------------------------------------------------- code: capabilities and operations
caps, ops = [], []
holders = {}
for x in D.values():
    for d in x:
        if d["kind"] == "feature" and not d["planned"]:
            for c in d["sections"]["capabilities"]:
                holders.setdefault(c["text"], []).append(d)
for x in D.values():
    for d in x:
        if d["kind"] == "capability":
            cops = [(n, it) for k, n, it in items(d) if k == "operation"]
            caps.append({"id": IDS[d["q"]], "name": d["name"].replace("_", " ").capitalize(), "description": d["summary"],
                         "sources": src(d), "responsibility": d["summary"],
                         "operations": [{"path": d["src"], "symbol": f'{d["q"]}.{n}'} for n, _ in cops],
                         "access": [f'Held by the feature [{h["name"].replace("_", " ")}]({ref_record(h["q"], "feature")}), and made once, in `main`, from the system\'s capabilities.' for h in holders.get(d["q"], [])],
                         "evidenceStatus": "proposed",
                         "details": "Holds " + ", ".join(f'`{f["text"]}`' for f in d["sections"]["fields"] if not f["text"].startswith("operation")) +
                                    ", which its holders cannot reach. Its operations end in `fail not_implemented` until step 3."})
            for n, it in cops:
                fl = [f"`{k[len('fails '):]}`: {v}" for k, v in it["roles"].items() if k.startswith("fails ")]
                ops.append({"id": IDS[f'{d["q"]}.{n}'], "name": f'{d["name"]}.{n}', "description": it["summary"],
                            "sources": src(d, f'{d["q"]}.{n}'), "entrypoint": {"path": d["src"], "symbol": f'{d["q"]}.{n}'},
                            "action": "command" if n in ("show", "write") else "query", "transport": "A call on the capability's value.",
                            "authorization": f"Holding a `{d['name']}`, which only the features that declare it hold.",
                            "result": ("; ".join(f"`{k}`: {v.rstrip('.')}" for k, v in it["roles"].items() if not k.startswith("fails ")) + ".") if any(not k.startswith("fails ") for k in it["roles"]) else "Nothing.",
                            "failures": fl, "evidenceStatus": "proposed"})
        if d["kind"] == "function":
            feat = next((f for x2 in D.values() for f in x2 if f["kind"] == "feature" and not f["planned"]
                         and d["q"] in [o["text"] for o in f["sections"]["operations"]]), None)
            injected = re.findall(r"injected (\w+)", d["rest"])
            fl = [f"`{k[len('fails '):]}`: {v}" for k, v in d["roles"].items() if k.startswith("fails ")]
            role = next((v for k, v in d["roles"].items() if k in injected and "acting<role=" in v), None)
            outs = re.search(r"returns ([\w, ]+?)(?: fails|:)", d["rest"])
            res = "; ".join(f"`{o.strip()}`: {d['roles'][o.strip()].rstrip('.')}" for o in outs.group(1).split(",")) + "." if outs else "Nothing."
            ops.append({"id": IDS[d["q"]], "name": d["q"].split(".", 2)[2], "description": d["summary"], "sources": src(d, d["q"]),
                        "entrypoint": {"path": d["src"], "symbol": d["q"]},
                        "action": "query" if d["name"] == "show_best" else "command",
                        "transport": f'An operation of the feature {feat["name"]}, bound by use-case steps.' if feat else "A function.",
                        "authorization": (f"The caller holds `{re.search(r'acting<role=[\w.]+>', role).group(0)}`, and the capabilities " +
                                          ", ".join(f"`{i}`" for i in injected if "acting<" not in d["roles"].get(i, "")) +
                                          ", as injected parameters.") if role else "None checked.",
                        "result": res, "failures": fl, "evidenceStatus": "proposed"})
write(A_CODE, {"kind": "capability", "title": "Declared capabilities of module shatterbelt.game",
               "description": "The capabilities the module declares (proposal § 5): capability values that narrow the system's own.",
               "sources": [{"path": f"{A_EX}/y/src/shatterbelt/game.y", "symbol": "facet devices"}], "entities": caps,
               "relatedViews": [{"ref": f"{A_CODE}#operation", "relationship": "The operations through which each capability is reached."},
                                {"ref": f"{AREA['shatterbelt.flying']}#feature", "relationship": "The features that hold them."},
                                {"ref": f"{AREA['shatterbelt.standing']}#feature", "relationship": "The features that hold them."}]})
write(A_CODE, {"kind": "operation", "title": "Operations of module shatterbelt.game",
               "description": "The features' operations, which use-case steps bind, and the declared capabilities' operations.",
               "sources": [{"path": f"{A_EX}/y/src/shatterbelt/game.y", "symbol": "module shatterbelt.game"}], "entities": ops,
               "relatedViews": [{"ref": f"{A_CODE}#capability", "relationship": "The capabilities whose operations these are, in part."},
                                {"ref": f"{AREA['shatterbelt.flying']}#use-case", "relationship": "Use cases whose steps bind these operations."},
                                {"ref": f"{AREA['shatterbelt.standing']}#use-case", "relationship": "Use cases whose steps bind these operations."}]})
print("written")
