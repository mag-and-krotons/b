; coder: the remainder carried forward (SPEC section 5), in B, around the reader (reader.b).
; The coder's place is a range [low, high]: every symbol read narrows it to that symbol's share; what is settled leaves
; as bits, and what is not yet settled (pend) is carried forward until it is. The receiver is the same reader, so it
; expects every symbol exactly as the sender did, and the remainder that travelled says which symbol it was.
use "reader.b"
use "reader7.b"

whole out u8
whole bm u8

act encode {  ; ms (n symbols), against the state the reader holds -> out (op bytes), bits
  shares hbelow reading
  hbelow = 0
  when reading >= 8 { do encode8 } else when reading >= 7 { do encode7 } else { do encode_sym }
}


act encode8 {  ; reading 8 (SPEC-reading8.md): what is held read within the message's own (as reading 7) or below all of
  ; it, chosen before reading: within if at least 1 in 16 of the message's closures (fclose symbols) stand in a held text
  ; (the message is then that text's language), else below; said in the third byte (64). The message is read once.
  shares bits fclose hbelow n nsrc op xmask xshift
  hbelow = 0
  held = 0
  walk ix from 0 to 6 * nsrc { held += TN[ix] }
  when held != 0 and n >= fclose {
    found = 0
    walk t2 from fclose to n + 1 {
      hh = 1469598103934665603
      walk fi from t2 - fclose to t2 { hh = (hh ^ ms[fi]) * 1099511628211 }
      walk sk from 0 to nsrc {
        si = ORD[sk]
        xs = ((hh ^ ((si + 1) * 0x9e3779b97f4a7c15)) * 0x9e3779b97f4a7c15) >> xshift
        walk {
          close when XS[xs] == 0
          close when XS[xs] == si + 1 and XH[xs] == hh
          xs = (xs + 1) & xmask
        }
        when XS[xs] != 0 {
          pq = XP[xs]
          tb = TB[si]
          same = 1
          walk fi from 0 to fclose { when TX[tb + pq - fclose + fi] != ms[t2 - fclose + fi] { same = 0  close } }
          when same == 1 { found += 1  close }
        }
      }
    }
    when 16 * found < n + 1 - fclose { hbelow = 1 }
  }
  do encode7
  when hbelow == 1 { out[2] = out[2] | 64 }
}

act encode_sym {  ; readings 1 to 6: each symbol coded by its share of all 256
  shares FS bits fb growing n ne op reading state t
  make out 64 + 4 * n
  out[0] = 66
  out[1] = 77
  out[2] = growing + 2 * (reading - 1)          ; which reading: a reader of another refuses it
  out.8[3] = state
  out.8[11] = n
  op = 19
  byte = 0
  nb = 0
  bits = 0
  low = 0
  high = 0xffffffff
  pend = 0

  walk t from 0 to n {
    when reading >= 3 { do freq3 } else { do freq }
    do lean
    do lean2
    x = ms[t]
    ; the share of x: everything below it, and its own
    below = x
    cl = 0
    walk q from 0 to ne {
      y = EL[q]
      when y < x { cl += FV[y]  below -= 1 }
    }
    cl += below * fb
    fx = fb
    when TE[x] == 1 { fx = FV[x] }
    r = high - low + 1
    high = low + r * (cl + fx) / FS - 1
    low = low + r * cl / FS
    walk {
      e = 2
      when high < 0x80000000 { e = 0 }
      else when low >= 0x80000000 { e = 1  low -= 0x80000000  high -= 0x80000000 }
      else when low >= 0x40000000 and high < 0xc0000000 { pend += 1  low -= 0x40000000  high -= 0x40000000 }
      else { close }
      when e < 2 {
        walk q from 0 to pend + 1 {
          bit = e
          when q > 0 { bit = 1 - e }
          byte = ((byte << 1) | bit) & 255
          nb += 1
          when nb == 8 { out[op] = byte  op += 1  byte = 0  nb = 0 }
        }
        bits += pend + 1
        pend = 0
      }
      low = low << 1
      high = (high << 1) | 1
    }
    when growing == 1 { do add }
    do step_follow
    do step_follow2
  }

  ; what is left: enough bits to settle it, then zeroes to the byte
  pend += 1
  e = 0
  when low >= 0x40000000 { e = 1 }
  walk q from 0 to pend + 1 {
    bit = e
    when q > 0 { bit = 1 - e }
    byte = ((byte << 1) | bit) & 255
    nb += 1
    when nb == 8 { out[op] = byte  op += 1  byte = 0  nb = 0 }
  }
  bits += pend + 1
  walk {
    close when nb == 0
    byte = (byte << 1) & 255
    nb += 1
    bits += 1
    when nb == 8 { out[op] = byte  op += 1  byte = 0  nb = 0 }
  }
}

act decode {  ; bm, already checked against the state -> ms (n symbols)
  shares hbelow reading
  hbelow = 0
  when reading >= 8 { hbelow = (bm[2] >> 6) & 1 }
  when reading >= 7 { do decode7 } else { do decode_sym }
}

act decode_sym {  ; readings 1 to 6
  shares FS fb gb growing ib ip n reading t
  make ms n + 1
  do start_reading
  ip = 19
  ib = 0
  v = 0
  walk i from 0 to 32 { do getbit  v = (v << 1) | gb }
  low = 0
  high = 0xffffffff

  walk t from 0 to n {
    when reading >= 3 { do freq3 } else { do freq }
    do lean
    do lean2
    r = high - low + 1
    count = ((v - low + 1) * FS - 1) / r
    ; the symbol whose share holds count
    cum = 0
    x = 0
    walk y from 0 to 255 {
      f = fb
      when TE[y] == 1 { f = FV[y] }
      close when cum + f > count
      cum += f
      x = y + 1
    }
    fx = fb
    when TE[x] == 1 { fx = FV[x] }
    high = low + r * (cum + fx) / FS - 1
    low = low + r * cum / FS
    walk {
      when high < 0x80000000 { }
      else when low >= 0x80000000 { low -= 0x80000000  high -= 0x80000000  v -= 0x80000000 }
      else when low >= 0x40000000 and high < 0xc0000000 { low -= 0x40000000  high -= 0x40000000  v -= 0x40000000 }
      else { close }
      low = low << 1
      high = (high << 1) | 1
      do getbit
      v = (v << 1) | gb
    }
    ms[t] = x
    when growing == 1 { do add }
    do step_follow
    do step_follow2
  }
}

act check {  ; a message, read against this state with this growth, or refused
  shares growing n reading state
  when #bm < 19 or bm[0] != 66 or bm[1] != 77 { say "not a message\n"  end 1 }
  when bm.8[3] != state { say "refused: the message was read against another state\n"  end 3 }
  when (bm[2] & 63) != growing + 2 * (reading - 1) { say "refused: the message was read with growth or a reading not this one's (", bm[2], ")\n"  end 4 }
  n = bm.8[11]
}

act getbit {  ; the next bit that travelled; past the end, 0
  shares gb ib ip
  gb = 0
  when ip < #bm { gb = (bm[ip] >> (7 - ib)) & 1 }
  ib += 1
  when ib == 8 { ib = 0  ip += 1 }
}

; reading 7 (SPEC-reading7.md): each symbol as 8 binary decisions, lowest bit first, each in shares of 2^16
act encode7 {  ; reading 7: ms (n symbols) -> out (op bytes), bits, each symbol as 8 binary decisions
  shares b7 b7l bit7 bits f0 growing n op reading state t y1in y2in
  make out 64 + 4 * n
  out[0] = 66
  out[1] = 77
  out[2] = growing + 2 * (reading - 1)          ; which reading: a reader of another refuses it
  out.8[3] = state
  out.8[11] = n
  op = 19
  byte = 0
  nb = 0
  bits = 0
  low = 0
  high = 0xffffffff
  pend = 0

  walk t from 0 to n {
    do freq7
    do lean7
    do root7
    x = ms[t]
    y1in = 1
    y2in = 1
    walk lv from 0 to 8 {
      b7 = lv
      b7l = 7 - lv
      do node7
      bit7 = (x >> b7) & 1
      cl = 0
      fx = f0
      when bit7 == 1 { cl = f0  fx = 65536 - f0 }
      r = high - low + 1
      high = low + (r * (cl + fx) >> 16) - 1
      low = low + (r * cl >> 16)
      walk {
        e = 2
        when high < 0x80000000 { e = 0 }
        else when low >= 0x80000000 { e = 1  low -= 0x80000000  high -= 0x80000000 }
        else when low >= 0x40000000 and high < 0xc0000000 { pend += 1  low -= 0x40000000  high -= 0x40000000 }
        else { close }
        when e < 2 {
          walk q from 0 to pend + 1 {
            bit = e
            when q > 0 { bit = 1 - e }
            byte = ((byte << 1) | bit) & 255
            nb += 1
            when nb == 8 { out[op] = byte  op += 1  byte = 0  nb = 0 }
          }
          bits += pend + 1
          pend = 0
        }
        low = low << 1
        high = (high << 1) | 1
      }
    }
    when growing == 1 { do add }
    do step_follow
    do step_follow2
  }

  ; what is left: enough bits to settle it, then zeroes to the byte
  pend += 1
  e = 0
  when low >= 0x40000000 { e = 1 }
  walk q from 0 to pend + 1 {
    bit = e
    when q > 0 { bit = 1 - e }
    byte = ((byte << 1) | bit) & 255
    nb += 1
    when nb == 8 { out[op] = byte  op += 1  byte = 0  nb = 0 }
  }
  bits += pend + 1
  walk {
    close when nb == 0
    byte = (byte << 1) & 255
    nb += 1
    bits += 1
    when nb == 8 { out[op] = byte  op += 1  byte = 0  nb = 0 }
  }
}


act decode7 {  ; reading 7: bm, already checked against the state -> ms (n symbols)
  shares b7 b7l bit7 f0 gb growing ib ip n t y1in y2in
  make ms n + 1
  do start_reading
  ip = 19
  ib = 0
  v = 0
  walk i from 0 to 32 { do getbit  v = (v << 1) | gb }
  low = 0
  high = 0xffffffff

  walk t from 0 to n {
    do freq7
    do lean7
    do root7
    y1in = 1
    y2in = 1
    x = 0
    walk lv from 0 to 8 {
      b7 = lv
      b7l = 7 - lv
      do node7
      r = high - low + 1
      count = ((v - low + 1) * 65536 - 1) / r
      bit7 = 0
      when count >= f0 { bit7 = 1 }
      x = x | (bit7 << b7)
      cl = 0
      fx = f0
      when bit7 == 1 { cl = f0  fx = 65536 - f0 }
      high = low + (r * (cl + fx) >> 16) - 1
      low = low + (r * cl >> 16)
      walk {
        when high < 0x80000000 { }
        else when low >= 0x80000000 { low -= 0x80000000  high -= 0x80000000  v -= 0x80000000 }
        else when low >= 0x40000000 and high < 0xc0000000 { low -= 0x40000000  high -= 0x40000000  v -= 0x40000000 }
        else { close }
        low = low << 1
        high = (high << 1) | 1
        do getbit
        v = (v << 1) | gb
      }
    }
    ms[t] = x
    when growing == 1 { do add }
    do step_follow
    do step_follow2
  }
}

