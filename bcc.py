#!/usr/bin/env python3
"""bcc: the B language, compiled to the B assembly (bas.py) and from there straight to x86-64 machine code.

A program is a sequence of acts on positions in wholes. Nothing else is defined.

    whole NAME u8|u16|u32|u64     a whole: a region of positions, each holding a value of that width
    take W from arg E             a whole read from the file named by argument E (its length: what the file holds)
    make W N                      a whole of N positions, every one holding 0
    give W N to arg E             the first N bytes of W, written to the file named by argument E
    swap W V                      two wholes exchange what they hold
    X = E   X += E   X -= E       a position (an unsigned 64-bit value)
    W[E] = E   W[E] += E          the value at a position in a whole
    W.1[E]  W.2[E]  W.4[E]  W.8[E]   1, 2, 4 or 8 bytes at byte position E of W
    #W                            how many positions W holds;   args: how many arguments
    walk P from A to B [by K] { } a walk: P = A, A+K, ... while P < B (B is read once). A walk only adds.
    walk { }                      a walk without a position, until it closes
    close   close when C          leave the innermost walk           next: go on to its next step
    when C { } [else { }]
    act NAME { }   do NAME        a named act, done where it is named
    shares X Y ...                first in an act: the program's names it uses; every other name in an act is its
                                  own, held for each doing of it (so an act may do itself), and no other act's; it starts at 0
                                  each time the act is done; an act that reads one of its own names and never writes it
                                  is refused
    say "text", E, hex E [width], raw W N     to the standard output (raw: W's first N bytes as they are)
    text W "bytes"                W: those bytes (and a 0 after them, not counted)
    use "file.b"                  that file's acts and wholes, here
    take W from path P   give W N to path P [secret|runnable]   P: a whole holding a path and a 0 byte
                                  (secret: only its owner reads it; runnable: it may be run)
    name W from arg E             W: the argument's own bytes        list W from path P   W: the directory's entries
    drop path P                   the file (or empty directory) gone; one not there is gone already
    dir path P                    a directory there (one there already stays)
    run X from W [to path P]      X: the exit status of the program W names (W: its arguments, each ending in a 0
                                  byte, the first its path), 128 + the signal if one stopped it; with to, its output
                                  goes to P.   start X from W [to path P]: the same, not waiting; X: its id
    wait X for E                  X: the status of the program started as E, once it ends
    pause E                       E milliseconds
    view W from E for N           W: the N values at address E (a whole is where it begins and how many)
    @W                            the address where W begins
    sys X N, A, B, ...            X: what Linux's call number N gives back, with arguments A, B, ... (up to 6)
    call E                        the code at address E, done as an act is done (code another language made, shaped
                                  as an act: it may use every register, so every position is where it rests first)
    random W N                    N bytes of the system's randomness
    merge D A B                   D: every value of A and of B (each ascending), ascending, each once
    meet X reach IP PORT          X: a byte stream to IPv4 IP (as one number) and PORT, or 2^64 - 1 if not there now
    meet X listen PORT for S      X: the next stream to arrive at PORT within S seconds, or 2^64 - 1; the listening
                                  stays open, so those arriving meanwhile wait, and the next listen at PORT takes them
    pass W N to X   hear W N from X   part X      bytes onto, bytes from (W: exactly N), the stream's end
    E >>> E                       shift right keeping the sign (the value read as signed)
    end E                         stop, with E as the exit status
    E: + - * / % (the remainder) & | ^ << >> ~, comparisons == != < <= > >= (unsigned), and or not, ( )
Comments start with ';'.

    python3 bcc.py program.b -o program        [-S program.s: also keep the assembly]
"""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bas

KEYWORDS = {"whole", "act", "walk", "from", "to", "by", "when", "else", "close", "next", "take", "make", "give",
            "say", "do", "end", "swap", "hex", "arg", "and", "or", "not", "args", "path", "secret", "list", "name",
            "random", "merge", "meet", "reach", "listen", "for", "pass", "hear", "part", "text", "raw", "local", "runnable", "shares", "drop",
            "run", "start", "wait", "pause", "dir", "view", "sys", "call"}
WIDTH = {"u8": 1, "u16": 2, "u32": 4, "u64": 8}
LOG2 = {1: 0, 2: 1, 4: 2, 8: 3}
VREGS = [3, 12, 13, 14, 15, 8, 9, 10, 6, 7]          # registers that hold positions; r0 r1 r2 r11 are the act's own,
                                                     # r5 holds the frame of the act being done (its own names)
SAVED = [6, 7, 8, 9, 10]
ONE = 1 << 40                                       # a use's weight: a branch weighs a quarter, exactly (to 20 deep)                            # what a call to the system would disturb


class Error(Exception):
    pass


TOK = re.compile(r'\s+|;[^\n]*|(?P<str>"(?:[^"\\\n]|\\.)*")|(?P<num>0x[0-9a-fA-F]+|\d+)|(?P<name>[A-Za-z_][A-Za-z_0-9]*)'
                 r'|(?P<op>>>>|<<|>>|==|!=|<=|>=|\+=|-=|[-+*/%&|^~<>=()\[\]{},.#@])')


def lex(src):
    out, pos, line = [], 0, 1
    while pos < len(src):
        m = TOK.match(src, pos)
        if not m:
            raise Error(f"line {line}: cannot read {src[pos:pos + 10]!r}")
        if m.group("str"):
            out.append(("str", bytes(m.group("str")[1:-1], "utf-8").decode("unicode_escape").encode("latin-1"), line))
        elif m.group("num"):
            out.append(("num", int(m.group("num"), 0), line))
        elif m.group("name"):
            w = m.group("name")
            out.append(("kw" if w in KEYWORDS else "name", w, line))
        elif m.group("op"):
            out.append(("op", m.group("op"), line))
        line += m.group(0).count("\n")
        pos = m.end()
    out.append(("eof", None, line))
    return out


class Parser:
    def __init__(self, toks):
        self.t, self.i = toks, 0
        self.wholes = {}
        self.acts = {}
        self.act, self.locals, self.actlocals, self.shared = None, set(), {}, set()
        self.ownread, self.ownwritten, self.readfirst = {}, set(), {}

    def vname(self, n):                   # a name: in an act, the act's own unless it shares it; else the program's
        if not self.act or n in self.shared:
            return n
        own = f"%{self.act}.{n}"
        if n not in self.locals:
            self.locals.add(n); self.actlocals[self.act].append(own)
        return own

    def peek(self, k=0):
        return self.t[self.i + k]

    def at(self, kind, val=None):
        t = self.peek()
        return t[0] == kind and (val is None or t[1] == val)

    def take(self, kind, val=None):
        t = self.peek()
        if not self.at(kind, val):
            raise Error(f"line {t[2]}: expected {val or kind}, found {t[1]!r}")
        self.i += 1
        return t[1]

    def program(self):
        body = []
        while not self.at("eof"):
            s = self.stmt()
            if s:
                body.append(s)
        return body

    def block(self):
        self.take("op", "{")
        body = []
        while not self.at("op", "}"):
            s = self.stmt()
            if s:
                body.append(s)
        self.take("op", "}")
        return body

    def whole(self):
        line = self.peek()[2]
        w = self.take("name")
        if w not in self.wholes:
            raise Error(f"line {line}: no whole named {w}")
        return w

    def stmt(self):
        t = self.peek()
        line = t[2]
        if t[0] == "kw":
            k = t[1]
            self.i += 1
            if k == "whole":
                name = self.take("name"); ty = self.take("name")
                if ty not in WIDTH:
                    raise Error(f"line {line}: a whole holds u8, u16, u32 or u64, not {ty}")
                self.wholes[name] = WIDTH[ty]
                return None
            if k == "act":
                name = self.take("name")
                if self.act:
                    raise Error(f"line {line}: an act inside an act")
                self.acts[name] = None
                self.act, self.locals, self.shared = name, set(), set()
                self.ownread, self.ownwritten, self.readfirst = {}, set(), {}
                self.actlocals[name] = []
                self.acts[name] = self.block()
                never = [n for n in self.ownread if n not in self.ownwritten]
                if never:
                    n = never[0]
                    raise Error(f"line {self.ownread[n]}: in act {name}, {n} is read but never written: "
                                f"it is the act's own and has no value (share it if it is the program's)")
                early = [n for n in self.readfirst if n in self.ownwritten]
                if early:
                    n = early[0]
                    raise Error(f"line {self.readfirst[n]}: in act {name}, {n} is read before it is written: "
                                f"it is the act's own, so the first reading finds no value (share it if it is the program's)")
                self.act, self.locals, self.shared = None, set(), set()
                return None
            if k == "local":
                if not self.act:
                    raise Error(f"line {line}: local names belong to an act")
                while self.at("name") and self.peek()[2] == line:      # the names on its own line
                    self.vname(self.take("name"))
                return None
            if k == "shares":
                if not self.act:
                    raise Error(f"line {line}: an act shares names; the program's are the program's already")
                while self.at("name") and self.peek()[2] == line:
                    n = self.take("name")
                    if n in self.locals:
                        raise Error(f"line {line}: {n} is used as the act's own before it is shared: share it first")
                    self.shared.add(n)
                return None
            if k == "walk":
                if self.at("op", "{"):
                    return ("loop", self.block(), line)
                v = self.vname(self.take("name")); self.ownwritten.add(v); self.take("kw", "from"); a = self.expr(); self.take("kw", "to"); b = self.expr()
                step = 1
                if self.at("kw", "by"):
                    self.i += 1; step = self.take("num")
                    if step < 1:
                        raise Error(f"line {line}: a walk only adds")
                return ("walk", v, a, b, step, self.block(), line)
            if k == "when":
                c = self.expr(); body = self.block(); other = []
                if self.at("kw", "else"):
                    self.i += 1
                    other = [self.stmt()] if self.at("kw", "when") else self.block()
                return ("when", c, body, other, line)
            if k in ("close", "next"):
                if self.at("kw", "when"):
                    self.i += 1
                    return ("when", self.expr(), [(k, line)], [], line)
                return (k, line)
            if k == "take":
                w = self.whole(); self.take("kw", "from")
                return ("take", w, self.place(), line)
            if k == "name":
                w = self.whole(); self.take("kw", "from"); self.take("kw", "arg")
                return ("name", w, self.expr(), line)
            if k == "list":
                w = self.whole(); self.take("kw", "from")
                return ("list", w, self.place(), line)
            if k == "text":
                w = self.whole()
                if self.wholes[w] != 1:
                    raise Error(f"line {line}: text needs a whole of u8")
                return ("text", w, self.take("str"), line)
            if k == "random":
                w = self.whole(); return ("random", w, self.expr(), line)
            if k == "merge":
                d = self.whole(); a = self.whole(); b = self.whole()
                if not self.wholes[d] == self.wholes[a] == self.wholes[b] == 8:
                    raise Error(f"line {line}: merge joins wholes of u64")
                return merge_of(d, a, b, line, self.vname)
            if k == "meet":
                x = self.vname(self.take("name")); self.ownwritten.add(x)
                if self.at("kw", "reach"):
                    self.i += 1; ip = self.expr(); port = self.expr()
                    return ("reach", x, ip, port, line)
                self.take("kw", "listen"); port = self.expr(); self.take("kw", "for")
                return ("listen", x, port, self.expr(), line)
            if k == "pass":
                w = self.whole(); n = self.expr(); self.take("kw", "to")
                return ("pass", w, n, self.expr(), line)
            if k == "hear":
                w = self.whole(); n = self.expr(); self.take("kw", "from")
                return ("hear", w, n, self.expr(), line)
            if k == "part":
                return ("part", self.expr(), line)
            if k == "make":
                w = self.whole(); return ("make", w, self.expr(), line)
            if k == "give":
                w = self.whole(); n = self.expr(); self.take("kw", "to"); where = self.place()
                secret = False
                if self.at("kw", "secret"):
                    self.i += 1; secret = True
                elif self.at("kw", "runnable"):
                    self.i += 1; secret = "runnable"
                return ("give", w, n, where, line, secret)
            if k == "drop":
                return ("drop", self.place(), line)
            if k in ("run", "start"):
                x = self.vname(self.take("name")); self.ownwritten.add(x); self.take("kw", "from"); w = self.whole()
                where = None
                if self.at("kw", "to"):
                    self.i += 1; where = self.place()
                return ("run", x, w, where, line, k == "run")
            if k == "wait":
                x = self.vname(self.take("name")); self.ownwritten.add(x); self.take("kw", "for")
                return ("wait", x, self.expr(), line)
            if k == "pause":
                return ("pause", self.expr(), line)
            if k == "call":
                return ("call", self.expr(), line)
            if k == "view":
                w = self.whole(); self.take("kw", "from"); a = self.expr(); self.take("kw", "for"); n = self.expr()
                return ("seq", [("set", ("var", "@" + w), "=", a, line), ("set", ("var", "#" + w), "=", n, line)])
            if k == "sys":
                x = self.vname(self.take("name")); es = [self.expr()]
                while self.at("op", ","):
                    self.i += 1; es.append(self.expr())
                if len(es) > 7:
                    raise Error(f"line {line}: a call to the system takes at most 6 arguments")
                self.ownwritten.add(x)
                return ("sys", x, es, line)
            if k == "dir":
                return ("dir", self.place(), line)
            if k == "swap":
                a = self.whole(); b = self.whole()
                if self.wholes[a] != self.wholes[b]:
                    raise Error(f"line {line}: {a} and {b} hold values of different widths")
                return ("swap", a, b, line)
            if k == "say":
                items = [self.sayitem()]
                while self.at("op", ","):
                    self.i += 1; items.append(self.sayitem())
                return ("say", items, line)
            if k == "do":
                return ("do", self.take("name"), line)
            if k == "end":
                return ("end", self.expr(), line)
            raise Error(f"line {line}: {k} cannot begin a statement")
        if t[0] == "name":
            name = self.take("name")
            if self.at("op", "[") or self.at("op", "."):
                if name not in self.wholes:
                    raise Error(f"line {line}: no whole named {name}")
                target = self.indexed(name)
            else:
                target = ("var", self.vname(name))
            op = self.peek()
            if op[0] == "op" and op[1] in ("=", "+=", "-="):
                self.i += 1
                if target[0] == "var" and op[1] != "=":
                    self.readown(target[1], line)
                e = self.expr()
                if target[0] == "var":
                    self.ownwritten.add(target[1])
                return ("set", target, op[1], e, line)
            raise Error(f"line {line}: expected =, += or -= after {name}")
        raise Error(f"line {line}: cannot begin a statement with {t[1]!r}")

    def readown(self, v, line):            # an act's own name read: noted, and noted if nothing has written it yet
        if self.act and v.startswith("%"):
            if v not in self.ownread:
                self.ownread[v] = line
            if v not in self.ownwritten and v not in self.readfirst:
                self.readfirst[v] = line

    def place(self):                      # arg E, or path P (a whole holding the path, ending in a 0 byte)
        if self.at("kw", "path"):
            self.i += 1; return ("path", self.whole())
        self.take("kw", "arg"); return ("arg", self.expr())

    def sayitem(self):
        if self.at("str"):
            return ("str", self.take("str"))
        if self.at("kw", "raw"):
            self.i += 1; w = self.whole(); return ("raw", w, self.expr())
        if self.at("kw", "hex"):
            self.i += 1; e = self.expr(); w = 16
            if self.at("num"):
                w = self.take("num")
            if not 1 <= w <= 16:
                raise Error("hex width is 1..16")
            return ("hex", e, w)
        return ("dec", self.expr())

    def indexed(self, w):
        width, by_byte = self.wholes[w], False
        if self.at("op", "."):
            self.i += 1; width = self.take("num"); by_byte = True
            if width not in LOG2:
                raise Error(f"width must be 1, 2, 4 or 8: {width}")
        self.take("op", "[")
        e = self.expr()
        self.take("op", "]")
        return ("at", w, width, 1 if by_byte else width, e)

    # expressions, loosest first
    def expr(self):
        return self.e_or()

    def e_or(self):
        a = self.e_and()
        while self.at("kw", "or"):
            self.i += 1; a = ("or", a, self.e_and())
        return a

    def e_and(self):
        a = self.e_not()
        while self.at("kw", "and"):
            self.i += 1; a = ("and", a, self.e_not())
        return a

    def e_not(self):
        if self.at("kw", "not"):
            self.i += 1; return ("not", self.e_not())
        return self.e_cmp()

    def e_cmp(self):
        a = self.e_bits()
        t = self.peek()
        if t[0] == "op" and t[1] in ("==", "!=", "<", "<=", ">", ">="):
            self.i += 1; a = ("cmp", t[1], a, self.e_bits())
        return a

    def binary(self, ops, nxt):
        a = nxt()
        while self.peek()[0] == "op" and self.peek()[1] in ops:
            op = self.take("op"); a = fold(("bin", op, a, nxt()))
        return a

    def e_bits(self):
        return self.binary(("|", "^", "&"), self.e_shift)

    def e_shift(self):
        return self.binary(("<<", ">>", ">>>"), self.e_add)

    def e_add(self):
        return self.binary(("+", "-"), self.e_mul)

    def e_mul(self):
        return self.binary(("*", "/", "%"), self.e_unary)

    def e_unary(self):
        if self.at("op", "~"):
            self.i += 1; return fold(("bin", "^", self.e_unary(), ("num", 2**64 - 1)))
        if self.at("op", "-"):
            self.i += 1; return fold(("bin", "-", ("num", 0), self.e_unary()))
        return self.e_primary()

    def e_primary(self):
        t = self.peek()
        if t[0] == "num":
            self.i += 1; return ("num", t[1] & (2**64 - 1))
        if self.at("op", "("):
            self.i += 1; e = self.expr(); self.take("op", ")"); return e
        if self.at("op", "#"):
            self.i += 1; return ("var", "#" + self.whole())
        if self.at("op", "@"):
            self.i += 1; return ("var", "@" + self.whole())
        if self.at("kw", "args"):
            self.i += 1; return ("args",)
        if t[0] == "name":
            self.i += 1
            if self.at("op", "[") or (self.at("op", ".") and t[1] in self.wholes):
                if t[1] not in self.wholes:
                    raise Error(f"line {t[2]}: no whole named {t[1]}")
                return self.indexed(t[1])
            v = self.vname(t[1])
            self.readown(v, t[2])
            return ("var", v)
        raise Error(f"line {t[2]}: expected a value, found {t[1]!r}")


def merge_of(d, a, b, line, vn=lambda n: n):
    """merge D A B: D holds every value of A and of B (each ascending), ascending, each once"""
    V = lambda n: ("var", vn(n) if n.startswith("_m") else n)
    N = lambda v: ("num", v)
    at = lambda w, e: ("at", w, 8, 8, e)
    i, j, k, v = "_mi", "_mj", "_mk", "_mv"
    la, lb = V("#" + a), V("#" + b)
    take_a = [("set", V(v), "=", at(a, V(i)), line), ("set", V(i), "+=", N(1), line)]
    take_b = [("set", V(v), "=", at(b, V(j)), line), ("set", V(j), "+=", N(1), line)]
    a_first = ("or", ("cmp", ">=", V(j), lb), ("and", ("cmp", "<", V(i), la), ("cmp", "<", at(a, V(i)), at(b, V(j)))))
    b_first = ("or", ("cmp", ">=", V(i), la), ("cmp", "<", at(b, V(j)), at(a, V(i))))
    loop = ("loop", [
        ("when", ("and", ("cmp", ">=", V(i), la), ("cmp", ">=", V(j), lb)), [("close", line)], [], line),
        ("when", a_first, take_a, [("when", b_first, take_b, take_a + [("set", V(j), "+=", N(1), line)], line)], line),
        ("when", ("or", ("cmp", "==", V(k), N(0)), ("cmp", "!=", at(d, ("bin", "-", V(k), N(1))), V(v))),
         [("set", ("at", d, 8, 8, V(k)), "=", V(v), line), ("set", V(k), "+=", N(1), line)], [], line)], line)
    return ("seq", [("make", d, ("bin", "+", la, lb), line), ("set", V(i), "=", N(0), line), ("set", V(j), "=", N(0), line),
                    ("set", V(k), "=", N(0), line), loop, ("set", V("#" + d), "=", V(k), line)], line)


def fold(e):
    if e[0] == "bin" and e[2][0] == "num" and e[3][0] == "num":
        a, b, M = e[2][1], e[3][1], 2**64 - 1
        f = {"+": lambda: a + b, "-": lambda: a - b, "*": lambda: a * b, "&": lambda: a & b, "|": lambda: a | b,
             "^": lambda: a ^ b, "<<": lambda: a << (b & 63), ">>": lambda: a >> (b & 63),
             ">>>": lambda: (a - (2**64 if a >= 2**63 else 0)) >> (b & 63),
             "/": lambda: a // b if b else None, "%": lambda: a % b if b else None}[e[1]]()
        if f is not None:
            return ("num", f & M)
    return e


def imm32(v):
    return v < 2**31 or v >= 2**64 - 2**31


def simm(v):
    return v - 2**64 if v >= 2**63 else v


class Gen:
    def __init__(self, prog, wholes, acts, actlocals=None):
        self.prog, self.wholes, self.acts = prog, wholes, acts
        self.out, self.data, self.n = [], [], 0
        self.loops = []
        self.used = set()
        self.env = {}                     # where each position is held now: name -> register (absent: memory)
        self.allslots = set()
        self.limits, self.info = {}, {}   # per walk: its hidden limit; what it uses directly and what it writes

        def uses_e(e, u, w):
            if e[0] == "var":
                u[e[1]] = u.get(e[1], 0) + w
            elif e[0] == "at":
                u["@" + e[1]] = u.get("@" + e[1], 0) + 2 * w; uses_e(e[4], u, w)
            elif e[0] in ("bin", "cmp"):
                uses_e(e[2], u, w); uses_e(e[3], u, w)
            elif e[0] in ("and", "or"):
                uses_e(e[1], u, w); uses_e(e[2], u, w)
            elif e[0] == "not":
                uses_e(e[1], u, w)

        def scan(body, u, wr, w):
            """u: what this walk uses directly (weighted; a branch counts half), wr: what it or anything in it writes."""
            for s in body:
                k = s[0]
                if k == "seq":
                    scan(s[1], u, wr, w); continue
                if k == "run":
                    wr.add(s[1]); u[s[1]] = u.get(s[1], 0) + w; u["@" + s[2]] = u.get("@" + s[2], 0) + w
                    u["#" + s[2]] = u.get("#" + s[2], 0) + w
                if k == "wait":
                    wr.add(s[1]); u[s[1]] = u.get(s[1], 0) + w; uses_e(s[2], u, w)
                if k == "pause":
                    uses_e(s[1], u, w)
                if k == "call":
                    uses_e(s[1], u, w); wr.add("*")       # what it runs may write anything
                if k == "sys":
                    wr.add(s[1]); u[s[1]] = u.get(s[1], 0) + w
                    for e in s[2]:
                        uses_e(e, u, w)
                if k in ("take", "give", "list", "drop", "dir") or (k == "run" and s[3] is not None):
                    where = s[1] if k in ("drop", "dir") else s[3] if k == "run" else s[2] if k in ("take", "list") else s[3]
                    if where[0] == "arg":
                        uses_e(where[1], u, w)
                    else:
                        u["@" + where[1]] = u.get("@" + where[1], 0) + w
                if k == "text":
                    wr |= {"@" + s[1], "#" + s[1]}
                if k in ("name", "list", "random", "hear"):
                    wr |= {"@" + s[1], "#" + s[1]}
                    uses_e(s[2], u, w)
                if k == "hear":
                    uses_e(s[3], u, w)
                if k in ("reach", "listen"):
                    wr.add(s[1]); u[s[1]] = u.get(s[1], 0) + w; uses_e(s[2], u, w); uses_e(s[3], u, w)
                if k == "pass":
                    uses_e(s[2], u, w); uses_e(s[3], u, w)
                if k == "part":
                    uses_e(s[1], u, w)
                if k == "set":
                    t = s[1]
                    if t[0] == "at":
                        uses_e(t, u, w)
                    else:
                        u[t[1]] = u.get(t[1], 0) + w; wr.add(t[1])
                    uses_e(s[3], u, w)
                elif k == "walk":
                    lim = f"~{len(self.limits)}" if not self.cur else f"%{self.cur}.~{len(self.limits)}"
                    self.limits[id(s)] = lim
                    if self.cur:
                        self.frames[self.cur].append(lim)
                    cu, cw = {}, set()
                    uses_e(s[2], cu, ONE); uses_e(s[3], cu, ONE)
                    cu[s[1]] = cu.get(s[1], 0) + 4 * ONE; cu[lim] = cu.get(lim, 0) + 4 * ONE; cw.add(s[1])
                    scan(s[5], cu, cw, ONE)
                    self.info[id(s)] = (cu, cw)
                    wr |= cw
                elif k == "loop":
                    scan(s[1], u, wr, w)
                elif k == "when":
                    uses_e(s[1], u, w); scan(s[2], u, wr, w >> 2); scan(s[3], u, wr, w >> 2)
                elif k in ("take", "make"):
                    wr |= {"@" + s[1], "#" + s[1]}
                    if k == "make":
                        uses_e(s[2], u, w)
                elif k == "swap":
                    wr |= {"@" + s[1], "#" + s[1], "@" + s[2], "#" + s[2]}
                elif k in ("give", "end", "say", "do"):
                    if k == "give":
                        uses_e(s[2], u, w)
                    if k == "end":
                        uses_e(s[1], u, w)
                    if k == "say":
                        for it in s[1]:
                            if it[0] == "raw":
                                u["@" + it[1]] = u.get("@" + it[1], 0) + w; uses_e(it[2], u, w)
                            elif it[0] != "str":
                                uses_e(it[1], u, w)
                    if k == "do":
                        wr.add("*")       # an act may write anything

        self.cur, self.frames = None, {a: list(l) for a, l in (actlocals or {}).items()}
        scan(prog, {}, set(), ONE)
        for name, body in acts.items():
            self.cur = name
            self.frames.setdefault(name, [])
            scan(body, {}, set(), ONE)
        self.cur = None
        self.frameslot = {n: i for f in self.frames.values() for i, n in enumerate(f)}

    # ---- emitting ----
    def emit(self, *parts):
        self.out.append(" ".join(str(p) for p in parts))

    def label(self, hint="L"):
        self.n += 1
        return f"{hint}{self.n}"

    def slotlabel(self, name):
        return "V_" + name.replace("@", "B_").replace("#", "N_").replace("~", "T_")

    def reg(self, name):
        self.allslots.add(name)
        return self.env.get(name)

    def rest(self, name):                 # where a position rests: (base, displacement)
        if name.startswith("%"):
            return "r5", -8 * (self.frameslot[name] + 1)
        return "-", self.slotlabel(name)

    def load(self, r, name):              # r = the value of a position
        s = self.reg(name)
        if s is None:
            self.emit("LOAD8", f"r{r}", self.rest(name)[0], "-", 1, self.rest(name)[1])
        elif s != r:
            self.emit("COPY", f"r{r}", f"r{s}")

    def store(self, name, r):             # the position = r
        s = self.reg(name)
        if s is None:
            self.emit("STORE8", self.rest(name)[0], "-", 1, self.rest(name)[1], f"r{r}")
        elif s != r:
            self.emit("COPY", f"r{s}", f"r{r}")

    def simple(self, e):
        return e[0] == "num" or e[0] == "var"

    def into(self, r, e):                 # a simple value into register r
        if e[0] == "num":
            self.emit("SET", f"r{r}", e[1])
        else:
            self.load(r, e[1])

    def regof(self, e):                   # a register already holding e, if any
        if e[0] == "var":
            return self.reg(e[1])
        return None

    def base(self, w):
        r = self.reg("@" + w)
        if r is not None:
            return f"r{r}"
        self.emit("LOAD8", "r11", "-", "-", 1, self.slotlabel("@" + w))
        return "r11"

    def split(self, e):
        idx, disp = e[4], 0
        if idx[0] == "bin" and idx[1] in ("+", "-") and idx[3][0] == "num" and idx[3][1] < 2**28:
            idx, disp = idx[2], (idx[3][1] if idx[1] == "+" else -idx[3][1]) * e[3]
        return idx, disp

    def addr_free(self, e):
        """index register and displacement for e = ("at", w, width, scale, index), if nothing need be computed"""
        idx, disp = self.split(e)
        if idx[0] == "num" and idx[1] * e[3] + disp < 2**31:
            return "-", idx[1] * e[3] + disp
        r = self.regof(idx)
        if r is not None:
            return f"r{r}", disp
        return None

    def addr(self, e):
        f = self.addr_free(e)
        if f:
            return f
        idx, disp = self.split(e)
        self.ex(idx)
        return "r0", disp

    def ex(self, e):                      # r0 = e
        k = e[0]
        if k == "num":
            self.emit("SET", "r0", e[1])
        elif k == "var":
            self.load(0, e[1])
        elif k == "args":
            self.emit("LOAD8", "r0", "-", "-", 1, "V__sp"); self.emit("LOAD8", "r0", "r0", "-", 1, 0)
        elif k == "at":
            self.load_at(e, 0)
        elif k == "bin":
            self.binop(e)
        elif k in ("cmp", "and", "or", "not"):
            f, d = self.label(), self.label()
            self.jump(e, f, False)
            self.emit("SET", "r0", 1); self.emit("JMP", d)
            self.emit(f + ":"); self.emit("SET", "r0", 0); self.emit(d + ":")
        else:
            raise Error(f"cannot compute {k}")

    def load_at(self, e, dest):
        ix, disp = self.addr(e)
        b = self.base(e[1])
        self.emit(f"LOAD{e[2]}", f"r{dest}", b, ix, e[3] if ix != "-" else 1, disp)

    def binop(self, e):
        op, a, b = e[1], e[2], e[3]
        if b[0] == "num" and op in ("+", "-", "&", "|", "^") and imm32(b[1]):
            self.ex(a)
            self.emit({"+": "ADDI", "-": "SUBI", "&": "ANDI", "|": "ORI", "^": "XORI"}[op], "r0", simm(b[1]))
            return
        if b[0] == "num" and op in ("<<", ">>", ">>>"):
            self.ex(a); self.emit({"<<": "SHLI", ">>": "SHRI", ">>>": "SARI"}[op], "r0", b[1] & 63); return
        if b[0] == "num" and op in ("*", "/", "%") and b[1] and (b[1] & (b[1] - 1)) == 0:
            sh = b[1].bit_length() - 1
            self.ex(a)
            if op == "*":
                self.emit("SHLI", "r0", sh)
            elif op == "/":
                self.emit("SHRI", "r0", sh)
            elif b[1] - 1 < 2**31:
                self.emit("ANDI", "r0", b[1] - 1)
            else:
                self.emit("SET", "r1", b[1] - 1); self.emit("AND", "r0", "r1")
            return
        if self.simple(b):
            self.ex(a)
            r = self.regof(b)
            if r is None or op in ("<<", ">>", ">>>"):
                self.into(1, b); r = 1
        else:
            self.ex(b); self.emit("PUSH", "r0"); self.ex(a); self.emit("POP", "r1"); r = 1
        R = f"r{r}"
        if op in ("+", "-", "&", "|", "^"):
            self.emit({"+": "ADD", "-": "SUB", "&": "AND", "|": "OR", "^": "XOR"}[op], "r0", R)
        elif op == "*":
            self.emit("MUL", "r0", R)
        elif op in ("/", "%"):
            self.emit("SET", "r2", 0); self.emit("DIVREM", R)
            if op == "%":
                self.emit("COPY", "r0", "r2")
        elif op in ("<<", ">>", ">>>"):
            self.emit({"<<": "SHL", ">>": "SHR", ">>>": "SAR"}[op], "r0")

    JUMP = {"==": "JE", "!=": "JNE", "<": "JB", "<=": "JBE", ">": "JA", ">=": "JAE"}
    NOT = {"==": "!=", "!=": "==", "<": ">=", "<=": ">", ">": "<=", ">=": "<"}

    def jump(self, c, target, when):      # jump to target if c == when
        k = c[0]
        if k == "not":
            return self.jump(c[1], target, not when)
        if k in ("and", "or"):
            if (k == "and") != when:      # and/false, or/true: either part decides
                self.jump(c[1], target, when); self.jump(c[2], target, when)
            else:                         # and/true, or/false: both parts are needed
                skip = self.label()
                self.jump(c[1], skip, not when); self.jump(c[2], target, when); self.emit(skip + ":")
            return
        if k == "cmp":
            op = c[1] if when else self.NOT[c[1]]
            a, b = c[2], c[3]
            if self.simple(b):
                ra = self.regof(a)
                if ra is None:
                    self.ex(a); ra = 0
                if b[0] == "num" and imm32(b[1]):
                    self.emit("CMPI", f"r{ra}", simm(b[1]))
                else:
                    rb = self.regof(b)
                    if rb is None:
                        self.into(1, b); rb = 1
                    self.emit("CMP", f"r{ra}", f"r{rb}")
            else:
                self.ex(b); self.emit("PUSH", "r0"); self.ex(a); self.emit("POP", "r1"); self.emit("CMP", "r0", "r1")
            self.emit(self.JUMP[op], target)
            return
        r = self.regof(c)
        if r is None:
            self.ex(c); r = 0
        self.emit("CMPI", f"r{r}", 0)
        self.emit("JNE" if when else "JE", target)

    # ---- statements ----
    def body(self, stmts):
        for s in stmts:
            self.stmt(s)

    def stmt(self, s):
        k = s[0]
        getattr(self, "s_" + k)(s)

    def s_set(self, s):
        _, t, op, e, line = s
        if t[0] == "var":
            name, r = t[1], self.reg(t[1])
            if op == "=":
                if r is not None and e[0] == "num":
                    self.emit("SET", f"r{r}", e[1]); return
                if r is not None and e[0] == "var" and self.reg(e[1]) is not None:
                    self.emit("COPY", f"r{r}", f"r{self.reg(e[1])}"); return
                if r is not None and e[0] == "at":
                    self.load_at(e, r); return
                self.ex(e); self.store(name, 0); return
            ins, insi = ("ADD", "ADDI") if op == "+=" else ("SUB", "SUBI")
            if r is not None and e[0] == "num" and imm32(e[1]):
                self.emit(insi, f"r{r}", simm(e[1])); return
            if r is not None:
                re_ = self.regof(e)
                if re_ is None:
                    self.ex(e); re_ = 0
                self.emit(ins, f"r{r}", f"r{re_}"); return
            self.ex(e); self.emit("COPY", "r2", "r0"); self.load(0, name); self.emit(ins, "r0", "r2"); self.store(name, 0)
            return
        _, w, width, scale, idx = t
        free = self.addr_free(t)
        if op == "=":
            # the value, then where it goes
            if free:
                rv = self.regof(e)
                if rv is None:
                    self.ex(e); rv = 0
                ix, disp = free
            elif self.simple(e):
                ix, disp = self.addr(t)
                if ix == "r0":
                    self.emit("COPY", "r2", "r0"); ix = "r2"
                rv = self.regof(e)
                if rv is None:
                    self.into(1, e); rv = 1
            else:
                self.ex(e); self.emit("PUSH", "r0")
                ix, disp = self.addr(t)
                if ix == "r0":
                    self.emit("COPY", "r2", "r0"); ix = "r2"
                self.emit("POP", "r1"); rv = 1
            b = self.base(w)
            self.emit(f"STORE{width}", b, ix, scale if ix != "-" else 1, disp, f"r{rv}")
            return
        # += and -=: added where it is held
        name = "ADDM" if op == "+=" else "SUBM"
        if e[0] == "num" and simm(e[1]) is not None and -128 <= simm(e[1]) < 128:
            ix, disp = self.addr(t)
            b = self.base(w)
            self.emit(f"{name}I{width}", b, ix, scale if ix != "-" else 1, disp, simm(e[1]))
            return
        rv = self.regof(e)
        if rv is None:
            self.ex(e); rv = 0
        if free:
            ix, disp = free
        elif rv == 0:
            self.emit("PUSH", "r0"); ix, disp = self.addr(t)
            if ix == "r0":
                self.emit("COPY", "r2", "r0"); ix = "r2"
            self.emit("POP", "r1"); rv = 1
        else:
            ix, disp = self.addr(t)
        b = self.base(w)
        self.emit(f"{name}{width}", b, ix, scale if ix != "-" else 1, disp, f"r{rv}")

    def allocate(self, uses, outer):
        """this walk's registers: its most used positions, each kept where the walk around it holds it if it can;
        what the walk around holds and this walk does not need stays where it is."""
        order = sorted(uses, key=lambda k: (-uses[k], k not in outer, k))
        chosen = order[:len(VREGS)]
        m, taken = {}, set()
        for k in chosen:
            if k in outer and outer[k] not in taken:
                m[k] = outer[k]; taken.add(outer[k])
        held = set(outer.values())
        free = [r for r in VREGS if r not in taken and r not in held] + [r for r in VREGS if r not in taken and r in held]
        for k in chosen:
            if k not in m and free:
                m[k] = free.pop(0); taken.add(m[k])
        for k, r in outer.items():
            if k not in m and r not in taken:
                m[k] = r; taken.add(r)
        return m

    def move(self, src, dst, dirty, skip=(), drop=()):
        """from holding positions as src does to holding them as dst does (drop: what need not be kept)"""
        for k, r in src.items():
            if dst.get(k) != r and ("*" in dirty or k in dirty) and k not in drop:
                self.emit("STORE8", self.rest(k)[0], "-", 1, self.rest(k)[1], f"r{r}")
        for k, r in dst.items():
            if src.get(k) != r and k not in skip:
                self.allslots.add(k)
                self.emit("LOAD8", f"r{r}", self.rest(k)[0], "-", 1, self.rest(k)[1])

    def s_walk(self, s):
        _, v, a, b, step, body, line = s
        lim = self.limits[id(s)]
        uses, written = self.info[id(s)]
        outer = self.env
        inner = self.allocate(uses, outer)
        top, nxt, out = self.label("walk"), self.label("step"), self.label("closed")
        # the start and the limit are read where the walk begins, before it holds anything of its own
        self.ex(b); self.emit("PUSH", "r0"); self.ex(a); self.emit("POP", "r1")
        everything = set(outer) | set(inner)
        self.move(outer, inner, everything, skip=(v, lim))
        self.env = inner
        self.allslots |= {v, lim}
        self.store(v, 0); self.store(lim, 1)
        cond = ("cmp", "<", ("var", v), ("var", lim))
        self.jump(cond, out, False)
        self.emit(top + ":")
        self.loops.append((nxt, out))
        self.body(body)
        self.loops.pop()
        self.emit(nxt + ":")
        rv, rl = self.reg(v), self.reg(lim)
        if step == 1 and rv is not None and rl is not None:
            self.emit("WALK", f"r{rv}", f"r{rl}", top)
        else:
            self.s_set(("set", ("var", v), "+=", ("num", step), line))
            self.jump(cond, top, True)
        self.emit(out + ":")
        self.move(inner, outer, written, drop=(lim,))
        self.env = outer

    def s_loop(self, s):
        top, out = self.label("walk"), self.label("closed")
        self.emit(top + ":")
        self.loops.append((top, out))
        self.body(s[1])
        self.loops.pop()
        self.emit("JMP", top)
        self.emit(out + ":")

    def s_close(self, s):
        if not self.loops:
            raise Error(f"line {s[1]}: close outside a walk")
        self.emit("JMP", self.loops[-1][1])

    def s_next(self, s):
        if not self.loops:
            raise Error(f"line {s[1]}: next outside a walk")
        self.emit("JMP", self.loops[-1][0])

    def s_when(self, s):
        _, c, body, other, line = s
        if len(body) == 1 and body[0][0] in ("close", "next") and not other and self.loops:
            self.jump(c, self.loops[-1][1 if body[0][0] == "close" else 0], True); return
        f = self.label("else")
        self.jump(c, f, False)
        self.body(body)
        if other:
            d = self.label("done")
            self.emit("JMP", d); self.emit(f + ":"); self.body(other); self.emit(d + ":")
        else:
            self.emit(f + ":")

    def s_do(self, s):
        if s[1] not in self.acts:
            raise Error(f"line {s[2]}: no act named {s[1]}")
        for name, r in self.env.items():           # an act reads and writes positions where they rest
            self.emit("STORE8", self.rest(name)[0], "-", 1, self.rest(name)[1], f"r{r}")
        self.emit("CALL", "A_" + s[1])
        for name, r in self.env.items():
            self.emit("LOAD8", f"r{r}", self.rest(name)[0], "-", 1, self.rest(name)[1])

    def s_call(self, s):                   # the code at address E, done as an act: every position where it rests first
        self.ex(s[1])
        for name, r in self.env.items():
            self.emit("STORE8", self.rest(name)[0], "-", 1, self.rest(name)[1], f"r{r}")
        self.emit("CALLR", "r0")
        for name, r in self.env.items():
            self.emit("LOAD8", f"r{r}", self.rest(name)[0], "-", 1, self.rest(name)[1])

    def save(self):
        self.saved = [r for r in SAVED if r in self.env.values()]
        for r in self.saved:
            self.emit("PUSH", f"r{r}")

    def restore(self):
        for r in reversed(self.saved):
            self.emit("POP", f"r{r}")

    def text(self, b):
        name = f"T{len(self.data)}"
        self.data.append(f'TEXT {name} "' + "".join(chr(c) if 32 <= c < 127 and c not in (34, 92) else f"\\x{c:02x}" for c in b) + '"')
        return name

    def fail(self, msg, status=1):
        t = self.text(msg)
        lab = self.label("fail")
        self.used.add("_fail")
        return lab, (lab + ":", f"SET r6 {t}", f"SET r2 {len(msg)}", f"SET r9 {status}", "JMP _fail")

    def argpath(self, k, line):            # r7 = the argument numbered by expression k
        lab, tail = self.fail(f"line {line}: there is no such argument\n".encode())
        self.tails.append(tail)
        if k[0] == "num" and k[1] < 2**20:
            self.emit("LOAD8", "r1", "-", "-", 1, "V__sp")
            self.emit("LOAD8", "r0", "r1", "-", 1, 0)
            self.emit("CMPI", "r0", k[1] + 1)
            self.emit("JB", lab)
            self.emit("LOAD8", "r7", "r1", "-", 1, 8 + 8 * k[1])
            return
        self.ex(k)
        self.emit("COPY", "r2", "r0")
        self.emit("LOAD8", "r1", "-", "-", 1, "V__sp")
        self.emit("LOAD8", "r0", "r1", "-", 1, 0)
        self.emit("CMP", "r2", "r0")
        self.emit("JAE", lab)
        self.emit("LOAD8", "r7", "r1", "r2", 8, 8)

    def pathof(self, where, line):         # r7 = the path: an argument, or a whole's bytes (after save)
        if where[0] == "arg":
            self.argpath(where[1], line)
        else:
            self.load(0, "@" + where[1]); self.emit("COPY", "r7", "r0")

    def s_seq(self, s):
        self.body(s[1])

    def s_take(self, s):
        _, w, k, line = s
        sh = LOG2[self.wholes[w]]
        self.save()
        self.pathof(k, line)
        lab, tail = self.fail(f"line {line}: cannot take that file\n".encode()); self.tails.append(tail)
        self.emit("SET", "r6", 0); self.emit("SET", "r0", 2); self.emit("SYS")
        self.emit("CMPI", "r0", 0); self.emit("JL", lab)
        self.emit("STORE8", "-", "-", 1, "V__fd", "r0")
        self.emit("COPY", "r7", "r0"); self.emit("SET", "r6", "V__st"); self.emit("SET", "r0", 5); self.emit("SYS")
        self.emit("CMPI", "r0", 0); self.emit("JL", lab)
        self.emit("LOAD8", "r6", "-", "-", 1, "V__st+48")
        self.emit("STORE8", "-", "-", 1, "V__n", "r6")
        one = self.label()
        self.emit("CMPI", "r6", 0); self.emit("JNE", one); self.emit("SET", "r6", 1); self.emit(one + ":")
        self.emit("SET", "r7", 0); self.emit("SET", "r2", 3); self.emit("SET", "r10", 2)
        self.emit("LOAD8", "r8", "-", "-", 1, "V__fd"); self.emit("SET", "r9", 0); self.emit("SET", "r0", 9); self.emit("SYS")
        self.emit("CMPI", "r0", -4096); self.emit("JA", lab)
        self.emit("STORE8", "-", "-", 1, "V__base", "r0")
        self.emit("SET", "r0", 3); self.emit("LOAD8", "r7", "-", "-", 1, "V__fd"); self.emit("SYS")
        self.restore()
        self.emit("LOAD8", "r0", "-", "-", 1, "V__base"); self.store("@" + w, 0)
        self.emit("LOAD8", "r0", "-", "-", 1, "V__n")
        if sh:
            self.emit("SHRI", "r0", sh)
        self.store("#" + w, 0)

    def s_make(self, s):
        _, w, e, line = s
        sh = LOG2[self.wholes[w]]
        self.ex(e)
        self.emit("STORE8", "-", "-", 1, "V__n", "r0")
        self.save()
        lab, tail = self.fail(f"line {line}: cannot make {w}\n".encode()); self.tails.append(tail)
        self.emit("COPY", "r6", "r0")
        if sh:
            self.emit("SHLI", "r6", sh)
        one = self.label()
        self.emit("CMPI", "r6", 0); self.emit("JNE", one); self.emit("SET", "r6", 1); self.emit(one + ":")
        self.emit("SET", "r7", 0); self.emit("SET", "r2", 3); self.emit("SET", "r10", 0x22)
        self.emit("SET", "r8", 2**64 - 1); self.emit("SET", "r9", 0); self.emit("SET", "r0", 9); self.emit("SYS")
        self.emit("CMPI", "r0", -4096); self.emit("JA", lab)
        self.emit("STORE8", "-", "-", 1, "V__base", "r0")
        self.restore()
        self.emit("LOAD8", "r0", "-", "-", 1, "V__base"); self.store("@" + w, 0)
        self.emit("LOAD8", "r0", "-", "-", 1, "V__n"); self.store("#" + w, 0)

    def s_give(self, s):
        _, w, e, k, line, secret = s
        self.ex(e); self.emit("STORE8", "-", "-", 1, "V__n", "r0")
        self.load(0, "@" + w); self.emit("STORE8", "-", "-", 1, "V__base", "r0")
        self.save()
        self.pathof(k, line)
        lab, tail = self.fail(f"line {line}: cannot give to that file\n".encode()); self.tails.append(tail)
        mode = 0o755 if secret == "runnable" else 0o600 if secret else 0o644
        self.emit("SET", "r6", 577); self.emit("SET", "r2", mode); self.emit("SET", "r0", 2); self.emit("SYS")
        self.emit("CMPI", "r0", 0); self.emit("JL", lab)
        self.emit("STORE8", "-", "-", 1, "V__fd", "r0"); self.emit("COPY", "r7", "r0")
        if secret == "runnable":                       # as it is, whatever the file was before
            self.emit("SET", "r6", mode); self.emit("SET", "r0", 91); self.emit("SYS")
            self.emit("LOAD8", "r7", "-", "-", 1, "V__fd")
        self.emit("LOAD8", "r6", "-", "-", 1, "V__base"); self.emit("LOAD8", "r2", "-", "-", 1, "V__n")
        top, done = self.label(), self.label()
        self.emit(top + ":"); self.emit("CMPI", "r2", 0); self.emit("JE", done)
        self.emit("SET", "r0", 1); self.emit("SYS"); self.emit("CMPI", "r0", 0); self.emit("JLE", lab)
        self.emit("ADD", "r6", "r0"); self.emit("SUB", "r2", "r0"); self.emit("JMP", top)
        self.emit(done + ":")
        self.emit("SET", "r0", 3); self.emit("LOAD8", "r7", "-", "-", 1, "V__fd"); self.emit("SYS")
        self.restore()

    def s_drop(self, s):                   # the file is gone: unlinked (an empty directory: removed); one that was not
        _, k, line = s                     # there is gone already
        self.save()
        self.pathof(k, line)
        lab, tail = self.fail(f"line {line}: cannot drop that file\n".encode()); self.tails.append(tail)
        done, notdir = self.label(), self.label()
        self.emit("SET", "r0", 87); self.emit("SYS")
        self.emit("CMPI", "r0", -21); self.emit("JNE", notdir)
        self.emit("SET", "r0", 84); self.emit("SYS")
        self.emit(notdir + ":")
        self.emit("CMPI", "r0", -2); self.emit("JE", done)
        self.emit("CMPI", "r0", 0); self.emit("JL", lab)
        self.emit(done + ":")
        self.restore()

    def s_dir(self, s):                    # a directory there (one that is there already stays)
        _, k, line = s
        self.save()
        self.pathof(k, line)
        lab, tail = self.fail(f"line {line}: cannot make that directory\n".encode()); self.tails.append(tail)
        done = self.label()
        self.emit("SET", "r6", 0o755); self.emit("SET", "r0", 83); self.emit("SYS")
        self.emit("CMPI", "r0", -17); self.emit("JE", done)
        self.emit("CMPI", "r0", 0); self.emit("JL", lab)
        self.emit(done + ":")
        self.restore()

    def s_sys(self, s):                    # X: what Linux's call N gives back, its arguments A, B, ... (up to 6)
        _, x, es, line = s
        self.save()
        for e in es:
            self.ex(e); self.emit("PUSH", "r0")
        regs = ["r0", "r7", "r6", "r2", "r10", "r8", "r9"]
        for i in reversed(range(len(es))):
            self.emit("POP", regs[i])
        self.emit("SYS")
        self.emit("STORE8", "-", "-", 1, "V__base", "r0")
        self.restore()
        self.emit("LOAD8", "r0", "-", "-", 1, "V__base"); self.store(x, 0)

    def s_pause(self, s):                  # E milliseconds
        _, e, line = s
        self.ex(e); self.emit("STORE8", "-", "-", 1, "V__n", "r0")
        self.save()
        self.emit("LOAD8", "r0", "-", "-", 1, "V__n"); self.emit("SET", "r2", 0); self.emit("SET", "r1", 1000)
        self.emit("DIVREM", "r1"); self.emit("STORE8", "-", "-", 1, "V__st", "r0")
        self.emit("SET", "r1", 1000000); self.emit("MUL", "r2", "r1"); self.emit("STORE8", "-", "-", 1, "V__st+8", "r2")
        self.emit("SET", "r7", "V__st"); self.emit("SET", "r6", 0); self.emit("SET", "r0", 35); self.emit("SYS")
        self.restore()

    def status(self):                      # r0: the status wait4 left at V__st+16, as an exit status (128 + a signal)
        sig, done = self.label(), self.label()
        self.emit("LOAD4", "r0", "-", "-", 1, "V__st+16"); self.emit("COPY", "r1", "r0"); self.emit("ANDI", "r1", 127)
        self.emit("CMPI", "r1", 0); self.emit("JNE", sig)
        self.emit("SHRI", "r0", 8); self.emit("ANDI", "r0", 255); self.emit("JMP", done)
        self.emit(sig + ":"); self.emit("COPY", "r0", "r1"); self.emit("ADDI", "r0", 128)
        self.emit(done + ":")

    def s_run(self, s):                    # X: the program W names run (its status) or started (its id); W holds its
        _, x, w, where, line, wait = s     # arguments, each ending in a 0 byte, the first the program's path
        self.save()
        lab, tail = self.fail(f"line {line}: cannot run that program\n".encode()); self.tails.append(tail)
        if where is not None:
            self.pathof(where, line); self.emit("STORE8", "-", "-", 1, "V__st+24", "r7")
        self.load(0, "@" + w); self.emit("STORE8", "-", "-", 1, "V__base", "r0")
        self.load(0, "#" + w); self.emit("STORE8", "-", "-", 1, "V__n", "r0")
        child, parent, top, nxt, go = self.label(), self.label(), self.label(), self.label(), self.label()
        self.emit("SET", "r0", 57); self.emit("SYS")
        self.emit("CMPI", "r0", 0); self.emit("JL", lab); self.emit("JE", child); self.emit("JMP", parent)
        # the child: its output to the place, its arguments on its own stack, then the program
        self.emit(child + ":")
        bad = self.label()
        if where is not None:
            self.emit("LOAD8", "r7", "-", "-", 1, "V__st+24"); self.emit("SET", "r6", 577); self.emit("SET", "r2", 0o644)
            self.emit("SET", "r0", 2); self.emit("SYS"); self.emit("CMPI", "r0", 0); self.emit("JL", bad)
            self.emit("COPY", "r7", "r0"); self.emit("SET", "r6", 1); self.emit("SET", "r0", 33); self.emit("SYS")
            self.emit("SET", "r6", 2); self.emit("SET", "r0", 33); self.emit("SYS")
        self.emit("SET", "r1", 0); self.emit("PUSH", "r1"); self.emit("COPY", "r12", "r4")
        self.emit("LOAD8", "r3", "-", "-", 1, "V__base"); self.emit("LOAD8", "r13", "-", "-", 1, "V__n")
        self.emit(top + ":"); self.emit("CMPI", "r13", 0); self.emit("JE", go)
        self.emit("SUBI", "r13", 1)
        self.emit("CMPI", "r13", 0); self.emit("JE", nxt)
        self.emit("LOAD1", "r1", "r3", "r13", 1, -1); self.emit("CMPI", "r1", 0); self.emit("JNE", top)
        self.emit(nxt + ":")
        self.emit("COPY", "r1", "r3"); self.emit("ADD", "r1", "r13"); self.emit("PUSH", "r1"); self.emit("JMP", top)
        self.emit(go + ":")
        self.emit("COPY", "r6", "r4"); self.emit("LOAD8", "r7", "r4", "-", 1, 0); self.emit("COPY", "r2", "r12")
        self.emit("SET", "r0", 59); self.emit("SYS")
        self.emit(bad + ":"); self.emit("SET", "r7", 127); self.emit("SET", "r0", 60); self.emit("SYS")
        # this program: its id, or its status once it ends
        self.emit(parent + ":")
        if wait:
            self.emit("COPY", "r7", "r0"); self.emit("SET", "r6", "V__st+16"); self.emit("SET", "r2", 0); self.emit("SET", "r10", 0)
            self.emit("SET", "r0", 61); self.emit("SYS"); self.emit("CMPI", "r0", 0); self.emit("JL", lab)
            self.status()
        self.emit("STORE8", "-", "-", 1, "V__base", "r0")
        self.restore()
        self.emit("LOAD8", "r0", "-", "-", 1, "V__base"); self.store(x, 0)

    def s_wait(self, s):                   # X: the status of the program started as E, once it ends
        _, x, e, line = s
        self.ex(e); self.emit("STORE8", "-", "-", 1, "V__n", "r0")
        self.save()
        lab, tail = self.fail(f"line {line}: there is no such program to wait for\n".encode()); self.tails.append(tail)
        self.emit("LOAD8", "r7", "-", "-", 1, "V__n"); self.emit("SET", "r6", "V__st+16"); self.emit("SET", "r2", 0); self.emit("SET", "r10", 0)
        self.emit("SET", "r0", 61); self.emit("SYS"); self.emit("CMPI", "r0", 0); self.emit("JL", lab)
        self.status()
        self.emit("STORE8", "-", "-", 1, "V__base", "r0")
        self.restore()
        self.emit("LOAD8", "r0", "-", "-", 1, "V__base"); self.store(x, 0)

    def mmap(self, lab):                   # r0 = room for V__n bytes (at least 1), zeroed
        self.emit("LOAD8", "r6", "-", "-", 1, "V__n")
        one = self.label()
        self.emit("CMPI", "r6", 0); self.emit("JNE", one); self.emit("SET", "r6", 1); self.emit(one + ":")
        self.emit("SET", "r7", 0); self.emit("SET", "r2", 3); self.emit("SET", "r10", 0x22)
        self.emit("SET", "r8", 2**64 - 1); self.emit("SET", "r9", 0); self.emit("SET", "r0", 9); self.emit("SYS")
        self.emit("CMPI", "r0", -4096); self.emit("JA", lab)

    def u8(self, w, line, what):
        if self.wholes[w] != 1:
            raise Error(f"line {line}: {what} needs a whole of u8")

    def s_name(self, s):                   # W: the argument's own bytes, without copying
        _, w, k, line = s
        self.u8(w, line, "name")
        self.save()
        self.argpath(k, line)
        top, done = self.label(), self.label()
        self.emit("COPY", "r6", "r7")
        self.emit(top + ":"); self.emit("LOAD1", "r0", "r6", "-", 1, 0); self.emit("CMPI", "r0", 0); self.emit("JE", done)
        self.emit("ADDI", "r6", 1); self.emit("JMP", top); self.emit(done + ":")
        self.emit("SUB", "r6", "r7")
        self.emit("STORE8", "-", "-", 1, "V__n", "r6"); self.emit("STORE8", "-", "-", 1, "V__base", "r7")
        self.restore()
        self.emit("LOAD8", "r0", "-", "-", 1, "V__base"); self.store("@" + w, 0)
        self.emit("LOAD8", "r0", "-", "-", 1, "V__n"); self.store("#" + w, 0)

    def s_list(self, s):                   # W: the directory's entries, as Linux gives them (getdents64)
        _, w, k, line = s
        self.u8(w, line, "list")
        self.save()
        self.pathof(k, line)
        lab, tail = self.fail(f"line {line}: cannot list that directory\n".encode()); self.tails.append(tail)
        self.emit("SET", "r6", 0x10000); self.emit("SET", "r0", 2); self.emit("SYS")
        self.emit("CMPI", "r0", 0); self.emit("JL", lab)
        self.emit("STORE8", "-", "-", 1, "V__fd", "r0")
        self.emit("SET", "r0", 1 << 24); self.emit("STORE8", "-", "-", 1, "V__n", "r0")
        self.mmap(lab)
        self.emit("STORE8", "-", "-", 1, "V__base", "r0")
        self.emit("SET", "r0", 0); self.emit("STORE8", "-", "-", 1, "V__n", "r0")
        top, done = self.label(), self.label()
        self.emit(top + ":")
        self.emit("LOAD8", "r7", "-", "-", 1, "V__fd"); self.emit("LOAD8", "r6", "-", "-", 1, "V__base")
        self.emit("LOAD8", "r1", "-", "-", 1, "V__n"); self.emit("ADD", "r6", "r1")
        self.emit("SET", "r2", 1 << 24); self.emit("SUB", "r2", "r1")
        self.emit("SET", "r0", 217); self.emit("SYS")
        self.emit("CMPI", "r0", 0); self.emit("JL", lab); self.emit("JE", done)
        self.emit("LOAD8", "r1", "-", "-", 1, "V__n"); self.emit("ADD", "r1", "r0"); self.emit("STORE8", "-", "-", 1, "V__n", "r1")
        self.emit("JMP", top); self.emit(done + ":")
        self.emit("SET", "r0", 3); self.emit("LOAD8", "r7", "-", "-", 1, "V__fd"); self.emit("SYS")
        self.restore()
        self.emit("LOAD8", "r0", "-", "-", 1, "V__base"); self.store("@" + w, 0)
        self.emit("LOAD8", "r0", "-", "-", 1, "V__n"); self.store("#" + w, 0)

    def s_random(self, s):                 # W: N bytes from the system's randomness
        _, w, e, line = s
        self.u8(w, line, "random")
        self.ex(e); self.emit("STORE8", "-", "-", 1, "V__n", "r0")
        self.save()
        lab, tail = self.fail(f"line {line}: no randomness\n".encode()); self.tails.append(tail)
        self.mmap(lab)
        self.emit("STORE8", "-", "-", 1, "V__base", "r0")
        self.emit("COPY", "r7", "r0"); self.emit("LOAD8", "r6", "-", "-", 1, "V__n")
        top, done = self.label(), self.label()
        self.emit(top + ":"); self.emit("CMPI", "r6", 0); self.emit("JE", done)
        self.emit("SET", "r2", 0); self.emit("SET", "r0", 318); self.emit("SYS")
        self.emit("CMPI", "r0", 0); self.emit("JLE", lab)
        self.emit("ADD", "r7", "r0"); self.emit("SUB", "r6", "r0"); self.emit("JMP", top); self.emit(done + ":")
        self.restore()
        self.emit("LOAD8", "r0", "-", "-", 1, "V__base"); self.store("@" + w, 0)
        self.emit("LOAD8", "r0", "-", "-", 1, "V__n"); self.store("#" + w, 0)

    def sockaddr(self, ip, port):          # V__sa: IPv4 ip:port
        self.ex(port); self.emit("STORE8", "-", "-", 1, "V__n", "r0")
        self.ex(ip)
        self.emit("SET", "r1", 2); self.emit("STORE2", "-", "-", 1, "V__sa", "r1")
        for i, sh in enumerate((24, 16, 8, 0)):
            self.emit("COPY", "r1", "r0")
            if sh:
                self.emit("SHRI", "r1", sh)
            self.emit("STORE1", "-", "-", 1, f"V__sa+{4 + i}", "r1")
        self.emit("LOAD8", "r0", "-", "-", 1, "V__n")
        self.emit("COPY", "r1", "r0"); self.emit("SHRI", "r1", 8); self.emit("STORE1", "-", "-", 1, "V__sa+2", "r1")
        self.emit("STORE1", "-", "-", 1, "V__sa+3", "r0")

    def timeouts(self, tv):                # on the socket in V__fd: reads and writes wait at most tv
        for opt in (20, 21):
            self.emit("LOAD8", "r7", "-", "-", 1, "V__fd"); self.emit("SET", "r6", 1); self.emit("SET", "r2", opt)
            self.emit("SET", "r10", tv); self.emit("SET", "r8", 16); self.emit("SET", "r0", 54); self.emit("SYS")

    def s_reach(self, s):                  # X: a byte stream to ip:port, or 2^64 - 1 if it is not there now
        _, x, ip, port, line = s
        self.sockaddr(ip, port)
        self.save()
        none, done = self.label(), self.label()
        self.emit("SET", "r7", 2); self.emit("SET", "r6", 1); self.emit("SET", "r2", 0); self.emit("SET", "r0", 41); self.emit("SYS")
        self.emit("CMPI", "r0", 0); self.emit("JL", none)
        self.emit("STORE8", "-", "-", 1, "V__fd", "r0")
        self.timeouts("V__tv5")
        self.emit("LOAD8", "r7", "-", "-", 1, "V__fd"); self.emit("SET", "r6", "V__sa"); self.emit("SET", "r2", 16)
        self.emit("SET", "r0", 42); self.emit("SYS")
        shut = self.label()
        self.emit("CMPI", "r0", 0); self.emit("JNE", shut)
        self.timeouts("V__tv60")
        self.emit("LOAD8", "r0", "-", "-", 1, "V__fd"); self.emit("JMP", done)
        self.emit(shut + ":"); self.emit("LOAD8", "r7", "-", "-", 1, "V__fd"); self.emit("SET", "r0", 3); self.emit("SYS")
        self.emit(none + ":"); self.emit("SET", "r0", 2**64 - 1)
        self.emit(done + ":"); self.emit("STORE8", "-", "-", 1, "V__base", "r0")
        self.restore()
        self.emit("LOAD8", "r0", "-", "-", 1, "V__base"); self.store(x, 0)

    def s_listen(self, s):                 # X: the next byte stream to arrive at port within the time, or 2^64 - 1. The
        _, x, port, secs, line = s           # listening stream stays open (arrivals wait in it) and is used again by the
        self.ex(secs); self.emit("SET", "r1", 1000); self.emit("MUL", "r0", "r1"); self.emit("STORE8", "-", "-", 1, "V__ms", "r0")
        self.sockaddr(("num", 0), port)      # next listen at the same address; another address closes it first
        self.save()
        none, done, shut, opn, ready = self.label(), self.label(), self.label(), self.label(), self.label()
        self.emit("LOAD8", "r0", "-", "-", 1, "V__lfd"); self.emit("CMPI", "r0", 0); self.emit("JE", opn)
        self.emit("LOAD8", "r0", "-", "-", 1, "V__lsa"); self.emit("LOAD8", "r1", "-", "-", 1, "V__sa")
        self.emit("CMP", "r0", "r1"); self.emit("JE", ready)
        self.emit("LOAD8", "r7", "-", "-", 1, "V__lfd"); self.emit("SET", "r0", 3); self.emit("SYS")
        self.emit("SET", "r0", 0); self.emit("STORE8", "-", "-", 1, "V__lfd", "r0")
        self.emit(opn + ":")
        self.emit("SET", "r7", 2); self.emit("SET", "r6", 1); self.emit("SET", "r2", 0); self.emit("SET", "r0", 41); self.emit("SYS")
        self.emit("CMPI", "r0", 0); self.emit("JL", none)
        self.emit("STORE8", "-", "-", 1, "V__lfd", "r0")
        self.emit("COPY", "r7", "r0"); self.emit("SET", "r6", 1); self.emit("SET", "r2", 2)
        self.emit("SET", "r10", "V__one"); self.emit("SET", "r8", 4); self.emit("SET", "r0", 54); self.emit("SYS")
        self.emit("LOAD8", "r7", "-", "-", 1, "V__lfd"); self.emit("SET", "r6", "V__sa"); self.emit("SET", "r2", 16)
        self.emit("SET", "r0", 49); self.emit("SYS"); self.emit("CMPI", "r0", 0); self.emit("JNE", shut)
        self.emit("LOAD8", "r7", "-", "-", 1, "V__lfd"); self.emit("SET", "r6", 16); self.emit("SET", "r0", 50); self.emit("SYS")
        self.emit("CMPI", "r0", 0); self.emit("JNE", shut)
        self.emit("LOAD8", "r0", "-", "-", 1, "V__sa"); self.emit("STORE8", "-", "-", 1, "V__lsa", "r0")
        self.emit(ready + ":")
        self.emit("LOAD8", "r0", "-", "-", 1, "V__lfd"); self.emit("STORE4", "-", "-", 1, "V__pfd", "r0")
        self.emit("SET", "r0", 1); self.emit("STORE4", "-", "-", 1, "V__pfd+4", "r0")
        self.emit("SET", "r7", "V__pfd"); self.emit("SET", "r6", 1); self.emit("LOAD8", "r2", "-", "-", 1, "V__ms")
        self.emit("SET", "r0", 7); self.emit("SYS"); self.emit("CMPI", "r0", 0); self.emit("JLE", none)
        self.emit("LOAD8", "r7", "-", "-", 1, "V__lfd"); self.emit("SET", "r6", 0); self.emit("SET", "r2", 0)
        self.emit("SET", "r0", 43); self.emit("SYS"); self.emit("CMPI", "r0", 0); self.emit("JL", none)
        self.emit("STORE8", "-", "-", 1, "V__fd", "r0")
        self.timeouts("V__tv60")
        self.emit("LOAD8", "r0", "-", "-", 1, "V__fd"); self.emit("JMP", done)
        self.emit(shut + ":"); self.emit("LOAD8", "r7", "-", "-", 1, "V__lfd"); self.emit("SET", "r0", 3); self.emit("SYS")
        self.emit("SET", "r0", 0); self.emit("STORE8", "-", "-", 1, "V__lfd", "r0")
        self.emit(none + ":"); self.emit("SET", "r0", 2**64 - 1)
        self.emit(done + ":"); self.emit("STORE8", "-", "-", 1, "V__base", "r0")
        self.restore()
        self.emit("LOAD8", "r0", "-", "-", 1, "V__base"); self.store(x, 0)

    def s_pass(self, s):                   # the first N bytes of W, onto the stream X
        _, w, e, x, line = s
        self.ex(e); self.emit("STORE8", "-", "-", 1, "V__n", "r0")
        self.ex(x); self.emit("STORE8", "-", "-", 1, "V__fd", "r0")
        self.load(0, "@" + w); self.emit("STORE8", "-", "-", 1, "V__base", "r0")
        self.save()
        lab, tail = self.fail(f"line {line}: the meeting ended early\n".encode(), 5); self.tails.append(tail)
        self.emit("LOAD8", "r7", "-", "-", 1, "V__fd")
        self.emit("LOAD8", "r6", "-", "-", 1, "V__base"); self.emit("LOAD8", "r2", "-", "-", 1, "V__n")
        top, done = self.label(), self.label()
        self.emit(top + ":"); self.emit("CMPI", "r2", 0); self.emit("JE", done)
        self.emit("SET", "r0", 1); self.emit("SYS"); self.emit("CMPI", "r0", 0); self.emit("JLE", lab)
        self.emit("ADD", "r6", "r0"); self.emit("SUB", "r2", "r0"); self.emit("JMP", top)
        self.emit(done + ":")
        self.restore()

    def s_hear(self, s):                   # W: the next N bytes from the stream X
        _, w, e, x, line = s
        self.u8(w, line, "hear")
        self.ex(e); self.emit("STORE8", "-", "-", 1, "V__n", "r0")
        self.ex(x); self.emit("STORE8", "-", "-", 1, "V__fd", "r0")
        self.save()
        lab, tail = self.fail(f"line {line}: the meeting ended early\n".encode(), 5); self.tails.append(tail)
        self.mmap(lab)
        self.emit("STORE8", "-", "-", 1, "V__base", "r0")
        self.emit("COPY", "r6", "r0"); self.emit("LOAD8", "r2", "-", "-", 1, "V__n"); self.emit("LOAD8", "r7", "-", "-", 1, "V__fd")
        top, done = self.label(), self.label()
        self.emit(top + ":"); self.emit("CMPI", "r2", 0); self.emit("JE", done)
        self.emit("SET", "r0", 0); self.emit("SYS"); self.emit("CMPI", "r0", 0); self.emit("JLE", lab)
        self.emit("ADD", "r6", "r0"); self.emit("SUB", "r2", "r0"); self.emit("JMP", top)
        self.emit(done + ":")
        self.restore()
        self.emit("LOAD8", "r0", "-", "-", 1, "V__base"); self.store("@" + w, 0)
        self.emit("LOAD8", "r0", "-", "-", 1, "V__n"); self.store("#" + w, 0)

    def s_text(self, s):                   # W: these bytes (held with the program, and W may change them)
        _, w, b, line = s
        self.emit("SET", "r0", self.text(b + b"\0")); self.store("@" + w, 0)
        self.emit("SET", "r0", len(b)); self.store("#" + w, 0)

    def s_part(self, s):
        self.ex(s[1]); self.save(); self.emit("COPY", "r7", "r0"); self.emit("SET", "r0", 3); self.emit("SYS"); self.restore()

    def s_swap(self, s):
        _, a, b, line = s
        for p in ("@", "#"):
            self.load(0, p + a); self.load(1, p + b); self.store(p + a, 1); self.store(p + b, 0)

    def s_say(self, s):
        for it in s[1]:
            self.save()
            if it[0] == "str":
                if it[1]:
                    self.emit("SET", "r6", self.text(it[1])); self.emit("SET", "r2", len(it[1])); self.emit("CALL", "_put")
                    self.used.add("_put")
            elif it[0] == "raw":
                self.ex(it[2]); self.emit("COPY", "r2", "r0"); self.load(0, "@" + it[1]); self.emit("COPY", "r6", "r0")
                self.emit("CALL", "_put"); self.used.add("_put")
            elif it[0] == "dec":
                self.ex(it[1]); self.emit("CALL", "_num"); self.used |= {"_num", "_put"}
            else:
                self.ex(it[1]); self.emit("SET", "r2", it[2]); self.emit("CALL", "_hex"); self.used |= {"_hex", "_put"}
            self.restore()

    def s_end(self, s):
        self.ex(s[1]); self.emit("COPY", "r7", "r0"); self.emit("SET", "r0", 231); self.emit("SYS")

    RUNTIME = {
        "_put": """_put:
_put_more:
CMPI r2 0
JE _put_done
SET r0 1
SET r7 1
SYS
CMPI r0 0
JLE _put_fail
ADD r6 r0
SUB r2 r0
JMP _put_more
_put_done:
RET
_put_fail:
SET r7 1
SET r0 231
SYS""",
        "_num": """_num:
SET r6 V__buf
ADDI r6 32
SET r1 10
_num_more:
SUBI r6 1
SET r2 0
DIVREM r1
ADDI r2 48
STORE1 r6 - 1 0 r2
CMPI r0 0
JNE _num_more
SET r2 V__buf
ADDI r2 32
SUB r2 r6
JMP _put""",
        "_hex": """_hex:
SET r6 V__buf
ADDI r6 32
COPY r7 r2
_hex_more:
SUBI r6 1
COPY r1 r0
ANDI r1 15
LOAD1 r1 - r1 1 V__hexd
STORE1 r6 - 1 0 r1
SHRI r0 4
SUBI r7 1
JNE _hex_more
SET r2 V__buf
ADDI r2 32
SUB r2 r6
JMP _put""",
        "_fail": """_fail:
SET r0 1
SET r7 2
SYS
COPY r7 r9
SET r0 231
SYS""",
    }

    def run(self):
        self.tails = []
        self.emit("; B, compiled by bcc: what follows is the B assembly (bas.py)")
        self.emit("STORE8", "-", "-", 1, "V__sp", "r4")
        self.body(self.prog)
        self.emit("SET", "r7", 0); self.emit("SET", "r0", 231); self.emit("SYS")
        for name, body in self.acts.items():
            self.env = {}
            self.emit("A_" + name + ":")
            frame = len(self.frames.get(name, []))
            if frame:
                self.emit("PUSH", "r5"); self.emit("COPY", "r5", "r4"); self.emit("SUBI", "r4", 8 * frame)
                self.emit("SET", "r0", 0)                      # an act's own names start at 0, each time it is done
                for i in range(frame):
                    self.emit("STORE8", "r5", "-", 1, -8 * (i + 1), "r0")
            self.body(body)
            if frame:
                self.emit("COPY", "r4", "r5"); self.emit("POP", "r5")
            self.emit("RET")
        for t in self.tails:
            for l in t:
                self.emit(l)
        for r in sorted(self.used):
            self.out.append(self.RUNTIME[r])
        data = ["SPACE V__sp 8", "SPACE V__fd 8", "SPACE V__n 8", "SPACE V__base 8", "SPACE V__st 144",
                "SPACE V__sa 16", "SPACE V__lfd 8", "SPACE V__lsa 8", "SPACE V__ms 8", "SPACE V__pfd 8",
                'TEXT V__one "\\x01\\x00\\x00\\x00"', 'TEXT V__tv5 "\\x05\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00"',
                'TEXT V__tv60 "\\x3c\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00"',
                "SPACE V__buf 32", 'TEXT V__hexd "0123456789abcdef"']
        for name in sorted(n for n in self.allslots if not n.startswith("%")):
            data.append(f"SPACE {self.slotlabel(name)} 8")
        return "\n".join(self.out + data + self.data) + "\n"


def expand(src, where, seen=()):
    """use "file.b": that file's text, in place (relative to the file that names it); each file once"""
    out = []
    for line in src.split("\n"):
        m = re.match(r'\s*use\s+"([^"]+)"\s*(;.*)?$', line)
        if not m:
            out.append(line); continue
        path = os.path.normpath(os.path.join(where, m.group(1)))
        if path in seen:
            out.append(""); continue
        try:
            text = open(path).read()
        except OSError:
            raise Error(f"cannot use {m.group(1)}")
        out.append(expand(text, os.path.dirname(path), seen + (path,)))
    return "\n".join(out)


def compile_b(src, where="."):
    src = expand(src, where)
    p = Parser(lex(src))
    prog = p.program()
    return Gen(prog, p.wholes, p.acts, p.actlocals).run()


def main():
    a = sys.argv[1:]
    if len(a) < 3 or a[1] != "-o":
        print("bcc.py program.b -o program [-S program.s]", file=sys.stderr); sys.exit(2)
    try:
        s = compile_b(open(a[0]).read(), os.path.dirname(os.path.abspath(a[0])))
    except Error as e:
        print(f"{a[0]}: {e}", file=sys.stderr); sys.exit(1)
    if "-S" in a:
        open(a[a.index("-S") + 1], "w").write(s)
    asm = bas.Asm()
    try:
        asm.assemble(s)
    except bas.Error as e:
        print(f"{a[0]} (assembly): {e}", file=sys.stderr); sys.exit(1)
    with open(a[2], "wb") as f:
        f.write(asm.elf())
    os.chmod(a[2], 0o755)


if __name__ == "__main__":
    main()
