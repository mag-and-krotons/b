; cbs: C files into the B assembly, by cb (preprocessed, parsed, typed, written out)
;   cbs INCLUDE-DIR [-I DIR ...] FILE.c ... OUT.s
use "gen.b"
whole ARG u8
do pre_start
name ARG from arg 1
make INC #ARG + 1
walk j from 0 to #ARG { INC[j] = ARG[j] }
INC[#ARG] = 0
i = 2
walk {
  close when i >= args - 1
  name ARG from arg i
  make PW #ARG + 1
  walk j from 0 to #ARG { PW[j] = ARG[j] }
  PW[#ARG] = 0
  when #ARG == 2 and ARG[0] == 45 and ARG[1] == 73 {
    i += 1
    name ARG from arg i
    make PW #ARG + 1
    walk j from 0 to #ARG { PW[j] = ARG[j] }
    PW[#ARG] = 0
    do pre_dir
  } else {
    do pre_next
    do pre_file
  }
  i += 1
}
do parse_start
do parse_all
do gen_all
give ASM nasm to arg args - 1
