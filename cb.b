; cb: C built by B. C files into a program: preprocessed, parsed and typed, written in the B assembly (cb/); the C
; library (cb/lib.b, in B) compiled by B's own compiler (cc/); both assembled by B's assembler (as/); nothing else.
;   cb CB-DIR [-I DIR ...] FILE.c ... -o PROGRAM          (CB-DIR: where include/ and lib.b are, cb/ here)
use "cb/gen.b"
use "cc/front.b"
use "cc/parse.b"
use "cc/gen.b"
use "cc/stmt.b"
use "cc/acts.b"
use "as/defs.b"
whole CARG u8
whole CHOME u8
whole COUT u8

; ---- the C files: into the B assembly (ASM) ----
do pre_start
name CHOME from arg 1
make INC #CHOME + 9
walk cj from 0 to #CHOME { INC[cj] = CHOME[cj] }
text CARG "/include"
walk cj from 0 to 8 { INC[#CHOME + cj] = CARG[cj] }
INC[#CHOME + 8] = 0
make COUT 1
ci = 2
walk {
  close when ci >= args
  name CARG from arg ci
  when #CARG == 2 and CARG[0] == 45 and CARG[1] == 73 {
    ci += 1
    name CARG from arg ci
    make PW #CARG + 1
    walk cj from 0 to #CARG { PW[cj] = CARG[cj] }
    PW[#CARG] = 0
    do pre_dir
  } else when #CARG == 2 and CARG[0] == 45 and CARG[1] == 111 {
    ci += 1
    name CARG from arg ci
    make COUT #CARG + 1
    walk cj from 0 to #CARG { COUT[cj] = CARG[cj] }
    COUT[#CARG] = 0
  } else {
    make PW #CARG + 1
    walk cj from 0 to #CARG { PW[cj] = CARG[cj] }
    PW[#CARG] = 0
    do pre_next
    do pre_file
  }
  ci += 1
}
when #COUT < 2 { say "cb: say where the program goes: -o PROGRAM\n"  end 1 }
do parse_start
do parse_all
do gen_all

; ---- the library: compiled by B (OUTB) ----
make ARGP #CHOME + 6
walk cj from 0 to #CHOME { ARGP[cj] = CHOME[cj] }
text CARG "/lib.b"
walk cj from 0 to 6 { ARGP[#CHOME + cj] = CARG[cj] }
use "cc/main.b"

; ---- both, assembled ----
make ASRC nasm + nout
walk cj from 0 to nasm { ASRC[cj] = ASM[cj] }
walk cj from 0 to nout { ASRC[nasm + cj] = OUTB[cj] }
use "as/run.b"
give ELF elfn to path COUT runnable
