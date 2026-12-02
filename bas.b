; bas: the B assembly, assembled straight to x86-64 machine code in a static ELF executable: bas.py, written in B.
;   bas PROGRAM.s PROGRAM
; Every byte of the executable is written here, as bas.py writes it: the data first (TEXT, SPACE), then the code,
; then every jump's distance, then the ELF header, its two segments, the code and the data.

whole SRC u8        ; the assembly
whole CODE u8
whole DB u8         ; the data's bytes
whole ELF u8
whole TS u64        ; this line's tokens: where each starts, how long, whether it is text in quotes
whole TLN u64
whole TQ u8
whole STRB u8       ; a quoted token's bytes
whole NAMES u8      ; every label's name, one after another
whole LH u64        ; labels (code: kind 1, data: kind 2): hash, name (where in NAMES, how long), kind, value
whole LO u64
whole LN u64
whole LK u8
whole LV u64
whole FXP u64       ; jumps: where their distance goes, the label's name, the line
whole FXO u64
whole FXN u64
whole FXL u64
whole MN u8         ; the instructions' names
whole OH u64        ; instruction names by hash: hash, id
whole OI u64
whole OPV u64       ; per instruction: its opcode or extension
whole OUTF u8
whole MEMB u8        ; one memory operand's bytes

; ---- labels ----
act hash_span {  ; hs: the hash of hb[ho .. ho + hl) in SRC (hk 0) or NAMES (hk 1) or MN (hk 2)
  shares hk hl ho hs
  hs = 1469598103934665603
  walk hj from 0 to hl {
    when hk == 0 { hcv = SRC[ho + hj] } else when hk == 1 { hcv = NAMES[ho + hj] } else { hcv = MN[ho + hj] }
    hs = (hs ^ hcv) * 1099511628211
  }
}

act label_find {  ; the label named SRC[ho .. ho + hl) of kind lk0: lf (its slot), lfound
  shares hk hl ho hs lf lfound lk0
  hk = 0
  do hash_span
  lf = (hs * 0x9e3779b97f4a7c15) >> 50
  lfound = 0
  walk {
    close when LK[lf] == 0
    when LH[lf] == hs and LK[lf] == lk0 and LN[lf] == hl {
      same = 1
      walk hj from 0 to hl { when NAMES[LO[lf] + hj] != SRC[ho + hj] { same = 0  close } }
      when same == 1 { lfound = 1  close }
    }
    lf = (lf + 1) & 16383
  }
}

act label_add {  ; the label named SRC[ho .. ho + hl), of kind lk0, has value lval
  shares hl ho hs lf lfound lk0 ln lval npool
  do label_find
  when lfound == 1 { say "line ", ln + 1, ": label twice\n"  end 1 }
  LH[lf] = hs
  LO[lf] = npool
  LN[lf] = hl
  LK[lf] = lk0
  LV[lf] = lval
  walk hj from 0 to hl { NAMES[npool + hj] = SRC[ho + hj] }
  npool += hl
}

; ---- one line into tokens ----
act tokens {  ; SRC[ls .. le) -> nt tokens
  shares hc hv le ln ls nt
  nt = 0
  sp = 0
  q = ls
  walk {
    close when q >= le
    ch = SRC[q]
    when ch == 32 or ch == 9 or ch == 13 { q += 1  next }
    close when ch == 59
    when nt == 8 { say "line ", ln + 1, ": too many words\n"  end 1 }
    when ch == 34 {
      TS[nt] = sp
      TQ[nt] = 1
      q += 1
      walk {
        when q >= le { say "line ", ln + 1, ": unterminated text\n"  end 1 }
        close when SRC[q] == 34
        when SRC[q] == 92 {
          e = SRC[q + 1]
          when e == 120 {
            hc = SRC[q + 2]  do hexdigit  h1 = hv
            hc = SRC[q + 3]  do hexdigit
            STRB[sp] = h1 * 16 + hv
            q += 4
          } else {
            when e == 110 { STRB[sp] = 10 } else when e == 116 { STRB[sp] = 9 } else when e == 48 { STRB[sp] = 0 } else { STRB[sp] = e }
            q += 2
          }
        } else {
          STRB[sp] = SRC[q]
          q += 1
        }
        sp += 1
      }
      TLN[nt] = sp - TS[nt]
      q += 1
    } else {
      TS[nt] = q
      TQ[nt] = 0
      walk {
        close when q >= le
        ch = SRC[q]
        close when ch == 32 or ch == 9 or ch == 13 or ch == 59
        q += 1
      }
      TLN[nt] = q - TS[nt]
    }
    nt += 1
  }
}

act hexdigit {
  shares hc hv
  hv = 0
  when hc >= 48 and hc <= 57 { hv = hc - 48 }
  when hc >= 97 and hc <= 102 { hv = hc - 87 }
  when hc >= 65 and hc <= 70 { hv = hc - 55 }
}

act opcode {  ; oid: the instruction named by token 0 (0: none)
  shares hk hl ho hs nops oid
  ho = TS[0]
  hl = TLN[0]
  hk = 0
  do hash_span
  oid = 0
  walk oq from 0 to nops { when OH[oq] == hs { oid = OI[oq]  close } }
}

act reg {  ; rv: token ti as a register r0 .. r15
  shares ln rv ti
  rs0 = TS[ti]
  rl0 = TLN[ti]
  rv = 99
  when SRC[rs0] == 114 {
    when rl0 == 2 { rv = SRC[rs0 + 1] - 48 }
    when rl0 == 3 and SRC[rs0 + 1] == 49 { rv = 10 + SRC[rs0 + 2] - 48 }
  }
  when rv > 15 { say "line ", ln + 1, ": not a register\n"  end 1 }
}

act num {  ; nv: token ti as a number, or a data label (+ n)
  shares hc hl ho hv lf lfound lk0 ln nv ti
  ho = TS[ti]
  hl = TLN[ti]
  lk0 = 2
  do label_find
  when lfound == 1 { nv = 0x10000000 + LV[lf] } else {
    plus = hl
    walk pj from 0 to hl { when SRC[ho + pj] == 43 { plus = pj  close } }
    nbase = 0
    nfrom = ho
    nlen = hl
    when plus < hl {
      hl = plus
      do label_find
      when lfound == 1 { nbase = 0x10000000 + LV[lf]  nfrom = ho + plus + 1  nlen = TLN[ti] - plus - 1 }
    }
    neg = 0
    when SRC[nfrom] == 45 { neg = 1  nfrom += 1  nlen -= 1 }
    nv = 0
    when nlen > 2 and SRC[nfrom] == 48 and SRC[nfrom + 1] == 120 {
      walk pj from 2 to nlen { hc = SRC[nfrom + pj]  do hexdigit  nv = nv * 16 + hv }
    } else {
      walk pj from 0 to nlen {
        dch = SRC[nfrom + pj]
        when dch < 48 or dch > 57 { say "line ", ln + 1, ": not a number or data label\n"  end 1 }
        nv = nv * 10 + dch - 48
      }
    }
    when neg == 1 { nv = 0 - nv }
    nv = nv + nbase
  }
}

act dash {  ; isdash: whether token ti is "-"
  shares isdash ti
  isdash = 0
  when TLN[ti] == 1 and SRC[TS[ti]] == 45 { isdash = 1 }
}

; ---- bytes into the code ----
act b1 {
  shares bv cp
  CODE[cp] = bv  cp += 1
}
act b4 {
  shares bv cp
  CODE.4[cp] = bv  cp += 4
}
act b8 {
  shares bv cp
  CODE.8[cp] = bv  cp += 8
}
act rex {  ; from rw, rr, rx, rb, rforce
  shares bv rb rforce rr rw rx
  bv = 64 | (rw << 3) | ((rr >> 3) << 2) | ((rx >> 3) << 1) | (rb >> 3)
  when bv != 64 or rforce == 1 { do b1 }
  rforce = 0
}
act modrr {
  shares bv mreg mrm
  bv = 192 | ((mreg & 7) << 3) | (mrm & 7)  do b1
}

act mem {  ; tokens ti .. ti + 3 (base index scale disp), with register field mreg -> mx, mb, the bytes in MEMB
  shares isdash mb mreg mx nv rv ti
  do dash
  mbn = isdash
  mbr = 0
  when isdash == 0 { do reg  mbr = rv }
  ti += 1
  do dash
  mxn = isdash
  mxr = 0
  when isdash == 0 { do reg  mxr = rv }
  ti += 1
  sc = SRC[TS[ti]] - 48
  ss = 0
  when sc == 2 { ss = 1 } else when sc == 4 { ss = 2 } else when sc == 8 { ss = 3 }
  ti += 1
  do num
  xi = 4
  when mxn == 0 { xi = mxr }
  mm = 0x80
  bb = mbr
  when mbn == 1 { mm = 0  bb = 5 }
  MEMB[0] = mm | ((mreg & 7) << 3) | 4
  MEMB[1] = (ss << 6) | ((xi & 7) << 3) | (bb & 7)
  MEMB.4[2] = nv
  mx = mxr
  mb = mbr
}
act memout {
  shares bv
  walk mq from 0 to 6 { bv = MEMB[mq]  do b1 }
}

act jump {  ; the opcode bytes are written; the distance goes in when every label is known (token jt)
  shares bv cp jt ln nfix
  FXP[nfix] = cp
  FXO[nfix] = TS[jt]
  FXN[nfix] = TLN[jt]
  FXL[nfix] = ln
  nfix += 1
  bv = 0
  do b4
}

act line {  ; one line of code
  shares bv cp hl ho jt lk0 ln lval mb mreg mrm mx nt nv oid rb rforce rr rv rw rx ti
  when nt == 0 { next0 = 1 } else { next0 = 0 }
  when next0 == 0 {
    ; a label
    when nt == 1 and SRC[TS[0] + TLN[0] - 1] == 58 {
      ho = TS[0]  hl = TLN[0] - 1  lk0 = 1  lval = cp
      do label_add
    } else {
      do opcode
      when oid == 0 { say "line ", ln + 1, ": unknown instruction\n"  end 1 }
      when oid == 48 or oid == 49 { oid = 0 }
      when oid == 1 {                                     ; SET
        ti = 1  do reg  d = rv
        ti = 2  do num
        when nv < 0x100000000 {
          rw = 0 rr = 0 rx = 0 rb = d  do rex
          bv = 0xb8 + (d & 7)  do b1
          bv = nv  do b4
        } else {
          rw = 1 rr = 0 rx = 0 rb = d  do rex
          bv = 0xb8 + (d & 7)  do b1
          bv = nv  do b8
        }
      }
      when oid == 2 {                                     ; COPY
        ti = 1  do reg  d = rv
        ti = 2  do reg  s = rv
        when d != s {
          rw = 1 rr = s rx = 0 rb = d  do rex
          bv = 0x89  do b1
          mreg = s  mrm = d  do modrr
        }
      }
      when oid >= 3 and oid <= 8 {                        ; ADD SUB AND OR XOR CMP
        ti = 1  do reg  d = rv
        ti = 2  do reg  s = rv
        rw = 1 rr = s rx = 0 rb = d  do rex
        bv = OPV[oid]  do b1
        mreg = s  mrm = d  do modrr
      }
      when oid == 9 {                                     ; MUL
        ti = 1  do reg  d = rv
        ti = 2  do reg  s = rv
        rw = 1 rr = d rx = 0 rb = s  do rex
        bv = 0x0f  do b1
        bv = 0xaf  do b1
        mreg = d  mrm = s  do modrr
      }
      when oid >= 10 and oid <= 15 {                      ; ADDI ORI ANDI SUBI XORI CMPI
        ti = 1  do reg  d = rv
        ti = 2  do num
        rw = 1 rr = 0 rx = 0 rb = d  do rex
        when nv + 128 < 256 {
          bv = 0x83  do b1
          mreg = OPV[oid]  mrm = d  do modrr
          bv = nv  do b1
        } else {
          bv = 0x81  do b1
          mreg = OPV[oid]  mrm = d  do modrr
          bv = nv  do b4
        }
      }
      when oid >= 16 and oid <= 18 {                      ; SHL SHR SAR
        ti = 1  do reg  d = rv
        rw = 1 rr = 0 rx = 0 rb = d  do rex
        bv = 0xd3  do b1
        mreg = OPV[oid]  mrm = d  do modrr
      }
      when oid == 66 {                                    ; RORI
        ti = 1  do reg  d = rv
        ti = 2  do num
        rw = 1 rr = 0 rx = 0 rb = d  do rex
        bv = 0xc1  do b1
        mreg = 1  mrm = d  do modrr
        bv = nv & 63  do b1
      }
      when oid >= 19 and oid <= 21 {                      ; SHLI SHRI SARI
        ti = 1  do reg  d = rv
        ti = 2  do num
        rw = 1 rr = 0 rx = 0 rb = d  do rex
        bv = 0xc1  do b1
        mreg = OPV[oid]  mrm = d  do modrr
        bv = nv & 63  do b1
      }
      when oid == 22 {                                    ; DIVREM
        ti = 1  do reg  s = rv
        rw = 1 rr = 0 rx = 0 rb = s  do rex
        bv = 0xf7  do b1
        mreg = 6  mrm = s  do modrr
      }
      when oid >= 23 and oid <= 26 {                      ; LOAD1 2 4 8
        ti = 1  do reg  d = rv
        ti = 2  mreg = d  do mem
        rw = 0
        when oid == 26 { rw = 1 }
        rr = d  rx = mx  rb = mb  do rex
        when oid == 23 { bv = 0x0f do b1  bv = 0xb6 do b1 }
        when oid == 24 { bv = 0x0f do b1  bv = 0xb7 do b1 }
        when oid >= 25 { bv = 0x8b do b1 }
        do memout
      }
      when oid >= 27 and oid <= 30 {                      ; STORE1 2 4 8
        ti = 5  do reg  s = rv
        ti = 1  mreg = s  do mem
        when oid == 28 { bv = 0x66 do b1 }
        rw = 0
        when oid == 30 { rw = 1 }
        when oid == 27 { rforce = 1 }
        rr = s  rx = mx  rb = mb  do rex
        when oid == 27 { bv = 0x88 } else { bv = 0x89 }
        do b1
        do memout
      }
      when oid >= 50 and oid <= 65 {                      ; ADDM.. SUBM.. ADDMI.. SUBMI..
        k0 = oid - 50
        wsel = k0 & 3
        msub = (k0 >> 2) & 1
        mimm = k0 >> 3
        when mimm == 1 {
          ti = 5  do num  ival = nv
          when msub == 1 { mreg = 5 } else { mreg = 0 }
          ti = 1  do mem
          when wsel == 1 { bv = 0x66 do b1 }
          rw = 0
          when wsel == 3 { rw = 1 }
          when wsel == 0 { rforce = 1 }
          rr = 0  rx = mx  rb = mb  do rex
          when wsel == 0 { bv = 0x80 } else { bv = 0x83 }
          do b1
          do memout
          bv = ival  do b1
        } else {
          ti = 5  do reg  s = rv
          ti = 1  mreg = s  do mem
          when wsel == 1 { bv = 0x66 do b1 }
          rw = 0
          when wsel == 3 { rw = 1 }
          when wsel == 0 { rforce = 1 }
          rr = s  rx = mx  rb = mb  do rex
          bv = 0
          when msub == 1 { bv = 0x28 }
          when wsel != 0 { bv += 1 }
          do b1
          do memout
        }
      }
      when oid == 31 {                                    ; WALK
        ti = 1  do reg  p = rv
        ti = 2  do reg  lim = rv
        rw = 1 rr = 0 rx = 0 rb = p  do rex
        bv = 0x83  do b1
        mreg = 0  mrm = p  do modrr
        bv = 1  do b1
        rw = 1 rr = lim rx = 0 rb = p  do rex
        bv = 0x39  do b1
        mreg = lim  mrm = p  do modrr
        bv = 0x0f  do b1
        bv = 0x82  do b1
        jt = 3  do jump
      }
      when oid == 32 { bv = 0xe9  do b1  jt = 1  do jump }                       ; JMP
      when oid >= 33 and oid <= 42 { bv = 0x0f do b1  bv = OPV[oid]  do b1  jt = 1  do jump }
      when oid == 43 { bv = 0xe8  do b1  jt = 1  do jump }                       ; CALL
      when oid == 44 { bv = 0xc3  do b1 }                                         ; RET
      when oid == 45 or oid == 46 {                       ; PUSH POP
        ti = 1  do reg  d = rv
        rw = 0 rr = 0 rx = 0 rb = d  do rex
        when oid == 45 { bv = 0x50 + (d & 7) } else { bv = 0x58 + (d & 7) }
        do b1
      }
      when oid == 47 { bv = 0x0f  do b1  bv = 0x05  do b1 }                      ; SYS
    }
  }
}

act data_line {  ; TEXT and SPACE: the data's bytes, each 8-aligned
  shares dp hl ho lk0 lval nv oid ti
  do opcode
  when oid == 48 or oid == 49 {
    walk { close when dp % 8 == 0  DB[dp] = 0  dp += 1 }
    ho = TS[1]  hl = TLN[1]  lk0 = 2  lval = dp
    do label_add
    when oid == 48 { walk tq from 0 to TLN[2] { DB[dp] = STRB[TS[2] + tq]  dp += 1 } }
    else { ti = 2  do num  walk tq from 0 to nv { DB[dp] = 0  dp += 1 } }
  }
}

; ---- the instructions' names ----
text MN "SET COPY ADD SUB AND OR XOR CMP MUL ADDI ORI ANDI SUBI XORI CMPI SHL SHR SAR SHLI SHRI SARI DIVREM LOAD1 LOAD2 LOAD4 LOAD8 STORE1 STORE2 STORE4 STORE8 WALK JMP JB JAE JE JNE JBE JA JL JGE JLE JG CALL RET PUSH POP SYS TEXT SPACE ADDM1 ADDM2 ADDM4 ADDM8 SUBM1 SUBM2 SUBM4 SUBM8 ADDMI1 ADDMI2 ADDMI4 ADDMI8 SUBMI1 SUBMI2 SUBMI4 SUBMI8 RORI "
make OH 80
make OI 80
nops = 0
st0 = 0
walk q from 0 to #MN {
  when MN[q] == 32 {
    ho = st0  hl = q - st0  hk = 2
    do hash_span
    OH[nops] = hs
    OI[nops] = nops + 1
    nops += 1
    st0 = q + 1
  }
}
make OPV 80
OPV[3] = 0x01  OPV[4] = 0x29  OPV[5] = 0x21  OPV[6] = 0x09  OPV[7] = 0x31  OPV[8] = 0x39
OPV[10] = 0  OPV[11] = 1  OPV[12] = 4  OPV[13] = 5  OPV[14] = 6  OPV[15] = 7
OPV[16] = 4  OPV[17] = 5  OPV[18] = 7  OPV[19] = 4  OPV[20] = 5  OPV[21] = 7
OPV[33] = 0x82  OPV[34] = 0x83  OPV[35] = 0x84  OPV[36] = 0x85  OPV[37] = 0x86  OPV[38] = 0x87
OPV[39] = 0x8c  OPV[40] = 0x8d  OPV[41] = 0x8e  OPV[42] = 0x8f

; ---- the assembly ----
take SRC from arg 1
make TS 8
make TLN 8
make TQ 8
make STRB #SRC + 16
make NAMES #SRC + 16
make LH 16384
make LO 16384
make LN 16384
make LK 16384
make LV 16384
make CODE 2 * #SRC + 64
make DB 2 * #SRC + 4096
make FXP #SRC + 1
make FXO #SRC + 1
make FXN #SRC + 1
make FXL #SRC + 1
make MEMB 8
npool = 0
cp = 0
dp = 0
nfix = 0
rforce = 0

walk pas from 0 to 2 {
  ln = 0
  ls = 0
  walk q0 from 0 to #SRC + 1 {
    when q0 == #SRC or SRC[q0] == 10 {
      le = q0
      do tokens
      when nt > 0 {
        when pas == 0 { do data_line } else {
          do opcode
          when oid != 48 and oid != 49 { do line }
        }
      }
      ln += 1
      ls = q0 + 1
    }
  }
}
; every jump's distance
walk f from 0 to nfix {
  ho = FXO[f]  hl = FXN[f]  lk0 = 1
  do label_find
  when lfound == 0 { say "line ", FXL[f] + 1, ": no label\n"  end 1 }
  CODE.4[FXP[f]] = LV[lf] - (FXP[f] + 4)
}
; the executable
hdr = 176
doff = (hdr + cp + 4095) & (0 - 4096)
dsz = dp
dmem = dp
when dmem < 8 { dmem = 8 }
make ELF doff + dsz
ELF.4[0] = 0x464c457f
ELF[4] = 2  ELF[5] = 1  ELF[6] = 1
ELF.2[16] = 2
ELF.2[18] = 0x3e
ELF.4[20] = 1
ELF.8[24] = 0x400000 + hdr
ELF.8[32] = 64
ELF.8[40] = 0
ELF.4[48] = 0
ELF.2[52] = 64
ELF.2[54] = 56
ELF.2[56] = 2
ELF.4[64] = 1  ELF.4[68] = 5  ELF.8[72] = 0  ELF.8[80] = 0x400000  ELF.8[88] = 0x400000
ELF.8[96] = hdr + cp  ELF.8[104] = hdr + cp  ELF.8[112] = 0x1000
ELF.4[120] = 1  ELF.4[124] = 6  ELF.8[128] = doff  ELF.8[136] = 0x10000000  ELF.8[144] = 0x10000000
ELF.8[152] = dsz  ELF.8[160] = dmem  ELF.8[168] = 0x1000
walk q from 0 to cp { ELF[hdr + q] = CODE[q] }
walk q from 0 to dsz { ELF[doff + q] = DB[q] }
give ELF doff + dsz to arg 2 runnable
