; stmt: the B assembly for every act of the language (registers per walk, statements, the system's
; acts, the runtime and the data), in B.

whole SAVR u64
whole SAVR2 u64     ; the registers an act keeps for whoever did it
whole TMPB u8       ; an act's body, while its beginning is written
whole AUS u64       ; per act: what its body uses directly, and what it writes
whole AUN u64
whole AWS u64
whole AWN u64
whole FREE0 u64

; ---- registers for a walk ----
act allocate {  ; the walk's set: from its uses [al_us, al_us + al_un) and the set around it [al_os, al_os + al_on)
  shares al_n al_on al_os al_s al_un al_us cmpr gn gname greg gs nens nvreg regmask sa sb
  local us un os on i j t better ms taken held nf pick k r wi wj ii ij
  us = al_us  un = al_un  os = al_os  on = al_on
  ; most used first; then those held around it; then by name
  walk i from 0 to un { ORDA[i] = us + i }
  walk i from 1 to un {
    j = i
    walk {
      close when j == 0
      wi = ORDA[j - 1]
      wj = ORDA[j]
      ; is wj before wi?
      better = 0
      when KUW[wj] > KUW[wi] { better = 1 }
      else when KUW[wj] == KUW[wi] {
        gs = os  gn = on
        gname = KUS[wj]  do get_in  ij = greg
        gname = KUS[wi]  do get_in  ii = greg
        when ij != 99 and ii == 99 { better = 1 }
        else when (ij != 99) == (ii != 99) {
          sa = KUS[wj]  sb = KUS[wi]  do symcmp
          when cmpr == 0 { better = 1 }
        }
      }
      close when better == 0
      t = ORDA[j]  ORDA[j] = ORDA[j - 1]  ORDA[j - 1] = t
      j -= 1
    }
  }
  pick = un
  when pick > nvreg { pick = nvreg }
  ms = nens
  taken = 0
  ; those held around it keep their register
  walk i from 0 to pick {
    gs = os  gn = on  gname = KUS[ORDA[i]]  do get_in
    when greg != 99 and ((taken >> greg) & 1) == 0 {
      ENS[nens] = KUS[ORDA[i]]  ENR[nens] = greg  nens += 1
      taken = taken | (1 << greg)
    }
  }
  held = 0
  walk i from os to os + on { held = held | (1 << ENR[i]) }
  ; the rest: registers neither taken nor held first
  nf = 0
  walk i from 0 to nvreg { r = VREG[i]  when ((taken >> r) & 1) == 0 and ((held >> r) & 1) == 0 { FREE0[nf] = r  nf += 1 } }
  walk i from 0 to nvreg { r = VREG[i]  when ((taken >> r) & 1) == 0 and ((held >> r) & 1) == 1 { FREE0[nf] = r  nf += 1 } }
  k = 0
  walk i from 0 to pick {
    gs = ms  gn = nens - ms  gname = KUS[ORDA[i]]  do get_in
    when greg == 99 and k < nf {
      ENS[nens] = KUS[ORDA[i]]  ENR[nens] = FREE0[k]  nens += 1
      taken = taken | (1 << FREE0[k])
      k += 1
    }
  }
  ; what is held around it and not needed here stays where it is
  walk i from os to os + on {
    gs = ms  gn = nens - ms  gname = ENS[i]  do get_in
    when greg == 99 and ((taken >> ENR[i]) & 1) == 0 {
      ENS[nens] = ENS[i]  ENR[nens] = ENR[i]  nens += 1
      taken = taken | (1 << ENR[i])
    }
  }
  regmask = regmask | taken
  al_s = ms
  al_n = nens - ms
}

act move {  ; from holding positions as [mv_ss, +mv_sn) does to as [mv_ds, +mv_dn) does
  shares er es gn gname greg gs mv_all mv_dn mv_drop mv_droplocal mv_ds mv_skip1 mv_skip2 mv_sn mv_ss mv_wn mv_ws star
  local i k r dirty
  walk i from mv_ss to mv_ss + mv_sn {
    k = ENS[i]  r = ENR[i]
    gs = mv_ds  gn = mv_dn  gname = k  do get_in
    when greg != r and k != mv_drop and not (mv_droplocal == 1 and SYMB[SYO[k]] == 37) {
      dirty = mv_all
      when dirty == 0 {
        walk j from mv_ws to mv_ws + mv_wn { when KWR[j] == star or KWR[j] == k { dirty = 1  close } }
      }
      when dirty == 1 {
        do e_beg  text Z "STORE8"  do e_z  es = k  do e_rest  er = r  do e_r  do e_end
      }
    }
  }
  walk i from mv_ds to mv_ds + mv_dn {
    k = ENS[i]  r = ENR[i]
    gs = mv_ss  gn = mv_sn  gname = k  do get_in
    when greg != r and k != mv_skip1 and k != mv_skip2 and not (mv_droplocal == 2 and SYMB[SYO[k]] == 37) {
      ALLSL[k] = 1
      do e_beg  text Z "LOAD8"  do e_z  er = r  do e_r  es = k  do e_rest  do e_end
    }
  }
}

; ---- statements ----
act body {
  shares bd_l st_n
  local l i
  l = bd_l
  walk i from 0 to N2[l] { st_n = LP[N1[l] + i]  do stmt }
}

act stmt {
  shares bd_l el ex_e nloops sn0 st_n
  local s k
  s = st_n
  k = NK[s]
  sn0 = s
  when k == 20 { do s_set }
  else when k == 21 { do s_walk }
  else when k == 22 { do s_loop }
  else when k == 23 { do s_when }
  else when k == 24 {
    when nloops == 0 { say "line ", NLN[s], ": close outside a walk\n"  end 1 }
    text Z "JMP"  el = LOOPO[nloops - 1]  do e_jmp
  }
  else when k == 25 {
    when nloops == 0 { say "line ", NLN[s], ": next outside a walk\n"  end 1 }
    text Z "JMP"  el = LOOPN[nloops - 1]  do e_jmp
  }
  else when k == 26 { do s_take }
  else when k == 27 { do s_name }
  else when k == 28 { do s_list }
  else when k == 29 { do s_text }
  else when k == 30 { do s_random }
  else when k == 31 { bd_l = N5[s]  do body }
  else when k == 32 { do s_reach }
  else when k == 33 { do s_listen }
  else when k == 34 { do s_pass }
  else when k == 35 { do s_hear }
  else when k == 36 { do s_part }
  else when k == 37 { do s_make }
  else when k == 38 { do s_give }
  else when k == 39 { do s_swap }
  else when k == 40 { do s_say }
  else when k == 41 { do s_do }
  else when k == 43 { do s_drop }
  else when k == 44 { do s_run }
  else when k == 45 { do s_wait }
  else when k == 46 { do s_pause }
  else when k == 47 { do s_dir }
  else when k == 48 { do s_sys }
  else when k == 42 {
    ex_e = N2[s]  do ex
    text Z "COPY r7 r0"  do e_line  text Z "SET r0 231"  do e_line  text Z "SYS"  do e_line
  }
}

act s_set {
  shares ad_e adisp af_e afree aix bas_r bw ech edisp eix er esc eu ex_e exa_acc exa_e gname greg im_v in_e ir is_e
  shares isafe isimm la_d la_e lname lr oc_name ro_e rof sn0 sname sr
  local s t op e nm0 r re0 w free fix fdisp ix disp rv b
  s = sn0
  t = N1[s]
  op = N2[s]
  e = N3[s]
  when NK[t] == 2 {
    nm0 = N1[t]
    gname = nm0  do reg
    r = greg
    when op == 30 {
      setdone = 0
      when r != 99 and NK[e] == 1 {
        do e_beg  text Z "SET"  do e_z  er = r  do e_r  eu = N1[e]  do e_u  do e_end
        setdone = 1
      }
      when setdone == 0 and r != 99 and NK[e] == 2 {
        gname = N1[e]  do reg
        when greg != 99 {
          gname = N1[e]  do reg
          do e_beg  text Z "COPY"  do e_z  er = r  do e_r  er = greg  do e_r  do e_end
          setdone = 1
        }
      }
      when setdone == 0 and r != 99 and NK[e] == 4 { la_e = e  la_d = r  do load_at  setdone = 1 }
      ; computed straight into the position's register, when nothing on the way reads it before then
      when setdone == 0 and r != 99 {
        oc_name = nm0  is_e = e  do into_safe
        when isafe == 1 { exa_e = e  exa_acc = r  do exa  setdone = 1 }
      }
      when setdone == 0 { ex_e = e  do ex  sname = nm0  sr = 0  do store }
    } else {
      im_v = N1[e]  do imm32
      when r != 99 and NK[e] == 1 and isimm == 1 {
        do e_beg
        when op == 31 { text Z "ADDI" } else { text Z "SUBI" }
        do e_z  er = r  do e_r  eu = N1[e]  do e_i  do e_end
      } else when r != 99 {
        ro_e = e  do regof
        re0 = rof
        when re0 == 99 { ex_e = e  do ex  re0 = 0 }
        do e_beg
        when op == 31 { text Z "ADD" } else { text Z "SUB" }
        do e_z  er = r  do e_r  er = re0  do e_r  do e_end
      } else {
        ex_e = e  do ex
        text Z "COPY r2 r0"  do e_line
        lr = 0  lname = nm0  do load
        do e_beg
        when op == 31 { text Z "ADD" } else { text Z "SUB" }
        do e_z  text Z "r0 r2"  do e_z  do e_end
        sname = nm0  sr = 0  do store
      }
    }
  } else {
    w = N1[t]
    af_e = t  do addr_free
    free = afree  fix = aix  fdisp = adisp
    when op == 30 {
      when free == 1 {
        ro_e = e  do regof
        rv = rof
        when rv == 99 { ex_e = e  do ex  rv = 0 }
        ix = fix  disp = fdisp
      } else when NK[e] == 1 or NK[e] == 2 {
        ad_e = t  do addr
        ix = aix  disp = adisp
        when ix == 0 { text Z "COPY r2 r0"  do e_line  ix = 2 }
        ro_e = e  do regof
        rv = rof
        when rv == 99 { ir = 1  in_e = e  do into  rv = 1 }
      } else {
        ex_e = e  do ex
        text Z "PUSH r0"  do e_line
        ad_e = t  do addr
        ix = aix  disp = adisp
        when ix == 0 { text Z "COPY r2 r0"  do e_line  ix = 2 }
        text Z "POP r1"  do e_line
        rv = 1
      }
      bw = w  do base
      b = bas_r
      do e_beg  text Z "STORE"  do e_z  ech = 48 + N2[t]  do e_ch
      er = b  do e_r  eix = ix  esc = N3[t]  edisp = disp  do e_ix  er = rv  do e_r  do e_end
    } else {
      when NK[e] == 1 and (N1[e] + 128) < 256 {
        ad_e = t  do addr
        ix = aix  disp = adisp
        bw = w  do base
        b = bas_r
        do e_beg
        when op == 31 { text Z "ADDMI" } else { text Z "SUBMI" }
        do e_z  ech = 48 + N2[t]  do e_ch
        er = b  do e_r  eix = ix  esc = N3[t]  edisp = disp  do e_ix  eu = N1[e]  do e_i  do e_end
      } else {
        ro_e = e  do regof
        rv = rof
        when rv == 99 { ex_e = e  do ex  rv = 0 }
        when free == 1 { ix = fix  disp = fdisp }
        else when rv == 0 {
          text Z "PUSH r0"  do e_line
          ad_e = t  do addr
          ix = aix  disp = adisp
          when ix == 0 { text Z "COPY r2 r0"  do e_line  ix = 2 }
          text Z "POP r1"  do e_line
          rv = 1
        } else {
          ad_e = t  do addr
          ix = aix  disp = adisp
        }
        bw = w  do base
        b = bas_r
        do e_beg
        when op == 31 { text Z "ADDM" } else { text Z "SUBM" }
        do e_z  ech = 48 + N2[t]  do e_ch
        er = b  do e_r  eix = ix  esc = N3[t]  edisp = disp  do e_ix  er = rv  do e_r  do e_end
      }
    }
  }
}

act s_walk {
  shares al_n al_on al_os al_s al_un al_us bd_l cen ces el er ex_e f1 f2 f3 fl gname greg jc jt jw kk lhint mv_all
  shares mv_dn mv_drop mv_droplocal mv_ds mv_skip1 mv_skip2 mv_sn mv_ss mv_wn mv_ws nloops rn sn0 sname sr
  local s v lim os on is in top nxt out rv rl cond step
  s = sn0
  v = N1[s]
  lim = WLIM[s]
  step = N4[s]
  os = ces  on = cen
  al_us = WUS[s]  al_un = WUN[s]  al_os = os  al_on = on  do allocate
  is = al_s  in = al_n
  lhint = 1  do label  top = el
  lhint = 2  do label  nxt = el
  lhint = 3  do label  out = el
  ex_e = N3[s]  do ex
  text Z "PUSH r0"  do e_line
  ex_e = N2[s]  do ex
  text Z "POP r1"  do e_line
  mv_ss = os  mv_sn = on  mv_ds = is  mv_dn = in  mv_all = 1  mv_skip1 = v  mv_skip2 = lim  mv_drop = 0xffffffffffffffff  mv_droplocal = 0
  do move
  ces = is  cen = in
  ALLSL[v] = 1
  ALLSL[lim] = 1
  sname = v  sr = 0  do store
  sname = lim  sr = 1  do store
  ; cond: v < lim
  kk = 2  f1 = v  fl = 0  do nd  a1 = rn
  kk = 2  f1 = lim  fl = 0  do nd  b1 = rn
  kk = 6  f1 = 23  f2 = a1  f3 = b1  fl = 0  do nd  cond = rn
  jc = cond  jt = out  jw = 0  do jump
  el = top  do e_def
  LOOPN[nloops] = nxt  LOOPO[nloops] = out  nloops += 1
  bd_l = N5[s]  do body
  nloops -= 1
  el = nxt  do e_def
  gname = v  do reg  rv = greg
  gname = lim  do reg  rl = greg
  when step == 1 and rv != 99 and rl != 99 {
    do e_beg  text Z "WALK"  do e_z  er = rv  do e_r  er = rl  do e_r  el = top  do e_lab  do e_end
  } else {
    kk = 2  f1 = v  fl = 0  do nd  a1 = rn
    kk = 1  f1 = step  fl = 0  do nd  b1 = rn
    kk = 20  f1 = a1  f2 = 31  f3 = b1  fl = NLN[s]  do nd
    sn0 = rn  do s_set
    jc = cond  jt = top  jw = 1  do jump
  }
  el = out  do e_def
  mv_ss = is  mv_sn = in  mv_ds = os  mv_dn = on  mv_all = 0  mv_ws = WWS[s]  mv_wn = WWN[s]
  mv_skip1 = 0xffffffffffffffff  mv_skip2 = 0xffffffffffffffff  mv_drop = lim  mv_droplocal = 0
  do move
  ces = os  cen = on
}

act s_loop {
  shares bd_l el lhint nloops sn0
  local s top out
  s = sn0
  lhint = 1  do label  top = el
  lhint = 3  do label  out = el
  el = top  do e_def
  LOOPN[nloops] = top  LOOPO[nloops] = out  nloops += 1
  bd_l = N5[s]  do body
  nloops -= 1
  text Z "JMP"  el = top  do e_jmp
  el = out  do e_def
}

act s_when {
  shares bd_l el jc jt jw lhint nloops sn0
  local s c body other f d b0
  s = sn0
  c = N1[s]
  body = N2[s]
  other = N3[s]
  b0 = 0
  when N2[body] == 1 { b0 = NK[LP[N1[body]]] }
  when N2[body] == 1 and (b0 == 24 or b0 == 25) and N2[other] == 0 and nloops > 0 {
    jc = c  jw = 1
    when b0 == 24 { jt = LOOPO[nloops - 1] } else { jt = LOOPN[nloops - 1] }
    do jump
  } else {
    lhint = 4  do label  f = el
    jc = c  jt = f  jw = 0  do jump
    bd_l = body  do body
    when N2[other] > 0 {
      lhint = 5  do label  d = el
      text Z "JMP"  el = d  do e_jmp
      el = f  do e_def
      bd_l = other  do body
      el = d  do e_def
    } else {
      el = f  do e_def
    }
  }
}

act s_do {
  shares cen ces er es nout sn0 tc_a tc_k tc_w tch
  local s i
  s = sn0
  when ACTOF[N1[s]] == 0 { say "line ", NLN[s], ": no act so named\n"  end 1 }
  ; an act keeps the registers it uses; only what it touches of the program's must be where it rests
  walk i from ces to ces + cen {
    tc_a = ACTOF[N1[s]] - 1  tc_k = ENS[i]  tc_w = 0  do touches
    when tch == 1 { do e_beg  text Z "STORE8"  do e_z  es = ENS[i]  do e_rest  er = ENR[i]  do e_r  do e_end }
  }
  do e_beg  text Z "CALL"  do e_z  do e_sep  OUTB[nout] = 65  OUTB[nout + 1] = 95  nout += 2  es = N1[s]  do e_symraw  do e_end
  walk i from ces to ces + cen {
    tc_a = ACTOF[N1[s]] - 1  tc_k = ENS[i]  tc_w = 1  do touches
    when tch == 1 { do e_beg  text Z "LOAD8"  do e_z  er = ENR[i]  do e_r  es = ENS[i]  do e_rest  do e_end }
  }
}

act save {
  shares cen ces er nsaved sysused
  sysused = 1
  nsaved = 0
  walk i from 6 to 11 {
    held0 = 0
    walk j from ces to ces + cen { when ENR[j] == i { held0 = 1  close } }
    when held0 == 1 { SAVR[nsaved] = i  nsaved += 1 }
  }
  walk i from 0 to nsaved { do e_beg  text Z "PUSH"  do e_z  er = SAVR[i]  do e_r  do e_end }
}
act restore {
  shares er nsaved
  walk i from 0 to nsaved { do e_beg  text Z "POP"  do e_z  er = SAVR[nsaved - 1 - i]  do e_r  do e_end }
}

act argpath {  ; r7 = the argument numbered by node ap_k
  shares ap_k el eu ex_e flab fstat
  local k
  k = ap_k
  text Z "there is no such argument"  do msg_line  do msg_nl
  fstat = 1  do fail
  when NK[k] == 1 and N1[k] < 0x100000 {
    text Z "LOAD8 r1 - - 1 V__sp"  do e_line
    text Z "LOAD8 r0 r1 - 1 0"  do e_line
    do e_beg  text Z "CMPI r0"  do e_z  eu = N1[k] + 1  do e_u  do e_end
    text Z "JB"  el = flab  do e_jmp
    do e_beg  text Z "LOAD8 r7 r1 - 1"  do e_z  eu = 8 + 8 * N1[k]  do e_u  do e_end
  } else {
    ex_e = k  do ex
    text Z "COPY r2 r0"  do e_line
    text Z "LOAD8 r1 - - 1 V__sp"  do e_line
    text Z "LOAD8 r0 r1 - 1 0"  do e_line
    text Z "CMP r2 r0"  do e_line
    text Z "JAE"  el = flab  do e_jmp
    text Z "LOAD8 r7 r1 r2 8 8"  do e_line
  }
}

act pathof {  ; r7 = the path at place node po_p
  shares ap_k lname lr pc po_p psym sym
  when NK[po_p] == 50 { ap_k = N2[po_p]  do argpath }
  else {
    psym = N1[po_p]  pc = 64  do prefixed
    lr = 0  lname = sym  do load
    text Z "COPY r7 r0"  do e_line
  }
}

act store_whole {  ; @sw_w = r0 after LOAD8 r0 V__base; #sw_w = V__n (shifted by sw_sh)
  shares eu pc psym sname sr sw_sh sw_w sym
  text Z "LOAD8 r0 - - 1 V__base"  do e_line
  psym = sw_w  pc = 64  do prefixed  sname = sym  sr = 0  do store
  text Z "LOAD8 r0 - - 1 V__n"  do e_line
  when sw_sh > 0 { do e_beg  text Z "SHRI r0"  do e_z  eu = sw_sh  do e_u  do e_end }
  psym = sw_w  pc = 35  do prefixed  sname = sym  sr = 0  do store
}

act log2w {
  shares lg lw
  lg = 0  when WW[lw] == 2 { lg = 1 }  when WW[lw] == 4 { lg = 2 }  when WW[lw] == 8 { lg = 3 }
}

act s_drop {  ; the file is gone: unlinked (an empty directory: removed); one that was not there is gone already
  shares el flab fstat lhint mline po_p sn0
  local s lab done notdir
  s = sn0
  do save
  po_p = N2[s]  mline = NLN[s]  do pathof
  mline = NLN[s]  text Z "cannot drop that file"  do msg_line  do msg_nl
  fstat = 1  do fail  lab = flab
  lhint = 0  do label  done = el
  lhint = 0  do label  notdir = el
  text Z "SET r0 87"  do e_line  text Z "SYS"  do e_line
  text Z "CMPI r0 -21"  do e_line  text Z "JNE"  el = notdir  do e_jmp
  text Z "SET r0 84"  do e_line  text Z "SYS"  do e_line
  el = notdir  do e_def
  text Z "CMPI r0 -2"  do e_line  text Z "JE"  el = done  do e_jmp
  text Z "CMPI r0 0"  do e_line  text Z "JL"  el = lab  do e_jmp
  el = done  do e_def
  do restore
}

act s_dir {  ; a directory there (one that is there already stays)
  shares el flab fstat lhint mline po_p sn0
  local s lab done
  s = sn0
  do save
  po_p = N2[s]  mline = NLN[s]  do pathof
  mline = NLN[s]  text Z "cannot make that directory"  do msg_line  do msg_nl
  fstat = 1  do fail  lab = flab
  lhint = 0  do label  done = el
  text Z "SET r6 493"  do e_line  text Z "SET r0 83"  do e_line  text Z "SYS"  do e_line
  text Z "CMPI r0 -17"  do e_line  text Z "JE"  el = done  do e_jmp
  text Z "CMPI r0 0"  do e_line  text Z "JL"  el = lab  do e_jmp
  el = done  do e_def
  do restore
}

act s_sys {  ; X: what Linux's call N gives back, its arguments A, B, ... (up to 6)
  shares ex_e sn0 sname sr
  local s l n
  s = sn0
  l = N5[s]
  n = N2[l]
  do save
  walk j from 0 to n {
    ex_e = LP[N1[l] + j]  do ex
    text Z "PUSH r0"  do e_line
  }
  walk j from 0 to n {
    i = n - 1 - j
    when i == 0 { text Z "POP r0" } else when i == 1 { text Z "POP r7" } else when i == 2 { text Z "POP r6" }
    else when i == 3 { text Z "POP r2" } else when i == 4 { text Z "POP r10" } else when i == 5 { text Z "POP r8" }
    else { text Z "POP r9" }
    do e_line
  }
  text Z "SYS"  do e_line
  text Z "STORE8 - - 1 V__base r0"  do e_line
  do restore
  text Z "LOAD8 r0 - - 1 V__base"  do e_line
  sname = N1[s]  sr = 0  do store
}

act s_pause {  ; E milliseconds
  shares ex_e sn0
  local s
  s = sn0
  ex_e = N2[s]  do ex
  text Z "STORE8 - - 1 V__n r0"  do e_line
  do save
  text Z "LOAD8 r0 - - 1 V__n"  do e_line  text Z "SET r2 0"  do e_line  text Z "SET r1 1000"  do e_line
  text Z "DIVREM r1"  do e_line  text Z "STORE8 - - 1 V__st r0"  do e_line
  text Z "SET r1 1000000"  do e_line  text Z "MUL r2 r1"  do e_line  text Z "STORE8 - - 1 V__st+8 r2"  do e_line
  text Z "SET r7 V__st"  do e_line  text Z "SET r6 0"  do e_line  text Z "SET r0 35"  do e_line  text Z "SYS"  do e_line
  do restore
}

act s_status {  ; r0: the status wait4 left at V__st+16, as an exit status (128 + a signal)
  shares el lhint
  local sig done
  lhint = 0  do label  sig = el
  lhint = 0  do label  done = el
  text Z "LOAD4 r0 - - 1 V__st+16"  do e_line  text Z "COPY r1 r0"  do e_line  text Z "ANDI r1 127"  do e_line
  text Z "CMPI r1 0"  do e_line  text Z "JNE"  el = sig  do e_jmp
  text Z "SHRI r0 8"  do e_line  text Z "ANDI r0 255"  do e_line  text Z "JMP"  el = done  do e_jmp
  el = sig  do e_def  text Z "COPY r0 r1"  do e_line  text Z "ADDI r0 128"  do e_line
  el = done  do e_def
}

act s_run {  ; X: the program W names run (its status) or started (its id); W holds its arguments, each ending in a 0
  ; byte, the first the program's path
  shares el flab fstat lhint lname lr mline pc po_p psym sn0 sname sr sym
  local s lab child parent top nxt go bad
  s = sn0
  do save
  mline = NLN[s]  text Z "cannot run that program"  do msg_line  do msg_nl
  fstat = 1  do fail  lab = flab
  when N5[s] == 1 {
    po_p = N3[s]  mline = NLN[s]  do pathof
    text Z "STORE8 - - 1 V__st+24 r7"  do e_line
  }
  psym = N2[s]  pc = 64  do prefixed
  lr = 0  lname = sym  do load
  text Z "STORE8 - - 1 V__base r0"  do e_line
  psym = N2[s]  pc = 35  do prefixed
  lr = 0  lname = sym  do load
  text Z "STORE8 - - 1 V__n r0"  do e_line
  lhint = 0  do label  child = el
  lhint = 0  do label  parent = el
  lhint = 0  do label  top = el
  lhint = 0  do label  nxt = el
  lhint = 0  do label  go = el
  text Z "SET r0 57"  do e_line  text Z "SYS"  do e_line
  text Z "CMPI r0 0"  do e_line  text Z "JL"  el = lab  do e_jmp
  text Z "JE"  el = child  do e_jmp  text Z "JMP"  el = parent  do e_jmp
  ; the child: its output to the place, its arguments on its own stack, then the program
  el = child  do e_def
  lhint = 0  do label  bad = el
  when N5[s] == 1 {
    text Z "LOAD8 r7 - - 1 V__st+24"  do e_line  text Z "SET r6 577"  do e_line  text Z "SET r2 420"  do e_line
    text Z "SET r0 2"  do e_line  text Z "SYS"  do e_line  text Z "CMPI r0 0"  do e_line  text Z "JL"  el = bad  do e_jmp
    text Z "COPY r7 r0"  do e_line  text Z "SET r6 1"  do e_line  text Z "SET r0 33"  do e_line  text Z "SYS"  do e_line
    text Z "SET r6 2"  do e_line  text Z "SET r0 33"  do e_line  text Z "SYS"  do e_line
  }
  text Z "SET r1 0"  do e_line  text Z "PUSH r1"  do e_line  text Z "COPY r12 r4"  do e_line
  text Z "LOAD8 r3 - - 1 V__base"  do e_line  text Z "LOAD8 r13 - - 1 V__n"  do e_line
  el = top  do e_def  text Z "CMPI r13 0"  do e_line  text Z "JE"  el = go  do e_jmp
  text Z "SUBI r13 1"  do e_line
  text Z "CMPI r13 0"  do e_line  text Z "JE"  el = nxt  do e_jmp
  text Z "LOAD1 r1 r3 r13 1 -1"  do e_line  text Z "CMPI r1 0"  do e_line  text Z "JNE"  el = top  do e_jmp
  el = nxt  do e_def
  text Z "COPY r1 r3"  do e_line  text Z "ADD r1 r13"  do e_line  text Z "PUSH r1"  do e_line  text Z "JMP"  el = top  do e_jmp
  el = go  do e_def
  text Z "COPY r6 r4"  do e_line  text Z "LOAD8 r7 r4 - 1 0"  do e_line  text Z "COPY r2 r12"  do e_line
  text Z "SET r0 59"  do e_line  text Z "SYS"  do e_line
  el = bad  do e_def  text Z "SET r7 127"  do e_line  text Z "SET r0 60"  do e_line  text Z "SYS"  do e_line
  ; this program: its id, or its status once it ends
  el = parent  do e_def
  when N4[s] == 1 {
    text Z "COPY r7 r0"  do e_line  text Z "SET r6 V__st+16"  do e_line  text Z "SET r2 0"  do e_line  text Z "SET r10 0"  do e_line
    text Z "SET r0 61"  do e_line  text Z "SYS"  do e_line  text Z "CMPI r0 0"  do e_line  text Z "JL"  el = lab  do e_jmp
    do s_status
  }
  text Z "STORE8 - - 1 V__base r0"  do e_line
  do restore
  text Z "LOAD8 r0 - - 1 V__base"  do e_line
  sname = N1[s]  sr = 0  do store
}

act s_wait {  ; X: the status of the program started as E, once it ends
  shares el ex_e flab fstat mline sn0 sname sr
  local s lab
  s = sn0
  ex_e = N2[s]  do ex
  text Z "STORE8 - - 1 V__n r0"  do e_line
  do save
  mline = NLN[s]  text Z "there is no such program to wait for"  do msg_line  do msg_nl
  fstat = 1  do fail  lab = flab
  text Z "LOAD8 r7 - - 1 V__n"  do e_line  text Z "SET r6 V__st+16"  do e_line  text Z "SET r2 0"  do e_line  text Z "SET r10 0"  do e_line
  text Z "SET r0 61"  do e_line  text Z "SYS"  do e_line  text Z "CMPI r0 0"  do e_line  text Z "JL"  el = lab  do e_jmp
  do s_status
  text Z "STORE8 - - 1 V__base r0"  do e_line
  do restore
  text Z "LOAD8 r0 - - 1 V__base"  do e_line
  sname = N1[s]  sr = 0  do store
}

act s_take {  ; the file read into the whole's own memory: what the whole holds is its own, whatever the file does after
  shares el flab fstat lg lhint lw mline po_p sn0 sw_sh sw_w
  local s lab one sh top done
  s = sn0
  lw = N1[s]  do log2w  sh = lg
  do save
  po_p = N2[s]  mline = NLN[s]  do pathof
  mline = NLN[s]  text Z "cannot take that file"  do msg_line  do msg_nl
  fstat = 1  do fail  lab = flab
  text Z "SET r6 0"  do e_line  text Z "SET r0 2"  do e_line  text Z "SYS"  do e_line
  text Z "CMPI r0 0"  do e_line  text Z "JL"  el = lab  do e_jmp
  text Z "STORE8 - - 1 V__fd r0"  do e_line
  text Z "COPY r7 r0"  do e_line  text Z "SET r6 V__st"  do e_line  text Z "SET r0 5"  do e_line  text Z "SYS"  do e_line
  text Z "CMPI r0 0"  do e_line  text Z "JL"  el = lab  do e_jmp
  text Z "LOAD8 r6 - - 1 V__st+48"  do e_line
  text Z "STORE8 - - 1 V__n r6"  do e_line
  lhint = 0  do label  one = el
  text Z "CMPI r6 0"  do e_line  text Z "JNE"  el = one  do e_jmp  text Z "SET r6 1"  do e_line  el = one  do e_def
  text Z "SET r7 0"  do e_line  text Z "SET r2 3"  do e_line  text Z "SET r10 34"  do e_line
  text Z "SET r8 18446744073709551615"  do e_line  text Z "SET r9 0"  do e_line  text Z "SET r0 9"  do e_line  text Z "SYS"  do e_line
  text Z "CMPI r0 -4096"  do e_line  text Z "JA"  el = lab  do e_jmp
  text Z "STORE8 - - 1 V__base r0"  do e_line
  ; the file's bytes read into it, however many reads that takes
  text Z "COPY r6 r0"  do e_line  text Z "LOAD8 r2 - - 1 V__n"  do e_line
  lhint = 0  do label  top = el
  lhint = 0  do label  done = el
  el = top  do e_def
  text Z "CMPI r2 0"  do e_line  text Z "JE"  el = done  do e_jmp
  text Z "LOAD8 r7 - - 1 V__fd"  do e_line  text Z "SET r0 0"  do e_line  text Z "SYS"  do e_line
  text Z "CMPI r0 0"  do e_line  text Z "JLE"  el = lab  do e_jmp
  text Z "ADD r6 r0"  do e_line  text Z "SUB r2 r0"  do e_line  text Z "JMP"  el = top  do e_jmp
  el = done  do e_def
  text Z "SET r0 3"  do e_line  text Z "LOAD8 r7 - - 1 V__fd"  do e_line  text Z "SYS"  do e_line
  do restore
  sw_w = N1[s]  sw_sh = sh  do store_whole
}

act s_make {
  shares el eu ex_e flab fstat lg lhint lw mline nmsg sn0 sw_sh sw_w
  local s lab one sh
  s = sn0
  lw = N1[s]  do log2w  sh = lg
  ex_e = N2[s]  do ex
  text Z "STORE8 - - 1 V__n r0"  do e_line
  do save
  mline = NLN[s]  text Z "cannot make "  do msg_line
  walk j from 0 to SYL[N1[s]] { MSGB[nmsg + j] = SYMB[SYO[N1[s]] + j] }
  nmsg += SYL[N1[s]]
  do msg_nl
  fstat = 1  do fail  lab = flab
  text Z "COPY r6 r0"  do e_line
  when sh > 0 { do e_beg  text Z "SHLI r6"  do e_z  eu = sh  do e_u  do e_end }
  lhint = 0  do label  one = el
  text Z "CMPI r6 0"  do e_line  text Z "JNE"  el = one  do e_jmp  text Z "SET r6 1"  do e_line  el = one  do e_def
  text Z "SET r7 0"  do e_line  text Z "SET r2 3"  do e_line  text Z "SET r10 34"  do e_line
  text Z "SET r8 18446744073709551615"  do e_line  text Z "SET r9 0"  do e_line  text Z "SET r0 9"  do e_line  text Z "SYS"  do e_line
  text Z "CMPI r0 -4096"  do e_line  text Z "JA"  el = lab  do e_jmp
  text Z "STORE8 - - 1 V__base r0"  do e_line
  do restore
  sw_w = N1[s]  sw_sh = 0  do store_whole
}

act s_give {
  shares el eu ex_e flab fstat lhint lname lr mline pc po_p psym sn0 sym
  local s lab top done mode
  s = sn0
  ex_e = N2[s]  do ex
  text Z "STORE8 - - 1 V__n r0"  do e_line
  psym = N1[s]  pc = 64  do prefixed
  lr = 0  lname = sym  do load
  text Z "STORE8 - - 1 V__base r0"  do e_line
  do save
  po_p = N3[s]  mline = NLN[s]  do pathof
  mline = NLN[s]  text Z "cannot give to that file"  do msg_line  do msg_nl
  fstat = 1  do fail  lab = flab
  mode = 420
  when N4[s] == 1 { mode = 384 }
  when N4[s] == 2 { mode = 493 }
  text Z "SET r6 577"  do e_line
  do e_beg  text Z "SET r2"  do e_z  eu = mode  do e_u  do e_end
  text Z "SET r0 2"  do e_line  text Z "SYS"  do e_line
  text Z "CMPI r0 0"  do e_line  text Z "JL"  el = lab  do e_jmp
  text Z "STORE8 - - 1 V__fd r0"  do e_line  text Z "COPY r7 r0"  do e_line
  when N4[s] == 2 {
    do e_beg  text Z "SET r6"  do e_z  eu = mode  do e_u  do e_end
    text Z "SET r0 91"  do e_line  text Z "SYS"  do e_line
    text Z "LOAD8 r7 - - 1 V__fd"  do e_line
  }
  text Z "LOAD8 r6 - - 1 V__base"  do e_line  text Z "LOAD8 r2 - - 1 V__n"  do e_line
  lhint = 0  do label  top = el
  lhint = 0  do label  done = el
  el = top  do e_def  text Z "CMPI r2 0"  do e_line  text Z "JE"  el = done  do e_jmp
  text Z "SET r0 1"  do e_line  text Z "SYS"  do e_line  text Z "CMPI r0 0"  do e_line  text Z "JLE"  el = lab  do e_jmp
  text Z "ADD r6 r0"  do e_line  text Z "SUB r2 r0"  do e_line  text Z "JMP"  el = top  do e_jmp
  el = done  do e_def
  text Z "SET r0 3"  do e_line  text Z "LOAD8 r7 - - 1 V__fd"  do e_line  text Z "SYS"  do e_line
  do restore
}

act mmap {  ; r0 = room for V__n bytes, failing to label mm_lab
  shares el lhint mm_lab
  local one
  text Z "LOAD8 r6 - - 1 V__n"  do e_line
  lhint = 0  do label  one = el
  text Z "CMPI r6 0"  do e_line  text Z "JNE"  el = one  do e_jmp  text Z "SET r6 1"  do e_line  el = one  do e_def
  text Z "SET r7 0"  do e_line  text Z "SET r2 3"  do e_line  text Z "SET r10 34"  do e_line
  text Z "SET r8 18446744073709551615"  do e_line  text Z "SET r9 0"  do e_line  text Z "SET r0 9"  do e_line  text Z "SYS"  do e_line
  text Z "CMPI r0 -4096"  do e_line  text Z "JA"  el = mm_lab  do e_jmp
}

act u8only {
  shares sn0 uw0
  when WW[uw0] != 1 { say "line ", NLN[sn0], ": that needs a whole of u8\n"  end 1 }
}

act s_name {
  shares ap_k el lhint mline sn0 sw_sh sw_w uw0
  local s top done
  s = sn0
  uw0 = N1[s]  do u8only
  do save
  ap_k = N2[s]  mline = NLN[s]  do argpath
  lhint = 0  do label  top = el
  lhint = 0  do label  done = el
  text Z "COPY r6 r7"  do e_line
  el = top  do e_def  text Z "LOAD1 r0 r6 - 1 0"  do e_line  text Z "CMPI r0 0"  do e_line  text Z "JE"  el = done  do e_jmp
  text Z "ADDI r6 1"  do e_line  text Z "JMP"  el = top  do e_jmp  el = done  do e_def
  text Z "SUB r6 r7"  do e_line
  text Z "STORE8 - - 1 V__n r6"  do e_line  text Z "STORE8 - - 1 V__base r7"  do e_line
  do restore
  sw_w = N1[s]  sw_sh = 0  do store_whole
}

act s_list {
  shares el flab fstat lhint mline mm_lab po_p sn0 sw_sh sw_w uw0
  local s lab top done
  s = sn0
  uw0 = N1[s]  do u8only
  do save
  po_p = N2[s]  mline = NLN[s]  do pathof
  mline = NLN[s]  text Z "cannot list that directory"  do msg_line  do msg_nl
  fstat = 1  do fail  lab = flab
  text Z "SET r6 65536"  do e_line  text Z "SET r0 2"  do e_line  text Z "SYS"  do e_line
  text Z "CMPI r0 0"  do e_line  text Z "JL"  el = lab  do e_jmp
  text Z "STORE8 - - 1 V__fd r0"  do e_line
  text Z "SET r0 16777216"  do e_line  text Z "STORE8 - - 1 V__n r0"  do e_line
  mm_lab = lab  do mmap
  text Z "STORE8 - - 1 V__base r0"  do e_line
  text Z "SET r0 0"  do e_line  text Z "STORE8 - - 1 V__n r0"  do e_line
  lhint = 0  do label  top = el
  lhint = 0  do label  done = el
  el = top  do e_def
  text Z "LOAD8 r7 - - 1 V__fd"  do e_line  text Z "LOAD8 r6 - - 1 V__base"  do e_line
  text Z "LOAD8 r1 - - 1 V__n"  do e_line  text Z "ADD r6 r1"  do e_line
  text Z "SET r2 16777216"  do e_line  text Z "SUB r2 r1"  do e_line
  text Z "SET r0 217"  do e_line  text Z "SYS"  do e_line
  text Z "CMPI r0 0"  do e_line  text Z "JL"  el = lab  do e_jmp  text Z "JE"  el = done  do e_jmp
  text Z "LOAD8 r1 - - 1 V__n"  do e_line  text Z "ADD r1 r0"  do e_line  text Z "STORE8 - - 1 V__n r1"  do e_line
  text Z "JMP"  el = top  do e_jmp  el = done  do e_def
  text Z "SET r0 3"  do e_line  text Z "LOAD8 r7 - - 1 V__fd"  do e_line  text Z "SYS"  do e_line
  do restore
  sw_w = N1[s]  sw_sh = 0  do store_whole
}

act s_random {
  shares el ex_e flab fstat lhint mline mm_lab sn0 sw_sh sw_w uw0
  local s lab top done
  s = sn0
  uw0 = N1[s]  do u8only
  ex_e = N2[s]  do ex
  text Z "STORE8 - - 1 V__n r0"  do e_line
  do save
  mline = NLN[s]  text Z "no randomness"  do msg_line  do msg_nl
  fstat = 1  do fail  lab = flab
  mm_lab = lab  do mmap
  text Z "STORE8 - - 1 V__base r0"  do e_line
  text Z "COPY r7 r0"  do e_line  text Z "LOAD8 r6 - - 1 V__n"  do e_line
  lhint = 0  do label  top = el
  lhint = 0  do label  done = el
  el = top  do e_def  text Z "CMPI r6 0"  do e_line  text Z "JE"  el = done  do e_jmp
  text Z "SET r2 0"  do e_line  text Z "SET r0 318"  do e_line  text Z "SYS"  do e_line
  text Z "CMPI r0 0"  do e_line  text Z "JLE"  el = lab  do e_jmp
  text Z "ADD r7 r0"  do e_line  text Z "SUB r6 r0"  do e_line  text Z "JMP"  el = top  do e_jmp  el = done  do e_def
  do restore
  sw_w = N1[s]  sw_sh = 0  do store_whole
}

act sockaddr {  ; V__sa: IPv4 node sa_ip, port node sa_port
  shares ex_e sa_ip sa_port
  local ip
  ip = sa_ip
  ex_e = sa_port  do ex
  text Z "STORE8 - - 1 V__n r0"  do e_line
  ex_e = ip  do ex
  text Z "SET r1 2"  do e_line  text Z "STORE2 - - 1 V__sa r1"  do e_line
  text Z "COPY r1 r0"  do e_line  text Z "SHRI r1 24"  do e_line  text Z "STORE1 - - 1 V__sa+4 r1"  do e_line
  text Z "COPY r1 r0"  do e_line  text Z "SHRI r1 16"  do e_line  text Z "STORE1 - - 1 V__sa+5 r1"  do e_line
  text Z "COPY r1 r0"  do e_line  text Z "SHRI r1 8"  do e_line  text Z "STORE1 - - 1 V__sa+6 r1"  do e_line
  text Z "COPY r1 r0"  do e_line  text Z "STORE1 - - 1 V__sa+7 r1"  do e_line
  text Z "LOAD8 r0 - - 1 V__n"  do e_line
  text Z "COPY r1 r0"  do e_line  text Z "SHRI r1 8"  do e_line  text Z "STORE1 - - 1 V__sa+2 r1"  do e_line
  text Z "STORE1 - - 1 V__sa+3 r0"  do e_line
}

act timeouts {  ; tv60 1: 60 seconds, else 5
  shares eu tv60
  walk opt from 20 to 22 {
    text Z "LOAD8 r7 - - 1 V__fd"  do e_line  text Z "SET r6 1"  do e_line
    do e_beg  text Z "SET r2"  do e_z  eu = opt  do e_u  do e_end
    when tv60 == 1 { text Z "SET r10 V__tv60" } else { text Z "SET r10 V__tv5" }
    do e_line
    text Z "SET r8 16"  do e_line  text Z "SET r0 54"  do e_line  text Z "SYS"  do e_line
  }
}

act s_reach {
  shares el lhint sa_ip sa_port sn0 sname sr tv60
  local s none done shut
  s = sn0
  sa_ip = N2[s]  sa_port = N3[s]  do sockaddr
  do save
  lhint = 0  do label  none = el
  lhint = 0  do label  done = el
  text Z "SET r7 2"  do e_line  text Z "SET r6 1"  do e_line  text Z "SET r2 0"  do e_line  text Z "SET r0 41"  do e_line  text Z "SYS"  do e_line
  text Z "CMPI r0 0"  do e_line  text Z "JL"  el = none  do e_jmp
  text Z "STORE8 - - 1 V__fd r0"  do e_line
  tv60 = 0  do timeouts
  text Z "LOAD8 r7 - - 1 V__fd"  do e_line  text Z "SET r6 V__sa"  do e_line  text Z "SET r2 16"  do e_line
  text Z "SET r0 42"  do e_line  text Z "SYS"  do e_line
  lhint = 0  do label  shut = el
  text Z "CMPI r0 0"  do e_line  text Z "JNE"  el = shut  do e_jmp
  tv60 = 1  do timeouts
  text Z "LOAD8 r0 - - 1 V__fd"  do e_line  text Z "JMP"  el = done  do e_jmp
  el = shut  do e_def  text Z "LOAD8 r7 - - 1 V__fd"  do e_line  text Z "SET r0 3"  do e_line  text Z "SYS"  do e_line
  el = none  do e_def  text Z "SET r0 18446744073709551615"  do e_line
  el = done  do e_def  text Z "STORE8 - - 1 V__base r0"  do e_line
  do restore
  text Z "LOAD8 r0 - - 1 V__base"  do e_line
  sname = N1[s]  sr = 0  do store
}

act s_listen {
  shares el ex_e f1 fl kk lhint rn sa_ip sa_port sn0 sname sr tv60
  local s none done shut opn ready
  s = sn0
  ex_e = N3[s]  do ex
  text Z "SET r1 1000"  do e_line  text Z "MUL r0 r1"  do e_line  text Z "STORE8 - - 1 V__ms r0"  do e_line
  kk = 1  f1 = 0  fl = 0  do nd
  sa_ip = rn  sa_port = N2[s]  do sockaddr
  do save
  lhint = 0  do label  none = el
  lhint = 0  do label  done = el
  lhint = 0  do label  shut = el
  lhint = 0  do label  opn = el
  lhint = 0  do label  ready = el
  ; the listening stream stays open (arrivals wait in it) and is used again by the next listen at the same address;
  ; another address closes it first
  text Z "LOAD8 r0 - - 1 V__lfd"  do e_line  text Z "CMPI r0 0"  do e_line  text Z "JE"  el = opn  do e_jmp
  text Z "LOAD8 r0 - - 1 V__lsa"  do e_line  text Z "LOAD8 r1 - - 1 V__sa"  do e_line
  text Z "CMP r0 r1"  do e_line  text Z "JE"  el = ready  do e_jmp
  text Z "LOAD8 r7 - - 1 V__lfd"  do e_line  text Z "SET r0 3"  do e_line  text Z "SYS"  do e_line
  text Z "SET r0 0"  do e_line  text Z "STORE8 - - 1 V__lfd r0"  do e_line
  el = opn  do e_def
  text Z "SET r7 2"  do e_line  text Z "SET r6 1"  do e_line  text Z "SET r2 0"  do e_line  text Z "SET r0 41"  do e_line  text Z "SYS"  do e_line
  text Z "CMPI r0 0"  do e_line  text Z "JL"  el = none  do e_jmp
  text Z "STORE8 - - 1 V__lfd r0"  do e_line
  text Z "COPY r7 r0"  do e_line  text Z "SET r6 1"  do e_line  text Z "SET r2 2"  do e_line
  text Z "SET r10 V__one"  do e_line  text Z "SET r8 4"  do e_line  text Z "SET r0 54"  do e_line  text Z "SYS"  do e_line
  text Z "LOAD8 r7 - - 1 V__lfd"  do e_line  text Z "SET r6 V__sa"  do e_line  text Z "SET r2 16"  do e_line
  text Z "SET r0 49"  do e_line  text Z "SYS"  do e_line  text Z "CMPI r0 0"  do e_line  text Z "JNE"  el = shut  do e_jmp
  text Z "LOAD8 r7 - - 1 V__lfd"  do e_line  text Z "SET r6 16"  do e_line  text Z "SET r0 50"  do e_line  text Z "SYS"  do e_line
  text Z "CMPI r0 0"  do e_line  text Z "JNE"  el = shut  do e_jmp
  text Z "LOAD8 r0 - - 1 V__sa"  do e_line  text Z "STORE8 - - 1 V__lsa r0"  do e_line
  el = ready  do e_def
  text Z "LOAD8 r0 - - 1 V__lfd"  do e_line  text Z "STORE4 - - 1 V__pfd r0"  do e_line
  text Z "SET r0 1"  do e_line  text Z "STORE4 - - 1 V__pfd+4 r0"  do e_line
  text Z "SET r7 V__pfd"  do e_line  text Z "SET r6 1"  do e_line  text Z "LOAD8 r2 - - 1 V__ms"  do e_line
  text Z "SET r0 7"  do e_line  text Z "SYS"  do e_line  text Z "CMPI r0 0"  do e_line  text Z "JLE"  el = none  do e_jmp
  text Z "LOAD8 r7 - - 1 V__lfd"  do e_line  text Z "SET r6 0"  do e_line  text Z "SET r2 0"  do e_line
  text Z "SET r0 43"  do e_line  text Z "SYS"  do e_line  text Z "CMPI r0 0"  do e_line  text Z "JL"  el = none  do e_jmp
  text Z "STORE8 - - 1 V__fd r0"  do e_line
  tv60 = 1  do timeouts
  text Z "LOAD8 r0 - - 1 V__fd"  do e_line  text Z "JMP"  el = done  do e_jmp
  el = shut  do e_def  text Z "LOAD8 r7 - - 1 V__lfd"  do e_line  text Z "SET r0 3"  do e_line  text Z "SYS"  do e_line
  text Z "SET r0 0"  do e_line  text Z "STORE8 - - 1 V__lfd r0"  do e_line
  el = none  do e_def  text Z "SET r0 18446744073709551615"  do e_line
  el = done  do e_def  text Z "STORE8 - - 1 V__base r0"  do e_line
  do restore
  text Z "LOAD8 r0 - - 1 V__base"  do e_line
  sname = N1[s]  sr = 0  do store
}

act s_pass {
  shares el ex_e flab fstat lhint lname lr mline pc psym sn0 sym
  local s lab top done
  s = sn0
  ex_e = N2[s]  do ex
  text Z "STORE8 - - 1 V__n r0"  do e_line
  ex_e = N3[s]  do ex
  text Z "STORE8 - - 1 V__fd r0"  do e_line
  psym = N1[s]  pc = 64  do prefixed
  lr = 0  lname = sym  do load
  text Z "STORE8 - - 1 V__base r0"  do e_line
  do save
  mline = NLN[s]  text Z "the meeting ended early"  do msg_line  do msg_nl
  fstat = 5  do fail  lab = flab
  text Z "LOAD8 r7 - - 1 V__fd"  do e_line
  text Z "LOAD8 r6 - - 1 V__base"  do e_line  text Z "LOAD8 r2 - - 1 V__n"  do e_line
  lhint = 0  do label  top = el
  lhint = 0  do label  done = el
  el = top  do e_def  text Z "CMPI r2 0"  do e_line  text Z "JE"  el = done  do e_jmp
  text Z "SET r0 1"  do e_line  text Z "SYS"  do e_line  text Z "CMPI r0 0"  do e_line  text Z "JLE"  el = lab  do e_jmp
  text Z "ADD r6 r0"  do e_line  text Z "SUB r2 r0"  do e_line  text Z "JMP"  el = top  do e_jmp
  el = done  do e_def
  do restore
}

act s_hear {
  shares el ex_e flab fstat lhint mline mm_lab sn0 sw_sh sw_w uw0
  local s lab top done
  s = sn0
  uw0 = N1[s]  do u8only
  ex_e = N2[s]  do ex
  text Z "STORE8 - - 1 V__n r0"  do e_line
  ex_e = N3[s]  do ex
  text Z "STORE8 - - 1 V__fd r0"  do e_line
  do save
  mline = NLN[s]  text Z "the meeting ended early"  do msg_line  do msg_nl
  fstat = 5  do fail  lab = flab
  mm_lab = lab  do mmap
  text Z "STORE8 - - 1 V__base r0"  do e_line
  text Z "COPY r6 r0"  do e_line  text Z "LOAD8 r2 - - 1 V__n"  do e_line  text Z "LOAD8 r7 - - 1 V__fd"  do e_line
  lhint = 0  do label  top = el
  lhint = 0  do label  done = el
  el = top  do e_def  text Z "CMPI r2 0"  do e_line  text Z "JE"  el = done  do e_jmp
  text Z "SET r0 0"  do e_line  text Z "SYS"  do e_line  text Z "CMPI r0 0"  do e_line  text Z "JLE"  el = lab  do e_jmp
  text Z "ADD r6 r0"  do e_line  text Z "SUB r2 r0"  do e_line  text Z "JMP"  el = top  do e_jmp
  el = done  do e_def
  do restore
  sw_w = N1[s]  sw_sh = 0  do store_whole
}

act s_text {
  shares etl eu nmsg pc psym sn0 sname sr sym
  local s
  s = sn0
  nmsg = STL[N2[s]]
  walk j from 0 to nmsg { MSGB[j] = STRB[STO[N2[s]] + j] }
  MSGB[nmsg] = 0
  nmsg += 1
  do text_add
  do e_beg  text Z "SET r0"  do e_z  etl = etl  do e_tl  do e_end
  psym = N1[s]  pc = 64  do prefixed  sname = sym  sr = 0  do store
  do e_beg  text Z "SET r0"  do e_z  eu = STL[N2[s]]  do e_u  do e_end
  psym = N1[s]  pc = 35  do prefixed  sname = sym  sr = 0  do store
}

act s_part {
  shares ex_e sn0
  local s
  s = sn0
  ex_e = N2[s]  do ex
  do save
  text Z "COPY r7 r0"  do e_line  text Z "SET r0 3"  do e_line  text Z "SYS"  do e_line
  do restore
}

act s_swap {
  shares lname lr pc psym sn0 sname sr sym
  local s pa pb
  s = sn0
  psym = N1[s]  pc = 64  do prefixed  pa = sym
  psym = N2[s]  pc = 64  do prefixed  pb = sym
  lr = 0  lname = pa  do load  lr = 1  lname = pb  do load  sname = pa  sr = 1  do store  sname = pb  sr = 0  do store
  psym = N1[s]  pc = 35  do prefixed  pa = sym
  psym = N2[s]  pc = 35  do prefixed  pb = sym
  lr = 0  lname = pa  do load  lr = 1  lname = pb  do load  sname = pa  sr = 1  do store  sname = pb  sr = 0  do store
}

act s_say {
  shares eu ex_e lname lr nmsg pc psym sn0 sym used_hex used_num used_put
  local s items i it k
  s = sn0
  items = N5[s]
  walk i from 0 to N2[items] {
    it = LP[N1[items] + i]
    k = NK[it]
    do save
    when k == 60 {
      when STL[N1[it]] > 0 {
        nmsg = STL[N1[it]]
        walk j from 0 to nmsg { MSGB[j] = STRB[STO[N1[it]] + j] }
        do text_add
        do e_beg  text Z "SET r6"  do e_z  do e_tl  do e_end
        do e_beg  text Z "SET r2"  do e_z  eu = nmsg  do e_u  do e_end
        text Z "CALL _put"  do e_line
        used_put = 1
      }
    } else when k == 61 {
      ex_e = N2[it]  do ex
      text Z "COPY r2 r0"  do e_line
      psym = N1[it]  pc = 64  do prefixed
      lr = 0  lname = sym  do load
      text Z "COPY r6 r0"  do e_line
      text Z "CALL _put"  do e_line
      used_put = 1
    } else when k == 62 {
      ex_e = N2[it]  do ex
      text Z "CALL _num"  do e_line
      used_num = 1  used_put = 1
    } else {
      ex_e = N2[it]  do ex
      do e_beg  text Z "SET r2"  do e_z  eu = N3[it]  do e_u  do e_end
      text Z "CALL _hex"  do e_line
      used_hex = 1  used_put = 1
    }
    do restore
  }
}

; ---- the program ----
act gen {
  shares ONE al_n al_on al_os al_s al_un al_us bd_l cen ces cmpr ech el er es etl eu mv_all mv_dn mv_drop mv_droplocal
  shares mv_ds mv_skip1 mv_skip2 mv_sn mv_ss mv_wn mv_ws nacts ndt nens nfr nkus nkwr nout nsym ntails nvreg pc prog
  shares psym regmask sa sb sc_act sc_l sc_w star sym sysused ub ue used_fail used_hex used_num used_put wb we
  local i a frame l jq
  ; the analysis
  text Z "*"  do intern_z  star = sym
  ub = 0  ue = 0  wb = 0  we = 0
  sc_act = 0
  sc_l = prog  sc_w = ONE  do scan
  walk i from 0 to nacts {
    FRS[i] = nfr
    FRN[i] = ACTLN[i]
    walk j from 0 to ACTLN[i] { FRP[nfr] = ALP[ACTLS[i] + j]  FSLOT[ALP[ACTLS[i] + j]] = j + 1  nfr += 1 }
    sc_act = i + 1
    ub = 0  ue = 0  wb = 0  we = 0
    sc_l = ACTBODY[i]  sc_w = ONE  do scan
    AUS[i] = nkus
    AUN[i] = ue - ub
    walk j from ub to ue { KUS[nkus] = UPS[j]  KUW[nkus] = UPW[j]  nkus += 1 }
    AWS[i] = nkwr
    AWN[i] = we - wb
    walk j from wb to we { KWR[nkwr] = WRS[j]  nkwr += 1 }
  }
  sc_act = 0
  ; every whole's base and length has a name before the acts are looked at
  nsym0 = nsym
  walk jq from 0 to nsym0 { when WW[jq] != 0 { psym = jq  pc = 64  do prefixed  psym = jq  pc = 35  do prefixed } }
  do acts_touch
  ; the code
  text Z "; B, compiled by bcc: what follows is the B assembly (as/defs.b says it)"  do e_line
  text Z "STORE8 - - 1 V__sp r4"  do e_line
  ces = 0  cen = 0
  ; outside every act there is no frame: r5 holds a position too (an act that uses r5 keeps it for whoever did it)
  nvreg = 11
  bd_l = prog  do body
  nvreg = 10
  text Z "SET r7 0"  do e_line  text Z "SET r0 231"  do e_line  text Z "SYS"  do e_line
  walk i from 0 to nacts {
    ces = nens  cen = 0
    do e_beg  OUTB[nout] = 65  OUTB[nout + 1] = 95  nout += 2  es = ACTSYM[i]  do e_symraw  ech = 58  do e_ch  do e_end
    frame = FRN[i]
    bstart = nout
    regmask = 0
    sysused = 0
    ; the act's body holds its most used positions in registers, as a walk does
    os0 = nens
    ; only what is used enough to pay for keeping its register (four uses, a walk's use counting eight)
    fs0 = nkus
    walk jq from AUS[i] to AUS[i] + AUN[i] {
      when KUW[jq] >= 4 * ONE { KUS[nkus] = KUS[jq]  KUW[nkus] = KUW[jq]  nkus += 1 }
    }
    al_us = fs0  al_un = nkus - fs0  al_os = os0  al_on = 0  do allocate
    is0 = al_s  in0 = al_n
    ; its own names have no value yet: nothing to load
    mv_ss = os0  mv_sn = 0  mv_ds = is0  mv_dn = in0  mv_all = 1  mv_skip1 = 0xffffffffffffffff  mv_skip2 = 0xffffffffffffffff
    mv_drop = 0xffffffffffffffff  mv_droplocal = 2
    do move
    ces = is0  cen = in0
    bd_l = ACTBODY[i]  do body
    mv_ss = is0  mv_sn = in0  mv_ds = os0  mv_dn = 0  mv_all = 0  mv_ws = AWS[i]  mv_wn = AWN[i]
    mv_skip1 = 0xffffffffffffffff  mv_skip2 = 0xffffffffffffffff  mv_drop = 0xffffffffffffffff  mv_droplocal = 1
    do move
    ces = os0  cen = 0
    ; what it uses of the registers that hold positions, it keeps for whoever did it
    when sysused == 1 { regmask = regmask | 1984 }
    nkeep0 = 0
    walk j from 0 to 10 { when ((regmask >> VREG[j]) & 1) == 1 { SAVR2[nkeep0] = VREG[j]  nkeep0 += 1 } }
    blen = nout - bstart
    walk j from 0 to blen { TMPB[j] = OUTB[bstart + j] }
    nout = bstart
    when frame > 0 {
      text Z "PUSH r5"  do e_line  text Z "COPY r5 r4"  do e_line
      do e_beg  text Z "SUBI r4"  do e_z  eu = 8 * frame  do e_u  do e_end
      ; an act's own names start at 0, each time it is done
      text Z "SET r0 0"  do e_line
      walk jq from 1 to frame + 1 { do e_beg  text Z "STORE8 r5 - 1"  do e_z  eu = 0 - 8 * jq  do e_i  text Z "r0"  do e_z  do e_end }
    }
    walk jq from 0 to nkeep0 { do e_beg  text Z "PUSH"  do e_z  er = SAVR2[jq]  do e_r  do e_end }
    walk j from 0 to blen { OUTB[nout + j] = TMPB[j] }
    nout += blen
    walk jq from 0 to nkeep0 { do e_beg  text Z "POP"  do e_z  er = SAVR2[nkeep0 - 1 - jq]  do e_r  do e_end }
    when frame > 0 { text Z "COPY r4 r5"  do e_line  text Z "POP r5"  do e_line }
    text Z "RET"  do e_line
  }
  walk i from 0 to ntails {
    el = TAILL[i]  do e_def
    do e_beg  text Z "SET r6"  do e_z  etl = TAILT[i]  do e_tl  do e_end
    do e_beg  text Z "SET r2"  do e_z  eu = TAILN[i]  do e_u  do e_end
    do e_beg  text Z "SET r9"  do e_z  eu = TAILS[i]  do e_u  do e_end
    text Z "JMP _fail"  do e_line
  }
  when used_fail == 1 { text Z "_fail:\nSET r0 1\nSET r7 2\nSYS\nCOPY r7 r9\nSET r0 231\nSYS"  do e_line }
  when used_hex == 1 { text Z "_hex:\nSET r6 V__buf\nADDI r6 32\nCOPY r7 r2\n_hex_more:\nSUBI r6 1\nCOPY r1 r0\nANDI r1 15\nLOAD1 r1 - r1 1 V__hexd\nSTORE1 r6 - 1 0 r1\nSHRI r0 4\nSUBI r7 1\nJNE _hex_more\nSET r2 V__buf\nADDI r2 32\nSUB r2 r6\nJMP _put"  do e_line }
  when used_num == 1 { text Z "_num:\nSET r6 V__buf\nADDI r6 32\nSET r1 10\n_num_more:\nSUBI r6 1\nSET r2 0\nDIVREM r1\nADDI r2 48\nSTORE1 r6 - 1 0 r2\nCMPI r0 0\nJNE _num_more\nSET r2 V__buf\nADDI r2 32\nSUB r2 r6\nJMP _put"  do e_line }
  when used_put == 1 { text Z "_put:\n_put_more:\nCMPI r2 0\nJE _put_done\nSET r0 1\nSET r7 1\nSYS\nCMPI r0 0\nJLE _put_fail\nADD r6 r0\nSUB r2 r0\nJMP _put_more\n_put_done:\nRET\n_put_fail:\nSET r7 1\nSET r0 231\nSYS"  do e_line }
  text Z "SPACE V__sp 8\nSPACE V__fd 8\nSPACE V__n 8\nSPACE V__base 8\nSPACE V__st 144\nSPACE V__sa 16\nSPACE V__lfd 8\nSPACE V__lsa 8\nSPACE V__ms 8\nSPACE V__pfd 8"  do e_line
  text Z "TEXT V__one \"\\x01\\x00\\x00\\x00\""  do e_line
  text Z "TEXT V__tv5 \"\\x05\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\""  do e_line
  text Z "TEXT V__tv60 \"\\x3c\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\\x00\""  do e_line
  text Z "SPACE V__buf 32\nTEXT V__hexd \"0123456789abcdef\""  do e_line
  ; the program's positions, by name
  nsl = 0
  walk i from 0 to nsym { when ALLSL[i] == 1 and SYMB[SYO[i]] != 37 { ORDA[nsl] = i  nsl += 1 } }
  walk i from 1 to nsl {
    j1 = i
    walk {
      close when j1 == 0
      sa = ORDA[j1]  sb = ORDA[j1 - 1]  do symcmp
      close when cmpr != 0
      t1 = ORDA[j1]  ORDA[j1] = ORDA[j1 - 1]  ORDA[j1 - 1] = t1
      j1 -= 1
    }
  }
  walk i from 0 to nsl {
    do e_beg  text Z "SPACE"  do e_z  es = ORDA[i]  do e_slot  text Z "8"  do e_z  do e_end
  }
  walk i from 0 to ndt { OUTB[nout + i] = DTB[i] }
  nout += ndt
}
