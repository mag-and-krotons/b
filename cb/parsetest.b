; parsetest: a C file read by cb (preprocessed, parsed, typed): its functions, globals and every struct's layout
;   parsetest FILE.c INCLUDE-DIR
use "parse.b"
whole ARG u8
do pre_start
name ARG from arg 2
make INC #ARG + 1
walk j from 0 to #ARG { INC[j] = ARG[j] }
INC[#ARG] = 0
name ARG from arg 1
make PW #ARG + 1
walk j from 0 to #ARG { PW[j] = ARG[j] }
PW[#ARG] = 0
do pre_file
do parse_start
do parse_all
nb = 0
walk f from 0 to nfn { when FNB[f] != 0 { nb += 1 } }
say npt, " tokens: ", nfn, " functions (", nb, " with bodies), ", ngv, " globals, ", nst, " structs, ", knn, " nodes\n"
; every struct named by a typedef or a tag: its size, alignment, and each field's offset
walk i from 0 to nsy + nst {
  st = 0
  t = 0
  when i < nsy { when SYK[i] == 4 and TYK[SYTY[i]] == 14 { st = SYTY[i]  t = SYTK[i] } }
  when i >= nsy { when STT[i - nsy] != 0 { st = STG[i - nsy]  t = STT[i - nsy] } }
  when st != 0 {
    make CTX TKL[t]
    walk j from 0 to TKL[t] { CTX[j] = SRCT[TKO[t] + j] }
    s = TYN[st]
    when i >= nsy { say "struct " }
    say raw CTX TKL[t], " ", TYS[st], " ", TYA[st], ":"
    walk f from SFF[s] to SFF[s] + SFC[s] {
      t = FDTK[f]
      make CTX TKL[t]
      walk j from 0 to TKL[t] { CTX[j] = SRCT[TKO[t] + j] }
      say " ", raw CTX TKL[t], "@", FDO[f]
    }
    say "\n"
  }
}
; with a third argument: every name in scope at the end, its kind and type kind
when args > 3 {
  walk i from 0 to nsy {
    t = SYTK[i]
    make CTX TKL[t]
    walk j from 0 to TKL[t] { CTX[j] = SRCT[TKO[t] + j] }
    say raw CTX TKL[t], ":", SYK[i], ":", TYK[SYTY[i]], " "
  }
  say "\n"
}
