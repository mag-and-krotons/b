; self: B checked by itself, with nothing but this repository and bin/b (run from the repository: bin/b tests/self.b
; self && ./self). Every program it checks, it builds with bin/b and runs itself; every file it compares, it reads.
;   1. B rebuilds itself: bin/b builds b.b, that builds b.b again: the same bytes, and they are bin/b.
;   2. The language: first.b (every act once), names.b (an act's names are its own), names_bad.b and names_early.b
;      (refused); B on Linux (under.b); the structure (band.b) as tests/band.expected says.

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

; ==== the work, gone ====
do sb0  do sbw  nsb -= 1  do to_pp
do clear_dir
say "B checked by itself: every check passed\n"
