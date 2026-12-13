"""Runs an example's acceptance tests with its features' operations recorded, and checks the route each test claims.

    python3 tools/paths/route.py examples/<example> <module name>

An acceptance test (behaviour in the language § 12) claims a use case's main flow or alternative, or a journey; its
route is the features' operations those bind, in order, each with how it must end, as `y-purpose routes` gives it.
The test passes the route if those calls happen in that order and end so, among whatever else it calls.

It works on a copy of the example in `$YROUTE_WORK` (by default `y-route` in the system's temporary folder), keeping
its cargo target folder there. Each operation of the module that a feature binds is renamed `<name>_unrouted`, and a
function of the old name calls it and records how it ended (`yroute.rs`). It exits with status 1 if a test's route
was not taken, or if a claim names no scenario.
"""
import json, os, re, shutil, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
SCRATCH = os.environ.get("YROUTE_WORK") or os.path.join(tempfile.gettempdir(), "y-route")


def routes(example):
    """The claims and routes of the example's acceptance tests, from `y-purpose routes`."""
    manifest = os.path.join(REPO, "tools", "y-purpose", "Cargo.toml")
    r = subprocess.run(["cargo", "run", "-q", "--release", "--manifest-path", manifest, "--", "routes", example], capture_output=True, text=True)
    if r.returncode != 0:
        raise SystemExit(f"y-purpose routes: {r.stderr}")
    return json.loads(r.stdout)


def params(sig):
    """The names of a Rust function's parameters, from the text between its parentheses."""
    names, depth, part = [], 0, ""
    for c in sig + ",":
        if c in "<([":
            depth += 1
        elif c in ">)]":
            depth -= 1
        if c == "," and depth == 0:
            if part.strip():
                names.append(part.split(":")[0].strip().removeprefix("mut "))
            part = ""
        else:
            part += c
    return names


def wrap(source, component, name, qualified):
    """The module's source with the operation `name` renamed, and a recording function in its place. An operation
    declared in a file's component is at the top of the Rust module; one in a component inside it, `component`, is in
    that component's module, `pub mod flight {`."""
    pattern = re.compile(r"^(\s*)pub (async )?fn " + re.escape(name) + r"\((.*)\)( -> (.*))? \{$", re.M)
    found = [m for m in pattern.finditer(source)]
    if component:
        start = source.find(f"pub mod {component} {{")
        found = [m for m in found if m.start() > start >= 0]
    else:
        found = [m for m in found if m.group(1) == ""]
    if not found:
        raise SystemExit(f"route.py: `{component + '::' if component else ''}{name}` not found")
    m = found[0]
    indent, is_async, sig, returns = m.group(1), m.group(2) or "", m.group(3), m.group(5)
    args = ", ".join(params(sig))
    call = f"{name}_unrouted({args})" + (".await" if is_async else "")
    ret = f" -> {returns}" if returns else ""
    wrapper = (
        f"{indent}pub {is_async}fn {name}({sig}){ret} {{\n"
        f"{indent}    let out = {call};\n"
        f"{indent}    {{\n"
        f"{indent}        #[allow(unused_imports)]\n"
        f"{indent}        use crate::yroute::{{ViaAny, ViaResult}};\n"
        f"{indent}        crate::yroute::record({json.dumps(qualified)}, &(&crate::yroute::Probe(&out)).ending());\n"
        f"{indent}    }}\n"
        f"{indent}    out\n"
        f"{indent}}}\n\n"
    )
    renamed = m.group(0).replace(f"fn {name}(", f"fn {name}_unrouted(", 1)
    return source[: m.start()] + wrapper + renamed + source[m.end():]


def taken(expected, calls):
    """Whether the calls hold the route in order: each step, in turn, a later call of its operation ending so."""
    k = 0
    for op, ending in calls:
        if k < len(expected) and (op, ending) == expected[k]:
            k += 1
    return k == len(expected)


def main():
    example, module = os.path.abspath(sys.argv[1]), sys.argv[2]
    data = routes(example)
    work = os.path.join(SCRATCH, os.path.basename(example))
    shutil.rmtree(work, ignore_errors=True)
    os.makedirs(work)
    for item in ("Cargo.toml", "src", "native"):
        src = os.path.join(example, item)
        if os.path.exists(src):
            (shutil.copytree if os.path.isdir(src) else shutil.copy)(src, os.path.join(work, item))
    toml = open(os.path.join(work, "Cargo.toml")).read().replace('path = "../', f'path = "{os.path.dirname(example)}/')
    open(os.path.join(work, "Cargo.toml"), "w").write(toml)
    shutil.copy(os.path.join(HERE, "yroute.rs"), os.path.join(work, "src", "yroute.rs"))
    open(os.path.join(work, "src", "lib.rs"), "a").write("\n#[doc(hidden)]\npub mod yroute;\n")
    rs = os.path.join(work, "src", f"{module}.rs")
    source = open(rs).read()
    for q, op in data["operations"].items():
        source = wrap(source, op["component"], op["name"], q)
    open(rs, "w").write(source)

    out = os.path.join(work, "routes.txt")
    env = dict(os.environ, YROUTE_OUT=out, CARGO_TARGET_DIR=os.path.join(SCRATCH, "target"))
    r = subprocess.run(["cargo", "test", "--lib", "-q", "_tests::"], cwd=work, env=env, capture_output=True, text=True)
    if r.returncode != 0:
        print(r.stdout[-3000:], r.stderr[-6000:])
        raise SystemExit("acceptance tests failed")
    calls = {}
    if os.path.exists(out):
        for line in open(out):
            test, op, ending = line.rstrip("\n").split("\t")
            calls.setdefault(test, []).append((op, ending))

    bad, checked, missed = 0, 0, 0
    for t in data["tests"]:
        if t["scenario"] is None:
            bad += 1
            print(f"{t['test']}: covers `{t['covers']}`, which is no scenario")
            continue
        if t["route"] is None:
            continue
        stem = os.path.basename(t["file"]).removesuffix(".test.y")
        name = f"{module}::{stem}_tests::{t['test']}"
        expected = [(s["operation"], s["ends"]) for s in t["route"]]
        got = calls.get(name, [])
        checked += 1
        if not taken(expected, got):
            bad += 1
            missed += 1
            show = lambda steps: ", ".join(f"{o.rsplit('.', 1)[-1]} {e}" for o, e in steps) or "nothing"
            print(f"{t['test']}: claims `{t['scenario']}`, whose route is {show(expected)}; it took {show(got)}")
    print(f"{checked} routes checked; {checked - missed} taken")
    if bad:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
