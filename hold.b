; hold: what a node holds. A text is named by where each of its symbols stands on the structure: at every position the
; walks of 4 arriving and 4 leaving (half a lap away), their remainders (know.b's key), and the symbol there, folded in
; order, and the text's length. At rest a store is a directory: each text in NAME.txt, NAME its name in 16 hex digits;
; a file whose text does not give its name is not held. The state: the names held, ascending, folded.
;
;   text_name    KNT -> hname
;   hold_load    HDIR0 (the store's path and a 0) -> HN[0 .. nheld) the names held, ascending; HT the texts one after
;                another in that order, HO and HL where each begins and how long it is
;   hold_state   -> hstate
;   hold_path    hname, HDIR0 -> HPW: the store's path for that name, and a 0
;   hold_put     KNT -> its name (hname), and NAME.txt written, if not held already
use "know.b"

whole HDIR0 u8
whole HPW u8
whole HDL u8        ; the store's entries
whole HN u64
whole HT u8
whole HO u64
whole HL u64
whole HTMP u8
whole HX u8

act text_name {
  shares bd bv hname knkey knt knw w0 w1 w2 w3
  h = 1469598103934665603
  knw = 4
  walk p from 0 to #KNT {
    knt = p
    do know_key
    h = (h ^ knkey) * 1099511628211
    h = (h ^ KNT[p]) * 1099511628211
  }
  h = (h ^ #KNT) * 1099511628211
  hname = h
}

act hold_path {
  shares hname
  make HPW #HDIR0 + 21
  walk j from 0 to #HDIR0 - 1 { HPW[j] = HDIR0[j] }
  q = #HDIR0 - 1
  HPW[q] = 47
  text HX "0123456789abcdef"
  walk j from 0 to 16 { HPW[q + 1 + j] = HX[(hname >> (60 - 4 * j)) & 15] }
  HPW[q + 17] = 46  HPW[q + 18] = 116  HPW[q + 19] = 120  HPW[q + 20] = 116
  make HTMP #HPW + 1
  walk j from 0 to #HPW { HTMP[j] = HPW[j] }
  HTMP[#HPW] = 0
  swap HPW HTMP
}

act hold_load {
  shares bd bv hname knkey knt knw nheld w0 w1 w2 w3
  local q nb0 ln v ok total t
  list HDL from path HDIR0
  make HN 4096
  nheld = 0
  q = 0
  walk {
    close when q >= #HDL
    nb0 = q + 19
    ln = 0
    walk { close when HDL[nb0 + ln] == 0  ln += 1 }
    when ln == 20 and HDL[nb0 + 16] == 46 and HDL[nb0 + 17] == 116 and HDL[nb0 + 18] == 120 and HDL[nb0 + 19] == 116 {
      v = 0
      ok = 1
      walk j from 0 to 16 {
        c = HDL[nb0 + j]
        when c >= 48 and c <= 57 { v = (v << 4) | (c - 48) } else when c >= 97 and c <= 102 { v = (v << 4) | (c - 87) } else { ok = 0 }
      }
      when ok == 1 and nheld < 4096 {
        hname = v  do hold_path
        take KNT from path HPW
        do text_name
        when hname == v { HN[nheld] = v  nheld += 1 } else {
          make HTMP 20
          walk j from 0 to 20 { HTMP[j] = HDL[nb0 + j] }
          say "  not held: ", raw HTMP 20, " (its text does not give its name)\n"
        }
      }
    }
    q += HDL.2[q + 16]
  }
  ; ascending
  walk i from 1 to nheld {
    j = i
    walk {
      close when j == 0
      close when HN[j - 1] <= HN[j]
      t = HN[j]  HN[j] = HN[j - 1]  HN[j - 1] = t
      j -= 1
    }
  }
  ; the texts, one after another
  total = 0
  make HO nheld + 1
  make HL nheld + 1
  walk i from 0 to nheld {
    hname = HN[i]  do hold_path
    take KNT from path HPW
    HO[i] = total
    HL[i] = #KNT
    total += #KNT
  }
  make HT total
  walk i from 0 to nheld {
    hname = HN[i]  do hold_path
    take KNT from path HPW
    walk j from 0 to #KNT { HT[HO[i] + j] = KNT[j] }
  }
}

act hold_state {
  shares hstate nheld
  h = 1469598103934665603
  walk i from 0 to nheld {
    v = HN[i]
    walk j from 0 to 8 { h = (h ^ ((v >> (8 * j)) & 255)) * 1099511628211 }
  }
  hstate = h
}

act hold_put {  ; KNT kept in the store under its name (once)
  shares bd bv hname knkey knt knw w0 w1 w2 w3
  do text_name
  do hold_path
  give KNT #KNT to path HPW
}
