#!/usr/bin/env python3
"""shares.py: for every act in every B program here, the names it shares, worked out from the programs as they are
(every name in an act the program's): the names it needs from outside (it reads them before writing them) and the
names it gives (it writes them, and another act or the program reads them before writing them). Everything else an
act uses it can keep as its own. With `--apply`, each act gets its `shares` line, first in its body.

A read counts as before a write unless the write is certain to have come first: a `do` never counts as a write, and
after `do X` nothing X (or any act X does) may write is known any more; of a `when`, only what both sides write; of a
walk, only its position (its body may not run). When in doubt, shared. The programs are read with the compiler as it
was before acts had names of their own (`BCC_OLD`, a directory holding that bcc.py).

    python3 tools/shares.py           # the plan: per file, per act, what it shares
    python3 tools/shares.py --apply   # and write it into the sources
"""
import os, re, sys
here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.environ.get("BCC_OLD", here))
import bcc

PROGRAMS = ["count.b", "send.b", "receive.b", "ssend.b", "sreceive.b", "send2.b", "receive2.b", "rsend.b", "rreceive.b",
            "meet.b", "bas.b", "bcc.b", "cc/t_front.b", "tests/first.b", "tests/acts.b", "tests/ed.b", "tests/rec.b",
            "tests/sha.b", "tests/cnt.b"] + ["bench/%s.b" % n for n in ("sieve", "hash", "heap", "quick", "matmul", "fib", "sha", "scan")]


def plain(n):
    return isinstance(n, str) and not n.startswith(("@", "#", "~", "%"))


def reads_of(e, out):
    k = e[0]
    if k == "var":
        out.append(e[1])
    elif k == "at":
        reads_of(e[4], out)
    elif k in ("bin", "cmp"):
        reads_of(e[2], out); reads_of(e[3], out)
    elif k in ("and", "or"):
        reads_of(e[1], out); reads_of(e[2], out)
    elif k == "not":
        reads_of(e[1], out)


class Unit:
    def __init__(self, kills=None):
        self.exposed, self.writes, self.reads, self.calls = set(), set(), set(), set()
        self.kills = kills or {}          # act -> every name it, or an act it does, may write

    def read(self, e, defined):
        r = []
        reads_of(e, r)
        for n in r:
            if plain(n):
                self.reads.add(n)
                if n not in defined:
                    self.exposed.add(n)

    def write(self, n, defined):
        if plain(n):
            self.writes.add(n)
            defined.add(n)

    def place(self, p, d):
        if p[0] == "arg":
            self.read(p[1], d)

    def body(self, stmts, defined):
        d = set(defined)
        for s in stmts:
            d = self.stmt(s, d)
        return d

    def stmt(self, s, d):
        k = s[0]
        if k == "set":
            t, op, e = s[1], s[2], s[3]
            self.read(e, d)
            if t[0] == "var":
                if op != "=":
                    self.read(t, d)
                self.write(t[1], d)
            else:
                self.read(t[4], d)
        elif k == "walk":
            self.read(s[2], d); self.read(s[3], d)
            self.write(s[1], d)
            self.body(s[5], d)
        elif k == "loop":
            self.body(s[1], d)
        elif k == "when":
            self.read(s[1], d)
            d1 = self.body(s[2], d); d2 = self.body(s[3], d)
            d = d1 & d2
        elif k == "seq":
            d = self.body(s[1], d)
        elif k in ("take", "list"):
            self.place(s[2], d)
        elif k == "give":
            self.read(s[2], d); self.place(s[3], d)
        elif k in ("name", "random", "make"):
            self.read(s[2], d)
        elif k in ("reach", "listen"):
            self.read(s[2], d); self.read(s[3], d); self.write(s[1], d)
        elif k in ("pass", "hear"):
            self.read(s[2], d); self.read(s[3], d)
        elif k in ("part", "end"):
            self.read(s[1], d)
        elif k == "do":
            self.calls.add(s[1])
            d = d - self.kills.get(s[1], set())
        elif k == "say":
            for it in s[1]:
                if it[0] == "raw":
                    self.read(it[2], d)
                elif it[0] != "str":
                    self.read(it[1], d)
        return d


def analyse(prog):
    """per act in this program: (exposed, writes); and the program's own unit's exposed names"""
    path = os.path.join(here, prog)
    src = bcc.expand(open(path).read(), os.path.dirname(path))
    p = bcc.Parser(bcc.lex(src))
    main = p.program()
    # first: what each act writes, and whom it does; closed over who does whom
    first = {}
    for name, body in p.acts.items():
        u = Unit(); u.body(body, set()); first[name] = u
    kills = {a: set(u.writes) for a, u in first.items()}
    changed = True
    while changed:
        changed = False
        for a, u in first.items():
            for b in u.calls:
                if b in kills and not kills[b] <= kills[a]:
                    kills[a] |= kills[b]; changed = True
    units = {}
    for name, body in p.acts.items():
        u = Unit(kills); u.body(body, set()); units[name] = u
    m = Unit(kills); m.body(main, set())
    return units, m


def act_files(prog):
    """act name -> the file it is defined in, among the files this program uses"""
    files, seen = [], set()

    def walk(path):
        if path in seen:
            return
        seen.add(path); files.append(path)
        for line in open(path):
            mm = re.match(r'\s*use\s+"([^"]+)"', line)
            if mm:
                walk(os.path.normpath(os.path.join(os.path.dirname(path), mm.group(1))))
    walk(os.path.normpath(os.path.join(here, prog)))
    where = {}
    for f in files:
        for line in open(f):
            mm = re.match(r'\s*act\s+([A-Za-z_][A-Za-z_0-9]*)\s*\{', line)
            if mm:
                where[mm.group(1)] = f
    return where


def plan():
    shares = {}                # (file, act) -> set of names
    order = {}
    for prog in PROGRAMS:
        units, main = analyse(prog)
        where = act_files(prog)
        for a, u in units.items():
            others = set(main.exposed)
            for b, v in units.items():
                if b != a:
                    others |= v.exposed
            need = u.exposed | (u.writes & others)
            key = (where[a], a)
            shares.setdefault(key, set()).update(need)
            order.setdefault(where[a], [])
            if a not in order[where[a]]:
                order[where[a]].append(a)
    return shares, order


def apply(shares):
    byfile = {}
    for (f, a), names in shares.items():
        byfile.setdefault(f, {})[a] = names
    for f, acts in byfile.items():
        lines = open(f).read().split("\n")
        out = []
        for line in lines:
            mm = re.match(r'(\s*)act\s+([A-Za-z_][A-Za-z_0-9]*)\s*\{(.*)$', line)
            if not mm or mm.group(2) not in acts or not acts[mm.group(2)]:
                out.append(line); continue
            ind, a, rest = mm.group(1), mm.group(2), mm.group(3)
            names = sorted(acts[a])
            head = line[:line.index("{") + 1]
            comment = ""
            body = rest
            # a comment after the brace stays on the act's line
            if ";" in rest and rest.strip().startswith(";"):
                comment, body = "  " + rest.strip(), ""
            out.append(head + comment)
            sh = ind + "  shares"
            cur = sh
            for n in names:
                if len(cur) + 1 + len(n) > 118:
                    out.append(cur); cur = sh
                cur += " " + n
            out.append(cur)
            if body.strip():
                # a one-line act: its body on the lines that follow (a comment after its closing brace goes on the
                # act's own line)
                b = body.rstrip()
                if not b.endswith("}"):
                    k = b.rindex("}")
                    out[-2 if comment == "" else -2] = out[-2] + "  " + b[k + 1:].strip()
                    b = b[:k + 1]
                out.append(ind + "  " + b[:-1].strip())
                out.append(ind + "}")
        open(f, "w").write("\n".join(out))


if __name__ == "__main__":
    sh, order = plan()
    total = 0
    for f in sorted(order):
        print(os.path.relpath(f, here))
        for a in order[f]:
            names = sorted(sh[(f, a)])
            total += 1
            print(f"  {a}: {' '.join(names) if names else '(nothing)'}")
    print(f"{total} acts")
    if "--apply" in sys.argv:
        apply(sh)
        print("written")
