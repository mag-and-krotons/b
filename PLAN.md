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
