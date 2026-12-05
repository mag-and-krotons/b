; parse: the program's tokens into nodes (and constants folded, merge written out), in B.
;
; A node: its kind (NK) and up to five fields (N1 .. N5), and its line.
;   values:  1 number (N1 value)  2 position (N1 name)  3 args  4 at (N1 whole, N2 width, N3 scale, N4 index)
;            5 bin (N1 sign, N2 a, N3 b)  6 cmp (N1 sign, N2 a, N3 b)  7 and  8 or (N2 a, N3 b)  9 not (N2 a)
;   acts:    20 set (N1 target, N2 = += -=, N3 value)  21 walk (N1 name, N2 from, N3 to, N4 by, N5 body)
;            22 walk without a position (N5 body)  23 when (N1 condition, N2 body, N3 else)  24 close  25 next
;            26 take (N1 whole, N2 place)  27 name (N1 whole, N2 argument)  28 list (N1 whole, N2 place)
;            29 text (N1 whole, N2 text)  30 random (N1 whole, N2 count)  31 several (N5 list)
;            32 reach (N1 name, N2 ip, N3 port)  33 listen (N1 name, N2 port, N3 seconds)
;            34 pass (N1 whole, N2 count, N3 stream)  35 hear (the same)  36 part (N2 stream)
;            37 make (N1 whole, N2 count)  38 give (N1 whole, N2 count, N3 place, N4 0 / 1 secret / 2 runnable)
;            39 swap (N1, N2)  40 say (N5 items)  41 do (N1 act)  42 end (N2 status)
;            43 drop (N2 place)  44 run (N1 name, N2 whole, N3 place, N4 1 run / 0 start, N5 1 if a place)
;            45 wait (N1 name, N2 program)  46 pause (N2 milliseconds)  47 dir (N2 place)
;            48 sys (N1 name, N5 the number and arguments: a list)
;   places:  50 arg (N2 number)  51 path (N1 whole)
;   items:   60 text (N1 text)  61 raw (N1 whole, N2 count)  62 a number (N2)  63 hex (N2 value, N3 width)
;   70 a list (N1 where it begins in LP, N2 how many)
; Signs: + 1  - 2  * 3  / 4  % 5  & 6  | 7  ^ 8  << 9  >> 10  >>> 11  == 21  != 22  < 23  <= 24  > 25  >= 26
;        = 30  += 31  -= 32  ~ 40  ( 41  ) 42  [ 43  ] 44  { 45  } 46  , 47  . 48  # 49

whole NK u8
whole N1 u64
whole N2 u64
whole N3 u64
whole N4 u64
whole N5 u64
whole NLN u64
whole LP u64        ; lists' items
whole LSTK u64      ; items of lists being made
whole WW u8         ; per name: the width of the whole so named (0: not a whole)
whole ACTSYM u64    ; the acts, in the order they are first named: name, body, own names (in ALP)
whole ACTBODY u64
whole ACTLS u64
whole ACTLN u64
whole ACTOF u64     ; per name: 1 + its act (0: not an act)
whole ALP u64
whole LOCMARK u64   ; per name: 1 + the act it is its own in
whole SHMARK u64    ; per name: 1 + the act that shares it
whole OWNR u64      ; per own name: 1 + the act that reads it (and on which line), 1 + the act that writes it
whole OWNRL u64
whole OWNW u64
whole OWNF u64      ; per own name: 1 + the act that reads it before anything writes it there (and the line)
whole OWNFL u64

act perr {
  shares tp
  say "line ", TLINE[tp], ": cannot read the program here\n"
  end 1
}

act nd {  ; rn: a node of kind kk with fields f1 .. f5, line fl
  shares f1 f2 f3 f4 f5 fl kk nn rn
  rn = nn
  NK[rn] = kk
  N1[rn] = f1
  N2[rn] = f2
  N3[rn] = f3
  N4[rn] = f4
  N5[rn] = f5
  NLN[rn] = fl
  nn += 1
  f1 = 0  f2 = 0  f3 = 0  f4 = 0  f5 = 0
}

act lpush {
  shares lsp rn
  LSTK[lsp] = rn  lsp += 1
}
act lend {  ; rn: a list of LSTK[lfrom .. lsp)
  shares f1 f2 fl kk lfrom lsp nlp
  local s0 n0
  s0 = nlp
  n0 = lsp - lfrom
  walk j from 0 to n0 { LP[nlp + j] = LSTK[lfrom + j] }
  nlp += n0
  lsp = lfrom
  kk = 70  f1 = s0  f2 = n0  fl = 0
  do nd
}

act exp_op {  ; the sign `want` must come here
  shares tp want
  when TK[tp] != 5 or TV[tp] != want { do perr }
  tp += 1
}
act exp_kw {
  shares tp want
  when TK[tp] != 4 or TV[tp] != want { do perr }
  tp += 1
}
act take_name {
  shares sym tp
  when TK[tp] != 3 { do perr }
  sym = TV[tp]
  tp += 1
}
act take_whole {
  shares sym tp
  do take_name
  when WW[sym] == 0 { say "line ", TLINE[tp - 1], ": no whole so named\n"  end 1 }
}

act vname {         ; sym: in an act, the act's own name for sym (its own from its first use), unless the act shares it
  shares curact ibn sym nalp
  when curact > 0 and SHMARK[sym] != curact {
    orig = sym
    a0 = ACTSYM[curact - 1]
    IB[0] = 37
    walk j from 0 to SYL[a0] { IB[1 + j] = SYMB[SYO[a0] + j] }
    q0 = 1 + SYL[a0]
    IB[q0] = 46
    walk j from 0 to SYL[orig] { IB[q0 + 1 + j] = SYMB[SYO[orig] + j] }
    ibn = q0 + 1 + SYL[orig]
    do intern
    when LOCMARK[orig] != curact {
      LOCMARK[orig] = curact
      ALP[nalp] = sym
      nalp += 1
      ACTLN[curact - 1] += 1
    }
  }
}

; ---- the program ----
act p_program {
  shares lfrom lsp rn tp
  local from0
  from0 = lsp
  walk {
    close when TK[tp] == 6
    do p_stmt
    when rn != 0 { do lpush }
  }
  lfrom = from0
  do lend
}

act p_block {
  shares lfrom lsp rn tp want
  local from0
  want = 45  do exp_op
  from0 = lsp
  walk {
    close when TK[tp] == 5 and TV[tp] == 46
    when TK[tp] == 6 { do perr }
    do p_stmt
    when rn != 0 { do lpush }
  }
  want = 46  do exp_op
  lfrom = from0
  do lend
}

act p_place {  ; rn: arg E or path P
  shares f1 f2 fl kk rn sym tp want
  local e0
  when TK[tp] == 4 and TV[tp] == 23 {
    tp += 1
    do take_whole
    kk = 51  f1 = sym  fl = 0  do nd
  } else {
    want = 18  do exp_kw
    do p_expr
    e0 = rn
    kk = 50  f2 = e0  fl = 0  do nd
  }
}

act p_stmt {
  shares curact f1 f2 f3 f4 f5 fl ix_w kk lfrom lsp me mg_a mg_b mg_d mg_line mo mt mvs nacts nalp pc psym rn sym tp want
  local line k w a b c v body other from0 ln0 step tw
  line = TLINE[tp]
  rn = 0
  when TK[tp] == 4 {
    k = TV[tp]
    tp += 1
    when k == 0 {                                       ; whole NAME u8|u16|u32|u64
      do take_name  w = sym
      do take_name
      v = 0
      when SYL[sym] == 2 and SYMB[SYO[sym]] == 117 and SYMB[SYO[sym] + 1] == 56 { v = 1 }
      when SYL[sym] == 3 and SYMB[SYO[sym]] == 117 {
        a = SYMB[SYO[sym] + 1]  b = SYMB[SYO[sym] + 2]
        when a == 49 and b == 54 { v = 2 }
        when a == 51 and b == 50 { v = 4 }
        when a == 54 and b == 52 { v = 8 }
      }
      when v == 0 { say "line ", line, ": a whole holds u8, u16, u32 or u64\n"  end 1 }
      when WW[w] != 0 { say "line ", line, ": a whole named twice\n"  end 1 }
      WW[w] = v
      rn = 0
    } else when k == 1 {                                ; act NAME { }
      do take_name  w = sym
      when curact > 0 { say "line ", line, ": an act inside an act\n"  end 1 }
      when ACTOF[w] != 0 { when ACTBODY[ACTOF[w] - 1] != 0 { say "line ", line, ": an act named twice\n"  end 1 } }
      when ACTOF[w] == 0 {
        ACTSYM[nacts] = w
        ACTLS[nacts] = nalp
        ACTLN[nacts] = 0
        nacts += 1
        ACTOF[w] = nacts
      }
      curact = ACTOF[w]
      ACTLS[curact - 1] = nalp
      ACTLN[curact - 1] = 0
      do p_block
      ACTBODY[ACTOF[w] - 1] = rn
      walk jo from ACTLS[curact - 1] to ACTLS[curact - 1] + ACTLN[curact - 1] {
        so = ALP[jo]
        when OWNR[so] == curact and OWNW[so] != curact {
          say "line ", OWNRL[so], ": an act reads a name it never writes: it is the act's own and has no value (share it if it is the program's)\n"
          end 1
        }
        when OWNF[so] == curact and OWNW[so] == curact {
          say "line ", OWNFL[so], ": an act reads a name before it writes it: it is the act's own, so the first reading finds no value (share it if it is the program's)\n"
          end 1
        }
      }
      curact = 0
      rn = 0
    } else when k == 38 {                               ; local NAME ...
      when curact == 0 { say "line ", line, ": local names belong to an act\n"  end 1 }
      walk {
        close when TK[tp] != 3 or TLINE[tp] != line
        do take_name
        do vname
      }
      rn = 0
    } else when k == 40 {                               ; shares NAME ...
      when curact == 0 { say "line ", line, ": an act shares names; the program's are the program's already\n"  end 1 }
      walk {
        close when TK[tp] != 3 or TLINE[tp] != line
        do take_name
        when LOCMARK[sym] == curact { say "line ", line, ": a name is used as the act's own before it is shared\n"  end 1 }
        SHMARK[sym] = curact
      }
      rn = 0
    } else when k == 2 {                                ; walk
      when TK[tp] == 5 and TV[tp] == 45 {
        do p_block  body = rn
        kk = 22  f5 = body  fl = line  do nd
      } else {
        do take_name  do vname  v = sym
        when curact > 0 { OWNW[sym] = curact }
        want = 3  do exp_kw
        do p_expr  a = rn
        want = 4  do exp_kw
        do p_expr  b = rn
        step = 1
        when TK[tp] == 4 and TV[tp] == 5 {
          tp += 1
          when TK[tp] != 2 { do perr }
          step = TV[tp]
          tp += 1
          when step < 1 { say "line ", line, ": a walk only adds\n"  end 1 }
        }
        do p_block  body = rn
        kk = 21  f1 = v  f2 = a  f3 = b  f4 = step  f5 = body  fl = line  do nd
      }
    } else when k == 6 {                                ; when
      do p_expr  c = rn
      do p_block  body = rn
      other = 0
      when TK[tp] == 4 and TV[tp] == 7 {
        tp += 1
        when TK[tp] == 4 and TV[tp] == 6 {
          do p_stmt
          from0 = lsp
          do lpush
          lfrom = from0
          do lend
          other = rn
        } else {
          do p_block  other = rn
        }
      }
      when other == 0 { lfrom = lsp  do lend  other = rn }
      kk = 23  f1 = c  f2 = body  f3 = other  fl = line  do nd
    } else when k == 8 or k == 9 {                      ; close, next
      when TK[tp] == 4 and TV[tp] == 6 {
        tp += 1
        do p_expr  c = rn
        kk = 16 + k  fl = line  do nd
        from0 = lsp
        do lpush
        lfrom = from0
        do lend
        body = rn
        lfrom = lsp  do lend  other = rn
        kk = 23  f1 = c  f2 = body  f3 = other  fl = line  do nd
      } else {
        kk = 16 + k  fl = line  do nd
      }
    } else when k == 10 or k == 25 {                    ; take, list
      do take_whole  w = sym
      want = 3  do exp_kw
      do p_place  a = rn
      when k == 10 { kk = 26 } else { kk = 28 }
      f1 = w  f2 = a  fl = line  do nd
    } else when k == 47 {                               ; view W from E for N: W's base and length set
      do take_whole  w = sym
      want = 3  do exp_kw
      do p_expr  a = rn
      want = 32  do exp_kw
      do p_expr  b = rn
      mg_line = line
      from0 = lsp
      psym = w  pc = 64  do prefixed  mvs = sym  do mvar  mt = rn  me = a  mo = 30  do mset  do lpush
      psym = w  pc = 35  do prefixed  mvs = sym  do mvar  mt = rn  me = b  mo = 30  do mset  do lpush
      lfrom = from0  do lend
      kk = 31  f5 = rn  fl = line  do nd
    } else when k == 48 {                               ; sys NAME N, A, ...
      do take_name  do vname  v = sym
      from0 = lsp
      do p_expr  do lpush
      walk {
        close when TK[tp] != 5 or TV[tp] != 47
        tp += 1
        do p_expr  do lpush
      }
      when lsp - from0 > 7 { say "line ", line, ": a call to the system takes at most 6 arguments\n"  end 1 }
      lfrom = from0  do lend
      when curact > 0 { OWNW[v] = curact }
      kk = 48  f1 = v  f5 = rn  fl = line  do nd
    } else when k == 41 or k == 46 {                    ; drop, dir
      do p_place  a = rn
      when k == 41 { kk = 43 } else { kk = 47 }
      f1 = 0  f2 = a  fl = line  do nd
    } else when k == 42 or k == 43 {                    ; run, start NAME from W [to PLACE]
      do take_name  do vname  v = sym
      when curact > 0 { OWNW[sym] = curact }
      want = 3  do exp_kw
      do take_whole  w = sym
      a = 0
      hp = 0
      when TK[tp] == 4 and TV[tp] == 4 {
        tp += 1
        do p_place  a = rn
        hp = 1
      }
      kk = 44  f1 = v  f2 = w  f3 = a  f5 = hp  fl = line
      when k == 42 { f4 = 1 }
      do nd
    } else when k == 44 {                               ; wait NAME for E
      do take_name  do vname  v = sym
      when curact > 0 { OWNW[sym] = curact }
      want = 32  do exp_kw
      do p_expr  a = rn
      kk = 45  f1 = v  f2 = a  fl = line  do nd
    } else when k == 45 {                               ; pause E
      do p_expr  a = rn
      kk = 46  f2 = a  fl = line  do nd
    } else when k == 26 {                               ; name
      do take_whole  w = sym
      want = 3  do exp_kw
      want = 18  do exp_kw
      do p_expr  a = rn
      kk = 27  f1 = w  f2 = a  fl = line  do nd
    } else when k == 36 {                               ; text
      do take_whole  w = sym
      when WW[w] != 1 { say "line ", line, ": text needs a whole of u8\n"  end 1 }
      when TK[tp] != 1 { do perr }
      a = TV[tp]
      tp += 1
      kk = 29  f1 = w  f2 = a  fl = line  do nd
    } else when k == 27 or k == 11 {                    ; random, make
      do take_whole  w = sym
      do p_expr  a = rn
      when k == 27 { kk = 30 } else { kk = 37 }
      f1 = w  f2 = a  fl = line  do nd
    } else when k == 28 {                               ; merge D A B
      do take_whole  mg_d = sym
      do take_whole  mg_a = sym
      do take_whole  mg_b = sym
      when WW[mg_d] != 8 or WW[mg_a] != 8 or WW[mg_b] != 8 { say "line ", line, ": merge joins wholes of u64\n"  end 1 }
      mg_line = line
      do merge_of
    } else when k == 29 {                               ; meet
      do take_name  do vname  v = sym
      when curact > 0 { OWNW[sym] = curact }
      when TK[tp] == 4 and TV[tp] == 30 {
        tp += 1
        do p_expr  a = rn
        do p_expr  b = rn
        kk = 32  f1 = v  f2 = a  f3 = b  fl = line  do nd
      } else {
        want = 31  do exp_kw
        do p_expr  a = rn
        want = 32  do exp_kw
        do p_expr  b = rn
        kk = 33  f1 = v  f2 = a  f3 = b  fl = line  do nd
      }
    } else when k == 33 or k == 34 {                    ; pass, hear
      do take_whole  w = sym
      do p_expr  a = rn
      when k == 33 { want = 4 } else { want = 3 }
      do exp_kw
      do p_expr  b = rn
      when k == 33 { kk = 34 } else { kk = 35 }
      f1 = w  f2 = a  f3 = b  fl = line  do nd
    } else when k == 35 or k == 15 {                    ; part, end
      do p_expr  a = rn
      when k == 35 { kk = 36 } else { kk = 42 }
      f2 = a  fl = line  do nd
    } else when k == 12 {                               ; give
      do take_whole  w = sym
      do p_expr  a = rn
      want = 4  do exp_kw
      do p_place  b = rn
      c = 0
      when TK[tp] == 4 and TV[tp] == 24 { tp += 1  c = 1 }
      else when TK[tp] == 4 and TV[tp] == 39 { tp += 1  c = 2 }
      kk = 38  f1 = w  f2 = a  f3 = b  f4 = c  fl = line  do nd
    } else when k == 16 {                               ; swap
      do take_whole  a = sym
      do take_whole  b = sym
      when WW[a] != WW[b] { say "line ", line, ": the two wholes hold values of different widths\n"  end 1 }
      kk = 39  f1 = a  f2 = b  fl = line  do nd
    } else when k == 13 {                               ; say
      from0 = lsp
      do p_sayitem
      do lpush
      walk {
        close when not (TK[tp] == 5 and TV[tp] == 47)
        tp += 1
        do p_sayitem
        do lpush
      }
      lfrom = from0
      do lend
      body = rn
      kk = 40  f5 = body  fl = line  do nd
    } else when k == 14 {                               ; do
      do take_name
      kk = 41  f1 = sym  fl = line  do nd
    } else {
      say "line ", line, ": that cannot begin a statement\n"
      end 1
    }
  } else when TK[tp] == 3 {
    do take_name
    w = sym
    tw = 0
    when TK[tp] == 5 and (TV[tp] == 43 or TV[tp] == 48) {
      when WW[w] == 0 { say "line ", line, ": no whole so named\n"  end 1 }
      ix_w = w
      do p_indexed
      a = rn
    } else {
      sym = w
      do vname
      tw = sym
      kk = 2  f1 = sym  fl = 0  do nd
      a = rn
    }
    when TK[tp] != 5 or TV[tp] < 30 or TV[tp] > 32 { say "line ", line, ": expected =, += or -=\n"  end 1 }
    k = TV[tp]
    tp += 1
    ; += and -= read the name first; what is written is written once the value is read
    when tw != 0 and k != 30 and curact > 0 and SYMB[SYO[tw]] == 37 and OWNW[tw] != curact and OWNF[tw] != curact { OWNF[tw] = curact  OWNFL[tw] = line }
    when tw != 0 and k != 30 and curact > 0 and SYMB[SYO[tw]] == 37 and OWNR[tw] != curact { OWNR[tw] = curact  OWNRL[tw] = line }
    do p_expr  b = rn
    when tw != 0 and curact > 0 { OWNW[tw] = curact }
    kk = 20  f1 = a  f2 = k  f3 = b  fl = line  do nd
  } else {
    do perr
  }
}

act p_sayitem {
  shares f1 f2 f3 fl kk rn sym tp
  local e0 w0 wd
  when TK[tp] == 1 {
    e0 = TV[tp]
    tp += 1
    kk = 60  f1 = e0  fl = 0  do nd
  } else when TK[tp] == 4 and TV[tp] == 37 {
    tp += 1
    do take_whole  w0 = sym
    do p_expr  e0 = rn
    kk = 61  f1 = w0  f2 = e0  fl = 0  do nd
  } else when TK[tp] == 4 and TV[tp] == 17 {
    tp += 1
    do p_expr  e0 = rn
    wd = 16
    when TK[tp] == 2 { wd = TV[tp]  tp += 1 }
    when wd < 1 or wd > 16 { say "hex width is 1..16\n"  end 1 }
    kk = 63  f2 = e0  f3 = wd  fl = 0  do nd
  } else {
    do p_expr  e0 = rn
    kk = 62  f2 = e0  fl = 0  do nd
  }
}

act p_indexed {  ; rn: ix_w[E] or ix_w.N[E]
  shares f1 f2 f3 f4 fl ix_w kk rn tp want
  local w0 wd sc e0
  w0 = ix_w
  wd = WW[w0]
  sc = wd
  when TK[tp] == 5 and TV[tp] == 48 {
    tp += 1
    when TK[tp] != 2 { do perr }
    wd = TV[tp]
    tp += 1
    when wd != 1 and wd != 2 and wd != 4 and wd != 8 { say "width must be 1, 2, 4 or 8\n"  end 1 }
    sc = 1
  }
  want = 43  do exp_op
  do p_expr  e0 = rn
  want = 44  do exp_op
  kk = 4  f1 = w0  f2 = wd  f3 = sc  f4 = e0  fl = 0  do nd
}

; ---- values, loosest first ----
act p_expr { do e_or }

act e_or {
  shares f2 f3 fl kk rn tp
  local a b
  do e_and  a = rn
  walk {
    close when not (TK[tp] == 4 and TV[tp] == 20)
    tp += 1
    do e_and  b = rn
    kk = 8  f2 = a  f3 = b  fl = 0  do nd
    a = rn
  }
  rn = a
}

act e_and {
  shares f2 f3 fl kk rn tp
  local a b
  do e_not  a = rn
  walk {
    close when not (TK[tp] == 4 and TV[tp] == 19)
    tp += 1
    do e_not  b = rn
    kk = 7  f2 = a  f3 = b  fl = 0  do nd
    a = rn
  }
  rn = a
}

act e_not {
  shares f2 fl kk rn tp
  local a
  when TK[tp] == 4 and TV[tp] == 21 {
    tp += 1
    do e_not  a = rn
    kk = 9  f2 = a  fl = 0  do nd
  } else {
    do e_cmp
  }
}

act e_cmp {
  shares f1 f2 f3 fl kk rn tp
  local a b op
  do e_bits  a = rn
  when TK[tp] == 5 and TV[tp] >= 21 and TV[tp] <= 26 {
    op = TV[tp]
    tp += 1
    do e_bits  b = rn
    kk = 6  f1 = op  f2 = a  f3 = b  fl = 0  do nd
    a = rn
  }
  rn = a
}

act e_bits {
  shares f1 f2 f3 fl kk rn tp
  local a b op
  do e_shift  a = rn
  walk {
    close when not (TK[tp] == 5 and (TV[tp] == 7 or TV[tp] == 8 or TV[tp] == 6))
    op = TV[tp]
    tp += 1
    do e_shift  b = rn
    kk = 5  f1 = op  f2 = a  f3 = b  fl = 0  do nd
    do fold
    a = rn
  }
  rn = a
}

act e_shift {
  shares f1 f2 f3 fl kk rn tp
  local a b op
  do e_add  a = rn
  walk {
    close when not (TK[tp] == 5 and TV[tp] >= 9 and TV[tp] <= 11)
    op = TV[tp]
    tp += 1
    do e_add  b = rn
    kk = 5  f1 = op  f2 = a  f3 = b  fl = 0  do nd
    do fold
    a = rn
  }
  rn = a
}

act e_add {
  shares f1 f2 f3 fl kk rn tp
  local a b op
  do e_mul  a = rn
  walk {
    close when not (TK[tp] == 5 and (TV[tp] == 1 or TV[tp] == 2))
    op = TV[tp]
    tp += 1
    do e_mul  b = rn
    kk = 5  f1 = op  f2 = a  f3 = b  fl = 0  do nd
    do fold
    a = rn
  }
  rn = a
}

act e_mul {
  shares f1 f2 f3 fl kk rn tp
  local a b op
  do e_unary  a = rn
  walk {
    close when not (TK[tp] == 5 and TV[tp] >= 3 and TV[tp] <= 5)
    op = TV[tp]
    tp += 1
    do e_unary  b = rn
    kk = 5  f1 = op  f2 = a  f3 = b  fl = 0  do nd
    do fold
    a = rn
  }
  rn = a
}

act e_unary {
  shares f1 f2 f3 fl kk rn tp
  local a b
  when TK[tp] == 5 and TV[tp] == 40 {
    tp += 1
    do e_unary  a = rn
    kk = 1  f1 = 0xffffffffffffffff  fl = 0  do nd  b = rn
    kk = 5  f1 = 8  f2 = a  f3 = b  fl = 0  do nd
    do fold
  } else when TK[tp] == 5 and TV[tp] == 2 {
    tp += 1
    do e_unary  a = rn
    kk = 1  f1 = 0  fl = 0  do nd  b = rn
    kk = 5  f1 = 2  f2 = b  f3 = a  fl = 0  do nd
    do fold
  } else {
    do e_primary
  }
}

act e_primary {
  shares curact f1 fl ix_w kk pc psym rn sym tp want
  local a
  when TK[tp] == 2 {
    a = TV[tp]
    tp += 1
    kk = 1  f1 = a  fl = 0  do nd
  } else when TK[tp] == 5 and TV[tp] == 41 {
    tp += 1
    do p_expr
    a = rn
    want = 42  do exp_op
    rn = a
  } else when TK[tp] == 5 and TV[tp] == 49 {
    tp += 1
    do take_whole
    psym = sym  pc = 35  do prefixed
    kk = 2  f1 = sym  fl = 0  do nd
  } else when TK[tp] == 5 and TV[tp] == 50 {
    tp += 1
    do take_whole
    psym = sym  pc = 64  do prefixed
    kk = 2  f1 = sym  fl = 0  do nd
  } else when TK[tp] == 4 and TV[tp] == 22 {
    tp += 1
    kk = 3  fl = 0  do nd
  } else when TK[tp] == 3 {
    a = TV[tp]
    tp += 1
    when TK[tp] == 5 and (TV[tp] == 43 or (TV[tp] == 48 and WW[a] != 0)) {
      when WW[a] == 0 { say "line ", TLINE[tp], ": no whole so named\n"  end 1 }
      ix_w = a
      do p_indexed
    } else {
      sym = a
      do vname
      when curact > 0 and SYMB[SYO[sym]] == 37 and OWNR[sym] != curact { OWNR[sym] = curact  OWNRL[sym] = TLINE[tp - 1] }
      when curact > 0 and SYMB[SYO[sym]] == 37 and OWNW[sym] != curact and OWNF[sym] != curact { OWNF[sym] = curact  OWNFL[sym] = TLINE[tp - 1] }
      kk = 2  f1 = sym  fl = 0  do nd
    }
  } else {
    do perr
  }
}

act fold {  ; rn: node rn, a bin of two numbers made one number
  shares f1 fl kk rn
  local a b x op ok
  when NK[rn] == 5 and NK[N2[rn]] == 1 and NK[N3[rn]] == 1 {
    a = N1[N2[rn]]
    b = N1[N3[rn]]
    op = N1[rn]
    ok = 1
    when op == 1 { x = a + b } else when op == 2 { x = a - b } else when op == 3 { x = a * b }
    else when op == 6 { x = a & b } else when op == 7 { x = a | b } else when op == 8 { x = a ^ b }
    else when op == 9 { x = a << (b & 63) } else when op == 10 { x = a >> (b & 63) } else when op == 11 { x = a >>> (b & 63) }
    else when op == 4 { when b == 0 { ok = 0 } else { x = a / b } }
    else when op == 5 { when b == 0 { ok = 0 } else { x = a % b } }
    when ok == 1 { kk = 1  f1 = x  fl = 0  do nd }
  }
}

; ---- merge D A B, written out ----
act mvar {
  shares f1 fl kk mvs
  kk = 2  f1 = mvs  fl = 0  do nd
}
act mnum {
  shares f1 fl kk mvs
  kk = 1  f1 = mvs  fl = 0  do nd
}
act mat {  ; at(mw, mi_e): a whole of u64 at a position
  shares f1 f2 f3 f4 fl kk mie mw
  kk = 4  f1 = mw  f2 = 8  f3 = 8  f4 = mie  fl = 0  do nd
}
act mset {  ; set target mt, sign mo, value me
  shares f1 f2 f3 fl kk me mg_line mo mt
  kk = 20  f1 = mt  f2 = mo  f3 = me  fl = mg_line  do nd
}
act mcmp {
  shares f1 f2 f3 fl kk ma mb mo
  kk = 6  f1 = mo  f2 = ma  f3 = mb  fl = 0  do nd
}

act merge_of {
  shares f1 f2 f3 f5 fl kk lfrom lsp ma mb me mg_a mg_b mg_d mg_line mie mo mt mvs mw pc psym rn sym
  local vi vj vk vv la lb ld one zero t1 t2 c1 c2 c3 c4 ta1 ta2 tb1 tb2 aat bat afirst bfirst from0 l1 l2 l3 l4 w1 w2 w3 lp0 s1 s2 s3 s4 s5 s6
  text Z "_mi"  do intern_z  do vname  vi = sym
  text Z "_mj"  do intern_z  do vname  vj = sym
  text Z "_mk"  do intern_z  do vname  vk = sym
  text Z "_mv"  do intern_z  do vname  vv = sym
  psym = mg_a  pc = 35  do prefixed  la = sym
  psym = mg_b  pc = 35  do prefixed  lb = sym
  psym = mg_d  pc = 35  do prefixed  ld = sym
  ; take_a: v = A[i], i += 1
  mvs = vv  do mvar  mt = rn
  mvs = vi  do mvar  mie = rn  mw = mg_a  do mat  me = rn
  mo = 30  do mset  ta1 = rn
  mvs = vi  do mvar  mt = rn
  mvs = 1  do mnum  me = rn
  mo = 31  do mset  ta2 = rn
  ; take_b
  mvs = vv  do mvar  mt = rn
  mvs = vj  do mvar  mie = rn  mw = mg_b  do mat  me = rn
  mo = 30  do mset  tb1 = rn
  mvs = vj  do mvar  mt = rn
  mvs = 1  do mnum  me = rn
  mo = 31  do mset  tb2 = rn
  ; a_first = or(j >= #B, and(i < #A, A[i] < B[j]))
  mvs = vj  do mvar  ma = rn  mvs = lb  do mvar  mb = rn  mo = 26  do mcmp  c1 = rn
  mvs = vi  do mvar  ma = rn  mvs = la  do mvar  mb = rn  mo = 23  do mcmp  c2 = rn
  mvs = vi  do mvar  mie = rn  mw = mg_a  do mat  ma = rn
  mvs = vj  do mvar  mie = rn  mw = mg_b  do mat  mb = rn
  mo = 23  do mcmp  c3 = rn
  kk = 7  f2 = c2  f3 = c3  fl = 0  do nd  c4 = rn
  kk = 8  f2 = c1  f3 = c4  fl = 0  do nd  afirst = rn
  ; b_first = or(i >= #A, B[j] < A[i])
  mvs = vi  do mvar  ma = rn  mvs = la  do mvar  mb = rn  mo = 26  do mcmp  c1 = rn
  mvs = vj  do mvar  mie = rn  mw = mg_b  do mat  ma = rn
  mvs = vi  do mvar  mie = rn  mw = mg_a  do mat  mb = rn
  mo = 23  do mcmp  c2 = rn
  kk = 8  f2 = c1  f3 = c2  fl = 0  do nd  bfirst = rn
  ; the walk's three steps
  from0 = lsp
  ;   when i >= #A and j >= #B { close }
  mvs = vi  do mvar  ma = rn  mvs = la  do mvar  mb = rn  mo = 26  do mcmp  c1 = rn
  mvs = vj  do mvar  ma = rn  mvs = lb  do mvar  mb = rn  mo = 26  do mcmp  c2 = rn
  kk = 7  f2 = c1  f3 = c2  fl = 0  do nd  c3 = rn
  lp0 = lsp
  kk = 24  fl = mg_line  do nd  do lpush
  lfrom = lp0  do lend  l1 = rn
  lfrom = lsp  do lend  l2 = rn
  kk = 23  f1 = c3  f2 = l1  f3 = l2  fl = mg_line  do nd  s1 = rn
  ;   when a_first { take_a } else { when b_first { take_b } else { take_a, j += 1 } }
  lp0 = lsp
  rn = ta1  do lpush  rn = ta2  do lpush
  lfrom = lp0  do lend  l1 = rn
  lp0 = lsp
  rn = tb1  do lpush  rn = tb2  do lpush
  lfrom = lp0  do lend  l2 = rn
  mvs = vj  do mvar  mt = rn
  mvs = 1  do mnum  me = rn
  mo = 31  do mset  s2 = rn
  lp0 = lsp
  rn = ta1  do lpush  rn = ta2  do lpush  rn = s2  do lpush
  lfrom = lp0  do lend  l3 = rn
  kk = 23  f1 = bfirst  f2 = l2  f3 = l3  fl = mg_line  do nd  s3 = rn
  lp0 = lsp
  rn = s3  do lpush
  lfrom = lp0  do lend  l4 = rn
  kk = 23  f1 = afirst  f2 = l1  f3 = l4  fl = mg_line  do nd  s4 = rn
  ;   when k == 0 or D[k - 1] != v { D[k] = v  k += 1 }
  mvs = vk  do mvar  ma = rn  mvs = 0  do mnum  mb = rn  mo = 21  do mcmp  c1 = rn
  mvs = vk  do mvar  w1 = rn  mvs = 1  do mnum  w2 = rn
  kk = 5  f1 = 2  f2 = w1  f3 = w2  fl = 0  do nd  mie = rn
  mw = mg_d  do mat  ma = rn
  mvs = vv  do mvar  mb = rn
  mo = 22  do mcmp  c2 = rn
  kk = 8  f2 = c1  f3 = c2  fl = 0  do nd  c3 = rn
  mvs = vk  do mvar  mie = rn  mw = mg_d  do mat  mt = rn
  mvs = vv  do mvar  me = rn
  mo = 30  do mset  s5 = rn
  mvs = vk  do mvar  mt = rn
  mvs = 1  do mnum  me = rn
  mo = 31  do mset  s6 = rn
  lp0 = lsp
  rn = s5  do lpush  rn = s6  do lpush
  lfrom = lp0  do lend  l1 = rn
  lfrom = lsp  do lend  l2 = rn
  kk = 23  f1 = c3  f2 = l1  f3 = l2  fl = mg_line  do nd  s6 = rn
  ; the loop
  lp0 = lsp
  rn = s1  do lpush  rn = s4  do lpush  rn = s6  do lpush
  lfrom = lp0  do lend  l1 = rn
  kk = 22  f5 = l1  fl = mg_line  do nd  t1 = rn
  ; make D #A + #B, i = j = k = 0, the loop, #D = k
  mvs = la  do mvar  w1 = rn  mvs = lb  do mvar  w2 = rn
  kk = 5  f1 = 1  f2 = w1  f3 = w2  fl = 0  do nd  w3 = rn
  kk = 37  f1 = mg_d  f2 = w3  fl = mg_line  do nd  t2 = rn
  lp0 = lsp
  rn = t2  do lpush
  mvs = vi  do mvar  mt = rn  mvs = 0  do mnum  me = rn  mo = 30  do mset  do lpush
  mvs = vj  do mvar  mt = rn  mvs = 0  do mnum  me = rn  mo = 30  do mset  do lpush
  mvs = vk  do mvar  mt = rn  mvs = 0  do mnum  me = rn  mo = 30  do mset  do lpush
  rn = t1  do lpush
  mvs = ld  do mvar  mt = rn  mvs = vk  do mvar  me = rn  mo = 30  do mset  do lpush
  lfrom = lp0  do lend  l1 = rn
  kk = 31  f5 = l1  fl = mg_line  do nd
}
