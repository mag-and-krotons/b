# B: the plan

B stands on its own. Everything that tied it to another system (a kernel written to another system's spec, tests
against it, a bootstrap through another language, a compiler for another language) has been cut (2026-12-04).

What is kept: the language, its compiler and assembler (building themselves), B on Linux, and the structure (`band.b`,
`closure.b`, `grow.b`, `know.b`, `ask.b`).

Rebuilt from the structure (done, 2026-12-04):
1. The store (`hold.b`): texts named by where their symbols stand; the state, their names folded.
2. The remainder (`rem.b`): a text read where it stands in what is held: the parts that stand and the symbols that stand
   nowhere; made again exactly from what is held and the remainder alone.
3. The meeting (`node.b`): what the other lacks, given as remainders against what both hold, until a meeting changes
   nothing.
4. The self-check covers each, from this repository alone.

Found in B on the way, and fixed: a file used twice was taken twice (now once in a program); a whole taken from a file
followed the file when it was written after (now it holds its own bytes).

The structure is the base (2026-12-05): values band upon band, each position its (place, quarter) pair, every
operation taken from the band by walking it (`base.b`); the structure's assembly on it (`sa.b`, `sart.b`): registers of
such values with a side, STEP, ADD, TAKE, TIMES, TURN (ζ), HOME, BEFORE, SAME, WALK. Built on the assembly, directly
(`k/`): a text's remainder and the text again from it (`rem.sa`, `unrem.sa`); the store, its names and its state
(`put.sa`, `look.sa`, `name.sa`); streams (LISTEN, REACH, PASS, HEAR, PART) and nodes meeting (`node.sa`): what
each lacks given as remainders against what both hold, until a meeting changes nothing. The kernel now stands on the
assembly from end to end: the store, the remainder, the meeting.
Found in B on the way, and fixed: an act or a whole named twice is now refused.

The assembly on the machine itself (2026-12-05): the operations that were calls into B acts, band by band, are now
machine code (`sam.s`): values packed 16 bands to a word, two bands at a time through tables walked from the band.
Measured against B itself, the same programs, the same results: a loop of a million additions 0.12 s -> 0.05 s; a
text's remainder 0.11 s -> 0.06 s; two stores of the repository's texts meeting 5.4 s -> 1.95 s. Measured next (not
assumed): reading a store, counts and all, is 0.06 s and is left as it is; TIMES was the costliest instruction (about
50 ns: it scanned every byte of both values and cleared its whole workspace each time) and now reads only as far as
the values reach: indexing what is held 0.28 s -> 0.20 s, the meeting 1.95 s -> 1.62 s. What remains in a meeting is
mostly the remainder's own search (up to 144 places tried at each position), which is how it is made, not a cost of
the machine code.

Names (2026-12-05): ways of naming were simulated before any was fixed (`sim/names.b`: given names, given names with
every text kept, place, content, steps counted, made from; 22 situations: meetings, rings, changes, changes made apart,
taking out, renaming, one made from two). Only "made from" held in all: a text is the steps it was made by, each step
its remainder against what it was made from, a name given by whoever puts the text, a step named by the node that made
it. The store and the meeting on the assembly are built that way (`k/steps.sa`). The names made from symbols are gone
from the assembly; the B-language kernel (`hold.b`, `know.b`, `rem.b`, `node.b`) still holds the old way.
