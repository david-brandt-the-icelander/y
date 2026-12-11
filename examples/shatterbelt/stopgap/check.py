"""Checks the Shatterbelt example against the purpose rules it can: references resolve, P1-P5 and P10, the roles of
each journey in order (Y0910), L1, and that each system step's alternatives cover its operation's failure set exactly.

A stopgap until the toolchain checks them (step 2). Usage: python3 check.py <example folder>. Exits 1 on an error.
"""
import re, sys, pathlib
from purpose import read_all, qualified, items

ex = sys.argv[1]
mods = read_all(ex)
D = {}
for m in mods:
    for d in m["decls"]:
        q = qualified(m, d)
        D.setdefault(q, []).append((m, d))

errors = []
def err(msg): errors.append(msg)

def current(q):
    return [d for _, d in D.get(q, []) if not d["planned"]]
def any_(q):
    return [d for _, d in D.get(q, [])]

def resolve(name, module):
    """A name as written: qualified, or relative to the module's domain path, or to the package root."""
    for cand in (name, f"{module['path']}.{name}", f"shatterbelt.{name}"):
        if cand in D:
            return cand
    return None

# failure sets of functions, from their documentation
fails = {}
for p in pathlib.Path(ex, "y", "src").rglob("*.y"):
    txt = p.read_text()
    first = txt.splitlines()[0].split()
    for m in re.finditer(r"((?:\s*fails [\w.]+:.*\n)+)(?:\s*-{20,}\n)\s*function (\w+)", txt):
        cases = re.findall(r"fails ([\w.]+):", m.group(1))
        fails[m.group(2)] = cases

roles_of = {}  # use case -> roles
feature_turns = {}
for q, ds in D.items():
    for _, d in ds:
        if d["kind"] == "use case":
            roles_of[q] = [r.strip() for r in d["rest"].replace(" by ", "", 1).rstrip(":").split(",")]
        if d["kind"] == "feature" and "turns" in d["rest"]:
            mm = re.search(r"turns ([\w.]+) into ([\w.]+)", d["rest"])
            feature_turns[q] = (mm.group(1), mm.group(2))

users = {}  # construct -> [users]
for m in mods:
    for d in m["decls"]:
        q = qualified(m, d)
        planned = d["planned"]
        if d["kind"] == "journey":
            start = d["rest"].replace(" by ", "", 1).rstrip(":").strip()
            held = {start}
            stages = d["sections"].get("stages", [])
            if len(stages) < 2:
                err(f"P2 {q}: fewer than two stages")
            for st in stages:
                t = st["text"]
                mm = re.match(r"(\w+) uses journey ([\w.]+)", t)
                if mm:
                    j = resolve(mm.group(2), m)
                    if not j: err(f"{q}: journey {mm.group(2)} does not resolve"); continue
                    jd = any_(j)[0]
                    jstart = jd["rest"].replace(" by ", "", 1).rstrip(":").strip()
                    if jstart not in held: err(f"Y0910 {q}.{mm.group(1)}: {jstart} not held")
                    # outcome: roles the run journey's stages establish
                    for st2 in jd["sections"]["stages"]:
                        m2 = re.match(r"\w+ uses ([\w.]+)$", st2["text"])
                        if m2:
                            uc = resolve(m2.group(1), [x for x in mods if x["path"] == jd["module"]][0])
                            for s in uc and any_(uc)[0]["sections"].get("steps", []) or []:
                                m3 = re.match(r"\w+ uses ([\w.]+)\.(\w+)", s["text"])
                                if m3:
                                    f = resolve(m3.group(1), m) or resolve(f"shatterbelt.flying.{m3.group(1)}", m)
                                    if f in feature_turns: held.add(feature_turns[f][1])
                    users.setdefault(j, []).append((q, planned))
                    continue
                mm = re.match(r"(\w+) uses ([\w.]+)$", t)
                if mm:
                    uc = resolve(mm.group(2), m)
                    if not uc: err(f"{q}: use case {mm.group(2)} does not resolve"); continue
                    if not current(uc) and not planned: err(f"{q}: current journey uses planned {uc}")
                    need = roles_of[uc]
                    if not any(r in held for r in need): err(f"Y0910 {q}.{mm.group(1)}: needs {need}, holds {held}")
                    users.setdefault(uc, []).append((q, planned))
                    # roles the use case's features establish
                    ucd = any_(uc)[0]
                    ucm = [x for x in mods if x["path"] == ucd["module"]][0]
                    for s in ucd["sections"].get("steps", []):
                        m3 = re.match(r"\w+ uses ([\w.]+)\.(\w+)", s["text"])
                        if m3:
                            f = resolve(m3.group(1), ucm)
                            if f in feature_turns: held.add(feature_turns[f][1])
                    continue
                mm = re.match(r"(\w+) by ([\w.]+)$", t)
                if mm:
                    if mm.group(2) not in held: err(f"Y0910 {q}.{mm.group(1)}: {mm.group(2)} not held")
                    continue
                err(f"{q}: stage not understood: {t}")
        if d["kind"] == "use case":
            steps = {}
            for s in d["sections"].get("steps", []):
                t = s["text"]
                mm = re.match(r"(\w+) uses ([\w.]+)\.(\w+)$", t)
                if mm:
                    f = resolve(mm.group(2), m)
                    if not f: err(f"{q}: feature {mm.group(2)} does not resolve"); continue
                    fd = any_(f)[0]
                    ops = [o["text"] for o in fd["sections"]["operations"]]
                    op = [o for o in ops if o.endswith("." + mm.group(3))]
                    if not op: err(f"L1 {q}.{mm.group(1)}: {mm.group(3)} is not an operation of {f}"); continue
                    steps[mm.group(1)] = op[0]
                    users.setdefault(f, []).append((q, planned))
                elif not re.match(r"\w+ by [\w.]+$", t):
                    err(f"{q}: step not understood: {t}")
            covered = {}
            for a in d["sections"].get("alternatives", []):
                mm = re.match(r"(\w+)\.(\w+) = ([\w.]+)$", a["text"])
                if not mm or mm.group(1) not in steps: err(f"{q}: alternative {a['text']} on no system step"); continue
                covered.setdefault(mm.group(1), []).append(mm.group(3))
            for st, op in steps.items():
                fn = op.split(".")[-1]
                if op in D:
                    want = set(fails.get(fn, []))
                    got = covered.get(st, [])
                    if sorted(got) != sorted(want): err(f"{q}.{st}: alternatives {got} != failures of {op} {sorted(want)}")
                elif not planned:
                    err(f"{q}.{st}: current use case binds missing operation {op}")
        if d["kind"] == "feature":
            for o in d["sections"]["operations"]:
                if o["text"] not in D and not planned: err(f"{q}: operation {o['text']} not declared")
            for c in d["sections"]["capabilities"]:
                if c["text"] not in D and c["text"] not in ("random", "clock") and not planned:
                    err(f"{q}: capability {c['text']} not declared")
                users.setdefault(c["text"], []).append((q, planned))
        if d["kind"] == "journey group":
            for c in d["sections"]["contains"]:
                if c["text"] not in D: err(f"{q}: member {c['text']} does not resolve")
                elif not planned and not current(c["text"]): err(f"{q}: current group contains planned {c['text']}")
        if d["kind"] in ("requirement",):
            for r in d["sections"].get("realised by", []):
                if not resolve(r["text"], m): err(f"{q}: realised by {r['text']} does not resolve")
        if d["kind"] == "decision":
            for b in d["sections"].get("blocks", []) + d["sections"].get("governs", []):
                n = b["text"].replace("planned ", "")
                if not resolve(n, m): err(f"{q}: {n} does not resolve")
        if d["kind"] == "domain":
            js = d["sections"].get("journeys", [])
            for j in js:
                if not resolve(j["text"], m): err(f"P1 {q}: journey {j['text']} not declared")
            subs = [k for k in D if k.startswith(q + ".") and any(x["kind"] == "domain" for x in any_(k))]
            if not js and not subs: err(f"P1 {q}: no journey and no subdomain")

# P3 P4 P5
for q, ds in D.items():
    for _, d in ds:
        if d["planned"]: continue
        if d["kind"] == "use case" and not any(not p for _, p in users.get(q, [])):
            err(f"P3 {q}: no current journey uses it")
        if d["kind"] == "feature" and not any(not p for _, p in users.get(q, [])):
            err(f"P4 {q}: no current use case uses it")
        if d["kind"] == "capability" and not any(not p for _, p in users.get(q, [])):
            err(f"P5 {q}: no current feature uses it")

print("\n".join(errors) or "no errors")
if errors:
    sys.exit(1)
print(len(D), "names;", sum(1 for ds in D.values() for _, d in ds if d["planned"]), "planned versions")
