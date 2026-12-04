# B: the plan

B stands on its own. Everything that tied it to another system (a kernel written to another system's spec, tests
against it, a bootstrap through another language, a compiler for another language) has been cut (2026-12-04).

What is kept: the language, its compiler and assembler (building themselves), B on Linux, and the structure (`band.b`,
`closure.b`, `grow.b`, `know.b`, `ask.b`).

What is rebuilt from the structure:
1. The store: the texts held, each named by where it stands on the structure, and the whole they make together.
2. The reading and the remainder: a text read where it stands in what is held; its remainder against what is held,
   exactly, so that it can be rebuilt from what is held and the remainder alone.
3. The meeting: two nodes give each other what the other lacks as remainders against what both hold, until a meeting
   changes nothing.
4. The self-check covers each, from this repository alone.
