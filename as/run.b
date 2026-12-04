; as/run: ASRC, the B assembly, into ELF: elfn bytes of a static x86-64 executable (as/defs.b first)
; ---- the assembly ----
make TS 8
make TLN 8
make TQ 8
make ASTRB #ASRC + 16
make NAMES #ASRC + 16
make LH 16384
make LO 16384
make LN 16384
make LK 16384
make LV 16384
make CODE 2 * #ASRC + 64
make DB 2 * #ASRC + 4096
make FXP #ASRC + 1
make FXO #ASRC + 1
make FXN #ASRC + 1
make FXL #ASRC + 1
make FXK #ASRC + 1
make MEMB 8
npool = 0
cp = 0
dp = 0
nfix = 0
rforce = 0

walk pas from 0 to 2 {
  ln = 0
  ls = 0
  walk q0 from 0 to #ASRC + 1 {
    when q0 == #ASRC or ASRC[q0] == 10 {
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
  when FXK[f] == 1 { CODE.4[FXP[f]] = 0x400000 + 176 + LV[lf] } else { CODE.4[FXP[f]] = LV[lf] - (FXP[f] + 4) }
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
elfn = doff + dsz
