; acts: what each act touches, so that a `do` need not put every held position back where it rests.
; For each act: the program's names it reads or writes (ACCB) and those it writes (WRB), as bits by name, counting
; everything the acts it does touch too. An act's own names (`local`) are its own and are left out.

whole ACCB u64      ; per act, nwd words: a bit per name it reads or writes
whole WRB u64       ; per act, nwd words: a bit per name it writes
whole CALLA u64     ; who does whom
whole CALLB u64

act ac_mark {  ; name ac_k is touched by act ac_i (written too if ac_w is 1)
  shares ac_i ac_k ac_w nwd
  when SYMB[SYO[ac_k]] != 37 and ac_k < 64 * nwd {
    ACCB[ac_i * nwd + (ac_k >> 6)] = ACCB[ac_i * nwd + (ac_k >> 6)] | (1 << (ac_k & 63))
    when ac_w == 1 { WRB[ac_i * nwd + (ac_k >> 6)] = WRB[ac_i * nwd + (ac_k >> 6)] | (1 << (ac_k & 63)) }
  }
}
act ac_whole {  ; whole ac_wh's base and length, touched (written too if ac_w is 1)
  shares ac_k ac_wh pc psym sym
  psym = ac_wh  pc = 64  do prefixed  ac_k = sym  do ac_mark
  psym = ac_wh  pc = 35  do prefixed  ac_k = sym  do ac_mark
}
act ac_base {  ; whole ac_wh's base, read
  shares ac_k ac_w ac_wh pc psym sym
  psym = ac_wh  pc = 64  do prefixed  ac_k = sym  ac_w = 0  do ac_mark
}

act ac_expr {  ; node ac_e, read
  shares ac_e ac_k ac_w ac_wh
  local e
  e = ac_e
  when NK[e] == 2 { ac_k = N1[e]  ac_w = 0  do ac_mark }
  else when NK[e] == 4 { ac_wh = N1[e]  do ac_base  ac_e = N4[e]  do ac_expr }
  else when NK[e] >= 5 and NK[e] <= 8 { ac_e = N2[e]  do ac_expr  ac_e = N3[e]  do ac_expr }
  else when NK[e] == 9 { ac_e = N2[e]  do ac_expr }
}

act ac_place {  ; place node ac_p: its argument's number, or the whole holding the path
  shares ac_e ac_p ac_wh
  when NK[ac_p] == 50 { ac_e = N2[ac_p]  do ac_expr } else { ac_wh = N1[ac_p]  do ac_base }
}

act ac_list {  ; every statement in list ac_l
  shares ac_e ac_i ac_k ac_l ac_p ac_w ac_wh ncalls nwd
  local l i s k items it t
  l = ac_l
  walk i from 0 to N2[l] {
    s = LP[N1[l] + i]
    k = NK[s]
    when k == 20 {
      t = N1[s]
      when NK[t] == 2 { ac_k = N1[t]  ac_w = 1  do ac_mark } else { ac_e = t  do ac_expr }
      ac_e = N3[s]  do ac_expr
    } else when k == 21 {
      ac_k = N1[s]  ac_w = 1  do ac_mark
      ac_e = N2[s]  do ac_expr
      ac_e = N3[s]  do ac_expr
      ac_l = N5[s]  do ac_list
    } else when k == 22 or k == 31 {
      ac_l = N5[s]  do ac_list
    } else when k == 23 {
      ac_e = N1[s]  do ac_expr
      ac_l = N2[s]  do ac_list
      ac_l = N3[s]  do ac_list
    } else when k == 26 or k == 28 {
      ac_wh = N1[s]  ac_w = 1  do ac_whole
      ac_p = N2[s]  do ac_place
    } else when k == 27 or k == 30 or k == 37 {
      ac_wh = N1[s]  ac_w = 1  do ac_whole
      ac_e = N2[s]  do ac_expr
    } else when k == 29 {
      ac_wh = N1[s]  ac_w = 1  do ac_whole
    } else when k == 32 or k == 33 {
      ac_k = N1[s]  ac_w = 1  do ac_mark
      ac_e = N2[s]  do ac_expr
      ac_e = N3[s]  do ac_expr
    } else when k == 34 {
      ac_wh = N1[s]  do ac_base
      ac_e = N2[s]  do ac_expr
      ac_e = N3[s]  do ac_expr
    } else when k == 35 {
      ac_wh = N1[s]  ac_w = 1  do ac_whole
      ac_e = N2[s]  do ac_expr
      ac_e = N3[s]  do ac_expr
    } else when k == 43 or k == 47 {
      ac_p = N2[s]  do ac_place
    } else when k == 44 {
      ac_k = N1[s]  ac_w = 1  do ac_mark
      ac_wh = N2[s]  ac_w = 0  do ac_whole
      when N5[s] == 1 { ac_p = N3[s]  do ac_place }
    } else when k == 45 {
      ac_k = N1[s]  ac_w = 1  do ac_mark
      ac_e = N2[s]  do ac_expr
    } else when k == 46 {
      ac_e = N2[s]  do ac_expr
    } else when k == 48 {
      ac_k = N1[s]  ac_w = 1  do ac_mark
      walk j from 0 to N2[N5[s]] { ac_e = LP[N1[N5[s]] + j]  do ac_expr }
    } else when k == 36 or k == 42 {
      ac_e = N2[s]  do ac_expr
    } else when k == 38 {
      ac_wh = N1[s]  do ac_base
      ac_e = N2[s]  do ac_expr
      ac_p = N3[s]  do ac_place
    } else when k == 39 {
      ac_wh = N1[s]  ac_w = 1  do ac_whole
      ac_wh = N2[s]  ac_w = 1  do ac_whole
    } else when k == 40 {
      items = N5[s]
      walk j2 from 0 to N2[items] {
        it = LP[N1[items] + j2]
        when NK[it] == 61 { ac_wh = N1[it]  do ac_base  ac_e = N2[it]  do ac_expr }
        else when NK[it] != 60 { ac_e = N2[it]  do ac_expr }
      }
    } else when k == 41 {
      when ACTOF[N1[s]] != 0 { CALLA[ncalls] = ac_i  CALLB[ncalls] = ACTOF[N1[s]] - 1  ncalls += 1 }
    } else when k == 49 {
      ; code another language made: it may read and write anything
      ac_e = N2[s]  do ac_expr
      walk q from 0 to nwd { ACCB[ac_i * nwd + q] = 0xffffffffffffffff  WRB[ac_i * nwd + q] = 0xffffffffffffffff }
    }
  }
}

act acts_touch {  ; ACCB, WRB for every act, closed over who does whom
  shares ac_i ac_l nacts ncalls nsym nwd
  local i changed c a b w na nw
  nwd = nsym / 64 + 1
  make ACCB nacts * nwd + 1
  make WRB nacts * nwd + 1
  make CALLA 1 << 20
  make CALLB 1 << 20
  ncalls = 0
  walk i from 0 to nacts { ac_i = i  ac_l = ACTBODY[i]  do ac_list }
  walk {
    changed = 0
    walk c from 0 to ncalls {
      a = CALLA[c]
      b = CALLB[c]
      walk w from 0 to nwd {
        na = ACCB[a * nwd + w] | ACCB[b * nwd + w]
        nw = WRB[a * nwd + w] | WRB[b * nwd + w]
        when na != ACCB[a * nwd + w] or nw != WRB[a * nwd + w] { ACCB[a * nwd + w] = na  WRB[a * nwd + w] = nw  changed = 1 }
      }
    }
    close when changed == 0
  }
}

act touches {  ; tch: whether act tc_a reads or writes name tc_k (tc_w 1: writes)
  shares nwd tc_a tc_k tc_w tch
  tch = 0
  when SYMB[SYO[tc_k]] == 37 { tch = 0 } else when tc_k >= 64 * nwd { tch = 0 } else {
    when tc_w == 1 { tch = (WRB[tc_a * nwd + (tc_k >> 6)] >> (tc_k & 63)) & 1 }
    else { tch = (ACCB[tc_a * nwd + (tc_k >> 6)] >> (tc_k & 63)) & 1 }
  }
}
