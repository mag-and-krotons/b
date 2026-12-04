; cb/pre: C's text into tokens, preprocessed (#include, #define with and without parameters, #ifdef, #ifndef,
; #else, #endif, #undef), as the BeTeR kernel uses them. Every file's text is kept in one pool; a token is where its
; text stands there. What a macro expands to is read again, the macro itself not expanded inside its own expansion.
;
;   pre_start                       empty pool, tokens, macros
;   pre_file     PW (a path)        PT[0 .. npt): the file's tokens, preprocessed (kinds TKK, text TKO/TKL)
; Kinds: 1 a name, 2 a number, 3 a string, 4 a character, 5 a punctuator.

whole SRCT u8       ; every file's text, one after another
whole TKK u8        ; per token: its kind, where its text is, how long, whether it begins a line, a space before it
whole TKO u32
whole TKL u32
whole TKB u8
whole TKS u8
whole PT u32        ; the tokens preprocessed, in order
whole MH u64        ; macros by name: hash, and macro + 1
whole MI u32
whole MNT u32       ; per macro: its name (a token), its parameters (in PL: from, how many; 255: none), its body
whole MPF u32
whole MPN u32
whole MBS u32
whole MBE u32
whole PL u32
whole FPOS u32      ; the frames being read: where, until where, the macro this is the expansion of (+1), the file's dir
whole FEND u32
whole FMAC u32
whole FDO u32
whole FDL u32
whole INC u8        ; where <...> headers are, and a 0 byte
whole PW u8
whole TF u8
whole IDT u8        ; directories searched for "x.h" not beside the file naming it: each its path and a /
whole IDO u32
whole IDL u32
whole PTF u32       ; where each file's tokens begin in PT (several files make one program)
whole ARGB u32      ; a macro's arguments: per argument, from and to in ARGT
whole ARGE u32
whole ARGT u32

act pre_start {
  shares nfiles nidir nidt nmac npl npt knsrc ntk
  make SRCT 1 << 24
  make TKK 1 << 21
  make TKO 1 << 21
  make TKL 1 << 21
  make TKB 1 << 21
  make TKS 1 << 21
  make PT 1 << 21
  make MH 4096
  make MI 4096
  make MNT 2048
  make MPF 2048
  make MPN 2048
  make MBS 2048
  make MBE 2048
  make PL 8192
  make FPOS 256
  make FEND 256
  make FMAC 256
  make FDO 256
  make FDL 256
  make ARGB 64
  make ARGE 64
  make ARGT 65536
  make IDT 65536
  make IDO 64
  make IDL 64
  make PTF 256
  nidir = 0
  nidt = 0
  nfiles = 0
  knsrc = 0
  ntk = 0
  npt = 0
  nmac = 0
  npl = 0
}

; ---- tokens ----
act is_id {  ; cid: c can stand in a name (cfirst 1: can begin one)
  shares c cfirst cid
  cid = 0
  when (c >= 97 and c <= 122) or (c >= 65 and c <= 90) or c == 95 { cid = 1 }
  when cfirst == 0 and c >= 48 and c <= 57 { cid = 1 }
}

act clex {  ; SRCT[lp0 .. lp1) into tokens ntk on
  shares c cfirst cid lp0 lp1 ntk
  q = lp0
  bol = 1
  sp = 0
  walk {
    close when q >= lp1
    c = SRCT[q]
    when c == 10 { bol = 1  sp = 1  q += 1  next }
    when c == 32 or c == 9 or c == 13 or c == 12 { sp = 1  q += 1  next }
    when c == 47 and q + 1 < lp1 and SRCT[q + 1] == 42 {
      q += 2
      walk { close when q + 1 >= lp1  close when SRCT[q] == 42 and SRCT[q + 1] == 47  q += 1 }
      q += 2
      sp = 1
      next
    }
    when c == 47 and q + 1 < lp1 and SRCT[q + 1] == 47 {
      walk { close when q >= lp1 or SRCT[q] == 10  q += 1 }
      sp = 1
      next
    }
    st = q
    k = 5
    cfirst = 1
    do is_id
    when cid == 1 {
      k = 1
      cfirst = 0
      walk { q += 1  close when q >= lp1  c = SRCT[q]  do is_id  close when cid == 0 }
    } else when (c >= 48 and c <= 57) or (c == 46 and q + 1 < lp1 and SRCT[q + 1] >= 48 and SRCT[q + 1] <= 57) {
      k = 2
      walk {
        q += 1
        close when q >= lp1
        c = SRCT[q]
        when (c == 43 or c == 45) and (SRCT[q - 1] == 101 or SRCT[q - 1] == 69) and SRCT[st + 1] != 120 { next }
        cfirst = 0
        do is_id
        close when cid == 0 and c != 46
      }
    } else when c == 34 or c == 39 {
      when c == 34 { k = 3 } else { k = 4 }
      q += 1
      walk {
        close when q >= lp1
        when SRCT[q] == 92 { q += 2  next }
        when SRCT[q] == c { q += 1  close }
        q += 1
      }
    } else {
      ; the longest punctuator
      c1 = 0
      c2 = 0
      when q + 1 < lp1 { c1 = SRCT[q + 1] }
      when q + 2 < lp1 { c2 = SRCT[q + 2] }
      ln = 1
      when (c == 60 and c1 == 60 and c2 == 61) or (c == 62 and c1 == 62 and c2 == 61) or (c == 46 and c1 == 46 and c2 == 46) { ln = 3 }
      else when (c == 45 and c1 == 62) or (c == 43 and c1 == 43) or (c == 45 and c1 == 45) or (c == 60 and c1 == 60) { ln = 2 }
      else when (c == 62 and c1 == 62) or (c == 38 and c1 == 38) or (c == 124 and c1 == 124) or (c == 35 and c1 == 35) { ln = 2 }
      else when c1 == 61 and (c == 60 or c == 62 or c == 61 or c == 33 or c == 43 or c == 45 or c == 42 or c == 47) { ln = 2 }
      else when c1 == 61 and (c == 37 or c == 38 or c == 124 or c == 94) { ln = 2 }
      q += ln
    }
    TKK[ntk] = k
    TKO[ntk] = st
    TKL[ntk] = q - st
    TKB[ntk] = bol
    TKS[ntk] = sp
    ntk += 1
    bol = 0
    sp = 0
  }
}

act tok_is {  ; teq: token ta's text is TF's
  shares ta teq
  teq = 0
  when TKL[ta] == #TF {
    teq = 1
    walk j from 0 to #TF { when SRCT[TKO[ta] + j] != TF[j] { teq = 0  close } }
  }
}

act tok_same {  ; teq: tokens ta and tb have the same text
  shares ta tb teq
  teq = 0
  when TKL[ta] == TKL[tb] {
    teq = 1
    walk j from 0 to TKL[ta] { when SRCT[TKO[ta] + j] != SRCT[TKO[tb] + j] { teq = 0  close } }
  }
}

act tok_hash {  ; th: the hash of token ta's text
  shares ta th
  th = 1469598103934665603
  walk j from 0 to TKL[ta] { th = (th ^ SRCT[TKO[ta] + j]) * 1099511628211 }
}

; ---- macros ----
act mac_find {  ; mf: the macro named by token ta (+1), 0 if none; ms: its slot
  shares mf ms ta tb teq th
  do tok_hash
  ms = (th * 0x9e3779b97f4a7c15) >> 52
  mf = 0
  walk {
    close when MI[ms] == 0
    when MH[ms] == th and MI[ms] != 0xffffffff {
      tb = MNT[MI[ms] - 1]
      do tok_same
      when teq == 1 { mf = MI[ms]  close }
    }
    ms = (ms + 1) & 4095
  }
}

act mac_active {  ; ma: macro mf is being expanded in a frame now
  shares kma mf knfr
  kma = 0
  walk f from 0 to knfr { when FMAC[f] == mf { kma = 1  close } }
}

; ---- files ----
act load_file {  ; PW's text appended to the pool, lexed; lt0, lt1: its tokens
  shares lp0 lp1 lt0 lt1 knsrc ntk
  take TF from path PW
  walk j from 0 to #TF { SRCT[knsrc + j] = TF[j] }
  SRCT[knsrc + #TF] = 10
  lp0 = knsrc
  lp1 = knsrc + #TF + 1
  knsrc = lp1
  lt0 = ntk
  do clex
  lt1 = ntk
}

act pre_dir {  ; PW (a path and a 0 byte): a directory searched for "x.h"
  shares nidir nidt
  IDO[nidir] = nidt
  walk j from 0 to #PW - 1 { IDT[nidt + j] = PW[j] }
  nidt += #PW - 1
  IDT[nidt] = 47
  nidt += 1
  IDL[nidir] = nidt - IDO[nidir]
  nidir += 1
}

act pre_next {  ; a new file of the program: it begins with no macros, and its tokens begin here
  shares nfiles nmac npl npt
  PTF[nfiles] = npt
  nfiles += 1
  nmac = 0
  npl = 0
  make MH 4096
  make MI 4096
}

act exists {  ; fex: the file PW names is there and can be read
  shares fex
  sys fd 2, @PW, 0
  fex = 0
  when fd < 0x8000000000000000 {
    fex = 1
    sys z 3, fd
  }
}

act push_file {  ; PW: a frame reading that file; its directory remembered (in the pool)
  shares lp0 lp1 lt0 lt1 knfr knsrc ntk
  do load_file
  dl = 0
  walk j from 0 to #PW { when PW[j] == 47 { dl = j + 1 } }
  FDO[knfr] = knsrc
  FDL[knfr] = dl
  walk j from 0 to dl { SRCT[knsrc + j] = PW[j] }
  knsrc += dl
  FPOS[knfr] = lt0
  FEND[knfr] = lt1
  FMAC[knfr] = 0
  knfr += 1
}

act line_end {  ; le: the first token from ta on that begins a line (or the frame's end)
  shares fe kle ta
  kle = ta
  walk { close when kle >= fe  close when kle > ta and TKB[kle] == 1  kle += 1 }
}

act skip_cond {  ; from token ta (in a frame ending at fe), past the #else or #endif that ends this branch: ta after it
  shares fe ta teq
  depth = 0
  walk {
    close when ta >= fe
    when TKB[ta] == 1 and TKL[ta] == 1 and SRCT[TKO[ta]] == 35 and ta + 1 < fe {
      t1 = ta + 1
      ta = t1
      text TF "if"  do tok_is  i0 = teq
      text TF "ifdef"  do tok_is  i0 = i0 | teq
      text TF "ifndef"  do tok_is  i0 = i0 | teq
      text TF "endif"  do tok_is  e0 = teq
      text TF "else"  do tok_is  l0 = teq
      ta = t1 + 1
      when i0 == 1 { depth += 1 }
      when e0 == 1 {
        when depth == 0 { close }
        depth -= 1
      }
      when l0 == 1 and depth == 0 { close }
      next
    }
    ta += 1
  }
  walk { close when ta >= fe or TKB[ta] == 1  ta += 1 }
}

act pre_file {  ; PW: its tokens, preprocessed, appended to PT
  shares fe fex kle kma knfr knsrc lp0 lp1 lt0 lt1 mf ms nidir nmac npl npt ntk ta tb teq th
  knfr = 0
  do push_file
  walk {
    close when knfr == 0
    f = knfr - 1
    when FPOS[f] >= FEND[f] { knfr -= 1  next }
    t = FPOS[f]
    fe = FEND[f]
    ; a directive: # at a line's beginning, in a file
    when FMAC[f] == 0 and TKB[t] == 1 and TKL[t] == 1 and SRCT[TKO[t]] == 35 {
      ta = t
      do line_end
      FPOS[f] = kle
      when t + 1 < kle {
        ta = t + 1
        text TF "include"  do tok_is
        when teq == 1 {
          ta = t + 2
          when TKK[ta] == 3 {
            ; "x.h": next to the file that names it, or in a directory searched
            make PW FDL[f] + TKL[ta] - 1
            walk j from 0 to FDL[f] { PW[j] = SRCT[FDO[f] + j] }
            walk j from 1 to TKL[ta] - 1 { PW[FDL[f] + j - 1] = SRCT[TKO[ta] + j] }
            PW[#PW - 1] = 0
            do exists
            di = 0
            walk {
              close when fex == 1
              when di >= nidir {
                say "cb: cannot find the file "
                make TF TKL[ta]
                walk j from 0 to TKL[ta] { TF[j] = SRCT[TKO[ta] + j] }
                say raw TF #TF, "\n"
                end 1
              }
              make PW IDL[di] + TKL[ta] - 1
              walk j from 0 to IDL[di] { PW[j] = IDT[IDO[di] + j] }
              walk j from 1 to TKL[ta] - 1 { PW[IDL[di] + j - 1] = SRCT[TKO[ta] + j] }
              PW[#PW - 1] = 0
              do exists
              di += 1
            }
          } else {
            ; <x/y.h>: among cb's own
            n0 = 0
            walk q from t + 3 to kle - 1 { n0 += TKL[q] }
            make PW #INC + n0 + 1
            walk j from 0 to #INC { PW[j] = INC[j] }
            k = #INC
            PW[k - 1] = 47
            walk q from t + 3 to kle - 1 { walk j from 0 to TKL[q] { PW[k + j] = SRCT[TKO[q] + j] }  k += TKL[q] }
            PW[k] = 0
            make TF k + 1
            walk j from 0 to k + 1 { TF[j] = PW[j] }
            make PW k + 1
            walk j from 0 to k + 1 { PW[j] = TF[j] }
          }
          do push_file
          next
        }
        text TF "define"  do tok_is
        when teq == 1 {
          ta = t + 2
          do mac_find
          when mf == 0 {
            m = nmac
            nmac += 1
            MH[ms] = th
            MI[ms] = m + 1
          } else { m = mf - 1 }
          MNT[m] = t + 2
          b0 = t + 3
          MPN[m] = 255
          when b0 < kle and TKS[b0] == 0 and TKL[b0] == 1 and SRCT[TKO[b0]] == 40 {
            MPF[m] = npl
            MPN[m] = 0
            b0 += 1
            walk {
              close when b0 >= kle
              when TKL[b0] == 1 and SRCT[TKO[b0]] == 41 { b0 += 1  close }
              when TKK[b0] == 1 { PL[npl] = b0  npl += 1  MPN[m] += 1 }
              b0 += 1
            }
          }
          MBS[m] = b0
          MBE[m] = kle
          next
        }
        text TF "undef"  do tok_is
        when teq == 1 {
          ta = t + 2
          do mac_find
          when mf != 0 { MI[ms] = 0xffffffff }
          next
        }
        text TF "ifndef"  do tok_is  inn = teq
        text TF "ifdef"  do tok_is
        when inn == 1 or teq == 1 {
          ta = t + 2
          do mac_find
          keep = 0
          when (inn == 1 and mf == 0) or (inn == 0 and mf != 0) { keep = 1 }
          when keep == 0 { ta = kle  do skip_cond  FPOS[f] = ta }
          next
        }
        text TF "else"  do tok_is
        when teq == 1 {
          ; the branch taken ends here: what follows, to the #endif, is not
          ta = kle
          do skip_cond
          FPOS[f] = ta
          next
        }
        ; endif, and anything else (#pragma, #error never reached): nothing
      }
      next
    }
    FPOS[f] = t + 1
    when TKK[t] == 1 {
      ta = t
      do mac_find
      when mf != 0 {
        do mac_active
        when kma == 0 {
          m = mf - 1
          when MPN[m] == 255 {
            ; a name: its body, read again
            FPOS[knfr] = MBS[m]
            FEND[knfr] = MBE[m]
            FMAC[knfr] = mf
            knfr += 1
            next
          }
          ; with parameters: only when ( follows, in this frame
          a0 = t + 1
          when a0 < FEND[f] and TKL[a0] == 1 and SRCT[TKO[a0]] == 40 {
            ; the arguments, by commas outside parentheses
            na = 0
            depth = 0
            q = a0 + 1
            ARGB[0] = q
            walk {
              close when q >= FEND[f]
              c = SRCT[TKO[q]]
              when TKL[q] == 1 and c == 40 { depth += 1 }
              when TKL[q] == 1 and c == 41 {
                when depth == 0 { close }
                depth -= 1
              }
              when TKL[q] == 1 and c == 44 and depth == 0 { ARGE[na] = q  na += 1  ARGB[na] = q + 1 }
              q += 1
            }
            ARGE[na] = q
            na += 1
            FPOS[f] = q + 1
            ; the body, each parameter its argument: new tokens (copies), read again
            e0 = ntk
            walk bi from MBS[m] to MBE[m] {
              pi = 255
              walk j from 0 to MPN[m] { ta = bi  tb = PL[MPF[m] + j]  do tok_same  when teq == 1 { pi = j  close } }
              x0 = bi
              x1 = bi + 1
              when pi != 255 { x0 = ARGB[pi]  x1 = ARGE[pi] }
              walk x from x0 to x1 {
                TKK[ntk] = TKK[x]  TKO[ntk] = TKO[x]  TKL[ntk] = TKL[x]  TKB[ntk] = 0  TKS[ntk] = TKS[x]
                ntk += 1
              }
            }
            FPOS[knfr] = e0
            FEND[knfr] = ntk
            FMAC[knfr] = mf
            knfr += 1
            next
          }
        }
      }
    }
    PT[npt] = t
    npt += 1
  }
}
