; parsetest: C files read by cb as one program (preprocessed, parsed, typed): functions, globals, every struct's layout
;   parsetest INCLUDE-DIR [-I DIR ...] FILE.c ... [-names]
use "parse.b"
whole ARG u8
do pre_start
name ARG from arg 1
make INC #ARG + 1
walk j from 0 to #ARG { INC[j] = ARG[j] }
INC[#ARG] = 0
shownames = 0
i = 2
walk {
  close when i >= args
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
  } else when #ARG == 6 and ARG[0] == 45 and ARG[1] == 110 {
    shownames = 1
  } else {
    do pre_next
    do pre_file
  }
  i += 1
}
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
when shownames == 1 {
  walk i from 0 to nsy {
    t = SYTK[i]
    make CTX TKL[t]
    walk j from 0 to TKL[t] { CTX[j] = SRCT[TKO[t] + j] }
    say raw CTX TKL[t], ":", SYK[i], ":", TYK[SYTY[i]], " "
  }
  say "\n"
}
