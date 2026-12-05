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
