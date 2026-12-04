; pretest: a C file's tokens, preprocessed, one a line (to check cb/pre.b against another preprocessor)
;   pretest FILE.c OUT INCLUDE-DIR
use "pre.b"
whole ARG u8
whole OUT u8
do pre_start
name ARG from arg 3
make INC #ARG + 1
walk j from 0 to #ARG { INC[j] = ARG[j] }
INC[#ARG] = 0
name ARG from arg 1
make PW #ARG + 1
walk j from 0 to #ARG { PW[j] = ARG[j] }
PW[#ARG] = 0
do pre_file
n = 0
walk i from 0 to npt { n += TKL[PT[i]] + 1 }
make OUT n
q = 0
walk i from 0 to npt {
  t = PT[i]
  walk j from 0 to TKL[t] { OUT[q + j] = SRCT[TKO[t] + j] }
  q += TKL[t]
  OUT[q] = 10
  q += 1
}
give OUT q to arg 2
say npt, " tokens\n"
