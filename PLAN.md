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
operation taken from the band by walking it (`base.b`); the structure's assembly on it (`sa.b`, `sam.s`, `sart.b`):
registers of such values with a side, STEP, ADD, TAKE, TIMES, TURN (zeta), HOME, BEFORE, SAME, WALK; memory, files of
positions, streams (LISTEN, REACH, PASS, HEAR, PART). Found in B on the way, and fixed: an act or a whole named twice
is now refused.

The assembly on the machine itself (2026-12-05): the operations are machine code (`sam.s`), values packed 16 bands to
a word, two bands at a time through tables walked from the band at the start. Measured against B itself, the same
programs, the same results: a million additions 0.12 s -> 0.05 s; TIMES, the costliest instruction, now reads only as
far as its values reach.

A text's remainder as the structure reads a text (2026-12-05, `k/remr.sa`, from `band.b`, `closure.b`, `ask.b`): each
position stands where its two walks (4 arriving, 4 leaving half a lap away) close; each held place stands where its
walks close, the first staying; each position of the text is read at one place or nowhere; nothing is searched. The
hash multiplier, bucket chains and tries of the first version are gone. Where a walk stands in the cells (its
coordinates band upon band, closed at 12^6) is a choice the cells' room makes, not the structure.

Names (2026-12-05): ways of naming were simulated before any was fixed (`sim/names.b`: given names, given names with
every text kept, place, content, steps counted, made from; 22 situations: meetings, rings, changes, changes made apart,
taking out, renaming, one made from two). Only "made from" held in all. So a text is held as the steps it was made by
(`k/steps.sa`): a name is given by whoever puts the text; a step is named by the node that made it and its count; each
step holds its remainder against what it was made from; taking out is a step to nothing; one made from two settles
texts made apart. Nodes meeting (`k/node.sa`) give each other the steps each lacks, each after what it was made from;
each step is said as it was made, so one held by both under one node and count but made differently (two nodes given
one number) is said, not hidden. The B-language kernel (`hold.b`, `know.b`, `rem.b`, `node.b`) is kept as it is, the
old way, for now.

Open: a step made from two holds its remainder against the first only (the second's text is not read as held); three
or more texts made apart are settled two at a time (put says so); a store has room for 2,000,000 cells and a text for
300,000 symbols.
