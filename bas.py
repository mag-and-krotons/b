#!/usr/bin/env python3
"""bas: the B assembly, assembled straight to x86-64 machine code in a static ELF executable.

No assembler, no linker, no C library: this file writes every byte of the executable. The program talks to Linux only
through `SYS` (the syscall instruction).

Registers r0..r15 are the machine's own, by number: r0 rax, r1 rcx, r2 rdx, r3 rbx, r4 rsp, r5 rbp, r6 rsi, r7 rdi,
r8..r15. Every value is 64 bits.

    SET rd n|label        rd = n (or the address of a data label, or of a label in the code)
    COPY rd rs            rd = rs
    ADD SUB MUL AND OR XOR rd rs          rd = rd op rs
    ADDI SUBI ANDI CMPI rd n              with a 32-bit immediate
    SHL SHR SAR rd        by r1's low byte (SAR keeps the sign)   SHLI SHRI SARI rd n   RORI rd n (rotate right)
    DIVREM rs             r0, r2 = (r2:r0) / rs, the remainder     (unsigned)
    CMP ra rb             set the flags from ra - rb
    LOAD1 LOAD2 LOAD4 LOAD8 rd base index scale disp      rd = [base + index*scale + disp], zero-extended
    STORE1 STORE2 STORE4 STORE8 base index scale disp rs  ('-' for no base or no index; disp may be a data label)
    ADDM1 ADDM2 ADDM4 ADDM8 SUBM.. base index scale disp rs    [mem] += rs  (or -=)
    ADDMI1 .. ADDMI8 SUBMI.. base index scale disp n          [mem] += n, -128 <= n < 128
    WALK rp rlimit L      the walk's step: rp += 1, and back to L while rp < rlimit   (a walk only adds)
    JMP L   JB JAE JE JNE JBE JA L (unsigned)   JL JGE JLE JG L (signed)
    CALL L   CALLR r   RET   PUSH r   POP r   SYS          (CALLR: the code whose address is in r)
    L:                    a label in the code
    TEXT name "bytes"     a data label holding these bytes (\\n \\t \\\\ \\" \\xHH)
    SPACE name n          a data label holding n zero bytes, 8-aligned
Comments start with ';'. Execution begins at the first instruction.

    python3 bas.py program.s -o program
"""
import re, struct, sys

CODE, DATA = 0x400000, 0x10000000
REGS = {f"r{i}": i for i in range(16)}
JCC = {"JB": 0x82, "JAE": 0x83, "JE": 0x84, "JNE": 0x85, "JBE": 0x86, "JA": 0x87,
       "JL": 0x8C, "JGE": 0x8D, "JLE": 0x8E, "JG": 0x8F}
ALU = {"ADD": 0x01, "SUB": 0x29, "AND": 0x21, "OR": 0x09, "XOR": 0x31, "CMP": 0x39}
ALUI = {"ADDI": 0, "ORI": 1, "ANDI": 4, "SUBI": 5, "XORI": 6, "CMPI": 7}


class Error(Exception):
    pass


def rex(w, r, x, b, force=False):
    v = 0x40 | (w << 3) | ((r >> 3) << 2) | ((x >> 3) << 1) | (b >> 3)
    return bytes([v]) if v != 0x40 or force else b""


def modrm_rr(reg, rm):
    return bytes([0xC0 | ((reg & 7) << 3) | (rm & 7)])


def tokens(line):
    out, i = [], 0
    while i < len(line):
        c = line[i]
        if c.isspace():
            i += 1
        elif c == ";":
            break
        elif c == '"':
            j, s = i + 1, []
            while j < len(line) and line[j] != '"':
                if line[j] == "\\":
                    e = line[j + 1]
                    if e == "x":
                        s.append(int(line[j + 2:j + 4], 16)); j += 4; continue
                    s.append({"n": 10, "t": 9, "0": 0, "\\": 92, '"': 34}[e]); j += 2; continue
                s.extend(line[j].encode()); j += 1
            if j >= len(line):
                raise Error("unterminated text")
            out.append(bytes(s)); i = j + 1
        else:
            j = i
            while j < len(line) and not line[j].isspace() and line[j] != ";":
                j += 1
            out.append(line[i:j]); i = j
    return out


class Asm:
    def __init__(self):
        self.code = bytearray()
        self.labels = {}       # code labels: offset in code
        self.data = {}         # data labels: offset in data
        self.dbytes = bytearray()
        self.fix = []          # (position of rel32, label, line)
        self.absfix = []       # (position of a code label's address, label, line)

    def reg(self, t):
        if t not in REGS:
            raise Error(f"not a register: {t}")
        return REGS[t]

    def num(self, t):
        if isinstance(t, bytes):
            raise Error("a number was expected")
        if t in self.data:
            return DATA + self.data[t]
        if "+" in t and t.split("+", 1)[0] in self.data:
            name, off = t.split("+", 1)
            return DATA + self.data[name] + int(off, 0)
        try:
            return int(t, 0)
        except ValueError:
            raise Error(f"not a number or data label: {t}")

    def mem(self, regfield, base, index, scale, disp):
        """ModRM + SIB + disp32 for [base + index*scale + disp]; returns (rex bits x, b, bytes)."""
        b = None if base == "-" else self.reg(base)
        x = None if index == "-" else self.reg(index)
        if x == 4:
            raise Error("r4 (the stack) cannot be an index")
        ss = {"1": 0, "2": 1, "4": 2, "8": 3}.get(scale)
        if ss is None:
            raise Error(f"scale must be 1, 2, 4 or 8: {scale}")
        d = self.num(disp)
        if not -2**31 <= d < 2**31:
            raise Error("displacement out of range")
        xi = 4 if x is None else x
        if b is None:
            m, bb = 0x00, 5            # no base: disp32 only
        else:
            m, bb = 0x80, b            # base + disp32 (works for every base, r5 and r13 included)
        enc = bytes([m | ((regfield & 7) << 3) | 4, (ss << 6) | ((xi & 7) << 3) | (bb & 7)]) + struct.pack("<i", d)
        return (0 if x is None else x), (0 if b is None else b), enc

    def jump(self, opbytes, label, ln):
        self.code += opbytes
        self.fix.append((len(self.code), label, ln))
        self.code += b"\0\0\0\0"

    def line(self, t, ln):
        c = self.code
        op = t[0]
        a = t[1:]
        if op.endswith(":") and len(t) == 1:
            name = op[:-1]
            if name in self.labels:
                raise Error(f"label twice: {name}")
            self.labels[name] = len(c)
        elif op == "TEXT":
            self.dalign(); self.data[a[0]] = len(self.dbytes); self.dbytes += a[1]
        elif op == "SPACE":
            self.dalign(); self.data[a[0]] = len(self.dbytes); self.dbytes += bytes(self.num(a[1]))
        elif op == "SET" and not isinstance(a[1], bytes) and re.match(r"[A-Za-z_]\w*$", a[1]) and a[1] not in self.data:
            d = self.reg(a[0])                 # a code label: its address, known once every label is
            c += rex(0, 0, 0, d) + bytes([0xB8 + (d & 7)])
            self.absfix.append((len(c), a[1], ln))
            c += b"\0\0\0\0"
        elif op == "SET":
            d = self.reg(a[0]); v = self.num(a[1]) & (2**64 - 1)
            if v < 2**32:
                c += rex(0, 0, 0, d) + bytes([0xB8 + (d & 7)]) + struct.pack("<I", v)
            else:
                c += rex(1, 0, 0, d) + bytes([0xB8 + (d & 7)]) + struct.pack("<Q", v)
        elif op == "COPY":
            d, s = self.reg(a[0]), self.reg(a[1])
            if d != s:
                c += rex(1, s, 0, d) + b"\x89" + modrm_rr(s, d)
        elif op in ALU:
            d, s = self.reg(a[0]), self.reg(a[1])
            c += rex(1, s, 0, d) + bytes([ALU[op]]) + modrm_rr(s, d)
        elif op == "MUL":
            d, s = self.reg(a[0]), self.reg(a[1])
            c += rex(1, d, 0, s) + b"\x0f\xaf" + modrm_rr(d, s)
        elif op in ALUI:
            d, v = self.reg(a[0]), self.num(a[1])
            if not -2**31 <= v < 2**31:
                raise Error("immediate out of range")
            if -128 <= v < 128:
                c += rex(1, 0, 0, d) + b"\x83" + modrm_rr(ALUI[op], d) + struct.pack("<b", v)
            else:
                c += rex(1, 0, 0, d) + b"\x81" + modrm_rr(ALUI[op], d) + struct.pack("<i", v)
        elif op in ("SHL", "SHR", "SAR"):
            d = self.reg(a[0])
            c += rex(1, 0, 0, d) + b"\xd3" + modrm_rr({"SHL": 4, "SHR": 5, "SAR": 7}[op], d)
        elif op in ("SHLI", "SHRI", "SARI", "RORI"):
            d, v = self.reg(a[0]), self.num(a[1])
            c += rex(1, 0, 0, d) + b"\xc1" + modrm_rr({"SHLI": 4, "SHRI": 5, "SARI": 7, "RORI": 1}[op], d) + bytes([v & 63])
        elif op == "DIVREM":
            s = self.reg(a[0])
            c += rex(1, 0, 0, s) + b"\xf7" + modrm_rr(6, s)
        elif op.startswith("LOAD"):
            w = op[4:]; d = self.reg(a[0]); x, b, enc = self.mem(d, *a[1:5])
            if w == "1":
                c += rex(0, d, x, b) + b"\x0f\xb6" + enc
            elif w == "2":
                c += rex(0, d, x, b) + b"\x0f\xb7" + enc
            elif w == "4":
                c += rex(0, d, x, b) + b"\x8b" + enc
            elif w == "8":
                c += rex(1, d, x, b) + b"\x8b" + enc
            else:
                raise Error(f"unknown width: {op}")
        elif op.startswith("STORE"):
            w = op[5:]; s = self.reg(a[4]); x, b, enc = self.mem(s, *a[0:4])
            if w == "1":
                c += rex(0, s, x, b, force=True) + b"\x88" + enc
            elif w == "2":
                c += b"\x66" + rex(0, s, x, b) + b"\x89" + enc
            elif w == "4":
                c += rex(0, s, x, b) + b"\x89" + enc
            elif w == "8":
                c += rex(1, s, x, b) + b"\x89" + enc
            else:
                raise Error(f"unknown width: {op}")
        elif op[:4] in ("ADDM", "SUBM") and op[4:] in ("1", "2", "4", "8", "I1", "I2", "I4", "I8"):
            # ADDM4 base index scale disp rs: [mem] += rs     ADDMI4 base index scale disp n: [mem] += n
            w = op[-1]; imm = op[4] == "I"; sub = op[:4] == "SUBM"
            if imm:
                v = self.num(a[4]); x, b, enc = self.mem(5 if sub else 0, *a[0:4])
                if not -128 <= v < 128:
                    raise Error("immediate out of range (-128..127)")
                pre = b"\x66" if w == "2" else b""
                c += pre + rex(1 if w == "8" else 0, 0, x, b, force=(w == "1")) + (b"\x80" if w == "1" else b"\x83") + enc + struct.pack("<b", v)
            else:
                s = self.reg(a[4]); x, b, enc = self.mem(s, *a[0:4])
                pre = b"\x66" if w == "2" else b""
                opc = (0x28 if sub else 0x00) + (0 if w == "1" else 1)
                c += pre + rex(1 if w == "8" else 0, s, x, b, force=(w == "1")) + bytes([opc]) + enc
        elif op == "WALK":
            p, lim = self.reg(a[0]), self.reg(a[1])
            c += rex(1, 0, 0, p) + b"\x83" + modrm_rr(0, p) + b"\x01"           # add p, 1
            c += rex(1, lim, 0, p) + b"\x39" + modrm_rr(lim, p)                 # cmp p, limit
            self.jump(b"\x0f\x82", a[2], ln)                                    # jb back
        elif op == "JMP":
            self.jump(b"\xe9", a[0], ln)
        elif op in JCC:
            self.jump(bytes([0x0F, JCC[op]]), a[0], ln)
        elif op == "CALL":
            self.jump(b"\xe8", a[0], ln)
        elif op == "CALLR":                    # call the code whose address is in the register
            r = self.reg(a[0]); c += rex(0, 0, 0, r) + bytes([0xFF, 0xD0 | (r & 7)])
        elif op == "RET":
            c += b"\xc3"
        elif op == "PUSH":
            r = self.reg(a[0]); c += rex(0, 0, 0, r) + bytes([0x50 + (r & 7)])
        elif op == "POP":
            r = self.reg(a[0]); c += rex(0, 0, 0, r) + bytes([0x58 + (r & 7)])
        elif op == "SYS":
            c += b"\x0f\x05"
        else:
            raise Error(f"unknown instruction: {op}")

    def dalign(self):
        while len(self.dbytes) % 8:
            self.dbytes.append(0)

    def assemble(self, text):
        lines = text.split("\n")
        # data first, so that code may name data labels before they are written
        for ln, l in enumerate(lines, 1):
            t = tokens(l)
            if t and t[0] in ("TEXT", "SPACE"):
                try:
                    self.line(t, ln)
                except (Error, IndexError, KeyError, ValueError) as e:
                    raise Error(f"line {ln}: {e}: {l.strip()}")
        for ln, l in enumerate(lines, 1):
            t = tokens(l)
            if t and t[0] not in ("TEXT", "SPACE"):
                try:
                    self.line(t, ln)
                except (Error, IndexError, KeyError, ValueError) as e:
                    raise Error(f"line {ln}: {e}: {l.strip()}")
        for pos, label, ln in self.fix:
            if label not in self.labels:
                raise Error(f"line {ln}: no label {label}")
            self.code[pos:pos + 4] = struct.pack("<i", self.labels[label] - (pos + 4))
        for pos, label, ln in self.absfix:
            if label not in self.labels:
                raise Error(f"line {ln}: no label {label}")
            self.code[pos:pos + 4] = struct.pack("<I", CODE + 64 + 2 * 56 + self.labels[label])

    def elf(self):
        hdr = 64 + 2 * 56
        entry = CODE + hdr
        dfile = bytes(self.dbytes)
        doff = (hdr + len(self.code) + 0xFFF) & ~0xFFF
        e = bytearray()
        e += b"\x7fELF\x02\x01\x01" + bytes(9)
        e += struct.pack("<HHIQQQIHHHHHH", 2, 0x3E, 1, entry, 64, 0, 0, 64, 56, 2, 0, 0, 0)
        e += struct.pack("<IIQQQQQQ", 1, 5, 0, CODE, CODE, hdr + len(self.code), hdr + len(self.code), 0x1000)
        e += struct.pack("<IIQQQQQQ", 1, 6, doff, DATA, DATA, len(dfile), max(len(dfile), 8), 0x1000)
        e += self.code
        e += bytes(doff - len(e))
        e += dfile
        return bytes(e)


def main():
    args = sys.argv[1:]
    if len(args) != 3 or args[1] != "-o":
        print("bas.py program.s -o program", file=sys.stderr); sys.exit(2)
    a = Asm()
    try:
        a.assemble(open(args[0]).read())
    except Error as e:
        print(f"{args[0]}: {e}", file=sys.stderr); sys.exit(1)
    with open(args[2], "wb") as f:
        f.write(a.elf())
    import os
    os.chmod(args[2], 0o755)


if __name__ == "__main__":
    main()
