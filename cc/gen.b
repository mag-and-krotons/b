; gen: the B assembly from the nodes (bcc.py's Gen: the analysis, the registers, values and conditions), in B.

whole OUTB u8       ; the assembly, line by line
whole DTB u8        ; the program's texts, as TEXT lines
whole DIG u8
whole ALLSL u8      ; per name: whether it is held somewhere (its SPACE is written unless it is an act's own)
whole FSLOT u64     ; per name: 1 + its place in its act's frame (0: the program's)
whole FRP u64       ; frames: per act, its own names then its walks' limits
whole FRS u64
whole FRN u64
whole WLIM u64      ; per walk node: its limit's name; what it uses (UPS, UPW) and what it writes (WRP)
whole WUS u64
whole WUN u64
whole WWS u64
whole WWN u64
whole UPS u64       ; uses: the walk being looked at (a stack), and every walk's, kept
whole UPW u64
whole WRS u64
whole KUS u64
whole KUW u64
whole KWR u64
whole ENS u64       ; where positions are held: (name, register) pairs; the current set is ENS[ces .. ces + cen)
whole ENR u64
whole ORDA u64
whole LOOPN u64     ; the walks being written: where each steps on, where it closes
whole LOOPO u64
whole TAILL u64     ; what fails: its label, its text, its length, its status
whole TAILT u64
whole TAILN u64
whole TAILS u64
whole MSGB u8
whole VREG u64

; ---- writing lines ----
act e_beg {
  shares e_first
  e_first = 1
}
act e_sep {
  shares e_first nout
  when e_first == 0 { OUTB[nout] = 32  nout += 1 }
  e_first = 0
}
act e_z {
  shares nout
  do e_sep  walk j from 0 to #Z { OUTB[nout + j] = Z[j] }  nout += #Z
}
act e_ch {
  shares ech nout
  OUTB[nout] = ech  nout += 1
}
act e_end {
  shares nout
  OUTB[nout] = 10  nout += 1
}
act e_line { do e_beg  do e_z  do e_end }
act e_dec {  ; eu, unsigned, in decimal, with no space before
  shares eu nout
  local nd0 v0
  v0 = eu
  nd0 = 0
  walk {
    DIG[nd0] = 48 + v0 % 10
    nd0 += 1
    v0 = v0 / 10
    close when v0 == 0
  }
  walk j from 0 to nd0 { OUTB[nout + j] = DIG[nd0 - 1 - j] }
  nout += nd0
}
act e_u { do e_sep  do e_dec }
act e_i {  ; eu, read as signed
  shares eu nout
  do e_sep
  when eu >= 0x8000000000000000 { OUTB[nout] = 45  nout += 1  eu = 0 - eu }
  do e_dec
}
act e_r {
  shares er eu nout
  do e_sep  OUTB[nout] = 114  nout += 1  eu = er  do e_dec
}
act e_lab {  ; label el: its hint (el & 15) and its number (el >> 4)
  shares el eu nout
  do e_sep
  hn0 = el & 15
  when hn0 == 0 { text Z "L" } else when hn0 == 1 { text Z "walk" } else when hn0 == 2 { text Z "step" }
  else when hn0 == 3 { text Z "closed" } else when hn0 == 4 { text Z "else" } else when hn0 == 5 { text Z "done" }
  else { text Z "fail" }
  walk j from 0 to #Z { OUTB[nout + j] = Z[j] }
  nout += #Z
  eu = el >> 4
  do e_dec
}
act e_def {
  shares ech
  do e_beg  do e_lab  ech = 58  do e_ch  do e_end
}
act e_jmp { do e_beg  do e_z  do e_lab  do e_end }          ; Z (an instruction) then label el
act e_symraw {
  shares es nout
  walk j from 0 to SYL[es] { OUTB[nout + j] = SYMB[SYO[es] + j] }  nout += SYL[es]
}
act e_slot {  ; name es as its data label: V_, then @ -> B_, # -> N_, ~ -> T_
  shares es nout
  do e_sep
  OUTB[nout] = 86  OUTB[nout + 1] = 95  nout += 2
  walk j from 0 to SYL[es] {
    c0 = SYMB[SYO[es] + j]
    when c0 == 64 { OUTB[nout] = 66  OUTB[nout + 1] = 95  nout += 2 }
    else when c0 == 35 { OUTB[nout] = 78  OUTB[nout + 1] = 95  nout += 2 }
    else when c0 == 126 { OUTB[nout] = 84  OUTB[nout + 1] = 95  nout += 2 }
    else { OUTB[nout] = c0  nout += 1 }
  }
}
act e_tl {
  shares etl eu nout
  do e_sep  OUTB[nout] = 84  nout += 1  eu = etl  do e_dec
}
act e_rest {  ; where name es rests: "r5 - 1 -8k" (an act's own) or "- - 1 V_name"
  shares es eu
  when FSLOT[es] != 0 {
    text Z "r5"  do e_z
    text Z "-"  do e_z
    text Z "1"  do e_z
    eu = 0 - 8 * FSLOT[es]  do e_i
  } else {
    text Z "-"  do e_z
    text Z "-"  do e_z
    text Z "1"  do e_z
    do e_slot
  }
}
act e_ix {  ; an index register (99: none) and its scale and displacement
  shares edisp eix er esc eu
  when eix == 99 { text Z "-"  do e_z  text Z "1"  do e_z } else { er = eix  do e_r  eu = esc  do e_u }
  eu = edisp  do e_i
}

; ---- labels, texts, failures ----
act label {
  shares el lcount lhint
  lcount += 1  el = (lcount << 4) | lhint
}

act text_add {  ; etl: a TEXT line for MSGB[0 .. nmsg)
  shares etl eu ndt nmsg nout ntexts
  local c1
  etl = ntexts
  ntexts += 1
  text Z "TEXT T"
  walk j from 0 to #Z { DTB[ndt + j] = Z[j] }
  ndt += #Z
  ; the number
  eu = etl
  local0 = nout
  do e_dec
  walk j from local0 to nout { DTB[ndt + j - local0] = OUTB[j] }
  ndt += nout - local0
  nout = local0
  DTB[ndt] = 32  DTB[ndt + 1] = 34  ndt += 2
  walk j from 0 to nmsg {
    c1 = MSGB[j]
    when c1 >= 32 and c1 < 127 and c1 != 34 and c1 != 92 { DTB[ndt] = c1  ndt += 1 }
    else {
      DTB[ndt] = 92  DTB[ndt + 1] = 120
      h0 = c1 >> 4
      when h0 < 10 { DTB[ndt + 2] = 48 + h0 } else { DTB[ndt + 2] = 87 + h0 }
      h0 = c1 & 15
      when h0 < 10 { DTB[ndt + 3] = 48 + h0 } else { DTB[ndt + 3] = 87 + h0 }
      ndt += 4
    }
  }
  DTB[ndt] = 34  DTB[ndt + 1] = 10  ndt += 2
}

act msg_line {  ; MSGB: "line N: " then Z then a newline
  shares mline nmsg
  nmsg = 0
  MSGB[0] = 108  MSGB[1] = 105  MSGB[2] = 110  MSGB[3] = 101  MSGB[4] = 32
  nmsg = 5
  v0 = mline
  nd0 = 0
  walk { DIG[nd0] = 48 + v0 % 10  nd0 += 1  v0 = v0 / 10  close when v0 == 0 }
  walk j from 0 to nd0 { MSGB[nmsg + j] = DIG[nd0 - 1 - j] }
  nmsg += nd0
  MSGB[nmsg] = 58  MSGB[nmsg + 1] = 32  nmsg += 2
  walk j from 0 to #Z { MSGB[nmsg + j] = Z[j] }
  nmsg += #Z
}
act msg_nl {
  shares nmsg
  MSGB[nmsg] = 10  nmsg += 1
}

act fail {  ; flab: a label where it fails, saying MSGB, with status fstat
  shares el etl flab fstat lhint nmsg ntails used_fail
  do text_add
  lhint = 6  do label
  flab = el
  used_fail = 1
  TAILL[ntails] = flab
  TAILT[ntails] = etl
  TAILN[ntails] = nmsg
  TAILS[ntails] = fstat
  ntails += 1
}

; ---- the analysis: what each walk uses and writes ----
act u_add {  ; uses: name uname += uw, in the dict at the top of the stack [ub, ue)
  shares ub ue uname uw
  local q
  q = ub
  walk {
    when q == ue { UPS[ue] = uname  UPW[ue] = uw  ue += 1  close }
    when UPS[q] == uname { UPW[q] += uw  close }
    q += 1
  }
}
act w_add {  ; writes: name wname, in the set [wb, we)
  shares wb we wname
  local q
  q = wb
  walk {
    when q == we { WRS[we] = wname  we += 1  close }
    close when WRS[q] == wname
    q += 1
  }
}
act w_whole {
  shares pc psym sym wname wwh
  psym = wwh  pc = 64  do prefixed  wname = sym  do w_add  psym = wwh  pc = 35  do prefixed  wname = sym  do w_add
}

act uses_e {  ; node ue_n, weight ue_w
  shares pc psym sym ue_n ue_w uname uw
  local e w
  e = ue_n
  w = ue_w
  when NK[e] == 2 { uname = N1[e]  uw = w  do u_add }
  else when NK[e] == 4 {
    psym = N1[e]  pc = 64  do prefixed  uname = sym  uw = 2 * w  do u_add
    ue_n = N4[e]  ue_w = w  do uses_e
  }
  else when NK[e] == 5 or NK[e] == 6 or NK[e] == 7 or NK[e] == 8 {
    ue_n = N2[e]  ue_w = w  do uses_e
    ue_n = N3[e]  ue_w = w  do uses_e
  }
  else when NK[e] == 9 { ue_n = N2[e]  ue_w = w  do uses_e }
}

act scan {  ; list sc_l at weight sc_w, into the dict [ub, ue) and the set [wb, we)
  shares ONE ibn nfr nkus nkwr nlimits pc psym sc_act sc_l sc_w star sym ub ue ue_n ue_w uname uw wb we wname wwh
  local l w i s k where ob oe owb owe lim e cb ce cwb cwe items
  l = sc_l
  w = sc_w
  walk i from 0 to N2[l] {
    s = LP[N1[l] + i]
    k = NK[s]
    when k == 31 { sc_l = N5[s]  sc_w = w  do scan  next }
    when k == 44 {
      wname = N1[s]  do w_add
      uname = N1[s]  uw = w  do u_add
      psym = N2[s]  pc = 64  do prefixed  uname = sym  uw = w  do u_add
      psym = N2[s]  pc = 35  do prefixed  uname = sym  uw = w  do u_add
    }
    when k == 45 {
      wname = N1[s]  do w_add
      uname = N1[s]  uw = w  do u_add
      ue_n = N2[s]  ue_w = w  do uses_e
    }
    when k == 46 or k == 49 { ue_n = N2[s]  ue_w = w  do uses_e }
    when k == 48 {
      wname = N1[s]  do w_add
      uname = N1[s]  uw = w  do u_add
      walk j from 0 to N2[N5[s]] { ue_n = LP[N1[N5[s]] + j]  ue_w = w  do uses_e }
    }
    when k == 26 or k == 38 or k == 28 or k == 43 or k == 47 or (k == 44 and N5[s] == 1) {
      when k == 38 or k == 44 { where = N3[s] } else { where = N2[s] }
      when NK[where] == 50 { ue_n = N2[where]  ue_w = w  do uses_e }
      else { psym = N1[where]  pc = 64  do prefixed  uname = sym  uw = w  do u_add }
    }
    when k == 29 { wwh = N1[s]  do w_whole }
    when k == 27 or k == 28 or k == 30 or k == 35 {
      wwh = N1[s]  do w_whole
      ue_n = N2[s]  ue_w = w  do uses_e
    }
    when k == 35 { ue_n = N3[s]  ue_w = w  do uses_e }
    when k == 32 or k == 33 {
      wname = N1[s]  do w_add
      uname = N1[s]  uw = w  do u_add
      ue_n = N2[s]  ue_w = w  do uses_e
      ue_n = N3[s]  ue_w = w  do uses_e
    }
    when k == 34 { ue_n = N2[s]  ue_w = w  do uses_e  ue_n = N3[s]  ue_w = w  do uses_e }
    when k == 36 { ue_n = N2[s]  ue_w = w  do uses_e }
    when k == 20 {
      e = N1[s]
      when NK[e] == 4 { ue_n = e  ue_w = w  do uses_e }
      else { uname = N1[e]  uw = w  do u_add  wname = N1[e]  do w_add }
      ue_n = N3[s]  ue_w = w  do uses_e
    } else when k == 21 {
      ; the walk's limit: "~n", or "%act.~n" in an act
      nb0 = 0
      when sc_act > 0 {
        a0 = ACTSYM[sc_act - 1]
        IB[0] = 37
        walk j from 0 to SYL[a0] { IB[1 + j] = SYMB[SYO[a0] + j] }
        nb0 = 1 + SYL[a0]
        IB[nb0] = 46
        nb0 += 1
      }
      IB[nb0] = 126
      nb0 += 1
      v0 = nlimits
      nd0 = 0
      walk { DIG[nd0] = 48 + v0 % 10  nd0 += 1  v0 = v0 / 10  close when v0 == 0 }
      walk j from 0 to nd0 { IB[nb0 + j] = DIG[nd0 - 1 - j] }
      ibn = nb0 + nd0
      do intern
      lim = sym
      nlimits += 1
      WLIM[s] = lim
      when sc_act > 0 { FRP[nfr] = lim  nfr += 1  FRN[sc_act - 1] += 1  FSLOT[lim] = FRN[sc_act - 1] }
      ; a new dict and set, above this one's
      ob = ub  oe = ue  owb = wb  owe = we
      ub = ue
      wb = we
      ue_n = N2[s]  ue_w = ONE  do uses_e
      ue_n = N3[s]  ue_w = ONE  do uses_e
      uname = N1[s]  uw = 4 * ONE  do u_add
      uname = lim  uw = 4 * ONE  do u_add
      wname = N1[s]  do w_add
      sc_l = N5[s]  sc_w = ONE  do scan
      ; kept for the walk
      WUS[s] = nkus
      WUN[s] = ue - ub
      walk j from ub to ue { KUS[nkus] = UPS[j]  KUW[nkus] = UPW[j]  nkus += 1 }
      WWS[s] = nkwr
      WWN[s] = we - wb
      walk j from wb to we { KWR[nkwr] = WRS[j]  nkwr += 1 }
      cwb = wb
      cwe = we
      ; back to this one's; what the walk writes, this one writes too
      ub = ob  ue = oe  wb = owb  we = owe
      walk j from 0 to cwe - cwb {
        wname = KWR[WWS[s] + j]
        do w_add
      }
    } else when k == 22 {
      sc_l = N5[s]  sc_w = w * 8  do scan
    } else when k == 23 {
      ue_n = N1[s]  ue_w = w  do uses_e
      sc_l = N2[s]  sc_w = w >> 2  do scan
      sc_l = N3[s]  sc_w = w >> 2  do scan
    } else when k == 26 or k == 37 {
      wwh = N1[s]  do w_whole
      when k == 37 { ue_n = N2[s]  ue_w = w  do uses_e }
    } else when k == 39 {
      wwh = N1[s]  do w_whole
      wwh = N2[s]  do w_whole
    } else when k == 38 or k == 42 or k == 40 or k == 41 or k == 49 {
      when k == 38 or k == 42 { ue_n = N2[s]  ue_w = w  do uses_e }
      when k == 40 {
        items = N5[s]
        walk j2 from 0 to N2[items] {
          e = LP[N1[items] + j2]
          when NK[e] == 61 {
            psym = N1[e]  pc = 64  do prefixed  uname = sym  uw = w  do u_add
            ue_n = N2[e]  ue_w = w  do uses_e
          } else when NK[e] != 60 { ue_n = N2[e]  ue_w = w  do uses_e }
        }
      }
      when k == 41 { wname = star  do w_add }
      when k == 49 { wname = star  do w_add }
    }
  }
}

; ---- where positions are held ----
act env_get {  ; greg: the register name gname is held in now (99: memory)
  shares cen ces gname greg
  greg = 99
  walk j from ces to ces + cen { when ENS[j] == gname { greg = ENR[j]  close } }
}
act reg {
  shares gname
  ALLSL[gname] = 1  do env_get
}

act get_in {  ; greg: where gname is held in the set [gs, gs + gn)
  shares gn gname greg gs
  greg = 99
  walk j from gs to gs + gn { when ENS[j] == gname { greg = ENR[j]  close } }
}

act load {  ; register lr = the value of position lname
  shares er es gname greg lname lr
  local r n
  r = lr
  n = lname
  gname = n  do reg
  when greg == 99 {
    do e_beg  text Z "LOAD8"  do e_z  er = r  do e_r  es = n  do e_rest  do e_end
  } else when greg != r {
    do e_beg  text Z "COPY"  do e_z  er = r  do e_r  er = greg  do e_r  do e_end
  }
}
act store {  ; position sname = register sr
  shares er es gname greg sname sr
  local r n
  r = sr
  n = sname
  gname = n  do reg
  when greg == 99 {
    do e_beg  text Z "STORE8"  do e_z  es = n  do e_rest  er = r  do e_r  do e_end
  } else when greg != r {
    do e_beg  text Z "COPY"  do e_z  er = greg  do e_r  er = r  do e_r  do e_end
  }
}

act into {  ; register ir = node in_e (a number or a position)
  shares er eu in_e ir lname lr
  when NK[in_e] == 1 {
    do e_beg  text Z "SET"  do e_z  er = ir  do e_r  eu = N1[in_e]  do e_u  do e_end
  } else {
    lr = ir  lname = N1[in_e]  do load
  }
}

act regof {  ; rof: the register already holding node ro_e (99: none)
  shares gname greg ro_e rof
  rof = 99
  when NK[ro_e] == 2 { gname = N1[ro_e]  do reg  rof = greg }
}

act base {  ; bas_r: a register holding whole bw's base (11 if it had to be loaded)
  shares bas_r bw er es gname greg pc psym sym
  psym = bw  pc = 64  do prefixed
  gname = sym  do reg
  when greg != 99 { bas_r = greg } else {
    es = sym
    do e_beg  text Z "LOAD8"  do e_z  er = 11  do e_r  text Z "-"  do e_z  text Z "-"  do e_z  text Z "1"  do e_z
    do e_slot  do e_end
    bas_r = 11
  }
}

; ---- addresses ----
act split {  ; at-node sp_e -> sp_idx (a node), sp_disp
  shares sp_disp sp_e sp_idx
  local e idx c
  e = sp_e
  idx = N4[e]
  sp_disp = 0
  when NK[idx] == 5 and (N1[idx] == 1 or N1[idx] == 2) and NK[N3[idx]] == 1 and N1[N3[idx]] < 0x10000000 {
    c = N1[N3[idx]]
    when N1[idx] == 1 { sp_disp = c * N3[e] } else { sp_disp = 0 - c * N3[e] }
    idx = N2[idx]
  }
  sp_idx = idx
}

act addr_free {  ; at-node af_e: afree 1 with aix (99: none), adisp, if nothing need be computed
  shares adisp af_e afree aix ro_e rof sp_disp sp_e sp_idx
  local e
  e = af_e
  sp_e = e  do split
  afree = 0
  when NK[sp_idx] == 1 and N1[sp_idx] < 0x80000000 {
    v0 = N1[sp_idx] * N3[e] + sp_disp
    when v0 < 0x80000000 or v0 >= 0x8000000000000000 { afree = 1  aix = 99  adisp = v0 }
  }
  when afree == 0 {
    ro_e = sp_idx  do regof
    when rof != 99 { afree = 1  aix = rof  adisp = sp_disp }
  }
}

act addr {  ; at-node ad_e -> aix, adisp (computing the index into r0 if it must)
  shares ad_e adisp af_e afree aix ex_e sp_disp sp_e sp_idx
  local e d
  e = ad_e
  af_e = e  do addr_free
  when afree == 0 {
    sp_e = e  do split
    d = sp_disp
    ex_e = sp_idx  do ex
    aix = 0
    adisp = d
  }
}

act load_at {  ; register la_d = at-node la_e
  shares ad_e adisp aix bas_r bw ech edisp eix er esc la_d la_e
  local e d ix dp b
  e = la_e
  d = la_d
  ad_e = e  do addr
  ix = aix  dp = adisp
  bw = N1[e]  do base
  b = bas_r
  do e_beg
  text Z "LOAD"  do e_z  ech = 48 + N2[e]  do e_ch
  er = d  do e_r  er = b  do e_r
  eix = ix  esc = N3[e]  edisp = dp  do e_ix
  do e_end
}

; ---- values ----
act imm32 {
  shares im_v isimm
  isimm = 0  when im_v < 0x80000000 or im_v >= 0xffffffff80000000 { isimm = 1 }
}

act ex {  ; r0 = node ex_e
  shares ex_e exa_acc exa_e
  exa_e = ex_e  exa_acc = 0  do exa
}

act exa {  ; register exa_acc = node exa_e (the register is kept from what is computed on the way)
  shares bo_acc bo_e busy el er eu exa_acc exa_e jc jt jw la_d la_e lhint lname lr
  local e acc f d busy0
  e = exa_e
  acc = exa_acc
  busy0 = busy
  when acc != 0 { busy = busy | (1 << acc) }
  when NK[e] == 1 { do e_beg  text Z "SET"  do e_z  er = acc  do e_r  eu = N1[e]  do e_u  do e_end }
  else when NK[e] == 2 { lr = acc  lname = N1[e]  do load }
  else when NK[e] == 3 {
    do e_beg  text Z "LOAD8"  do e_z  er = acc  do e_r  text Z "- - 1 V__sp"  do e_z  do e_end
    do e_beg  text Z "LOAD8"  do e_z  er = acc  do e_r  er = acc  do e_r  text Z "- 1 0"  do e_z  do e_end
  }
  else when NK[e] == 4 { la_e = e  la_d = acc  do load_at }
  else when NK[e] == 5 { bo_e = e  bo_acc = acc  do binop }
  else {
    lhint = 0  do label  f = el
    lhint = 0  do label  d = el
    jc = e  jt = f  jw = 0  do jump
    do e_beg  text Z "SET"  do e_z  er = acc  do e_r  text Z "1"  do e_z  do e_end
    text Z "JMP"  el = d  do e_jmp
    el = f  do e_def
    do e_beg  text Z "SET"  do e_z  er = acc  do e_r  text Z "0"  do e_z  do e_end
    el = d  do e_def
  }
  busy = busy0
}


act binop {  ; register bo_acc = bin node bo_e
  shares bo_acc bo_e busy er eu exa_acc exa_e im_v in_e ir isimm ro_e rof tt tt_a tt_div
  local e op a b r sh v t x n1 bacc
  e = bo_e
  bacc = bo_acc
  op = N1[e]
  a = N2[e]
  b = N3[e]
  ; a rotation: (x >> n) | (x << 64 - n), in either order, x a position
  x = 0
  when op == 7 and NK[a] == 5 and NK[b] == 5 and NK[N2[a]] == 2 and NK[N2[b]] == 2 and N1[N2[a]] == N1[N2[b]] and NK[N3[a]] == 1 and NK[N3[b]] == 1 {
    when N1[a] == 10 and N1[b] == 9 and N1[N3[a]] + N1[N3[b]] == 64 and N1[N3[a]] > 0 and N1[N3[a]] < 64 { x = N2[a]  n1 = N1[N3[a]] }
    when N1[a] == 9 and N1[b] == 10 and N1[N3[a]] + N1[N3[b]] == 64 and N1[N3[b]] > 0 and N1[N3[b]] < 64 { x = N2[a]  n1 = N1[N3[b]] }
  }
  im_v = N1[b]  do imm32
  when x != 0 {
    exa_e = x  exa_acc = bacc  do exa
    do e_beg  text Z "RORI"  do e_z  er = bacc  do e_r  eu = n1  do e_u  do e_end
  } else when NK[b] == 1 and op >= 1 and op <= 8 and op != 3 and op != 4 and op != 5 and isimm == 1 {
    exa_e = a  exa_acc = bacc  do exa
    do e_beg
    when op == 1 { text Z "ADDI" } else when op == 2 { text Z "SUBI" } else when op == 6 { text Z "ANDI" }
    else when op == 7 { text Z "ORI" } else { text Z "XORI" }
    do e_z  er = bacc  do e_r  eu = N1[b]  do e_i  do e_end
  } else when NK[b] == 1 and op >= 9 and op <= 11 {
    exa_e = a  exa_acc = bacc  do exa
    do e_beg
    when op == 9 { text Z "SHLI" } else when op == 10 { text Z "SHRI" } else { text Z "SARI" }
    do e_z  er = bacc  do e_r  eu = N1[b] & 63  do e_u  do e_end
  } else when NK[b] == 1 and op >= 3 and op <= 5 and N1[b] != 0 and (N1[b] & (N1[b] - 1)) == 0 {
    v = N1[b]
    sh = 0
    walk { close when (v >> sh) == 1  sh += 1 }
    exa_e = a  exa_acc = bacc  do exa
    when op == 3 { do e_beg  text Z "SHLI"  do e_z  er = bacc  do e_r  eu = sh  do e_u  do e_end }
    else when op == 4 { do e_beg  text Z "SHRI"  do e_z  er = bacc  do e_r  eu = sh  do e_u  do e_end }
    else when v - 1 < 0x80000000 { do e_beg  text Z "ANDI"  do e_z  er = bacc  do e_r  eu = v - 1  do e_u  do e_end }
    else {
      do e_beg  text Z "SET r1"  do e_z  eu = v - 1  do e_u  do e_end
      do e_beg  text Z "AND"  do e_z  er = bacc  do e_r  text Z "r1"  do e_z  do e_end
    }
  } else {
    when NK[b] == 1 or NK[b] == 2 {
      exa_e = a  exa_acc = bacc  do exa
      ro_e = b  do regof
      r = rof
      when r == 99 or (op >= 9 and op <= 11) { ir = 1  in_e = b  do into  r = 1 }
    } else when bacc != 0 and bacc != 2 and bacc != 11 {
      ; into a position's own register: the left side there first, then the right side in r0 (nothing else is
      ; held in r0, r2 or r11 meanwhile, so the right side may use them as it likes)
      exa_e = a  exa_acc = bacc  do exa
      exa_e = b  exa_acc = 0  do exa
      r = 0
      when op == 4 or op == 5 { text Z "COPY r1 r0"  do e_line  r = 1 }
    } else {
      tt_a = a
      tt_div = 0
      when op == 4 or op == 5 { tt_div = 1 }
      do take_temp
      t = tt
      when t != 99 {
        ; the other side, straight into a free register
        exa_e = b  exa_acc = t  do exa
        busy = busy | (1 << t)
        exa_e = a  exa_acc = bacc  do exa
        busy = busy & ~(1 << t)
        r = t
      } else {
        exa_e = b  exa_acc = 0  do exa
        text Z "PUSH r0"  do e_line
        exa_e = a  exa_acc = bacc  do exa
        text Z "POP r1"  do e_line
        r = 1
      }
    }
    when op >= 9 and op <= 11 and r != 1 { do e_beg  text Z "COPY r1"  do e_z  er = r  do e_r  do e_end }
    when op == 1 or op == 2 or op == 6 or op == 7 or op == 8 {
      do e_beg
      when op == 1 { text Z "ADD" } else when op == 2 { text Z "SUB" } else when op == 6 { text Z "AND" }
      else when op == 7 { text Z "OR" } else { text Z "XOR" }
      do e_z  er = bacc  do e_r  er = r  do e_r  do e_end
    } else when op == 3 { do e_beg  text Z "MUL"  do e_z  er = bacc  do e_r  er = r  do e_r  do e_end }
    else when op == 4 or op == 5 {
      ; division works in r0 and r2
      when bacc != 0 { do e_beg  text Z "COPY r0"  do e_z  er = bacc  do e_r  do e_end }
      text Z "SET r2 0"  do e_line
      do e_beg  text Z "DIVREM"  do e_z  er = r  do e_r  do e_end
      when op == 5 { do e_beg  text Z "COPY"  do e_z  er = bacc  do e_r  text Z "r2"  do e_z  do e_end }
      else when bacc != 0 { do e_beg  text Z "COPY"  do e_z  er = bacc  do e_r  text Z "r0"  do e_z  do e_end }
    } else {
      do e_beg
      when op == 9 { text Z "SHL" } else when op == 10 { text Z "SHR" } else { text Z "SAR" }
      do e_z  er = bacc  do e_r  do e_end
    }
  }
}

; ---- may a value be computed straight into the register of the position it goes to? ----
act occurs {  ; occ: whether position oc_name is read anywhere in node oc_e
  shares oc_e oc_name occ
  local e
  e = oc_e
  when NK[e] == 2 and N1[e] == oc_name { occ = 1 }
  else when NK[e] == 4 { oc_e = N4[e]  do occurs }
  else when NK[e] >= 5 and NK[e] <= 8 { oc_e = N2[e]  do occurs  oc_e = N3[e]  do occurs }
  else when NK[e] == 9 { oc_e = N2[e]  do occurs }
}
act into_safe {  ; isafe: node is_e may be computed into the register of position oc_name: the position is read,
  shares is_e isafe oc_e oc_name occ
  local e           ; if at all, only as the leftmost value, which is computed into that register last of all
  e = is_e
  isafe = 1
  walk {
    close when NK[e] != 5
    occ = 0  oc_e = N3[e]  do occurs
    when occ == 1 { isafe = 0  close }
    e = N2[e]
  }
  when isafe == 1 and not (NK[e] == 2 and N1[e] == oc_name) {
    occ = 0  oc_e = e  do occurs
    when occ == 1 { isafe = 0 }
  }
}

; ---- registers for what is half computed ----
act uses_r11 {  ; u11: whether computing node u_e loads a whole's base into r11 (its base not held)
  shares gname greg pc psym sym u11 u_e
  local e
  e = u_e
  when NK[e] == 4 {
    psym = N1[e]  pc = 64  do prefixed
    gname = sym  do env_get
    when greg == 99 { u11 = 1 }
    u_e = N4[e]  do uses_r11
  } else when NK[e] >= 5 and NK[e] <= 8 {
    u_e = N2[e]  do uses_r11
    u_e = N3[e]  do uses_r11
  } else when NK[e] == 9 { u_e = N2[e]  do uses_r11 }
}
act uses_r2 {  ; u2: whether computing node u_e divides (which uses r2)
  shares u2 u_e
  local e
  e = u_e
  when NK[e] == 5 and (N1[e] == 4 or N1[e] == 5) {
    when not (NK[N3[e]] == 1 and N1[N3[e]] != 0 and (N1[N3[e]] & (N1[N3[e]] - 1)) == 0) { u2 = 1 }
  }
  when NK[e] == 4 { u_e = N4[e]  do uses_r2 }
  else when NK[e] >= 5 and NK[e] <= 8 { u_e = N2[e]  do uses_r2  u_e = N3[e]  do uses_r2 }
  else when NK[e] == 9 { u_e = N2[e]  do uses_r2 }
}
act take_temp {  ; tt: a register free while node tt_a is computed (99: none); tt_div: this operation divides
  shares busy cen ces nvreg regmask tt tt_a tt_div u11 u2 u_e
  local cand k i held
  tt = 99
  u11 = 0  u_e = tt_a  do uses_r11
  u2 = 0  u_e = tt_a  do uses_r2
  when ((busy >> 11) & 1) == 0 and u11 == 0 { tt = 11 }
  else when ((busy >> 2) & 1) == 0 and u2 == 0 and tt_div == 0 { tt = 2 }
  else {
    walk k from 0 to nvreg {
      cand = VREG[k]
      held = (busy >> cand) & 1
      walk i from ces to ces + cen { when ENR[i] == cand { held = 1  close } }
      when held == 0 { tt = cand  regmask = regmask | (1 << cand)  close }
    }
  }
}

; ---- conditions ----
act jump {  ; jump to label jt if node jc is (jw 1) or is not (jw 0)
  shares busy el er eu ex_e exa_acc exa_e im_v in_e ir isimm jc jt jw lhint ro_e rof tt tt_a tt_div
  local c t w skip a b op ra rb r
  c = jc
  t = jt
  w = jw
  when NK[c] == 9 {
    jc = N2[c]  jt = t  jw = 1 - w  do jump
  } else when NK[c] == 7 or NK[c] == 8 {
    when (NK[c] == 7 and w == 0) or (NK[c] == 8 and w == 1) {
      jc = N2[c]  jt = t  jw = w  do jump
      jc = N3[c]  jt = t  jw = w  do jump
    } else {
      lhint = 0  do label  skip = el
      jc = N2[c]  jt = skip  jw = 1 - w  do jump
      jc = N3[c]  jt = t  jw = w  do jump
      el = skip  do e_def
    }
  } else when NK[c] == 6 {
    op = N1[c]
    when w == 0 {
      when op == 21 { op = 22 } else when op == 22 { op = 21 } else when op == 23 { op = 26 }
      else when op == 24 { op = 25 } else when op == 25 { op = 24 } else { op = 23 }
    }
    a = N2[c]
    b = N3[c]
    when NK[b] == 1 or NK[b] == 2 {
      ro_e = a  do regof
      ra = rof
      when ra == 99 { ex_e = a  do ex  ra = 0 }
      im_v = N1[b]  do imm32
      when NK[b] == 1 and isimm == 1 {
        do e_beg  text Z "CMPI"  do e_z  er = ra  do e_r  eu = N1[b]  do e_i  do e_end
      } else {
        ro_e = b  do regof
        rb = rof
        when rb == 99 { ir = 1  in_e = b  do into  rb = 1 }
        do e_beg  text Z "CMP"  do e_z  er = ra  do e_r  er = rb  do e_r  do e_end
      }
    } else {
      tt_a = a  tt_div = 0  do take_temp
      rb = tt
      when rb != 99 {
        exa_e = b  exa_acc = rb  do exa
        busy = busy | (1 << rb)
        ex_e = a  do ex
        busy = busy & ~(1 << rb)
        do e_beg  text Z "CMP r0"  do e_z  er = rb  do e_r  do e_end
      } else {
        ex_e = b  do ex
        text Z "PUSH r0"  do e_line
        ex_e = a  do ex
        text Z "POP r1"  do e_line
        text Z "CMP r0 r1"  do e_line
      }
    }
    when op == 21 { text Z "JE" } else when op == 22 { text Z "JNE" } else when op == 23 { text Z "JB" }
    else when op == 24 { text Z "JBE" } else when op == 25 { text Z "JA" } else { text Z "JAE" }
    el = t  do e_jmp
  } else {
    ro_e = c  do regof
    r = rof
    when r == 99 { ex_e = c  do ex  r = 0 }
    do e_beg  text Z "CMPI"  do e_z  er = r  do e_r  text Z "0"  do e_z  do e_end
    when w == 1 { text Z "JNE" } else { text Z "JE" }
    el = t  do e_jmp
  }
}
