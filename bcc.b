; bcc: the B language, compiled to the B assembly, in B. B builds itself (bin/b is b.b: this compiler and the assembler,
; as/, in one program); bcc.b and bas.b are the same parts as two programs, to see the assembly.
;   bcc PROGRAM.b PROGRAM.s          then: bas PROGRAM.s PROGRAM
;
; The language. A program is a sequence of acts on positions in wholes. Nothing else is defined.
;
;   whole NAME u8|u16|u32|u64     a whole: a region of positions, each holding a value of that width
;   take W from arg E             a whole read from the file named by argument E (its length: what the file holds)
;   make W N                      a whole of N positions, every one holding 0
;   give W N to arg E             the first N bytes of W, written to the file named by argument E
;   swap W V                      two wholes exchange what they hold
;   X = E   X += E   X -= E       a position (an unsigned 64-bit value)
;   W[E] = E   W[E] += E          the value at a position in a whole
;   W.1[E]  W.2[E]  W.4[E]  W.8[E]   1, 2, 4 or 8 bytes at byte position E of W
;   #W                            how many positions W holds;   args: how many arguments
;   walk P from A to B [by K] { } a walk: P = A, A+K, ... while P < B (B is read once). A walk only adds.
;   walk { }                      a walk without a position, until it closes
;   close   close when C          leave the innermost walk           next: go on to its next step
;   when C { } [else { }]
;   act NAME { }   do NAME        a named act, done where it is named (an act or a whole named twice is refused)
;   shares X Y ...                first in an act: the program's names it uses; every other name in an act is its own,
;                                 held for each doing of it (so an act may do itself), and no other act's; it starts at
;                                 0 each time the act is done; an act that reads one of its own names never written, or
;                                 before it is written, is refused
;   local X Y ...                 names an act declares its own
;   say "text", E, hex E [width], raw W N     to the standard output (raw: W's first N bytes as they are)
;   text W "bytes"                W: those bytes (and a 0 after them, not counted)
;   use "file.b"                  that file's acts and wholes, here (the first time; once in a program)
;   take W from path P   give W N to path P [secret|runnable]   P: a whole holding a path and a 0 byte
;                                 (secret: only its owner reads it; runnable: it may be run)
;   name W from arg E             W: the argument's own bytes        list W from path P   W: the directory's entries
;   drop path P                   the file (or empty directory) gone; one not there is gone already
;   dir path P                    a directory there (one there already stays)
;   run X from W [to path P]      X: the exit status of the program W names (W: its arguments, each ending in a 0
;                                 byte, the first its path), 128 + the signal if one stopped it; with to, its output
;                                 goes to P.   start X from W [to path P]: the same, not waiting; X: its id
;   wait X for E                  X: the status of the program started as E, once it ends
;   pause E                       E milliseconds
;   view W from E for N           W: the N values at address E (a whole is where it begins and how many)
;   @W                            the address where W begins
;   sys X N, A, B, ...            X: what Linux's call number N gives back, with arguments A, B, ... (up to 6)
;   random W N                    N bytes of the system's randomness
;   merge D A B                   D: every value of A and of B (each ascending), ascending, each once
;   meet X reach IP PORT          X: a byte stream to IPv4 IP (as one number) and PORT, or 2^64 - 1 if not there now
;   meet X listen PORT for S      X: the next stream to arrive at PORT within S seconds, or 2^64 - 1; the listening
;                                 stays open, so those arriving meanwhile wait, and the next listen at PORT takes them
;   pass W N to X   hear W N from X   part X      bytes onto, bytes from (W: exactly N), the stream's end
;   E >>> E                       shift right keeping the sign (the value read as signed)
;   end E                         stop, with E as the exit status
;   E: + - * / % (the remainder) & | ^ << >> ~, comparisons == != < <= > >= (unsigned), and or not, ( )
; Comments start with ';'.
use "cc/front.b"
use "cc/parse.b"
use "cc/gen.b"
use "cc/stmt.b"
use "cc/acts.b"

name ARGP from arg 1
use "cc/main.b"
give OUTB nout to arg 2
