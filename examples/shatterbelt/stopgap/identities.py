"""Assigns and pins identities for the Shatterbelt example's declarations, as `y fix` will (proposal § 2.2).
A stopgap until the toolchain does it (step 2). Usage: python3 identities.py <example folder>.

Each module gets a file beside it, <module>.identities: one line per declaration, sorted by name,
`<identity> <kind> <name>`. An existing file is read first, so identities already pinned are kept.
"""
import pathlib, secrets, sys
from purpose import read_all, qualified, items

ALPHABET = "abcdefghjkmnpqrstuvwxyz23456789"


def new_id(taken):
    while True:
        i = "".join(secrets.choice(ALPHABET) for _ in range(8))
        if i not in taken:
            taken.add(i)
            return i


def entries(module):
    out = {}
    for d in module["decls"]:
        q = qualified(module, d)
        kind = d["kind"].replace(" ", "-")
        out[q] = kind
        for k, n, _ in items(d):
            out[f"{q}.{n}"] = k
    return out


def load(path):
    pinned = {}
    if path.exists():
        for line in path.read_text().splitlines():
            if line.startswith("#") or not line.strip():
                continue
            ident, kind, name = line.split()[:3]
            pinned[name] = (ident, kind)
    return pinned


def main(example):
    root = pathlib.Path(example)
    modules = read_all(example)
    taken = set()
    files = {}
    for m in modules:
        f = root / pathlib.Path(m["file"]).with_suffix(".identities")
        files[m["path"]] = (f, load(f))
        taken |= {v[0] for v in files[m["path"]][1].values()}
    table = {}
    for m in modules:
        f, pinned = files[m["path"]]
        lines = []
        for name, kind in sorted(entries(m).items()):
            ident = pinned[name][0] if name in pinned else new_id(taken)
            table[name] = ident
            lines.append(f"{ident} {kind} {name}")
        header = (f"# Identities of {m['kind']} {m['path']}: pinned, one per declaration, never reused (proposal § 2.2).\n"
                  "# Written by the toolchain, never by hand: <identity> <kind> <name>.\n")
        f.write_text(header + "\n".join(lines) + "\n")
    return table


if __name__ == "__main__":
    t = main(sys.argv[1])
    print(len(t), "identities")
