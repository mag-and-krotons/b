; bcc: the B language, compiled to the B assembly, in B (bcc.py, written in B).
;   bcc PROGRAM.b PROGRAM.s          then: bas PROGRAM.s PROGRAM
; bcc.py built it first; since then it builds itself, and its code holds an act's positions in registers too.
use "cc/front.b"
use "cc/parse.b"
use "cc/gen.b"
use "cc/stmt.b"
use "cc/acts.b"

name ARGP from arg 1
use "cc/main.b"
give OUTB nout to arg 2
