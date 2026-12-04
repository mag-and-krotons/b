; self: B checked by itself, with nothing but this repository and bin/b (run from the repository: bin/b tests/self.b
; self && ./self). Every program it checks, it builds with bin/b and runs itself; every file it compares, it reads.
;   1. B rebuilds itself: bin/b builds b.b, that builds b.b again: the same bytes, and they are bin/b.
;   2. The language: first.b (every act once), names.b (an act's names are its own), names_bad.b and
;      names_early.b (refused); the
;      structure (band.b) as tests/band.expected says; a program run, its status and output read back.
;   3. A store made of this repository's own texts: each counted twice, the same bytes and name both times.
;   4. Every reading, 1 to 8: messages carried and read back exactly, alone, against one source, against several,
;      a source's own text edited.
;   5. Two B nodes meeting (127.0.0.1), each with its own new key and part of that store, one also holding a source
;      under a name its counts do not give (skipped, never given), the other a source the first knows almost entirely
;      (held as its remainder): one state, everything held by both, every text its original, no counts at rest. Woken,
;      a node gives every source exactly. Asked, it says where a query's parts stand, and what follows.
;   6. One node listening while three arrive in turn, stopping when a meeting changes nothing.
;   7. Three nodes closing through whom they know.
;   And C built by B: cb builds C programs (cb/tests), each printing what it must.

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
whole NMS u64       ; the store's names, ascending
whole HS u64        ; names held (to count them once)
whole STP u8        ; the store's directory as a path piece
whole DIG u8
whole F4 u8
whole FP u8         ; a path kept
whole FL u8         ; a listing kept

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
act sbx {  ; xv as 16 hex digits
  shares nsb xv
  walk j from 0 to 16 {
    d = (xv >> (60 - 4 * j)) & 15
    when d < 10 { SB[nsb + j] = 48 + d } else { SB[nsb + j] = 87 + d }
  }
  nsb += 16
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
act to_po {
  shares nsb
  make PO nsb + 1
  walk j from 0 to nsb { PO[j] = SB[j] }
  PO[nsb] = 0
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
act entry_name {  ; nv, nok: EN's entry ei as a 16-hex-digit name and a suffix ("NAME.x"), nok 0 if it is not one
  shares ei nok nv
  nok = 0
  nv = 0
  when ENL[ei] >= 18 and EN[ENO[ei] + 16] == 46 {
    nok = 1
    walk j from 0 to 16 {
      c = EN[ENO[ei] + j]
      when c >= 48 and c <= 57 { nv = (nv << 4) | (c - 48) }
      else when c >= 97 and c <= 102 { nv = (nv << 4) | (c - 87) }
      else { nok = 0 }
    }
  }
}
act held {  ; hn: how many sources the directory PP holds (NAME.cnt, NAME.txt or NAME.rm, each name once)
  shares ei es hn nen nok nv
  do lsdir
  make HS nen + 1
  hn = 0
  walk ei from 0 to nen {
    do entry_name
    ok = 0
    when nok == 1 {
      text T ".cnt"  do ends_t  ok = ok | es
      text T ".txt"  do ends_t  ok = ok | es
      text T ".rm"   do ends_t  ok = ok | es
    }
    when ok == 1 {
      seen = 0
      walk j from 0 to hn { when HS[j] == nv { seen = 1  close } }
      when seen == 0 { HS[hn] = nv  hn += 1 }
    }
  }
}
act count_suffix {  ; cs: how many entries of PP end with T
  shares cs ei es nen
  do lsdir
  cs = 0
  walk ei from 0 to nen { do ends_t  cs += es }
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
act copy_pq {  ; the file PP, copied to PQ
  take F1 from path PP
  give F1 #F1 to path PQ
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
act arg_pp {  ; an argument: the path PP
  shares nsb
  walk j from 0 to #PP - 1 { SB[nsb + j] = PP[j] }
  nsb += #PP - 1
  do sbz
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

; ---- the store's sources ----
act src_path {  ; PP: WK/store/<name xv>.<T>
  shares nsb xv
  do sb0  do sbw
  text F3 "store/"  walk j from 0 to #F3 { SB[nsb + j] = F3[j] }  nsb += #F3
  do sbx
  SB[nsb] = 46
  nsb += 1
  do sbt  do to_pp
}
act in_dir_path {  ; PQ: WK/<T2, in STP>/<name xv>.<T>
  shares nsb xv
  do sb0  do sbw
  walk j from 0 to #STP { SB[nsb + j] = STP[j] }
  nsb += #STP
  SB[nsb] = 47
  nsb += 1
  do sbx
  SB[nsb] = 46
  nsb += 1
  do sbt  do to_pq
}
act fill {  ; the store's sources fa .. fb (from 1, as sed -n fa,fbp) copied, text and counts, into WK/<STP>
  shares fa fb nnames nsb xv
  do sb0  do sbw
  walk j from 0 to #STP { SB[nsb + j] = STP[j] }
  nsb += #STP
  do to_pp
  dir path PP
  walk i from fa - 1 to fb {
    when i < nnames {
      xv = NMS[i]
      text T "cnt"  do src_path  do in_dir_path  do copy_pq
      text T "txt"  do src_path  do in_dir_path  do copy_pq
    }
  }
}
act held_args {  ; the store's sources ha .. hb as arguments: each one's counts and text; or, ha 0, the empty source
  shares ha hb nsb xv
  when ha == 0 {
    text T "empty.cnt"  do arg_w
    text T "empty"  do arg_w
  } else {
    walk i from ha - 1 to hb {
      xv = NMS[i]
      text T "cnt"  do src_path  do arg_pp
      text T "txt"  do src_path  do arg_pp
    }
  }
}
act line_of {  ; ln: the line of F1 that begins with T (1 from the first; 0 if none)
  shares fat ffrom ln
  ln = 0
  ffrom = 0
  walk {
    do find
    close when fat >= #F1
    when fat == 0 or F1[fat - 1] == 10 { close }
    ffrom = fat + 1
  }
  when fat < #F1 {
    ln = 1
    walk j from 0 to fat { when F1[j] == 10 { ln += 1 } }
  }
}
act name12 {  ; T: the first 12 hex digits of xv
  shares xv
  make T 12
  walk j from 0 to 12 {
    d = (xv >> (60 - 4 * j)) & 15
    when d < 10 { T[j] = 48 + d } else { T[j] = 87 + d }
  }
}
act count_file {  ; xv: the name count gives the file PP, its counts written to WK/T
  shares nsb st xv
  make F4 #T
  walk j from 0 to #T { F4[j] = T[j] }
  do sb0
  text T "count"  do arg_w
  do arg_pp
  make T #F4
  walk j from 0 to #F4 { T[j] = F4[j] }
  do arg_w
  text T "o.name"  do wpath_o
  do go
  when st != 0 { text T "count failed"  do bad }
  take F1 from path PO
  xv = 0
  walk j from 0 to 16 {
    c = F1[j]
    when c >= 97 { xv = (xv << 4) | (c - 87) } else { xv = (xv << 4) | (c - 48) }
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
say "the language: every act once as it must be (a program run, its status and output read back); an act's names are its own; a late share, and an own name read before it is written, refused\n"
text T "tests/band"  do build
do sb0  text T "band"  do arg_w  text T "band.out"  do wpath_o  do go
text T "band.out"  do wpath  text T "tests/band.expected"  do lit_pq  do same_pq
when sm == 0 { text T "band.b: the structure does not close as it must"  do bad }
text T "tests/under"  do build
do sb0  text T "under"  do arg_w  text T "under.out"  do wpath_o  do go
text T "under.out"  do wpath  text T "tests/under.expected"  do lit_pq  do same_pq
when sm == 0 { text T "under.b: B on Linux (sys, @, view) not as it must be"  do bad }
say "B on Linux: a call to the system, a whole's address, a view of any memory, as tests/under.expected says\n"
say "the structure: the band and the twist home at 12, a steady walk back at 12, a walk and its half-lap echo cancel\n"

; ==== C built by B: cb, then C programs it builds, each as it must print ====
do sb0  text T "bin/b"  do arg_t  text T "cb.b"  do arg_t  text T "cb"  do arg_w
text T "o.cb"  do wpath_o  do go
when st != 0 { text T "cb did not build"  do bad }
walk ct from 0 to 2 {
  do sb0  text T "cb"  do arg_w  text T "cb"  do arg_t
  when ct == 0 { text T "cb/tests/basics.c" } else { text T "cb/tests/doubles.c" }
  do arg_t  text T "-o"  do arg_t  text T "ctest"  do arg_w
  text T "o.ct"  do wpath_o  do go
  when st != 0 { text T "cb did not build a C test"  do bad }
  do sb0  text T "ctest"  do arg_w
  text T "ctest.out"  do wpath_o  do go
  ; what it printed, and how it ended, against what it must
  take F1 from path PO
  do sb0
  walk j from 0 to #F1 { SB[j] = F1[j] }
  nsb = #F1
  text T "exit "  do sbt  sv = st  do sbn  SB[nsb] = 10  nsb += 1
  make F2 nsb
  walk j from 0 to nsb { F2[j] = SB[j] }
  give F2 #F2 to path PO
  text T "ctest.out"  do wpath
  when ct == 0 { text T "cb/tests/basics.expected" } else { text T "cb/tests/doubles.expected" }
  do lit_pq  do same_pq
  when sm == 0 { text T "a C program cb built did not print what it must"  do bad }
}
say "C built by B: cb (C front, B's compiler for the library, B's assembler) builds cb/tests/basics.c and doubles.c, each as it must print\n"

; ==== 3. a store of this repository's own texts ====
text T "count"  do build
text T "send"  do build  text T "receive"  do build  text T "ssend"  do build  text T "sreceive"  do build
text T "send2"  do build  text T "receive2"  do build  text T "send3"  do build  text T "receive3"  do build
text T "send4"  do build  text T "receive4"  do build  text T "send5"  do build  text T "receive5"  do build
text T "send6"  do build  text T "receive6"  do build  text T "send7"  do build  text T "receive7"  do build
text T "send8"  do build  text T "receive8"  do build  text T "meet"  do build
text T "store"  do wpath  dir path PP
make NMS 4096
nnames = 0
walk pass0 from 0 to 4 {
  when pass0 == 0 or pass0 == 2 { text STP "." } else when pass0 == 1 { text STP "cc" } else { text STP "bench" }
  make PP #STP + 1
  walk j from 0 to #STP { PP[j] = STP[j] }
  PP[#STP] = 0
  do lsdir
  make FL #EN
  walk j from 0 to #EN { FL[j] = EN[j] }
  make HS 3 * nen + 3
  walk ei from 0 to nen { HS[3 * ei] = ENO[ei]  HS[3 * ei + 1] = ENL[ei]  HS[3 * ei + 2] = END[ei] }
  n0 = nen
  walk e2 from 0 to n0 {
    ; the entries, kept apart: counting lists nothing, but reads into F1
    make EN #FL
    walk j from 0 to #FL { EN[j] = FL[j] }
    make ENO 1  make ENL 1  make END 1
    ENO[0] = HS[3 * e2]  ENL[0] = HS[3 * e2 + 1]  END[0] = HS[3 * e2 + 2]
    ei = 0
    when pass0 < 2 { text T ".b" } else { text T ".md" }
    do ends_t
    when es == 1 and END[0] == 0 {
      do sb0
      when pass0 == 1 or pass0 == 3 { walk j from 0 to #STP { SB[nsb + j] = STP[j] }  nsb += #STP  SB[nsb] = 47  nsb += 1 }
      do sbe
      do to_pp
      text T "a.cnt"  do count_file  na = xv
      text T "b.cnt"  do count_file  nb2 = xv
      when na != nb2 { text T "counting a text twice gave two names"  do bad }
      make FP #PP
      walk j from 0 to #PP { FP[j] = PP[j] }
      text T "a.cnt"  do wpath  text T "b.cnt"  do wpath_q  do same_pq
      when sm == 0 { text T "counting a text twice gave two counts"  do bad }
      have = 0
      walk j from 0 to nnames { when NMS[j] == na { have = 1  close } }
      when have == 0 {
        xv = na
        text T "a.cnt"  do wpath  text T "cnt"  do src_path  make PQ #PP  walk j from 0 to #PP { PQ[j] = PP[j] }
        text T "a.cnt"  do wpath  do copy_pq
        make PP #FP
        walk j from 0 to #FP { PP[j] = FP[j] }
        make F2 #PP
        walk j from 0 to #PP { F2[j] = PP[j] }
        text T "txt"  do src_path  make PQ #PP  walk j from 0 to #PP { PQ[j] = PP[j] }
        make PP #F2
        walk j from 0 to #F2 { PP[j] = F2[j] }
        do copy_pq
        NMS[nnames] = na
        nnames += 1
      }
    }
  }
}
walk ni from 1 to nnames {
  nj = ni
  walk { close when nj == 0  close when NMS[nj - 1] <= NMS[nj]  tv = NMS[nj]  NMS[nj] = NMS[nj - 1]  NMS[nj - 1] = tv  nj -= 1 }
}
say "a store of this repository's texts: ", nnames, " sources, each counted twice to the same bytes and name\n"

; ==== 4. every reading ====
make F1 0
text T "empty"  do wpath  give F1 0 to path PP
text T "empty.cnt"  do count_file
xv = NMS[0]  text T "txt"  do src_path
take F1 from path PP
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
random F1 20000
text T "rnd"  do wpath  give F1 20000 to path PP
ok = 0
walk mi from 0 to 4 {
  walk hi from 0 to 3 {
    when hi == 0 { ha = 0  hb = 0 } else when hi == 1 { ha = 1  hb = 1 } else { ha = 1  hb = 10 }
    ; the message, in PQ (kept in F4)
    when mi == 0 { xv = NMS[nnames - 1]  text T "txt"  do src_path  make F4 #PP  walk j from 0 to #PP { F4[j] = PP[j] } }
    when mi == 1 { text T "edited"  do wpath  make F4 #PP  walk j from 0 to #PP { F4[j] = PP[j] } }
    when mi == 2 { text T "rnd"  do wpath  make F4 #PP  walk j from 0 to #PP { F4[j] = PP[j] } }
    when mi == 3 { text T "empty"  do wpath  make F4 #PP  walk j from 0 to #PP { F4[j] = PP[j] } }
    walk r from 0 to 9 {
      do sb0
      when r == 0 {
        text T "send"  do arg_w
        when ha == 0 { text T "empty.cnt"  do arg_w } else { xv = NMS[0]  text T "cnt"  do src_path  do arg_pp }
        make PP #F4  walk j from 0 to #F4 { PP[j] = F4[j] }  do arg_pp
        text T "o.bm"  do arg_w
      } else when r == 1 {
        text T "ssend"  do arg_w
        make PP #F4  walk j from 0 to #F4 { PP[j] = F4[j] }  do arg_pp
        text T "o.bm"  do arg_w
        do held_args
      } else {
        text T "send"  do sbw  do sbt  sv = r  do sbn  do sbz
        make PP #F4  walk j from 0 to #F4 { PP[j] = F4[j] }  do arg_pp
        text T "o.bm"  do arg_w
        do held_args
      }
      text T "o.log"  do wpath_o  do go
      do sb0
      when r == 0 {
        text T "receive"  do arg_w
        when ha == 0 { text T "empty.cnt"  do arg_w } else { xv = NMS[0]  text T "cnt"  do src_path  do arg_pp }
        text T "o.bm"  do arg_w  text T "o.out"  do arg_w
      } else when r == 1 {
        text T "sreceive"  do arg_w  text T "o.bm"  do arg_w  text T "o.out"  do arg_w
        do held_args
      } else {
        text T "receive"  do sbw  do sbt  sv = r  do sbn  do sbz
        text T "o.bm"  do arg_w  text T "o.out"  do arg_w
        do held_args
      }
      text T "o.log"  do wpath_o  do go
      text T "o.out"  do wpath
      make PQ #F4  walk j from 0 to #F4 { PQ[j] = F4[j] }
      do same_pq
      when sm == 0 { say "  reading ", r, ", message ", mi, ", held ", hi, "\n"  text T "a reading did not read back its message"  do bad }
      ok += 1
    }
  }
}
say "every reading, 1 to 8: ", ok, " messages carried and read back exactly\n"

; ==== 5. two B nodes meeting ====
n = nnames
half = n / 2
more = half + 3
text STP "n1"  fa = 1  fb = more  do fill
text STP "n2"  fa = half  fb = n  do fill
xv = NMS[0]
text T "cnt"  do src_path  text T "n1/0123456789abcdef.cnt"  do wpath_q  do copy_pq
xv = NMS[0]
text T "txt"  do src_path  text T "n1/0123456789abcdef.txt"  do wpath_q  do copy_pq
text T "edited"  do wpath  text T "ref.cnt"  do count_file  ed = xv
text STP "n2"
text T "ref.cnt"  do wpath  text T "cnt"  do in_dir_path  do copy_pq
text T "edited"  do wpath  text T "txt"  do in_dir_path  do copy_pq
text STP "ref"  fa = 1  fb = n  do fill
xv = ed
text T "ref.cnt"  do wpath  text T "cnt"  do in_dir_path  do copy_pq
text T "edited"  do wpath  text T "txt"  do in_dir_path  do copy_pq

act meet_pair {  ; a node of WK/<la> listening at mport while one of WK/<lb> reaches it: l.log, r.log
  shares mport nsb st sv
  do sb0  text T "meet"  do arg_w
  make T #STP  walk j from 0 to #STP { T[j] = STP[j] }  do arg_w
  text T "listen"  do arg_t  sv = mport  do sbn  do sbz  text T "3"  do arg_t
  text T "l.log"  do wpath_o  do to_cm
  make F2 0
give F2 0 to path PO
start lid from CM to path PO
  do wait_listening
  do sb0  text T "meet"  do arg_w
  make T #F4  walk j from 0 to #F4 { T[j] = F4[j] }  do arg_w
  text T "reach"  do arg_t  text T "127.0.0.1"  do arg_t  sv = mport  do sbn  do sbz
  text T "r.log"  do wpath_o  do go
  wait lst for lid
}
text STP "n1"  text F4 "n2"  mport = port  do meet_pair
text T "l.log"  do wpath  take F1 from path PP  do last_state  sa = xv
text T "r.log"  do wpath  take F1 from path PP  do last_state  sb2 = xv
when sa == 0 or sa != sb2 { text T "the two nodes did not reach one state"  do bad }
text T "l.log"  do wpath  take F1 from path PP
text T "skipping 0123456789abcdef.cnt: its content does not match its name"  do has
when hs == 0 { text T "a source under another name was not skipped"  do bad }
xv = ed  do name12
make F2 #T  walk j from 0 to #T { F2[j] = T[j] }
do sb0  text T "holds "  do sbt  make T #F2  walk j from 0 to #F2 { T[j] = F2[j] }  do sbt  text T " as its remainder"  do sbt
make T nsb  walk j from 0 to nsb { T[j] = SB[j] }
do has
when hs == 0 { text T "a source known almost entirely was not held as its remainder"  do bad }
text T "r.log"  do wpath  take F1 from path PP
text T "\n  took "  do has
when hs == 1 { text T " known ("  do has }
when hs == 0 { text T "the node did not say what it knew of what it took"  do bad }
text STP "n1"
xv = ed
text T "rm"  do in_dir_path  make PP #PQ  walk j from 0 to #PQ { PP[j] = PQ[j] }
text STP "n1"  do sb0  do sbw  text T "n1"  do sbt  do to_pp  do lsdir
there_rm = 0  there_tx = 0
walk ei from 0 to nen {
  do entry_name
  when nok == 1 and nv == ed { text T ".rm"  do ends_t  there_rm += es  text T ".txt"  do ends_t  there_tx += es  text T ".cnt"  do ends_t  there_tx += es }
}
when there_rm != 1 or there_tx != 0 { text T "at rest, a source held as remainder kept its text"  do bad }
text T "n2"  do wpath  do lsdir
walk ei from 0 to nen { do entry_name  when nok == 1 and nv == 0x0123456789abcdef { text T "a source under another name was given"  do bad } }
text T "n1/0123456789abcdef.cnt"  do wpath  drop path PP
text T "n1/0123456789abcdef.txt"  do wpath  drop path PP
rms = 0
rmb = 0
rest = 0
walk di from 0 to 2 {
  when di == 0 { text STP "n1" } else { text STP "n2" }
  do sb0  do sbw  walk j from 0 to #STP { SB[nsb + j] = STP[j] }  nsb += #STP  do to_pp
  do held
  when hn != n + 1 { text T "a node does not hold every source"  do bad }
  do sb0  do sbw  walk j from 0 to #STP { SB[nsb + j] = STP[j] }  nsb += #STP  do to_pp
  do lsdir
  make FL #EN  walk j from 0 to #EN { FL[j] = EN[j] }
  make HS 3 * nen + 3
  walk ei from 0 to nen { HS[3 * ei] = ENO[ei]  HS[3 * ei + 1] = ENL[ei] }
  n0 = nen
  walk e2 from 0 to n0 {
    make EN #FL  walk j from 0 to #FL { EN[j] = FL[j] }
    make ENO 1  make ENL 1
    ENO[0] = HS[3 * e2]  ENL[0] = HS[3 * e2 + 1]
    ei = 0
    text T ".cnt"  do ends_t
    when es == 1 { text T "at rest, a node kept counts its texts give"  do bad }
    do entry_name
    when nok == 1 {
      text T ".txt"  do ends_t
      when es == 1 {
        xv = nv
        text T "txt"  do in_dir_path  make PP #PQ  walk j from 0 to #PQ { PP[j] = PQ[j] }
        make F3 #STP  walk j from 0 to #STP { F3[j] = STP[j] }
        text STP "ref"  text T "txt"  do in_dir_path
        make STP #F3  walk j from 0 to #F3 { STP[j] = F3[j] }
        do same_pq
        when sm == 0 { text T "a text a node holds differs from the original"  do bad }
        when di == 0 { rest += #F1 }
      }
      text T ".rm"  do ends_t
      when es == 1 {
        xv = nv
        text T "rm"  do in_dir_path
        take F1 from path PQ
        rms += 1
        rmb += #F1
        when di == 0 { rest += #F1 }
      }
    }
  }
}
full = 0
text T "ref"  do wpath  do lsdir
make FL #EN  walk j from 0 to #EN { FL[j] = EN[j] }
make HS 2 * nen + 2
walk ei from 0 to nen { HS[2 * ei] = ENO[ei]  HS[2 * ei + 1] = ENL[ei] }
n0 = nen
walk e2 from 0 to n0 {
  make EN #FL  walk j from 0 to #FL { EN[j] = FL[j] }
  make ENO 1  make ENL 1  ENO[0] = HS[2 * e2]  ENL[0] = HS[2 * e2 + 1]
  ei = 0
  do sb0  do sbw  text T "ref/"  do sbt  do sbe  do to_pp
  take F1 from path PP
  full += #F1
}
say "two B nodes met: one state ", hex sa 16, ", each holding all ", n + 1, " sources, every text its original; a source under another name skipped; "
say rms, " held as remainder (", rmb, " bytes); at rest a store of everything holds ", rest, " bytes, its texts and counts were ", full, "\n"

; woken from its texts and remainders, n1 gives everything to a node holding nothing
text T "n0"  do wpath  dir path PP
text STP "n1"  text F4 "n0"  mport = port + 3  do meet_pair
text T "r.log"  do wpath  take F1 from path PP  do last_state
when xv != sa { text T "woken from its remainders, the node is not in the same state"  do bad }
text T "n0"  do wpath  do held
when hn != n + 1 { text T "the woken node did not give every source"  do bad }
do sb0  text T "meet"  do arg_w  text T "n0"  do arg_w  text T "wake"  do arg_t  text T "o.log"  do wpath_o  do go
walk i from 0 to n {
  xv = NMS[i]
  walk sf from 0 to 2 {
    when sf == 0 { text T "cnt" } else { text T "txt" }
    make F3 #T  walk j from 0 to #T { F3[j] = T[j] }
    text STP "n0"  do in_dir_path  make PP #PQ  walk j from 0 to #PQ { PP[j] = PQ[j] }
    make T #F3  walk j from 0 to #F3 { T[j] = F3[j] }
    text STP "ref"  do in_dir_path
    do same_pq
    when sm == 0 { text T "a source, rebuilt from what was held, differs"  do bad }
  }
}
text T "n1"  do wpath  do lsdir
rested = 0
walk ei from 0 to nen { do entry_name  when nok == 1 and nv == ed { text T ".rm"  do ends_t  rested += es  text T ".txt"  do ends_t  rested -= es } }
when rested != 1 { text T "the woken node did not rest again"  do bad }
say "a node woken from its texts and remainders: the same state, every source given exactly (text and counts), at rest again\n"

; asking: two held lines, joined, stand as those lines; what follows is the held text; past a held text's end the answer
; passes to the held text agreeing longest; words held nowhere stand nowhere
act ask_n1 {  ; the query in F2 asked of n1: a.log, in F1
  shares nsb st
  text T "q"  do wpath  give F2 #F2 to path PP
  do sb0  text T "meet"  do arg_w  text T "n1"  do arg_w  text T "ask"  do arg_t  text T "q"  do arg_w
  text T "a.log"  do wpath_o  do go
  take F1 from path PO
}
text T "know.b"  do lit_pp  text T "kn.cnt"  do count_file  kn = xv
text T "know.b"  do lit_pp  take F1 from path PP  text T "act know_put {"  do line_of  kl = ln
text T "band.b"  do lit_pp  text T "bn.cnt"  do count_file  bn = xv
text T "band.b"  do lit_pp  take F1 from path PP  text T "act bhome {"  do line_of  bl = ln
make F3 #F1  walk j from 0 to #F1 { F3[j] = F1[j] }
text F2 "act know_put {act bhome {"
do ask_n1
text T "; 0 stand nowhere"  do has  ok1 = hs
xv = kn  do name12  make F4 #T  walk j from 0 to #T { F4[j] = T[j] }
do sb0  text T "\"act know_put {\"  14 symbols, in "  do sbt  make T #F4  walk j from 0 to #F4 { T[j] = F4[j] }  do sbt
text T " at line "  do sbt  sv = kl  do sbn  SB[nsb] = 10  nsb += 1
make T nsb  walk j from 0 to nsb { T[j] = SB[j] }  do has  ok1 = ok1 & hs
xv = bn  do name12  make F4 #T  walk j from 0 to #T { F4[j] = T[j] }
do sb0  text T "\"act bhome {\"  11 symbols, in "  do sbt  make T #F4  walk j from 0 to #F4 { T[j] = F4[j] }  do sbt
text T " at line "  do sbt  sv = bl  do sbn  SB[nsb] = 10  nsb += 1
make T nsb  walk j from 0 to nsb { T[j] = SB[j] }  do has  ok1 = ok1 & hs
when ok1 == 0 { say raw F1 #F1  text T "a query of two held lines did not stand as them"  do bad }
; what band.b holds after its line's first 11 symbols, and its next line
ln = 1
q0 = 0
walk j from 0 to #F3 { close when ln == bl  when F3[j] == 10 { ln += 1  q0 = j + 1 } }
q1 = q0
walk { close when F3[q1] == 10  q1 += 1 }
q2 = q1 + 1
walk { close when F3[q2] == 10  q2 += 1 }
make F4 q2 + 1 - (q0 + 11)
walk j from q0 + 11 to q2 + 1 { F4[j - q0 - 11] = F3[j] }
text T "what follows, from"  do has
same2 = 0
when hs == 1 {
  a0 = fat
  walk { close when F1[a0] == 10  a0 += 1 }
  a0 += 1
  when a0 + #F4 <= #F1 {
    same2 = 1
    walk j from 0 to #F4 { when F1[a0 + j] != F4[j] { same2 = 0  close } }
  }
}
when same2 == 0 { say raw F1 #F1  text T "what follows is not the held text after where the query ends"  do bad }
; a query ending where band.b ends
make F2 60
walk j from 0 to 60 { F2[j] = F3[#F3 - 60 + j] }
do ask_n1
text T "  what follows, from "  do has
passed = 0
when hs == 1 {
  a0 = fat + 21
  make F4 12
  walk j from 0 to 12 { F4[j] = F1[a0 + j] }
  xv = bn  do name12
  diff = 0
  walk j from 0 to 12 { when T[j] != F4[j] { diff = 1 } }
  b0 = a0
  walk { close when F1[b0] == 10  b0 += 1 }
  b0 += 1
  ffrom = b0  text T "\n  after "  do find
  e0 = fat
  walk { close when e0 <= b0 or F1[e0 - 1] != 10  e0 -= 1 }
  ; the source it names, in ref
  text T "ref"  do wpath  do lsdir
  src = 0
  walk ei from 0 to nen {
    m = 1
    walk j from 0 to 12 { when EN[ENO[ei] + j] != F4[j] { m = 0 } }
    text T ".txt"  do ends_t
    when m == 1 and es == 1 { src = ei + 1 }
  }
  when diff == 1 and src > 0 and e0 - b0 > 50 {
    ei = src - 1
    do sb0  do sbw  text T "ref/"  do sbt  do sbe  do to_pp
    make T e0 - b0
    walk j from b0 to e0 { T[j - b0] = F1[j] }
    take F1 from path PP
    do has
    passed = hs
  }
}
when passed == 0 { text T "what follows the end of a held text did not pass, verbatim, to another held text"  do bad }
text F2 "zebra quantum violin"
do ask_n1
text T "0 stand in what this node holds"  do has
when hs == 0 { text T "words held nowhere stood somewhere"  do bad }
text T "n1"  do wpath  text T ".cnt"  do count_suffix
when cs != 0 { text T "asked, the node did not rest"  do bad }
say "asking a node: a query of two held lines stands as those lines (know.b ", kl, ", band.b ", bl, "), what follows is band.b's own text; "
say "past band.b's end it passes to the held text that agrees longest; words held nowhere stand nowhere\n"

; ==== 6. one node listening, several arriving ====
third = n / 3
two = 2 * third
text STP "m1"  fa = 1  fb = third  do fill
text STP "m2"  fa = third  fb = two  do fill
text STP "m3"  fa = two  fb = n  do fill
do sb0  text T "meet"  do arg_w  text T "m1"  do arg_w  text T "listen"  do arg_t  sv = port + 1  do sbn  do sbz  text T "3"  do arg_t
text T "l.log"  do wpath_o  do to_cm
make F2 0
give F2 0 to path PO
start lid from CM to path PO
do wait_listening
walk a from 0 to 4 {
  do sb0  text T "meet"  do arg_w
  when a % 2 == 0 { text T "m2" } else { text T "m3" }
  do arg_w  text T "reach"  do arg_t  text T "127.0.0.1"  do arg_t  sv = port + 1  do sbn  do sbz
  text T "o.log"  do wpath_o  do go
}
wait lst for lid
text T "l.log"  do wpath  take F1 from path PP
text T "met @"  do count_in
when cnt != 4 { say raw F1 #F1  text T "the listener did not meet all four arrivals"  do bad }
text T "the meeting changed nothing: stops listening"  do has
when hs == 0 { text T "the listener did not stop when nothing changed"  do bad }
walk a from 0 to 3 {
  when a == 0 { text T "m1" } else when a == 1 { text T "m2" } else { text T "m3" }
  do wpath  do held
  when hn != n { text T "a node does not hold every source"  do bad }
}
say "one node listening met four arrivals in turn, stopped when a meeting changed nothing; every store holds all ", n, "\n"

; ==== 7. three nodes closing through whom they know ====
text STP "ky"  fa = 1  fb = third  do fill
text STP "kx"  fa = third  fb = two  do fill
text STP "kz"  fa = two  fb = n  do fill
py = port + 2
pz = port + 4
act listen_k {  ; the node WK/<T> listening at kp for ks seconds, reachable at 127.0.0.1:kp; its id in lid
  shares kp ks lid nsb sv
  do sb0  text F3 "meet"  make F4 #T  walk j from 0 to #T { F4[j] = T[j] }
  make T #F3  walk j from 0 to #F3 { T[j] = F3[j] }  do arg_w
  make T #F4  walk j from 0 to #F4 { T[j] = F4[j] }  do arg_w
  text T "listen"  do arg_t  sv = kp  do sbn  do sbz  sv = ks  do sbn  do sbz
  text T "127.0.0.1:"  do sbt  sv = kp  do sbn  do sbz
  do to_cm
  do sb0  do sbw  make T #F4  walk j from 0 to #F4 { T[j] = F4[j] }  do sbt  text T ".log"  do sbt  do to_po
  make F2 0
give F2 0 to path PO
start lid from CM to path PO
  do wait_listening
}
act reach_kx {  ; kx reaches kp
  shares kp nsb st sv
  do sb0  text T "meet"  do arg_w  text T "kx"  do arg_w  text T "reach"  do arg_t  text T "127.0.0.1"  do arg_t
  sv = kp  do sbn  do sbz
  text T "o.log"  do wpath_o  do go
}
text T "ky"  kp = py  ks = 2  do listen_k  do reach_kx  wait lst for lid
text T "kz"  kp = pz  ks = 2  do listen_k  do reach_kx  wait lst for lid
text T "ky"  kp = py  ks = 4  do listen_k  ly = lid
text T "kz"  kp = pz  ks = 4  do listen_k  lz = lid
do sb0  text T "meet"  do arg_w  text T "kx"  do arg_w  text T "known"  do arg_t
text T "k.log"  do wpath_o  do go
wait lst for ly
wait lst for lz
text T "k.log"  do wpath  take F1 from path PP
text T "a round changed nothing: what it knows has closed"  do has
when hs == 0 { say raw F1 #F1  text T "meeting those it knows did not close"  do bad }
walk a from 0 to 3 {
  when a == 0 { text T "kx" } else when a == 1 { text T "ky" } else { text T "kz" }
  do wpath  do held
  when hn != n { text T "a node does not hold every source"  do bad }
}
text T " rounds)"  do has
rounds = 0
when hs == 1 { q = fat  walk { close when q == 0 or F1[q - 1] == 40  q -= 1 }  walk j from q to fat { rounds = rounds * 10 + F1[j] - 48 } }
say "three nodes closed through whom they know: ", rounds, " rounds, every store holds all ", n, "\n"

; ==== the work, gone ====
do sb0  do sbw  nsb -= 1  do to_pp
do clear_dir
say "B checked by itself: every check passed\n"
