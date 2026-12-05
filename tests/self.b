; self: B checked by itself, with nothing but this repository and bin/b (run from the repository: bin/b tests/self.b
; self && ./self). Every program it checks, it builds with bin/b and runs itself; every file it compares, it reads.
;   1. B rebuilds itself: bin/b builds b.b, that builds b.b again: the same bytes, and they are bin/b.
;   2. The language: first.b (every act once), names.b (an act's names are its own), names_bad.b, names_early.b
;      and twice_bad.b (refused), once.b (a file used again, taken once), own.b (a whole taken from a file is its own); B on Linux
;      (under.b); the structure (band.b); the base (base.b: values on the structure, by its own laws); the
;      structure's assembly (sa.b: tests/first.sa, as it must give).
;   3. A store of the repository's own texts: named by where their symbols stand, the same twice; one altered, not held.
;   4. Remainders: every text against all the others, made again from its remainder alone, whole.
;   5. Two nodes meeting: one state, every text the same in both; a text under a name it does not give, never held.
;   6. One node listening while three arrive in turn, stopping when a meeting changes nothing.

whole SB u8         ; a string being built
whole T u8          ; a text, as written here
whole WK u8         ; the work directory (no 0 byte)
whole CM u8         ; a program and its arguments, each ending in a 0 byte
whole PP u8         ; paths, ending in a 0 byte
whole PQ u8
whole PO u8
whole F1 u8         ; files read
whole F2 u8
whole F3 u8
whole DL u8         ; a directory's entries
whole EN u8         ; their names, one after another, and where each begins, how long, whether a directory
whole ENO u64
whole ENL u64
whole END u8
whole HS u64        ; names held (to count them once)
whole STP u8        ; the store's directory as a path piece
whole QP u8         ; where QEMU is: a path ending in a 0 byte
whole EV u8         ; this program's environment
whole CD u8         ; the places to look for QEMU, one after another, each ending in a :
whole DIG u8
whole F4 u8
whole FLT u8        ; the repository's texts: their paths
whole FLO u64
whole FL2 u8
whole KT0 u8        ; a text kept, to be put back
whole HS2 u64

; ---- strings ----
act sb0 {
  shares nsb
  make SB 65536
  nsb = 0
}
act sbt {  ; T appended
  shares nsb
  walk j from 0 to #T { SB[nsb + j] = T[j] }
  nsb += #T
}
act sbw {  ; the work directory and a /
  shares nsb
  walk j from 0 to #WK { SB[nsb + j] = WK[j] }
  nsb += #WK
  SB[nsb] = 47
  nsb += 1
}
act sbe {  ; EN's entry ei
  shares ei nsb
  walk j from 0 to ENL[ei] { SB[nsb + j] = EN[ENO[ei] + j] }
  nsb += ENL[ei]
}
act sbn {  ; sv in decimal
  shares nsb sv
  make DIG 24
  v = sv
  nd = 0
  walk { DIG[nd] = 48 + v % 10  nd += 1  v = v / 10  close when v == 0 }
  walk j from 0 to nd { SB[nsb + j] = DIG[nd - 1 - j] }
  nsb += nd
}
act sbz {
  shares nsb
  SB[nsb] = 0
  nsb += 1
}
act to_cm {
  shares nsb
  make CM nsb
  walk j from 0 to nsb { CM[j] = SB[j] }
}
act to_pp {  ; SB as a path
  shares nsb
  make PP nsb + 1
  walk j from 0 to nsb { PP[j] = SB[j] }
  PP[nsb] = 0
}
act to_pq {
  shares nsb
  make PQ nsb + 1
  walk j from 0 to nsb { PQ[j] = SB[j] }
  PQ[nsb] = 0
}
act wpath {  ; PP: the work directory / T (the string being built untouched)
  make PP #WK + #T + 2
  walk j from 0 to #WK { PP[j] = WK[j] }
  PP[#WK] = 47
  walk j from 0 to #T { PP[#WK + 1 + j] = T[j] }
  PP[#WK + 1 + #T] = 0
}
act wpath_q {
  make PQ #WK + #T + 2
  walk j from 0 to #WK { PQ[j] = WK[j] }
  PQ[#WK] = 47
  walk j from 0 to #T { PQ[#WK + 1 + j] = T[j] }
  PQ[#WK + 1 + #T] = 0
}
act wpath_o {
  make PO #WK + #T + 2
  walk j from 0 to #WK { PO[j] = WK[j] }
  PO[#WK] = 47
  walk j from 0 to #T { PO[#WK + 1 + j] = T[j] }
  PO[#WK + 1 + #T] = 0
}

; ---- failing, comparing, finding ----
act bad {  ; T says what failed
  say "FAILED: ", raw T #T, "\n  (the work is in ", raw WK #WK, ")\n"
  end 1
}
act same_pq {  ; sm: 1 if the files PP and PQ hold the same bytes
  shares sm
  take F1 from path PP
  take F2 from path PQ
  sm = 0
  when #F1 == #F2 {
    sm = 1
    walk j from 0 to #F1 { when F1[j] != F2[j] { sm = 0  close } }
  }
}
act find {  ; fat: where T stands in F1 from ffrom on, or #F1 if nowhere
  shares fat ffrom
  fat = #F1
  when #T <= #F1 {
    walk q from ffrom to #F1 - #T + 1 {
      ok = 1
      walk j from 0 to #T { when F1[q + j] != T[j] { ok = 0  close } }
      when ok == 1 { fat = q  close }
    }
  }
}
act has {  ; hs: 1 if T stands in F1
  shares fat ffrom hs
  ffrom = 0
  do find
  hs = 0
  when fat < #F1 { hs = 1 }
}
act hexat {  ; xv: 16 hex digits in F1 at xq
  shares xq xv
  xv = 0
  walk j from 0 to 16 {
    c = F1[xq + j]
    when c >= 97 { xv = (xv << 4) | (c - 87) } else { xv = (xv << 4) | (c - 48) }
  }
}
act last_state {  ; xv: the last "state X" (16 hex digits) said in F1, 0 if none
  shares fat ffrom xq xv
  text T "state "
  ffrom = 0
  ls = 0
  xv = 0
  walk {
    do find
    close when fat >= #F1
    when fat + 22 <= #F1 { xq = fat + 6  do hexat  ls = xv }
    ffrom = fat + 1
  }
  xv = ls
}
act count_in {  ; cnt: how many times T stands in F1
  shares cnt fat ffrom
  cnt = 0
  ffrom = 0
  walk {
    do find
    close when fat >= #F1
    cnt += 1
    ffrom = fat + 1
  }
}

; ---- directories ----
act lsdir {  ; EN, ENO, ENL, END (nen): the entries of the directory PP, but . and ..
  shares nen
  list DL from path PP
  make EN #DL + 1
  make ENO #DL / 19 + 1
  make ENL #DL / 19 + 1
  make END #DL / 19 + 1
  nen = 0
  ne = 0
  q = 0
  walk {
    close when q >= #DL
    nb0 = q + 19
    ln = 0
    walk { close when DL[nb0 + ln] == 0  ln += 1 }
    dot = 0
    when ln == 1 and DL[nb0] == 46 { dot = 1 }
    when ln == 2 and DL[nb0] == 46 and DL[nb0 + 1] == 46 { dot = 1 }
    when dot == 0 {
      ENO[nen] = ne
      ENL[nen] = ln
      END[nen] = 0
      when DL[q + 18] == 4 { END[nen] = 1 }
      walk j from 0 to ln { EN[ne + j] = DL[nb0 + j] }
      ne += ln
      nen += 1
    }
    q += DL.2[q + 16]
  }
}
act ends_t {  ; es: 1 if EN's entry ei ends with T
  shares ei es
  es = 0
  when ENL[ei] >= #T {
    es = 1
    b0 = ENO[ei] + ENL[ei] - #T
    walk j from 0 to #T { when EN[b0 + j] != T[j] { es = 0  close } }
  }
}
act clear_dir {  ; every entry of PP dropped (a directory's own entries first), then PP
  shares ei nen nsb
  make PQ #PP
  walk j from 0 to #PP { PQ[j] = PP[j] }
  do lsdir
  ; the entries' paths, kept: listing again overwrites EN
  make F3 #EN + #PQ * nen + 2 * nen + 1
  nf = 0
  n0 = nen
  make HS n0 + 1
  walk ei from 0 to n0 {
    HS[ei] = nf
    walk j from 0 to #PQ - 1 { F3[nf + j] = PQ[j] }
    nf += #PQ - 1
    F3[nf] = 47
    nf += 1
    walk j from 0 to ENL[ei] { F3[nf + j] = EN[ENO[ei] + j] }
    nf += ENL[ei]
    F3[nf] = END[ei]
    F3[nf + 1] = 0
    nf += 2
  }
  walk ei from 0 to n0 {
    b0 = HS[ei]
    e0 = b0
    walk { close when F3[e0] == 0 and e0 > b0 and F3[e0 - 1] <= 1  e0 += 1 }
    isd = F3[e0 - 1]
    make PP e0 - b0
    walk j from b0 to e0 - 1 { PP[j - b0] = F3[j] }
    PP[e0 - 1 - b0] = 0
    when isd == 1 {
      list DL from path PP
      q = 0
      walk {
        close when q >= #DL
        nb0 = q + 19
        ln = 0
        walk { close when DL[nb0 + ln] == 0  ln += 1 }
        skip = 0
        when ln == 1 and DL[nb0] == 46 { skip = 1 }
        when ln == 2 and DL[nb0] == 46 and DL[nb0 + 1] == 46 { skip = 1 }
        when skip == 0 {
          make PO #PP + ln + 1
          walk j from 0 to #PP - 1 { PO[j] = PP[j] }
          PO[#PP - 1] = 47
          walk j from 0 to ln { PO[#PP + j] = DL[nb0 + j] }
          PO[#PP + ln] = 0
          drop path PO
        }
        q += DL.2[q + 16]
      }
    }
    drop path PP
  }
  make PP #PQ
  walk j from 0 to #PQ { PP[j] = PQ[j] }
  drop path PP
}

; ---- programs ----
act build {  ; T: a program's file (repository-relative, no .b); built as WK/<its last part>
  shares nsb st
  do sb0
  text F3 "bin/b"  walk j from 0 to #F3 { SB[nsb + j] = F3[j] }  nsb += #F3  do sbz
  do sbt  text F3 ".b"  walk j from 0 to #F3 { SB[nsb + j] = F3[j] }  nsb += #F3  do sbz
  do sbw
  ls0 = 0
  walk j from 0 to #T { when T[j] == 47 { ls0 = j + 1 } }
  walk j from ls0 to #T { SB[nsb + j - ls0] = T[j] }
  nsb += #T - ls0
  do sbz
  do to_cm
  run st from CM
  when st != 0 { say "  building ", raw T #T, ": status ", st, "\n"  text T "a program did not build"  do bad }
}
act lit_pp {  ; PP: T as a path
  make PP #T + 1
  walk j from 0 to #T { PP[j] = T[j] }
  PP[#T] = 0
}
act lit_pq {
  make PQ #T + 1
  walk j from 0 to #T { PQ[j] = T[j] }
  PQ[#T] = 0
}
act go {  ; the program and arguments in SB run; its output to PO
  shares st
  do to_cm
  run st from CM to path PO
}
act arg_w {  ; an argument: WK/T
  shares nsb
  do sbw  do sbt  do sbz
}
act arg_t {  ; an argument: T
  shares nsb
  do sbt  do sbz
}
act wait_listening {  ; the log PO says the node listens (within 10 s)
  shares hs
  walk i from 0 to 200 {
    take F1 from path PO
    text T "(listening"
    do has
    when hs == 0 { text T "(reachable"  do has }
    close when hs == 1
    pause 50
  }
  ; it says so just before it opens its port
  pause 200
}

; ---- the repository's texts, and stores of them ----
act gather {  ; FLT: every text of the repository (its .b files, here and in cc, as and tests, and its .md), each a
  ; path and a 0, FLO where each begins (nfl of them)
  shares ei es nen nfl nsb
  make FLT 65536
  make FLO 1024
  nfl = 0
  nft = 0
  walk d0 from 0 to 4 {
    when d0 == 0 { text STP "." } else when d0 == 1 { text STP "cc" } else when d0 == 2 { text STP "as" } else { text STP "tests" }
    make PP #STP + 1
    walk j from 0 to #STP { PP[j] = STP[j] }
    PP[#STP] = 0
    do lsdir
    walk ei from 0 to nen {
      text T ".b"  do ends_t  ok = es
      when d0 == 0 { text T ".md"  do ends_t  ok = ok | es }
      when ok == 1 and END[ei] == 0 {
        FLO[nfl] = nft
        nfl += 1
        when d0 > 0 { walk j from 0 to #STP { FLT[nft + j] = STP[j] }  nft += #STP  FLT[nft] = 47  nft += 1 }
        walk j from 0 to ENL[ei] { FLT[nft + j] = EN[ENO[ei] + j] }
        nft += ENL[ei]
        FLT[nft] = 0
        nft += 1
      }
    }
  }
}
act arg_fl {  ; an argument: the repository's text fi
  shares fi nsb
  q = FLO[fi]
  walk { close when FLT[q] == 0  SB[nsb] = FLT[q]  nsb += 1  q += 1 }
  do sbz
}
act put_range {  ; the node's store WK/<STP> holds the texts fa .. fb - 1 (and WK/edited, when pe is 1)
  shares fa fb fi nsb pe st
  do sb0  text T "node"  do arg_w
  make T #STP  walk j from 0 to #STP { T[j] = STP[j] }  do arg_w
  text T "put"  do arg_t
  walk f from fa to fb { fi = f  do arg_fl }
  when pe == 1 { text T "edited"  do arg_w }
  text T "o.put"  do wpath_o  do go
  when st != 0 { text T "a node did not take texts"  do bad }
}
act look {  ; what the store WK/<STP> holds, said by the node: lhn texts, its state lst (in F1)
  shares fat ffrom lhn lst nsb st xq xv
  do sb0  text T "node"  do arg_w
  make T #STP  walk j from 0 to #STP { T[j] = STP[j] }  do arg_w
  text T "look"  do arg_t
  text T "o.look"  do wpath_o  do go
  take F1 from path PO
  ; the number on the line that says " texts held"
  text T " texts held"  ffrom = 0  do find
  q = fat
  walk { close when q == 0  close when F1[q - 1] < 48 or F1[q - 1] > 57  q -= 1 }
  v = 0
  walk j from q to fat { v = v * 10 + F1[j] - 48 }
  lhn = v
  do last_state
  lst = xv
}
act meet_pair {  ; a node of WK/<STP> listening at mport while one of WK/<F4> reaches it: l.log, r.log
  shares lid lst mport nsb st sv
  do sb0  text T "node"  do arg_w
  make T #STP  walk j from 0 to #STP { T[j] = STP[j] }  do arg_w
  text T "listen"  do arg_t  sv = mport  do sbn  do sbz  text T "3"  do arg_t
  text T "l.log"  do wpath_o  do to_cm
  make F2 0
  give F2 0 to path PO
  start lid from CM to path PO
  do wait_listening
  do sb0  text T "node"  do arg_w
  make T #F4  walk j from 0 to #F4 { T[j] = F4[j] }  do arg_w
  text T "reach"  do arg_t  text T "127.0.0.1"  do arg_t  sv = mport  do sbn  do sbz
  text T "r.log"  do wpath_o  do go
  wait lst for lid
}
act same_dirs {  ; sm: every text in WK/<STP> is in WK/<F4>, the same bytes, and they hold as many
  shares ei es nen nsb sm
  local n0 n1
  do sb0  do sbw  walk j from 0 to #STP { SB[nsb + j] = STP[j] }  nsb += #STP  do to_pp
  do lsdir
  make FL2 #EN
  walk j from 0 to #EN { FL2[j] = EN[j] }
  make HS2 2 * nen + 2
  walk ei from 0 to nen { HS2[2 * ei] = ENO[ei]  HS2[2 * ei + 1] = ENL[ei] }
  n0 = nen
  do sb0  do sbw  walk j from 0 to #F4 { SB[nsb + j] = F4[j] }  nsb += #F4  do to_pp
  do lsdir
  n1 = nen
  sm = 1
  when n0 != n1 { sm = 0 }
  walk e2 from 0 to n0 {
    close when sm == 0
    do sb0  do sbw  walk j from 0 to #STP { SB[nsb + j] = STP[j] }  nsb += #STP  SB[nsb] = 47  nsb += 1
    walk j from 0 to HS2[2 * e2 + 1] { SB[nsb + j] = FL2[HS2[2 * e2] + j] }  nsb += HS2[2 * e2 + 1]
    do to_pp
    make PQ 0
    do sb0  do sbw  walk j from 0 to #F4 { SB[nsb + j] = F4[j] }  nsb += #F4  SB[nsb] = 47  nsb += 1
    walk j from 0 to HS2[2 * e2 + 1] { SB[nsb + j] = FL2[HS2[2 * e2] + j] }  nsb += HS2[2 * e2 + 1]
    do to_pq
    do same_pq
  }
}

act arg_q {  ; an argument: QEMU's path (QP without its 0)
  shares nsb
  walk j from 0 to #QP - 1 { SB[nsb + j] = QP[j] }
  nsb += #QP - 1
  do sbz
}
act find_qemu {  ; qfound: 1 if qemu-system-x86_64 is on PATH (read from the environment this program runs in) or in the
  ; usual places; QP its path
  shares qfound
  local qfd qn qi qs qe qk qok
  qfound = 0
  make EV 65536
  text T "/proc/self/environ"  do lit_pq
  sys qfd 2, @PQ, 0
  qn = 0
  when qfd < 1000 {
    sys qn 0, qfd, @EV, 65536
    sys qk 3, qfd
  }
  when qn > 65536 { qn = 0 }
  qs = 0
  qe = 0
  qi = 0
  walk {
    close when qi >= qn
    qs = qi
    walk { close when qi >= qn  close when EV[qi] == 0  qi += 1 }
    when qi - qs >= 5 and EV[qs] == 80 and EV[qs + 1] == 65 and EV[qs + 2] == 84 and EV[qs + 3] == 72 and EV[qs + 4] == 61 {
      qe = qi
      close
    }
    qi += 1
    qs = qi
    qe = 0
  }
  text T ":/usr/bin:/usr/local/bin:/opt/homebrew/bin:/bin:/run/current-system/sw/bin:"
  make CD 65536 + #T + 1
  qk = 0
  when qe > qs + 5 {
    walk j from qs + 5 to qe { CD[j - qs - 5] = EV[j] }
    qk = qe - qs - 5
  }
  walk j from 0 to #T { CD[qk + j] = T[j] }
  qk += #T
  qs = 0
  walk qi from 0 to qk {
    when CD[qi] == 58 {
      when qi > qs {
        text T "/qemu-system-x86_64"
        make QP qi - qs + #T + 1
        walk j from 0 to qi - qs { QP[j] = CD[qs + j] }
        walk j from 0 to #T { QP[qi - qs + j] = T[j] }
        QP[qi - qs + #T] = 0
        sys qok 21, @QP, 1
        when qok == 0 { qfound = 1  close }
      }
      qs = qi + 1
    }
  }
}
act qrun {  ; the image WK/T booted in QEMU: what boot loader gives it already in SB's last arguments is added by the
  ; caller; here the machine's parts; serial out to WK/qo1, the second serial line to WK/qo2
  shares nsb
  text T "-serial"  do arg_t  text T "stdio"  do arg_t
  text T "-serial"  do arg_t  do sbw  text T "file:"  nsb -= #WK + 1
  walk j from 0 to #T { SB[nsb + j] = T[j] }  nsb += #T
  walk j from 0 to #WK { SB[nsb + j] = WK[j] }  nsb += #WK
  text T "/qo2"  do sbt  do sbz
  text T "-display"  do arg_t  text T "none"  do arg_t  text T "-no-reboot"  do arg_t
  text T "-device"  do arg_t  text T "isa-debug-exit,iobase=0xf4,iosize=0x04"  do arg_t
}
act q2file {  ; the file the machine passed out on its second serial line (WK/qo2: its name, a 0, 8 bytes of size, its
  ; bytes) given to WK/T; qok 1 if one was there
  shares qok
  local i n
  make F3 #T
  walk j from 0 to #T { F3[j] = T[j] }
  text T "qo2"  do wpath  take F1 from path PP
  qok = 0
  i = 0
  walk { close when i >= #F1  close when F1[i] == 0  i += 1 }
  when i + 9 <= #F1 {
    n = 0
    walk k from 0 to 8 { n = n | (F1[i + 1 + k] << (8 * k)) }
    when i + 9 + n <= #F1 {
      make F2 n
      walk j from 0 to n { F2[j] = F1[i + 9 + j] }
      make T #F3  walk j from 0 to #F3 { T[j] = F3[j] }
      do wpath  give F2 n to path PP
      qok = 1
    }
  }
}

; ==== the work directory ====
random F1 8
make WK 27
text T "/tmp/bself-"
walk j from 0 to 11 { WK[j] = T[j] }
walk j from 0 to 8 {
  d = F1[j] >> 4  when d < 10 { WK[11 + 2 * j] = 48 + d } else { WK[11 + 2 * j] = 87 + d }
  d = F1[j] & 15  when d < 10 { WK[12 + 2 * j] = 48 + d } else { WK[12 + 2 * j] = 87 + d }
}
make PP 28
walk j from 0 to 27 { PP[j] = WK[j] }
PP[27] = 0
dir path PP
port = 20000 + ((F1[0] << 8) | F1[1]) % 20000
noq = 0

; ==== 1. B rebuilds itself ====
do sb0  text T "bin/b"  do arg_t  text T "b.b"  do arg_t  text T "b1"  do arg_w
text T "o.b1"  do wpath_o  do go
when st != 0 { text T "bin/b did not build b.b"  do bad }
do sb0  text T "b1"  do arg_w  text T "b.b"  do arg_t  text T "b2"  do arg_w
text T "o.b2"  do wpath_o  do go
when st != 0 { text T "B did not build itself"  do bad }
text T "b1"  do wpath  text T "b2"  do wpath_q  do same_pq
when sm == 0 { text T "B does not rebuild itself to the same bytes"  do bad }
text T "bin/b"  do lit_pq  do same_pq
when sm == 0 { text T "bin/b is not what B builds"  do bad }
say "B by itself: bin/b builds B, B rebuilds itself to the same bytes, and they are bin/b (", #F1, " bytes)\n"

; ==== 2. the language ====
text T "tests/first"  do build
do sb0  text T "first"  do arg_w  text T "tests/first.in"  do arg_t  text T "o"  do arg_w  text T "gone"  do arg_w
text T "got"  do wpath_o  do go
fst = st
text T "o"  do wpath  text T "tests/first.in"  do lit_pq  do same_pq
when sm == 0 { text T "first.b: give/take round trip differs"  do bad }
do sb0  do sbw  do to_pp  do lsdir
gone = 0
walk ei from 0 to nen { text T "gone"  do ends_t  when es == 1 and ENL[ei] == 4 { gone = 1 } }
when gone == 1 { text T "first.b: a file given and dropped is still there"  do bad }
take F1 from path PO
do sb0
walk j from 0 to #F1 { SB[j] = F1[j] }
nsb = #F1
text T "exit "  do sbt  sv = fst  do sbn  SB[nsb] = 10  nsb += 1
text T "got"  do wpath_o
make F2 nsb
walk j from 0 to nsb { F2[j] = SB[j] }
give F2 #F2 to path PO
text T "got"  do wpath  text T "tests/first.expected"  do lit_pq  do same_pq
when sm == 0 { text T "first.b: not what it must give"  do bad }
text T "tests/names"  do build
do sb0  text T "names"  do arg_w  text T "names.out"  do wpath_o  do go
text T "names.out"  do wpath  text T "tests/names.expected"  do lit_pq  do same_pq
when sm == 0 { text T "names.b"  do bad }
do sb0  text T "bin/b"  do arg_t  text T "tests/names_bad.b"  do arg_t  text T "nb"  do arg_w
text T "o.nb"  do wpath_o  do go
when st == 0 { text T "names_bad.b: a late share was not refused"  do bad }
do sb0  text T "bin/b"  do arg_t  text T "tests/names_early.b"  do arg_t  text T "ne"  do arg_w
text T "o.ne"  do wpath_o  do go
when st == 0 { text T "names_early.b: an own name read before it is written was not refused"  do bad }
do sb0  text T "bin/b"  do arg_t  text T "tests/twice_bad.b"  do arg_t  text T "tb"  do arg_w
text T "o.tb"  do wpath_o  do go
when st == 0 { text T "twice_bad.b: an act named twice was not refused"  do bad }
say "the language: every act once as it must be (a program run, its status and output read back); an act's names are its own; a late share, an own name read before it is written, and an act named twice, refused\n"
text T "tests/band"  do build
do sb0  text T "band"  do arg_w  text T "band.out"  do wpath_o  do go
text T "band.out"  do wpath  text T "tests/band.expected"  do lit_pq  do same_pq
when sm == 0 { text T "band.b: the structure does not close as it must"  do bad }
text T "tests/under"  do build
do sb0  text T "under"  do arg_w  text T "under.out"  do wpath_o  do go
text T "under.out"  do wpath  text T "tests/under.expected"  do lit_pq  do same_pq
when sm == 0 { text T "under.b: B on Linux (sys, @, view) not as it must be"  do bad }
text T "tests/once"  do build
do sb0  text T "once"  do arg_w  text T "once.out"  do wpath_o  do go
text T "once.out"  do wpath  text T "tests/once.expected"  do lit_pq  do same_pq
when sm == 0 { text T "once.b: a file used again was not taken once"  do bad }
text T "tests/own"  do build
do sb0  text T "own"  do arg_w  text T "own.txt"  do arg_w  text T "own.out"  do wpath_o  do go
text T "own.out"  do wpath  text T "tests/own.expected"  do lit_pq  do same_pq
when sm == 0 { text T "own.b: a whole taken from a file changed with the file"  do bad }
say "B on Linux: a call to the system, a whole's address, a view of any memory, as tests/under.expected says\n"
text T "tests/base"  do build
do sb0  text T "base"  do arg_w  text T "base.out"  do wpath_o  do go
text T "base.out"  do wpath  text T "tests/base.expected"  do lit_pq  do same_pq
when sm == 0 { text T "base.b: values on the structure do not keep its laws"  do bad }
say "the base: values band upon band, each position its pair; adding, taking away, times and decimal, by the structure's own laws\n"
do sb0  text T "bin/b"  do arg_t  text T "sa.b"  do arg_t  text T "sa"  do arg_w
text T "o.sa"  do wpath_o  do go
when st != 0 { text T "sa did not build"  do bad }
do sb0  text T "sa"  do arg_w  text T "."  do arg_t  text T "tests/first.sa"  do arg_t  text T "firstsa"  do arg_w
text T "o.fsa"  do wpath_o  do go
when st != 0 { text T "sa did not assemble tests/first.sa"  do bad }
do sb0  text T "firstsa"  do arg_w  text T "firstsa.out"  do wpath_o  do go
text T "firstsa.out"  do wpath  text T "tests/first.sa.expected"  do lit_pq  do same_pq
when sm == 0 { text T "first.sa: the structure's assembly did not give what it must"  do bad }
say "the structure's assembly: sa builds tests/first.sa (factorials to 30, F(100), sides below home, the twist home at 12), as it must\n"
; texts in and out: a text turned around twice is the same text
do sb0  text T "sa"  do arg_w  text T "."  do arg_t  text T "tests/copy.sa"  do arg_t  text T "copysa"  do arg_w
text T "o.csa"  do wpath_o  do go
when st != 0 { text T "sa did not assemble tests/copy.sa"  do bad }
do sb0  text T "copysa"  do arg_w  text T "README.md"  do arg_t  text T "turned1"  do arg_w  text T "o.c1"  do wpath_o  do go
do sb0  text T "copysa"  do arg_w  text T "turned1"  do arg_w  text T "turned2"  do arg_w  text T "o.c2"  do wpath_o  do go
text T "turned2"  do wpath  text T "README.md"  do lit_pq  do same_pq
when sm == 0 { text T "copy.sa: a text turned around twice is not the same"  do bad }
; where a text stands: the walk on the assembly, the same as band.b's
do sb0  text T "sa"  do arg_w  text T "."  do arg_t  text T "tests/walk.sa"  do arg_t  text T "walksa"  do arg_w
text T "o.wsa"  do wpath_o  do go
when st != 0 { text T "sa did not assemble tests/walk.sa"  do bad }
text T "tests/walkb"  do build
walk wt from 0 to 4 {
  when wt == 0 { text F4 "band.b" } else when wt == 1 { text F4 "base.b" } else when wt == 2 { text F4 "sa.b" } else { text F4 "README.md" }
  do sb0  text T "walksa"  do arg_w  make T #F4  walk j from 0 to #F4 { T[j] = F4[j] }  do arg_t
  text T "w1.out"  do wpath_o  do go
  do sb0  text T "walkb"  do arg_w  make T #F4  walk j from 0 to #F4 { T[j] = F4[j] }  do arg_t
  text T "w2.out"  do wpath_o  do go
  text T "w1.out"  do wpath  text T "w2.out"  do wpath_q  do same_pq
  when sm == 0 { text T "walk.sa: where a text stands differs from band.b's walk"  do bad }
}
say "on the assembly: texts in and out (turned around twice, the same); where a text stands, the same as band.b's walk\n"
; a text's remainder against a held text, on the assembly, and the text again from the remainder alone
do sb0  text T "sa"  do arg_w  text T "."  do arg_t  text T "k/rem.sa"  do arg_t  text T "remsa"  do arg_w
text T "o.rsa"  do wpath_o  do go
when st != 0 { text T "sa did not assemble k/rem.sa"  do bad }
do sb0  text T "sa"  do arg_w  text T "."  do arg_t  text T "k/unrem.sa"  do arg_t  text T "unremsa"  do arg_w
text T "o.ursa"  do wpath_o  do go
when st != 0 { text T "sa did not assemble k/unrem.sa"  do bad }
; an edited text: sa.b with a line in 40 changed
text T "sa.b"  do lit_pp  take F1 from path PP
make F2 #F1 + #F1 / 4 + 64
ne = 0
nr = 1
ls0 = 0
walk q from 0 to #F1 + 1 {
  when q == #F1 or F1[q] == 10 {
    when q < #F1 or q > ls0 {
      when nr % 40 == 7 { text T "-- changed --"  walk j from 0 to #T { F2[ne + j] = T[j] }  ne += #T }
      else { walk j from ls0 to q { F2[ne + j - ls0] = F1[j] }  ne += q - ls0 }
      F2[ne] = 10
      ne += 1
    }
    nr += 1
    ls0 = q + 1
  }
}
text T "sa_edited"  do wpath  give F2 ne to path PP
walk rt from 0 to 4 {
  ; held, text: sa.b and its edit; sa.b and itself; band.b and README.md; sa.b and the empty text
  do sb0  text T "remsa"  do arg_w
  when rt == 3 { make F2 0  text T "empty0"  do wpath  give F2 0 to path PP }
  when rt == 2 { text T "band.b" } else { text T "sa.b" }
  make F4 #T  walk j from 0 to #T { F4[j] = T[j] }
  do arg_t
  when rt == 0 { text T "sa_edited"  do arg_w } else when rt == 1 { text T "sa.b"  do arg_t }
  else when rt == 2 { text T "README.md"  do arg_t } else { text T "empty0"  do arg_w }
  text T "x.rm"  do arg_w
  text T "o.rm"  do wpath_o  do go
  do sb0  text T "unremsa"  do arg_w  make T #F4  walk j from 0 to #F4 { T[j] = F4[j] }  do arg_t
  text T "x.rm"  do arg_w  text T "x.back"  do arg_w
  text T "o.ur"  do wpath_o  do go
  text T "x.back"  do wpath
  when rt == 0 { text T "sa_edited"  do wpath_q } else when rt == 1 { text T "sa.b"  do lit_pq }
  else when rt == 2 { text T "README.md"  do lit_pq } else { text T "empty0"  do wpath_q }
  do same_pq
  when sm == 0 { text T "rem.sa: a text did not come back whole from its remainder"  do bad }
}
say "on the assembly: a text's remainder against a held text, and the text again from it alone, whole (an edited text, a text against itself, unrelated texts, the empty text)\n"
; the store on the assembly, as steps (k/steps.sa): a text put, put again, changed, changed apart at two nodes and
; made one from both, taken out; nodes meeting give each other the steps each lacks; a liar's steps not taken
walk kp from 0 to 6 {
  do sb0  text T "sa"  do arg_w  text T "."  do arg_t
  when kp == 0 { text T "k/put.sa" } else when kp == 1 { text T "k/out.sa" } else when kp == 2 { text T "k/look.sa" }
  else when kp == 3 { text T "k/text.sa" } else when kp == 4 { text T "k/node.sa" } else { text T "tests/liar.sa" }
  do arg_t
  when kp == 0 { text T "kput" } else when kp == 1 { text T "kout" } else when kp == 2 { text T "klook" }
  else when kp == 3 { text T "ktext" } else when kp == 4 { text T "knode" } else { text T "kliar" }
  do arg_w
  text T "o.kb"  do wpath_o  do go
  when st != 0 { text T "sa did not assemble a program of k/"  do bad }
}
make F2 0
text T "kb"  do wpath  give F2 0 to path PP
; a text put, and the same again: nothing put
do sb0  text T "kput"  do arg_w  text T "empty0"  do arg_w  text T "1"  do arg_t  text T "x"  do arg_t
text T "README.md"  do arg_t  text T "ka"  do arg_w  text T "o.k1"  do wpath_o  do go
do sb0  text T "kput"  do arg_w  text T "ka"  do arg_w  text T "1"  do arg_t  text T "x"  do arg_t
text T "README.md"  do arg_t  text T "ka"  do arg_w  text T "o.k2"  do wpath_o  do go
text T "o.k2"  do wpath  take F1 from path PP
text T "held already"  do has
when hs == 0 { text T "put.sa: the same text put again made a step"  do bad }
walk km from 0 to 6 {
  ; before each meeting: what changes
  when km == 1 {
    do sb0  text T "kput"  do arg_w  text T "ka"  do arg_w  text T "1"  do arg_t  text T "x"  do arg_t
    text T "band.b"  do arg_t  text T "ka"  do arg_w  text T "o.k3"  do wpath_o  do go
    do sb0  text T "kput"  do arg_w  text T "kb"  do arg_w  text T "2"  do arg_t  text T "x"  do arg_t
    text T "base.b"  do arg_t  text T "kb"  do arg_w  text T "o.k4"  do wpath_o  do go
  }
  when km == 2 {
    do sb0  text T "kput"  do arg_w  text T "ka"  do arg_w  text T "1"  do arg_t  text T "x"  do arg_t
    text T "sa.b"  do arg_t  text T "ka"  do arg_w  text T "o.k5"  do wpath_o  do go
  }
  when km == 3 {
    do sb0  text T "kout"  do arg_w  text T "kb"  do arg_w  text T "2"  do arg_t  text T "x"  do arg_t
    text T "kb"  do arg_w  text T "o.k6"  do wpath_o  do go
  }
  do sb0  text T "knode"  do arg_w  text T "ka"  do arg_w  text T "listen"  do arg_t  sv = port + 2 + km  do sbn  do sbz
  text T "2"  do arg_t
  text T "kl.log"  do wpath_o  do to_cm
  make F2 0
  give F2 0 to path PO
  start lid from CM to path PO
  do wait_listening
  when km < 5 {
    do sb0  text T "knode"  do arg_w  text T "kb"  do arg_w  text T "reach"  do arg_t  text T "127.0.0.1"  do arg_t
    sv = port + 2 + km  do sbn  do sbz
  } else {
    do sb0  text T "kliar"  do arg_w  sv = port + 2 + km  do sbn  do sbz
  }
  text T "kr.log"  do wpath_o  do go
  wait lst for lid
  ; what each holds now
  when km < 5 {
    do sb0  text T "klook"  do arg_w  text T "ka"  do arg_w  text T "look1"  do wpath_o  do go
    do sb0  text T "klook"  do arg_w  text T "kb"  do arg_w  text T "look2"  do wpath_o  do go
    text T "look1"  do wpath  take F1 from path PP
    make F3 #F1  walk j from 0 to #F1 { F3[j] = F1[j] }
    text T "look2"  do wpath  take F1 from path PP
    ; the same steps (their first lines)
    q1 = 0  walk { close when q1 >= #F3  close when F3[q1] == 10  q1 += 1 }
    sm = 1
    when q1 > #F1 { sm = 0 } else { walk j from 0 to q1 + 1 { when j < #F1 and j < #F3 and F1[j] != F3[j] { sm = 0 } } }
    when sm == 0 { say raw F3 #F3  say raw F1 #F1  text T "node.sa: two nodes that met do not hold the same steps"  do bad }
  }
  text T "kl.log"  do wpath  take F1 from path PP
  when km == 0 {
    do sb0  text T "ktext"  do arg_w  text T "kb"  do arg_w  text T "x"  do arg_t  text T "kx"  do arg_w  text T "o.kt"  do wpath_o  do go
    text T "kx"  do wpath  text T "README.md"  do lit_pq  do same_pq
    when sm == 0 { text T "node.sa: a text put at one node did not come whole to the other"  do bad }
  } else when km == 1 {
    text T "look1"  do wpath  take F1 from path PP
    text T "(made apart)"  do has
    when hs == 0 { say raw F1 #F1  text T "node.sa: two changes made apart were not both held"  do bad }
  } else when km == 2 {
    text T "look2"  do wpath  take F1 from path PP
    text T "(made apart)"  do has
    when hs == 1 { say raw F1 #F1  text T "node.sa: one text made from both did not settle the name"  do bad }
    do sb0  text T "ktext"  do arg_w  text T "kb"  do arg_w  text T "x"  do arg_t  text T "kx"  do arg_w  text T "o.kt"  do wpath_o  do go
    text T "kx"  do wpath  text T "sa.b"  do lit_pq  do same_pq
    when sm == 0 { text T "node.sa: the text made from both did not come whole"  do bad }
  } else when km == 3 {
    do sb0  text T "ktext"  do arg_w  text T "ka"  do arg_w  text T "x"  do arg_t  text T "kx"  do arg_w  text T "o.kt"  do wpath_o  do go
    text T "o.kt"  do wpath  take F1 from path PP
    text T "taken out"  do has
    when hs == 0 { text T "node.sa: a text taken out at one node was not taken out at the other"  do bad }
  } else when km == 4 {
    text T "the meeting changed nothing: stops listening"  do has
    when hs == 0 { say raw F1 #F1  text T "node.sa: meeting again, something changed"  do bad }
  } else {
    text T "made from one not held: not taken"  do has  k1 = hs
    text T "does not read against what it was made from: not taken"  do has  k2 = hs
    text T "got 1 steps"  do has
    when k1 == 0 or k2 == 0 or hs == 0 { say raw F1 #F1  text T "node.sa: the liar's steps were not refused as they must be"  do bad }
  }
}
; two nodes given one number: a step held by both under one node and count, made differently, is said
do sb0  text T "kput"  do arg_w  text T "empty0"  do arg_w  text T "1"  do arg_t  text T "y"  do arg_t
text T "band.b"  do arg_t  text T "kc1"  do arg_w  text T "o.kc"  do wpath_o  do go
do sb0  text T "kput"  do arg_w  text T "empty0"  do arg_w  text T "1"  do arg_t  text T "y"  do arg_t
text T "base.b"  do arg_t  text T "kc2"  do arg_w  text T "o.kc"  do wpath_o  do go
do sb0  text T "knode"  do arg_w  text T "kc1"  do arg_w  text T "listen"  do arg_t  sv = port + 9  do sbn  do sbz
text T "2"  do arg_t
text T "kl.log"  do wpath_o  do to_cm
make F2 0
give F2 0 to path PO
start lid from CM to path PO
do wait_listening
do sb0  text T "knode"  do arg_w  text T "kc2"  do arg_w  text T "reach"  do arg_t  text T "127.0.0.1"  do arg_t
sv = port + 9  do sbn  do sbz
text T "kr.log"  do wpath_o  do go
wait lst for lid
text T "kl.log"  do wpath  take F1 from path PP
text T "made differently"  do has
when hs == 0 { say raw F1 #F1  text T "node.sa: two steps under one node and count, made differently, were not said"  do bad }
say "the store on the assembly, as steps: a text put, put again (nothing), changed apart at two nodes (both held), made one from both (settled), taken out; nodes meeting give each other the steps each lacks; again, nothing changes; steps made from one not held, or not reading against it, not taken; two nodes given one number, said\n"
; ==== the machine itself: no Linux under it (when QEMU is here to be the machine) ====
do find_qemu
qm = 1
when qfound == 1 { qm = 0 }
when qm == 0 {
  do sb0  text T "bin/b"  do arg_t  text T "boot.b"  do arg_t  text T "boot"  do arg_w
  text T "o.bb"  do wpath_o  do go
  when st != 0 { text T "boot.b did not build"  do bad }
  do sb0  text T "boot"  do arg_w  text T "tests/hello.s"  do arg_t  text T "hello.img"  do arg_w
  text T "o.bh"  do wpath_o  do go
  do sb0  text T "sa"  do arg_w  text T "."  do arg_t  text T "tests/first.sa"  do arg_t  text T "firstb.s"  do arg_w
  text T "o.bf"  do wpath_o  do go
  do sb0  text T "boot"  do arg_w  text T "firstb.s"  do arg_w  text T "first.img"  do arg_w
  text T "o.bi"  do wpath_o  do go
  walk bm from 0 to 2 {
    do sb0  do arg_q  text T "-m"  do arg_t  text T "1024"  do arg_t
    text T "-kernel"  do arg_t
    when bm == 0 { text T "hello.img" } else { text T "first.img" }
    do arg_w
    text T "-serial"  do arg_t  text T "stdio"  do arg_t  text T "-display"  do arg_t  text T "none"  do arg_t
    text T "-no-reboot"  do arg_t  text T "-device"  do arg_t  text T "isa-debug-exit,iobase=0xf4,iosize=0x04"  do arg_t
    when bm == 0 { text T "bare1.out" } else { text T "bare2.out" }
    do wpath_o  do go
  }
  text T "bare1.out"  do wpath  take F1 from path PP
  text T "B on the machine itself: no Linux under it"  do has
  when hs == 0 { text T "boot.b: the machine did not say what tests/hello.s says"  do bad }
  text T "bare2.out"  do wpath  text T "tests/first.sa.expected"  do lit_pq  do same_pq
  when sm == 0 { text T "first.sa on the machine itself did not give what it must"  do bad }
  ; files on the machine: a text the boot loader brought turned around (copy.sa); a remainder made there (rem.sa),
  ; and the text made again from it in another boot (unrem.sa)
  walk bp from 0 to 3 {
    do sb0  text T "sa"  do arg_w  text T "."  do arg_t
    when bp == 0 { text T "tests/copy.sa" } else when bp == 1 { text T "k/rem.sa" } else { text T "k/unrem.sa" }
    do arg_t
    text T "bp.s"  do arg_w  text T "o.bp"  do wpath_o  do go
    do sb0  text T "boot"  do arg_w  text T "bp.s"  do arg_w
    when bp == 0 { text T "copy.img" } else when bp == 1 { text T "rem.img" } else { text T "unrem.img" }
    do arg_w  text T "o.bq"  do wpath_o  do go
  }
  ; copy: README.md in, turned around out
  do sb0  do arg_q  text T "-m"  do arg_t  text T "1024"  do arg_t
  text T "-kernel"  do arg_t  text T "copy.img"  do arg_w
  text T "-append"  do arg_t  text T "README.md turned"  do arg_t
  text T "-initrd"  do arg_t  text T "README.md"  do arg_t
  do qrun  text T "qo1"  do wpath_o  do go
  text T "turnedb"  do q2file
  do sb0  text T "copysa"  do arg_w  text T "README.md"  do arg_t  text T "turnedl"  do arg_w  text T "o.c3"  do wpath_o  do go
  text T "turnedb"  do wpath  text T "turnedl"  do wpath_q  do same_pq
  when qok == 0 or sm == 0 { text T "copy.sa on the machine itself did not write what it writes under Linux"  do bad }
  ; rem: sa.b held, sa_edited the text
  do sb0  do arg_q  text T "-m"  do arg_t  text T "1024"  do arg_t
  text T "-kernel"  do arg_t  text T "rem.img"  do arg_w
  text T "-append"  do arg_t  text T "sa.b "  do sbt  do sbw  text T "sa_edited rmb"  do sbt  do sbz
  text T "-initrd"  do arg_t  text T "sa.b,"  do sbt  do sbw  text T "sa_edited"  do sbt  do sbz
  do qrun  text T "qo1"  do wpath_o  do go
  text T "rmb"  do q2file
  k1 = qok
  do sb0  text T "remsa"  do arg_w  text T "sa.b"  do arg_t  text T "sa_edited"  do arg_w  text T "rml"  do arg_w
  text T "o.c4"  do wpath_o  do go
  text T "rmb"  do wpath  text T "rml"  do wpath_q  do same_pq
  when k1 == 0 or sm == 0 { text T "rem.sa on the machine itself did not make the remainder it makes under Linux"  do bad }
  ; unrem: sa.b held, that remainder: the edited text again
  do sb0  do arg_q  text T "-m"  do arg_t  text T "1024"  do arg_t
  text T "-kernel"  do arg_t  text T "unrem.img"  do arg_w
  text T "-append"  do arg_t  text T "sa.b "  do sbt  do sbw  text T "rmb backb"  do sbt  do sbz
  text T "-initrd"  do arg_t  text T "sa.b,"  do sbt  do sbw  text T "rmb"  do sbt  do sbz
  do qrun  text T "qo1"  do wpath_o  do go
  text T "backb"  do q2file
  text T "backb"  do wpath  text T "sa_edited"  do wpath_q  do same_pq
  when qok == 0 or sm == 0 { text T "unrem.sa on the machine itself did not make the text again"  do bad }
  ; two machines meet over a wire (their third serial lines): each gives the steps the other lacks
  do sb0  text T "sa"  do arg_w  text T "."  do arg_t  text T "k/node.sa"  do arg_t  text T "bp.s"  do arg_w
  text T "o.bn"  do wpath_o  do go
  do sb0  text T "boot"  do arg_w  text T "bp.s"  do arg_w  text T "node.img"  do arg_w  text T "o.bo"  do wpath_o  do go
  do sb0  text T "kput"  do arg_w  text T "empty0"  do arg_w  text T "1"  do arg_t  text T "y"  do arg_t
  text T "band.b"  do arg_t  text T "wa"  do arg_w  text T "o.w1"  do wpath_o  do go
  do sb0  text T "kput"  do arg_w  text T "empty0"  do arg_w  text T "2"  do arg_t  text T "z"  do arg_t
  text T "base.b"  do arg_t  text T "wb"  do arg_w  text T "o.w2"  do wpath_o  do go
  ; A listens: the wire waits for B
  do sb0  do arg_q  text T "-m"  do arg_t  text T "1024"  do arg_t
  text T "-kernel"  do arg_t  text T "node.img"  do arg_w
  text T "-append"  do arg_t  do sbw  text T "wa listen 1 5"  do sbt  do sbz
  text T "-initrd"  do arg_t  text T "wa"  do arg_w
  text T "-serial"  do arg_t  text T "file:"  do sbt  do sbw  text T "wa1"  do sbt  do sbz
  text T "-serial"  do arg_t  text T "file:"  do sbt  do sbw  text T "wa2"  do sbt  do sbz
  text T "-serial"  do arg_t  text T "tcp:127.0.0.1:"  do sbt  sv = port + 20  do sbn
  text T ",server=on,wait=on"  do sbt  do sbz
  text T "-display"  do arg_t  text T "none"  do arg_t  text T "-no-reboot"  do arg_t
  text T "-device"  do arg_t  text T "isa-debug-exit,iobase=0xf4,iosize=0x04"  do arg_t
  text T "qa.log"  do wpath_o  do to_cm
  start lid from CM to path PO
  pause 1000
  do sb0  do arg_q  text T "-m"  do arg_t  text T "1024"  do arg_t
  text T "-kernel"  do arg_t  text T "node.img"  do arg_w
  text T "-append"  do arg_t  do sbw  text T "wb reach 127.0.0.1 1"  do sbt  do sbz
  text T "-initrd"  do arg_t  text T "wb"  do arg_w
  text T "-serial"  do arg_t  text T "file:"  do sbt  do sbw  text T "wb1"  do sbt  do sbz
  text T "-serial"  do arg_t  text T "file:"  do sbt  do sbw  text T "wb2"  do sbt  do sbz
  text T "-serial"  do arg_t  text T "tcp:127.0.0.1:"  do sbt  sv = port + 20  do sbn  do sbz
  text T "-display"  do arg_t  text T "none"  do arg_t  text T "-no-reboot"  do arg_t
  text T "-device"  do arg_t  text T "isa-debug-exit,iobase=0xf4,iosize=0x04"  do arg_t
  text T "qb.log"  do wpath_o  do go
  wait lst for lid
  ; each store, as the machine wrote it back, looked at here
  walk wm from 0 to 2 {
    make F1 0
    when wm == 0 { text T "wa2" } else { text T "wb2" }
    do wpath  take F1 from path PP
    make F2 #F1  walk j from 0 to #F1 { F2[j] = F1[j] }
    text T "qo2"  do wpath  give F2 #F2 to path PP
    when wm == 0 { text T "waa" } else { text T "wba" }
    do q2file
    when qok == 0 { text T "node.sa on the machine itself did not write its store back"  do bad }
  }
  do sb0  text T "klook"  do arg_w  text T "waa"  do arg_w  text T "look1"  do wpath_o  do go
  do sb0  text T "klook"  do arg_w  text T "wba"  do arg_w  text T "look2"  do wpath_o  do go
  text T "look1"  do wpath  take F1 from path PP
  text T "2 steps"  do has  k1 = hs
  do sb0  text T "ktext"  do arg_w  text T "waa"  do arg_w  text T "z"  do arg_t  text T "wz"  do arg_w  text T "o.wz"  do wpath_o  do go
  text T "wz"  do wpath  text T "base.b"  do lit_pq  do same_pq  k2 = sm
  do sb0  text T "ktext"  do arg_w  text T "wba"  do arg_w  text T "y"  do arg_t  text T "wy"  do arg_w  text T "o.wy"  do wpath_o  do go
  text T "wy"  do wpath  text T "band.b"  do lit_pq  do same_pq
  when k1 == 0 or k2 == 0 or sm == 0 { text T "two machines met over a wire, and did not each hold what the other gave"  do bad }
  ; the machine's own disk: a store kept there across boots (put x; look; text x)
  walk bp from 0 to 3 {
    do sb0  text T "sa"  do arg_w  text T "."  do arg_t
    when bp == 0 { text T "k/put.sa" } else when bp == 1 { text T "k/look.sa" } else { text T "k/text.sa" }
    do arg_t
    text T "bp.s"  do arg_w  text T "o.bp"  do wpath_o  do go
    do sb0  text T "boot"  do arg_w  text T "bp.s"  do arg_w
    when bp == 0 { text T "put.img" } else when bp == 1 { text T "look.img" } else { text T "text.img" }
    do arg_w  text T "o.bq"  do wpath_o  do go
  }
  make F2 8388608
  text T "disk.img"  do wpath  give F2 #F2 to path PP
  make F2 0
  text T "dstore"  do wpath  give F2 0 to path PP
  walk db from 0 to 3 {
    do sb0  do arg_q  text T "-m"  do arg_t  text T "1024"  do arg_t
    text T "-kernel"  do arg_t
    when db == 0 { text T "put.img" } else when db == 1 { text T "look.img" } else { text T "text.img" }
    do arg_w
    text T "-append"  do arg_t
    when db == 0 { do sbw  text T "dstore 1 x README.md "  do sbt  do sbw  text T "dstore"  do sbt  do sbz }
    else when db == 1 { do sbw  text T "dstore"  do sbt  do sbz }
    else { do sbw  text T "dstore x xout"  do sbt  do sbz }
    when db == 0 { text T "-initrd"  do arg_t  do sbw  text T "dstore,README.md"  do sbt  do sbz }
    text T "-drive"  do arg_t  text T "file="  do sbt  do sbw  text T "disk.img,format=raw,if=ide,index=0"  do sbt  do sbz
    do qrun
    when db == 1 { text T "dlook.out" } else { text T "qo1" }
    do wpath_o  do go
  }
  text T "dlook.out"  do wpath  take F1 from path PP
  text T "x: 1.1"  do has  k1 = hs
  text T "xd"  do q2file
  text T "xd"  do wpath  text T "README.md"  do lit_pq  do same_pq
  when k1 == 0 or qok == 0 or sm == 0 { say raw F1 #F1  text T "the machine's disk did not keep its store across boots"  do bad }
  say "the machine itself (QEMU, no Linux under it): boot.b's image starts it in 64-bit mode; tests/hello.s says its words on the serial line; tests/first.sa gives what it must; files the boot loader brings read, files written passed out: copy.sa and rem.sa write what they write under Linux, unrem.sa makes the edited text again; two machines meet over a wire (node.sa), each given the steps it lacked, whole; a store kept on the machine's own disk across boots\n"
} else { say "the machine itself: QEMU (qemu-system-x86_64) is not on PATH or in the usual places; not tried\n"  noq = 1 }
say "the structure: the band and the twist home at 12, a steady walk back at 12, a walk and its half-lap echo cancel\n"

; ==== 3. a store of the repository's own texts ====
text T "node"  do build
text T "tests/rem"  do build
do gather
text STP "st"  fa = 0  fb = nfl  pe = 0  do put_range
do look  n_all = lhn  s_all = lst
do look
when lhn != n_all or lst != s_all { text T "a store said two states of the same texts"  do bad }
when n_all == 0 or n_all > nfl { text T "a store does not hold the texts put in it"  do bad }
; a file whose text does not give its name: not held
text T "st"  do wpath  do lsdir
ei = 0
do sb0  do sbw  text T "st/"  do sbt  do sbe  do to_pp
take KT0 from path PP
make F2 #KT0 + 1
walk j from 0 to #KT0 { F2[j] = KT0[j] }
F2[#KT0] = 120
give F2 #F2 to path PP
do look
when lhn != n_all - 1 { text T "a text that does not give its name was held"  do bad }
give KT0 #KT0 to path PP
do look
when lhn != n_all or lst != s_all { text T "the store did not hold its text again"  do bad }
say "a store of the repository's texts: ", n_all, " texts, each named by where its symbols stand, the same twice; one altered, not held\n"

; ==== 4. remainders ====
; an edited text: a held text with a line in 40 changed
text T "cc/stmt.b"  do lit_pp  take F1 from path PP
make F2 #F1 + #F1 / 4 + 64
ne = 0
nr = 1
ls0 = 0
walk q from 0 to #F1 + 1 {
  when q == #F1 or F1[q] == 10 {
    when q < #F1 or q > ls0 {
      when nr % 40 == 7 { text T "-- changed --"  walk j from 0 to #T { F2[ne + j] = T[j] }  ne += #T }
      else { walk j from ls0 to q { F2[ne + j - ls0] = F1[j] }  ne += q - ls0 }
      F2[ne] = 10
      ne += 1
    }
    nr += 1
    ls0 = q + 1
  }
}
text T "edited"  do wpath  give F2 ne to path PP
do sb0  text T "rem"  do arg_w  text T "st"  do arg_w  text T "edited"  do arg_w
text T "o.rem"  do wpath_o  do go
take F1 from path PO
; "N texts, each against the others: N came back whole"
v1 = 0  q = 0
walk { close when F1[q] < 48 or F1[q] > 57  v1 = v1 * 10 + F1[q] - 48  q += 1 }
text T "the others: "  do has
v2 = 0
when hs == 1 { q = fat + 12  walk { close when F1[q] < 48 or F1[q] > 57  v2 = v2 * 10 + F1[q] - 48  q += 1 } }
text T "came back whole: 1"  do has
when v1 != n_all or v2 != n_all or hs == 0 { say raw F1 #F1  text T "a text did not come back whole from its remainder"  do bad }
say "remainders: every text against all the others, made again from its remainder alone, whole and giving its name; "
say raw F1 #F1
; ==== 5. two nodes meeting ====
text STP "n1"  fa = 0  fb = 2 * nfl / 3  pe = 0  do put_range
text STP "n2"  fa = nfl / 3  fb = nfl  pe = 1  do put_range
; a text under a name it does not give, in n1: never given
text T "n1/0123456789abcdef.txt"  do wpath  text T "edited"  do wpath_q
take F1 from path PQ
give F1 #F1 to path PP
random F3 2
port = 20000 + ((F3[0] << 8) | F3[1]) % 20000
text STP "n1"  text F4 "n2"  mport = port  do meet_pair
text T "l.log"  do wpath  take F1 from path PP  do last_state  sa = xv
text T "r.log"  do wpath  take F1 from path PP  do last_state  sb2 = xv
when sa == 0 or sa != sb2 { text T "the two nodes did not reach one state"  do bad }
text T "l.log"  do wpath  take F1 from path PP
text T "not held: 0123456789abcdef.txt"  do has
when hs == 0 { text T "a text under a name it does not give was held"  do bad }
text T "n1/0123456789abcdef.txt"  do wpath  drop path PP
text STP "n1"  do look  l1 = lhn  s1 = lst
text STP "n2"  do look
when lhn != l1 or lst != s1 or s1 != sa or l1 != n_all + 1 { text T "the stores do not hold everything both held"  do bad }
text STP "n1"  text F4 "n2"  do same_dirs
when sm == 0 { text T "two stores in one state hold different texts"  do bad }
say "two nodes met: one state ", hex sa 16, ", each holding all ", l1, " texts, the same bytes; a text under another name not held, not given\n"

; ==== 6. one node listening, several arriving ====
text STP "m1"  fa = 0  fb = nfl / 3  pe = 0  do put_range
text STP "m2"  fa = nfl / 3  fb = 2 * nfl / 3  pe = 0  do put_range
text STP "m3"  fa = 2 * nfl / 3  fb = nfl  pe = 0  do put_range
do sb0  text T "node"  do arg_w  text T "m1"  do arg_w  text T "listen"  do arg_t  sv = port + 1  do sbn  do sbz  text T "3"  do arg_t
text T "l.log"  do wpath_o  do to_cm
make F2 0
give F2 0 to path PO
start lid from CM to path PO
do wait_listening
walk a from 0 to 4 {
  do sb0  text T "node"  do arg_w
  when a % 2 == 0 { text T "m2" } else { text T "m3" }
  do arg_w  text T "reach"  do arg_t  text T "127.0.0.1"  do arg_t  sv = port + 1  do sbn  do sbz
  text T "o.log"  do wpath_o  do go
}
wait lst for lid
text T "l.log"  do wpath  take F1 from path PP
text T "met:"  do count_in
when cnt != 4 { say raw F1 #F1  text T "the listener did not meet all four arrivals"  do bad }
text T "the meeting changed nothing: stops listening"  do has
when hs == 0 { text T "the listener did not stop when nothing changed"  do bad }
text STP "m1"  do look  l1 = lhn  s1 = lst
text STP "m2"  do look  l2 = lhn  s2 = lst
text STP "m3"  do look
when l1 != n_all or l2 != n_all or lhn != n_all or s1 != s2 or s2 != lst { text T "the stores do not hold everything"  do bad }
say "one node listening met four arrivals in turn, stopped when a meeting changed nothing; every store holds all ", n_all, " texts, in one state\n"

; ==== the work, gone ====
do sb0  do sbw  nsb -= 1  do to_pp
do clear_dir
when noq == 1 {
  say "every check passed except the machine itself: QEMU is not here (install qemu-system-x86 and run again)\n"
  end 1
}
say "B checked by itself: every check passed\n"
