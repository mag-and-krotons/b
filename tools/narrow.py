#!/usr/bin/env python3
"""narrow.py: for every act, the names its `shares` line must keep, worked out from every program here as the compiler
reads it (bcc.py). A name is kept if the act reads it before writing it (a `do` may change any name the act it does,
or any act that one does, writes: after it, those names are not known to be written); or if the act writes it and the
value can be read by someone else: an act it does reads the name before writing it (or one that act does), or the act
that does it reads the name (or an act it does, or the one that does it, and so on up). Every other name on the line
can be the act's own. A name kept for one program is kept: an act is the same text in every program that uses it.

    python3 tools/narrow.py           # per act: the names that can be its own
    python3 tools/narrow.py --apply   # and take them off the shares lines
"""
import os, re, sys
here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, here)
import bcc


def programs():
    out = []
    for d in ("", "cc", "tests", "bench"):
        for f in sorted(os.listdir(os.path.join(here, d or "."))):
            p = os.path.join(here, d, f)
            if not f.endswith(".b") or f == "names_bad.b":
                continue
            try:
                src = bcc.expand(open(p).read(), os.path.dirname(p))
                P = bcc.Parser(bcc.lex(src)); main = P.program()
            except bcc.Error:
                continue
            if main:
                out.append((p, P, main))
    return out


def glob(n):
    return isinstance(n, str) and not n.startswith(("%", "#", "_m"))


def reads(e, out):
    """every program's name an expression reads"""
    if isinstance(e, tuple):
        if len(e) == 2 and e[0] == "var":
            if glob(e[1]):
                out.append(e[1])
            return
        for x in e[1:]:
            reads(x, out)
    elif isinstance(e, list):
        for x in e:
            reads(x, out)


class Unit:
    def __init__(self, kills):
        self.exposed, self.writes, self.used, self.calls = set(), set(), set(), set()
        self.kills = kills

    def read(self, e, d):
        r = []
        reads(e, r)
        for n in r:
            self.used.add(n)
            if n not in d:
                self.exposed.add(n)

    def write(self, n, d):
        if glob(n):
            self.used.add(n); self.writes.add(n); d.add(n)

    def body(self, stmts, d):
        d = set(d)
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
                self.read(t, d)
        elif k == "walk":
            self.read(s[2], d); self.read(s[3], d)
            inner = set(d); self.write(s[1], inner)
            self.body(s[5], inner)
            if glob(s[1]):
                self.writes.add(s[1])
        elif k == "loop":
            self.body(s[1], d)
        elif k == "when":
            self.read(s[1], d)
            d = self.body(s[2], d) & self.body(s[3], d)
        elif k == "seq":
            d = self.body(s[1], d)
        elif k in ("reach", "listen"):
            self.read(list(s[2:-1]), d); self.write(s[1], d)
        elif k == "do":
            self.calls.add(s[1])
            d = d - self.kills.get(s[1], set())
        elif k in ("close", "next"):
            pass
        else:
            self.read(list(s[1:]), d)
        return d


def analyse(P, main):
    first = {}
    for a, body in P.acts.items():
        u = Unit({}); u.body(body, set()); first[a] = u
    kills = {a: set(u.writes) for a, u in first.items()}
    changed = True
    while changed:
        changed = False
        for a, u in first.items():
            for b in u.calls:
                if b in kills and not kills[b] <= kills[a]:
                    kills[a] |= kills[b]; changed = True
    units = {}
    for a, body in P.acts.items():
        u = Unit(kills); u.body(body, set()); units[a] = u
    m = Unit(kills); m.body(main, set())
    return units, m


def live(stmts, out, expT, sites, outw, me):
    """backward over statements: the program's names live before them, given those live after (out). With outw, only
    what others read counts (an act's own reads would read its own name): live comes from the acts it does (what they
    read first) and from after it returns; a write of a name live after it goes into outw. sites: per act done, what is
    live after the do"""
    L = set(out)
    for s in reversed(stmts):
        L = live_stmt(s, L, expT, sites, outw, me)
    return L


def live_stmt(s, L, expT, sites, outw, me):
    k = s[0]
    own = outw is not None
    def r(e):
        x = []
        reads(e, x)
        return set() if own else set(x)
    if k == "set":
        t, op, e = s[1], s[2], s[3]
        if t[0] == "var" and glob(t[1]):
            if own and t[1] in L:
                outw.add(t[1])
            L = L - {t[1]}
            if op != "=":
                L |= r(t)
        else:
            L = L | r(t)
        return L | r(e)
    if k == "walk":
        v = s[1]
        X = set(L)
        while True:
            inner = live(s[5], X, expT, sites, outw, me)
            if glob(v):
                if own and v in inner:
                    outw.add(v)
                inner = inner - {v}
            if inner <= X:
                break
            X |= inner
        res = set(X)
        if glob(v):
            if own and v in L:
                outw.add(v)
        return res | r(s[2]) | r(s[3])
    if k == "loop":
        X = set(L)
        while True:
            inner = live(s[1], X, expT, sites, outw, me)
            if inner <= X:
                break
            X |= inner
        return X
    if k == "when":
        return live(s[2], L, expT, sites, outw, me) | live(s[3], L, expT, sites, outw, me) | r(s[1])
    if k == "seq":
        return live(s[1], L, expT, sites, outw, me)
    if k in ("reach", "listen"):
        x = s[1]
        if glob(x):
            if own and x in L:
                outw.add(x)
            L = L - {x}
        return L | r(list(s[2:-1]))
    if k == "do":
        b = s[1]
        sites[b] = sites.get(b, set()) | L
        return L | expT.get(b, set())
    if k in ("close", "next"):
        return L
    return L | r(list(s[1:]))


def act_files(prog):
    """act name -> (file, line of its act) among the files the program uses"""
    files, seen = [], set()

    def walk(path):
        if path in seen:
            return
        seen.add(path); files.append(path)
        for line in open(path):
            mm = re.match(r'\s*use\s+"([^"]+)"', line)
            if mm:
                walk(os.path.normpath(os.path.join(os.path.dirname(path), mm.group(1))))
    walk(prog)
    where = {}
    for f in files:
        for i, line in enumerate(open(f)):
            mm = re.match(r'act\s+([A-Za-z_][A-Za-z_0-9]*)\s*\{', line)
            if mm:
                where[mm.group(1)] = f
    return where


def shares_lines(f, act):
    """the shares lines right after `act NAME {` (and its comment lines): [(index, names)]"""
    lines = open(f).read().split("\n")
    i = next(k for k, l in enumerate(lines) if re.match(r'act\s+%s\s*\{' % act, l))
    out = []
    j = i + 1
    while j < len(lines) and (lines[j].strip().startswith(";") or lines[j].strip().startswith("shares")):
        if lines[j].strip().startswith("shares"):
            out.append((j, lines[j].split(";")[0].split()[1:]))
        j += 1
    return out


def plan():
    needed, declared = {}, {}
    for prog, P, main in programs():
        units, m = analyse(P, main)
        where = act_files(prog)
        bodies = dict(P.acts); bodies[None] = main
        allu = dict(units); allu[None] = m
        # expT: what an act, or any act it does, reads before writing
        expT = {a: set(u.exposed) for a, u in units.items()}
        changed = True
        while changed:
            changed = False
            for a, u in units.items():
                for b in u.calls:
                    if b in expT and not expT[b] <= expT[a]:
                        expT[a] |= expT[b]; changed = True
        # liveout[a]: names whose value may be read after a returns, by the unit that did it (in order: read before
        # written after the do), by acts it does next, or after it returns in turn
        liveout = {a: set() for a in units}
        changed = True
        while changed:
            changed = False
            for c, body in bodies.items():
                sites = {}
                live(body, liveout.get(c, set()), expT, sites, None, None)
                for b, after in sites.items():
                    if b in liveout and not after <= liveout[b]:
                        liveout[b] |= after; changed = True
        for a, u in units.items():
            # the act's writes whose value may be read outside it: by an act it does, or after it returns
            outw = set()
            live(bodies[a], liveout[a], expT, {}, outw, a)
            need = u.exposed | outw
            key = (where[a], a)
            needed.setdefault(key, set()).update(need)
            if key not in declared:
                declared[key] = {n for _, ns in shares_lines(where[a], a) for n in ns}
    return {k: sorted(declared[k] - needed[k]) for k in declared}, declared


def apply(spare):
    byfile = {}
    for (f, a), names in spare.items():
        if names:
            byfile.setdefault(f, {})[a] = set(names)
    for f, acts in byfile.items():
        lines = open(f).read().split("\n")
        drop = set()
        for a, names in acts.items():
            for j, ns in shares_lines(f, a):
                keep = [n for n in ns if n not in names]
                if keep:
                    ind = lines[j][:len(lines[j]) - len(lines[j].lstrip())]
                    lines[j] = ind + "shares " + " ".join(keep)
                else:
                    drop.add(j)
        lines = [l for k, l in enumerate(lines) if k not in drop]
        open(f, "w").write("\n".join(lines))


if __name__ == "__main__":
    spare, declared = plan()
    total = sum(len(v) for v in declared.values())
    n = sum(len(v) for v in spare.values())
    for (f, a), names in sorted(spare.items()):
        if names:
            print(f"{os.path.relpath(f, here)}  {a}: {' '.join(names)}")
    print(f"{len(declared)} acts share {total} names; {n} of them can be the act's own")
    if "--apply" in sys.argv:
        apply(spare)
        print("applied")
