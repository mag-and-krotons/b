; b: B, compiled straight to a runnable program, in B: the compiler (cc/) and the assembler (as/) in one, the
; assembly passed in memory.
;   b PROGRAM.b PROGRAM
use "cc/front.b"
use "cc/parse.b"
use "cc/gen.b"
use "cc/stmt.b"
use "cc/acts.b"
use "as/defs.b"
name ARGP from arg 1
use "cc/main.b"
make ASRC nout
walk i from 0 to nout { ASRC[i] = OUTB[i] }
use "as/run.b"
give ELF elfn to arg 2 runnable
