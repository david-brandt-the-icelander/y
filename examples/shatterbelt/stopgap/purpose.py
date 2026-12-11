"""Reads the Shatterbelt example's purpose modules (Y's illustrative syntax) into a model of their declarations.

A stopgap until y-parse reads them (step 2). Used by identities.py, check.py and project.py.
"""
import re, pathlib

DASHES = re.compile(r"^\s*-{20,}\s*$")
DECL = re.compile(
    r"^(?P<indent>\s*)(?P<planned>planned )?(?P<kind>domain|actor|journey group|journey|use case|feature|requirement|"
    r"quality requirement|decision|property|term|citation|steward|review rule|capability|function|structure|type|"
    r"schema|public facet|facet)\s+(?P<name>\w+)(?P<rest>.*)$")
SECTION = re.compile(r"^(?P<indent>\s+)(?P<name>[a-z][a-z ]*):\s*$")


def parse_doc(lines):
    """A documentation block's lines -> (summary, roles). The first paragraph is the summary; after it, each line
    `name: text` starts a role (`fails case: text` included), and lines indented by two continue it."""
    paras, cur = [], []
    for l in lines:
        if l.strip():
            cur.append(l)
        elif cur:
            paras.append(cur); cur = []
    if cur:
        paras.append(cur)
    if not paras:
        return "", {}
    summary = " ".join(l.strip() for l in paras[0])
    roles, key = {}, None
    for para in paras[1:]:
        for l in para:
            m = re.match(r"^([a-z_][a-z_. ]*?):\s+(.*)$", l)
            if m and not l.startswith(" "):
                key = m.group(1)
                roles[key] = m.group(2)
            elif key:
                roles[key] += " " + l.strip()
    return summary, roles


def read_module(path, root):
    text = path.read_text().splitlines()
    first = text[0].split()
    module_kind, module_path = first[0], first[1]
    decls, pending_doc, i = [], None, 1
    comment = []
    stack = []  # current declaration and section
    while i < len(text):
        line = text[i]
        if DASHES.match(line):
            j = i + 1
            while not DASHES.match(text[j]):
                j += 1
            block = text[i + 1:j]
            base = min((len(b) - len(b.lstrip()) for b in block if b.strip()), default=0)
            pending_doc = parse_doc([b[base:] for b in block])
            i = j + 1
            continue
        s = line.strip()
        if s.startswith("--"):
            comment.append(s[2:].strip())
            i += 1
            continue
        m = DECL.match(line)
        indent = len(line) - len(line.lstrip())
        if m and (indent == 0 or (module_kind == "module" and indent == 4) or m.group("kind") in ("public facet",)):
            doc = pending_doc or (" ".join(comment), {})
            d = dict(kind=m.group("kind").replace("public ", ""), name=m.group("name"), planned=bool(m.group("planned")),
                     rest=m.group("rest"), summary=doc[0], roles=doc[1], sections={}, line=i + 1, indent=indent,
                     file=str(path.relative_to(root)), module=module_path, module_kind=module_kind)
            if d["kind"] == "facet":
                stack = [d]
                decls.append(d)
                pending_doc, comment = None, []
                i += 1
                continue
            elif indent == 4 and module_kind == "module":
                d["facet"] = stack[0]["name"] if stack else None
            decls.append(d)
            pending_doc, comment = None, []
            cur_section = None
            i += 1
            # sections and items
            while i < len(text):
                l = text[i]
                if not l.strip():
                    i += 1
                    continue
                ind = len(l) - len(l.lstrip())
                if ind <= indent:
                    break
                if DASHES.match(l):  # a stage's documentation
                    j = i + 1
                    while not DASHES.match(text[j]):
                        j += 1
                    block = text[i + 1:j]
                    base = min((len(b) - len(b.lstrip()) for b in block if b.strip()), default=0)
                    pending_doc = parse_doc([b[base:] for b in block])
                    i = j + 1
                    continue
                ls = l.strip()
                if ls.startswith("--"):
                    comment.append(ls[2:].strip())
                    i += 1
                    continue
                sm = SECTION.match(l)
                if sm and ind == indent + 4:
                    cur_section = sm.group("name")
                    d["sections"][cur_section] = []
                    pending_doc, comment = None, []
                    i += 1
                    continue
                if module_kind == "module" and ind == indent + 4:
                    # fields of a capability or structure
                    doc = pending_doc or (" ".join(comment), {})
                    d["sections"].setdefault("fields", []).append(dict(text=ls, summary=doc[0], roles=doc[1]))
                    pending_doc, comment = None, []
                    i += 1
                    continue
                if cur_section is not None:
                    doc = pending_doc or (" ".join(comment), {})
                    d["sections"][cur_section].append(dict(text=ls, summary=doc[0], roles=doc[1]))
                    pending_doc, comment = None, []
                i += 1
            continue
        i += 1
    return dict(kind=module_kind, path=module_path, file=str(path.relative_to(root)), decls=decls)


def read_all(example):
    root = pathlib.Path(example)
    return [read_module(p, root) for p in sorted((root / "y" / "src").rglob("*.y"))]


def qualified(module, d):
    if d["kind"] == "domain":
        return module["path"]
    if d.get("facet") and d["kind"] != "facet":
        return f'{module["path"]}.{d["facet"]}.{d["name"]}'
    return f'{module["path"]}.{d["name"]}'


ITEM_KINDS = {"roles": "role", "stages": "stage", "steps": "step", "alternatives": "alternative", "criteria": "criterion",
              "parts": "part"}


def items(d):
    """Named members that get identities: roles, stages, steps, alternatives, criteria, citation parts."""
    out = []
    for f in d["sections"].get("fields", []):
        mm = re.match(r"operation (\w+)\(", f["text"])
        if mm:
            out.append(("operation", mm.group(1), f))
    for sec, its in d["sections"].items():
        k = ITEM_KINDS.get(sec)
        if not k:
            continue
        for it in its:
            t = it["text"]
            if k == "alternative":
                name = t.split(" = ")[0]
            else:
                name = re.split(r"[ :]", t)[0]
            out.append((k, name, it))
    return out


if __name__ == "__main__":
    import sys, json
    for m in read_all(sys.argv[1]):
        print("==", m["kind"], m["path"])
        for d in m["decls"]:
            print(" ", "planned" if d["planned"] else "       ", d["kind"], qualified(m, d), "|", d["summary"][:60], "|",
                  sorted(d["roles"]), {k: len(v) for k, v in d["sections"].items()})
            for k, n, it in items(d):
                print("      ", k, n, "|", it["summary"][:50], sorted(it["roles"]))
