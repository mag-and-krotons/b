# B

B is a language and the structure it carries, built from nothing but itself: its compiler and assembler are written in
B and build B (`bin/b`), and its programs talk to Linux directly, with no other compiler, assembler, linker or library.

    bin/b PROGRAM.b PROGRAM                         # B -> B assembly -> machine code, in one B program
    bin/b bcc.b bcc && ./bcc PROGRAM.b PROGRAM.s    # the B assembly itself, to read (bas.b assembles it alone)
    bin/b tests/self.b self && ./self               # B checked by itself: nothing but bin/b and this repository

## The language

`bcc.b` says it at its top: wholes (regions of positions of 8, 16, 32 or 64 bits), positions, walks that only add,
closing, acts with names of their own, files and directories, other programs run, streams between nodes, and B
directly on Linux: `sys` (a system call), `@W` (where a whole begins) and `view` (a whole of any memory). The assembly
is said at the top of `as/defs.b`.

B builds B: `bin/b` is `b.b` (the compiler `cc/` and the assembler `as/` in one program, the assembly passed in memory),
and it rebuilds itself to the same bytes. `bin/b` is B's only seed.

## The structure

- `band.b`: positions (n mod 3, n mod 4), closing at 12; the twelfth turn ζ, ζ⁴ = ζ² − 1, held exactly; a walk turns each
  step by its own twist and sums them; what does not come back is its remainder.
- `closure.b`: a text read on the structure: around each position the walks arriving and leaving (half a lap away), their
  remainders where the position stands; read at the longest walk that closes.
- `grow.b`: the same, the whole growing as it reads.
- `know.b`: what is held, on the structure: a text read against it, known where one symbol stands, new where nothing closes.
- `ask.b`: where a text stands in what is held: its parts standing one after another, and what follows there.

## Being rebuilt

The store, the reading and the meeting of nodes are being rebuilt from the structure alone (`PLAN.md`).
