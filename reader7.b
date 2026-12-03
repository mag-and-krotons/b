; reader7: reading 7 (SPEC-reading7.md). The same blend as reading 6 (the same orders, sources, growth, places and
; their records), read as 8 binary decisions a symbol, lowest bit first (text's symbols share their high bits): at each, only the mass of the half where the
; symbol's next bit is 0 is needed, and each order's entries under the node are split once to find it. Nothing needs
; the frequency of every symbol, and the receiver does not search 256 of them.
;
; Uses what reader.b holds; `do start7` after `do start_reading`. Before each symbol: `do freq7` (gathers each order's
; entries, the weights, the masses of the places' symbols), then `do lean7` (how far each place leans). The coder
; (coder7.b) then walks the 8 bits.

whole WX u64        ; this symbol's entries, order after order, each count << 8 | symbol (a source's and growth's both)
whole WXb u64       ; and a second buffer: each split writes from one into the other
whole WS u64        ; per order: where its entries under the node begin in WX, and how many
whole WL u64
whole WZ u64        ; per order, at a bit: how many of them have the bit 0, and their sum
whole WB u64
whole W7 u64        ; per order: its weight, in units of 2^40
whole WY1 u64       ; per order: the count of the long place's symbol, of the second place's
whole WY2 u64
whole WF u64        ; per order: its largest entry's symbol (the smallest on ties), and that count
whole WFC u64
whole WU u64        ; per order: how many entries its views hold (a source's and growth's each counted)
whole OTB u64       ; per order: where the sums of its dense views begin in GT (growth's at orders 0 and 1, a source's
whole OTN u64       ; when it holds more than 16 symbols), and how many it has
whole KT u32        ; per source and order, per view: its sums' number in GT (from 257), or 0 if it is not dense
whole KTB u64       ; where each source and order's begin in KT

act start7 {
  shares nsrc opens t7opens
  when #WX < 6 * 256 * (nsrc + 2) + 16 { make WX 6 * 256 * (nsrc + 2) + 16  make WXb 6 * 256 * (nsrc + 2) + 16 }
  make WS 6 * nsrc + 16
  make WL 6 * nsrc + 16
  make WZ 6 * nsrc + 16
  make WB 6 * nsrc + 16
  make W7 6 * nsrc + 16
  make WY1 6 * nsrc + 16
  make WY2 6 * nsrc + 16
  make WF 6 * nsrc + 16
  make WFC 6 * nsrc + 16
  make WU 6 * nsrc + 16
  make REV 256
  walk x from 0 to 256 {
    rv = 0
    walk i from 0 to 8 { rv = rv | (((x >> i) & 1) << (7 - i)) }
    REV[x] = rv
  }
  make OTN 6 * nsrc + 16
  make OTB (6 * nsrc + 16) * (nsrc + 2)
  when t7opens != opens {
    ; each source's dense views (more than 16 symbols) get their sums once, here
    nk = 0
    make KTB 6 * nsrc + 6
    walk ix from 0 to 6 * nsrc { KTB[ix] = nk  nk += TN[ix] }
    make KT nk + 1
    nd = 257
    walk ix from 0 to 6 * nsrc {
      ob = TOp[ix]
      walk i from 0 to TN[ix] {
        when ST.4[ob + 4 * i + 4] - ST.4[ob + 4 * i] > 16 { KT[KTB[ix] + i] = nd  nd += 1 }
      }
    }
    make GT 512 * nd
    walk ix from 0 to 6 * nsrc {
      ob = TOp[ix]
      sb = TSp[ix]
      cb = TCp[ix]
      walk i from 0 to TN[ix] {
        tn = KT[KTB[ix] + i]
        when tn != 0 {
          walk j from ST.4[ob + 4 * i] to ST.4[ob + 4 * i + 4] {
            cq = ST.4[cb + 4 * j]
            q = 256 + REV[ST[sb + j]]
            walk { close when q == 0  GT[512 * tn + q] += cq  q = q >> 1 }
          }
        }
      }
    }
    make GJ 257 * 256
    t7opens = opens
  } else {
    ; the same sources as the reading before: their sums stand; growth's (the first 257) and its places cleared
    walk q from 0 to 257 * 512 { GT[q] = 0 }
    walk q from 0 to 257 * 256 { GJ[q] = 0 }
  }
}

act freq7 {  ; each order's entries for symbol t, the weights, the total mass and the places' symbols' masses (2^31 units)
  shares base7 c1 c2 f2L f2p fL fav7 fc flen fp fself ftb fv gh growing k ly1 ly2 my1 my2 mtot7 nord nsrc sl slot sn t hbelow
  shares top7 uu wn
  top = nord
  when t < nord - 1 { top = t + 1 }
  ly1 = 256
  when fL > 0 and fp < flen { when fself == 1 { ly1 = ms[fp] } else { ly1 = TX[ftb + fp] } }
  ly2 = 256
  when f2L > 0 and f2p < t { ly2 = ms[f2p] }
  ctx = 0
  gseen = 1
  wn = 0
  ; each order's views make one slot of the blend, their counts summed; with hbelow (reading 8, when the sender found it
  ; better), each view its own slot, every held text's after all of the message's own
  sl = 0
  do open_slot
  ; hbelow: the orders walked twice, the held texts' views first (their slots come last in the blend), then the message's own
  npass = 1
  when hbelow == 1 { npass = 2 }
  walk pz from 0 to npass {
  ctx = 0
  gseen = 1
  walk a from 0 to top {
    when a > 0 { ctx = ctx | (ms[t - a] << (8 * (a - 1))) }
    k = ctx | (a << 56)
    nsa = nsrc
    when hbelow == 1 and pz == 1 { nsa = 0 }
    when a > 5 { nsa = 0 }
    walk si from 0 to nsa {
      ix = 6 * si + a
      kb = TKp[ix]
      kxb = KB[ix]
      kmk = KM[ix]
      e = (k * 0x9e3779b97f4a7c15) >> KS[ix]
      walk {
        kv = KX[kxb + e]
        close when kv == 0
        close when ST.8[kb + 8 * (kv - 1)] == k
        e = (e + 1) & kmk
      }
      tn = 0
      when kv != 0 { tn = KT[KTB[ix] + kv - 1] }
      when tn != 0 {
        ; a dense view of a source: its sums
        tb = 512 * tn
        OTB[sl * (nsrc + 2) + OTN[sl]] = tb
        OTN[sl] = OTN[sl] + 1
        sn += GT[tb + 1]
        ob = TOp[ix] + 4 * (kv - 1)
        uu += ST.4[ob + 4] - ST.4[ob]
        when ly1 < 256 { c1 += GT[tb + 256 + REV[ly1]] }
        when ly2 < 256 { c2 += GT[tb + 256 + REV[ly2]] }
      }
      when kv != 0 and tn == 0 {
        ob = TOp[ix] + 4 * (kv - 1)
        sb = TSp[ix]
        cb = TCp[ix]
        walk i from ST.4[ob] to ST.4[ob + 4] {
          x = ST[sb + i]
          cn = ST.4[cb + 4 * i]
          WX[wn] = (cn << 8) | x
          wn += 1
          sn += cn
          when x == ly1 { c1 += cn }
          when x == ly2 { c2 += cn }
          when cn > fc or (cn == fc and x < fv) { fc = cn  fv = x }
        }
      }
      when hbelow == 1 and kv != 0 { do close_slot }
    }
    when pz == npass - 1 { GSL[a] = 0 }
    when growing == 1 and gseen == 1 and pz == npass - 1 {
      do find
      when gh == 0 { gseen = 0 }
      when gh != 0 and a <= 1 {
        ; a dense view: its sums, not its entries
        GSL[a] = slot + 1
        tb = 0
        when a == 1 { tb = 512 * (1 + ms[t - 1]) }
        OTB[sl * (nsrc + 2) + OTN[sl]] = tb
        OTN[sl] = OTN[sl] + 1
        sn += GT[tb + 1]
        uu += G[4 * slot + 2]
        when ly1 < 256 { c1 += GT[tb + 256 + REV[ly1]] }
        when ly2 < 256 { c2 += GT[tb + 256 + REV[ly2]] }
      }
      when gh != 0 and a > 1 {
        GSL[a] = slot + 1
        walk j from gh to gh + G[4 * slot + 2] {
          pvv = PV[j]
          x = pvv & 255
          cn = pvv >> 8
          WX[wn] = pvv
          wn += 1
          sn += cn
          when x == ly1 { c1 += cn }
          when x == ly2 { c2 += cn }
          when cn > fc or (cn == fc and x < fv) { fc = cn  fv = x }
        }
      }
    }
    when hbelow == 0 or wn > WS[sl] or OTN[sl] > 0 { do close_slot }
  }
  }
  top = sl
  ; the weights, from the highest order down: each entry counts twice in the share a view leaves the orders below
  E = 0x10000000000
  walk aa from 0 to top {
    a = top - 1 - aa
    W7[a] = 0
    when WB[a] > 0 {
      d = WB[a] + 2 * WU[a]
      W7[a] = E / d
      E = E * 2 * WU[a] / d
    }
  }
  base7 = E / 256
  mt = 256 * base7
  m1 = base7
  m2 = base7
  walk a from 0 to top {
    mt += W7[a] * WB[a]
    m1 += W7[a] * WY1[a]
    m2 += W7[a] * WY2[a]
  }
  mtot7 = mt >> 9
  my1 = m1 >> 9
  my2 = m2 >> 9
  top7 = top
  ; the favourite: the largest entry of the highest order that has any (a dense view's entries looked at only then)
  fav7 = 0
  walk aa from 0 to top {
    a = top - 1 - aa
    when WU[a] > 0 {
      fv = WF[a]
      fc = WFC[a]
      walk i from 0 to OTN[a] {
        tb = OTB[a * (nsrc + 2) + i]
        walk x from 0 to 256 {
          cn = GT[tb + 256 + REV[x]]
          when cn > fc or (cn == fc and x < fv) { fc = cn  fv = x }
        }
      }
      fav7 = fv
      close
    }
  }
}

act open_slot {  ; a slot of the blend begins: nothing in it yet
  shares c1 c2 fc fv sl sn uu wn
  WS[sl] = wn
  OTN[sl] = 0
  sn = 0
  c1 = 0
  c2 = 0
  fc = 0
  fv = 256
  uu = 0
}

act close_slot {  ; the slot is what was gathered since it began; the next begins
  shares c1 c2 fc fv sl sn uu wn
  WL[sl] = wn - WS[sl]
  WU[sl] = WL[sl] + uu
  WFC[sl] = fc
  WB[sl] = sn
  WY1[sl] = c1
  WY2[sl] = c2
  WF[sl] = fv
  sl += 1
  do open_slot
}

act lean7 {  ; how far each place leans (SPEC-reading2 and 4.1, on masses): L1 for the long place, L2 for the second
  shares L1 L1l L1mo L1my L1o L1y L2 L2l L2mo L2my L2o L2y f2L f2at f2judged f2p fL fat fclose fheld flen fp fself
  shares fav7 fshort ftwo ly1 ly2 my1 my2 mtot7 t
  L1 = 0
  L2 = 0
  mt0 = mtot7
  fav = fav7
  when fL > 0 and fp < flen {
    wy = 0
    when mt0 > 0 { wy = my1 * 1048320 / mt0 }
    band = wy * 4 / 1048320
    when band > 3 { band = 3 }
    fbase = fclose
    when fshort > 0 { fbase = fshort }
    bk = (fL - fbase) / 4
    when bk > 7 { bk = 7 }
    ag = 0
    when fav == ly1 { ag = 1 }
    fat = (bk * 2 + ag) * 4 + band
    W = 1048320 * (HIT[fat] + 1) / (TRI[fat] + 2)
    when W > wy {
      L1 = 1
      L1y = ly1
      L1my = my1
      L1mo = mt0 - my1
      L1l = W * 0x80000000 / 1048320
      L1o = 0x80000000 - L1l
    }
  }
  ; the second place: as in reading 6 (quiet near a held text)
  f2judged = 0
  when fL > 0 and fp < flen and fself == 0 { fheld = t + 1 }
  when ftwo == 1 and not (fL > 0 and fp < flen and fself == 0) and not (fheld > 0 and t < fheld + 24) {
    f2judged = 1
    when f2L > 0 and f2p < t {
      m2y = my2
      mt2 = mt0
      when L1 == 1 {
        q = my2
        when ly2 == L1y { q = 0 }
        m2y = 0
        when L1mo > 0 { m2y = q * L1o / L1mo }
        when ly2 == L1y { m2y += L1l }
        mt2 = 0
        when L1mo > 0 { mt2 = L1o }
        mt2 += L1l
      }
      wy = 0
      when mt2 > 0 { wy = m2y * 1048320 / mt2 }
      band = wy * 4 / 1048320
      when band > 3 { band = 3 }
      bk = (f2L - 1) / 4
      when bk > 7 { bk = 7 }
      fav2 = fav
      when L1 == 1 { fav2 = L1y }
      ag = 0
      when fav2 == ly2 { ag = 1 }
      f2at = (bk * 2 + ag) * 4 + band
      W = 1048320 * (HIT2[f2at] + 1) / (TRI2[f2at] + 2)
      when W > wy {
        L2 = 1
        L2y = ly2
        L2my = m2y
        L2mo = mt2 - m2y
        L2l = W * 0x80000000 / 1048320
        L2o = 0x80000000 - L2l
      }
    }
  }
}

act root7 {  ; the whole's mass before and after each lean
  shares L1 L1l L1mo L1o L2 L2l L2mo L2o m1v m2v mtot7 mv
  mv = mtot7
  m1v = mv
  when L1 == 1 {
    m1v = L1l
    when L1mo > 0 { m1v += L1o }
  }
  m2v = m1v
  when L2 == 1 {
    m2v = L2l
    when L2mo > 0 { m2v += L2o }
  }
}

act node7 {  ; at bit b7 (b7l bits after it): first the node moves to the half read at the bit before (bit7), then each
  ; order's entries under it are split, bit 0 first; f0: the share of 2^16 the half with the bit 0 holds (1 .. 65535)
  shares L1 L1l L1mo L1my L1o L1y L2 L2l L2mo L2my L2o L2y b7 b7l base7 bit7 f0 m0 m10 m1v m20 m2v mv top7 y1in y1in0
  shares nidx nsrc y2in y2in0
  when b7 == 0 { nidx = 1 } else { nidx = 2 * nidx + bit7 }
  when b7 > 0 {
    when bit7 == 0 {
      mv = m0
      m1v = m10
      m2v = m20
      y1in = y1in0
      y2in = y2in0
    } else {
      mv = mv - m0
      m1v = m1v - m10
      m2v = m2v - m20
      y1in = y1in - y1in0
      y2in = y2in - y2in0
    }
  }
  M0 = base7 << b7l
  walk a from 0 to top7 {
    lo = WS[a]
    hi = lo + WL[a]
    when b7 > 0 {
      when bit7 == 1 { lo = lo + WZ[a] } else { hi = lo + WZ[a] }
      WS[a] = lo
      WL[a] = hi - lo
    }
    ; without a branch on the bit (it is near random): those with 0 forward from lo, those with 1 back from hi - 1
    s0 = 0
    c0 = 0
    c1 = 0
    hm = hi - 1
    walk i from lo to hi {
      pv = WX[i]
      bt = (pv >> b7) & 1
      s0 += (pv >> 8) & (bt - 1)
      WXb[lo + c0 + (((hm - c1) - (lo + c0)) & (0 - bt))] = pv
      c0 += 1 - bt
      c1 += bt
    }
    WZ[a] = c0
    walk i from 0 to OTN[a] { s0 += GT[OTB[a * (nsrc + 2) + i] + 2 * nidx] }
    M0 += W7[a] * s0
  }
  swap WX WXb
  m0 = M0 >> 9
  when m0 > mv { m0 = mv }
  ; the leans, on the half's mass
  y1in0 = 0
  when y1in == 1 and ((L1y >> b7) & 1) == 0 { y1in0 = 1 }
  y2in0 = 0
  when y2in == 1 and ((L2y >> b7) & 1) == 0 { y2in0 = 1 }
  m10 = m0
  when L1 == 1 {
    q = m0
    when y1in0 == 1 { when q >= L1my { q -= L1my } else { q = 0 } }
    m10 = 0
    when L1mo > 0 { m10 = q * L1o / L1mo }
    when y1in0 == 1 { m10 += L1l }
  }
  when m10 > m1v { m10 = m1v }
  m20 = m10
  when L2 == 1 {
    q = m10
    when y2in0 == 1 { when q >= L2my { q -= L2my } else { q = 0 } }
    m20 = 0
    when L2mo > 0 { m20 = q * L2o / L2mo }
    when y2in0 == 1 { m20 += L2l }
  }
  when m20 > m2v { m20 = m2v }
  f0 = 32768
  when m2v > 0 { f0 = (m20 << 16) / m2v }
  when f0 < 1 { f0 = 1 }
  when f0 > 65535 { f0 = 65535 }
}

