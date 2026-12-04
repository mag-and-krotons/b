; reader: the model (SPEC sections 4, 4.1, 4.2), in B. A reader holds a state (a set of sources) and what its own
; reading has added to it; every symbol read moves it. Before each symbol it says how strongly it expects every
; symbol, as 256 integer frequencies; sender and receiver compute the same ones, so only the remainder need travel.
;
; Within one reading, a symbol no order has touched holds the same frequency as every other untouched symbol: they
; move as one (fb), and only the touched ones are computed each on their own. Same integers as SPEC section 4,
; computed for the few symbols that differ instead of all 256 at every order.
;
; Reading 1 (SPEC 4, 4.1) reads orders 0 .. 5 and follows after 12 symbols have repeated. Reading 2 (fshort 3 and
; ftwo 1, set by the program; `reading` 2 marks its messages) looks for the longest place first, as reading 1 does,
; and when none is found, the most recent place where the last 3 symbols stood; and it holds a second place, after
; where the symbol just read was last read (after a line's end: the start of the line before), which leans too unless
; the long place is following a held text (bench/PROBLEMS.md). Deeper orders made every text larger.
;
; Following (SPEC 4.1): the reader also holds a place (fp, with a length fL) in a text it holds: the message itself,
; or a source's own text. When the last 12 symbols stood somewhere before (in the message first, then in the sources in
; ascending order of name), it follows that place: it leans towards the symbol that came next there, as far as
; following has held before at that length and agreement, and moves on by one with every symbol it reads.
;
; Uses: sfirst (the argument naming the first source's counts), nsrc (how many sources), stexts (1: each source's
; counts are followed by its text), ms (the message), t (the symbol being read), growing (0 or 1).
; `do open_sources` gives each source's name (SN), their order (ORD) and the state's name (state).
; Gives: after `do freq` and `do lean`, FS (the sum), fb (the untouched symbols' frequency), ne symbols in EL with
; TE[x] = 1 and their frequencies FV[x]. After symbol t is read: `do add` (if growing), then `do step_follow`.

whole ST u8         ; every source's counts, one after another
whole TX u8         ; every source's text, one after another
whole TMP u8
whole SB u64        ; where each source's counts begin in ST
whole TB u64        ; where each source's text begins in TX ...
whole TLn u64       ; ... and how long it is
whole SN u64        ; each source's name
whole ORD u32       ; the sources, in ascending order of name
whole XH u64        ; the sources' closures: (source, hash of 12 symbols) -> the first place after them
whole XS u32
whole XP u64
whole ms u8
whole TN u64        ; per source and order (6 * source + order): how many keys, entries, and where they begin in ST
whole TM u64
whole TKp u64
whole TCp u64
whole TOp u64
whole TSp u64
whole KX u32        ; per source and order, its keys found by hashing (where in K, plus 1; 0: empty), not by halving:
whole KB u64        ; where its table begins in KX, and the shift and mask of its size
whole KS u64
whole KM u64
whole FV u32        ; the frequency of each symbol touched while reading this one
whole TE u8         ; touched at some order while reading this symbol
whole EL u8         ; those, listed
whole C2 u64        ; this order's count of each symbol
whole TF u8         ; touched at this order
whole TL u8         ; those, listed
whole G u64         ; growth: each view the reading has met, in 4 words a slot, together: the view, where its entries
whole G2 u64
whole GT u32        ; reading 7 (reader7.b): growth's dense views (order 0, and order 1 after each symbol): per view, a sum for every node of the
                    ; 8 decisions (1: the whole; 2i, 2i + 1: its halves; 256 + the symbol's bits, lowest first: a count)
whole REV u64       ; each symbol's bits, reversed
whole GJ u32        ; and for the same views: where each symbol's entry stands among the view's, plus 1 (0: none yet)
whole GHL u64       ; reading 4: per order, the total above which a view's counts are halved        ; begin in PV (1-based; 0: an empty slot), how many, how many fit there
whole GSL u64       ; per order, the slot of the view freq found for the symbol being read (0: not found)
whole PV u64        ; growth entries, each view's together: count << 8 | symbol
whole PV2 u64
whole HIT u32       ; following: how often it held, and was tried, at each (length, agreement, expectation)
whole TRI u32
whole SH u64        ; the message's own closures, two words a slot: hash of 12 symbols, the most recent place after them
whole SH2 u64
whole OX u8         ; reading 3: each order's symbols and counts for the symbol being read, where each order's
whole OC u64        ; begin, how many, its total, its distinct symbols, its weight; and each symbol's sum
whole OS u64
whole OEN u64
whole ONN u64
whole OU u64
whole OW u64
whole PV3 u64
whole LAST u64      ; reading 2's second place: where each symbol was last read (the place after it)
whole HIT2 u32      ; and how often following it held, and was tried
whole TRI2 u32
whole SH3 u64       ; reading 2: the message's short closures (fshort symbols), two words a slot, as SH
whole SH4 u64

act open_sources {
  shares fclose nord nsrc opens reading sfx si sstep state stexts
  ; the reading: reading 1 (SPEC 4) is orders 0 .. 5 and following after 12 symbols; reading 2 sets its own
  when reading == 0 { reading = 1 }
  when nord == 0 { nord = 6 }
  when fclose == 0 { fclose = 12 }
  sstep = 1 + stexts
  stot = 0
  ttot = 0
  walk si from 0 to nsrc {
    sfx = 0
    do take_source
    stot += (#TMP + 7) / 8 * 8
    when stexts == 1 {
      sfx = 1
      do take_source
      ttot += #TMP
    }
  }
  make ST stot + 8
  make TX ttot + 1
  make SB nsrc + 1
  make TB nsrc + 1
  make TLn nsrc + 1
  make SN nsrc + 1
  make ORD nsrc + 1
  make TN 6 * nsrc + 6
  make TM 6 * nsrc + 6
  make TKp 6 * nsrc + 6
  make TCp 6 * nsrc + 6
  make TOp 6 * nsrc + 6
  make TSp 6 * nsrc + 6
  sq = 0
  tq = 0
  walk si from 0 to nsrc {
    sfx = 0
    do take_source
    SB[si] = sq
    walk j from 0 to #TMP { ST[sq + j] = TMP[j] }
    sq += (#TMP + 7) / 8 * 8
    TB[si] = tq
    when stexts == 1 {
      sfx = 1
      do take_source
      walk j from 0 to #TMP { TX[tq + j] = TMP[j] }
      TLn[si] = #TMP
      tq += #TMP
    }
  }
  ; each source's tables, and its name (n, m, K, O, S, C)
  walk si from 0 to nsrc {
    b0 = SB[si]
    q = b0 + 112
    h = 1469598103934665603
    walk a from 0 to 6 {
      ix = 6 * si + a
      na = ST.8[b0 + 16 + 16 * a]
      ma = ST.8[b0 + 24 + 16 * a]
      TN[ix] = na
      TM[ix] = ma
      TKp[ix] = q
      q += 8 * na
      TCp[ix] = q
      q += 4 * ma
      TOp[ix] = q
      q += 4 * (na + 1)
      TSp[ix] = q
      q += ma
      q += (8 - (q - TKp[ix]) % 8) % 8
      walk j from b0 + 16 + 16 * a to b0 + 32 + 16 * a { h = (h ^ ST[j]) * 1099511628211 }
      walk j from TKp[ix] to TKp[ix] + 8 * na { h = (h ^ ST[j]) * 1099511628211 }
      walk j from TOp[ix] to TOp[ix] + 4 * (na + 1) { h = (h ^ ST[j]) * 1099511628211 }
      walk j from TSp[ix] to TSp[ix] + ma { h = (h ^ ST[j]) * 1099511628211 }
      walk j from TCp[ix] to TCp[ix] + 4 * ma { h = (h ^ ST[j]) * 1099511628211 }
    }
    SN[si] = h
    ORD[si] = si
  }
  ; each table's keys, hashed: where each stands in K (the halving touched about 20 places in memory a view)
  kt = 0
  make KB 6 * nsrc + 6
  make KS 6 * nsrc + 6
  make KM 6 * nsrc + 6
  walk ix from 0 to 6 * nsrc {
    kc = 2
    ksh = 63
    walk {
      close when kc >= 2 * TN[ix]
      kc = kc * 2
      ksh -= 1
    }
    KB[ix] = kt
    KS[ix] = ksh
    KM[ix] = kc - 1
    kt += kc
  }
  make KX kt + 1
  walk ix from 0 to 6 * nsrc {
    kb = TKp[ix]
    walk i from 0 to TN[ix] {
      e = (ST.8[kb + 8 * i] * 0x9e3779b97f4a7c15) >> KS[ix]
      walk {
        close when KX[KB[ix] + e] == 0
        e = (e + 1) & KM[ix]
      }
      KX[KB[ix] + e] = i + 1
    }
  }
  ; in ascending order of name
  walk si from 1 to nsrc {
    sj = si
    walk {
      close when sj == 0
      close when SN[ORD[sj - 1]] <= SN[ORD[sj]]
      sw = ORD[sj]
      ORD[sj] = ORD[sj - 1]
      ORD[sj - 1] = sw
      sj -= 1
    }
  }
  ; the state: its sources' names, ascending, each once
  state = 1469598103934665603
  walk si from 0 to nsrc {
    nm = SN[ORD[si]]
    when si == 0 or nm != SN[ORD[si - 1]] {
      walk j from 0 to 8 { state = (state ^ ((nm >> (8 * j)) & 255)) * 1099511628211 }
    }
  }
  do index_texts
  opens += 1
}

whole SDIR u8       ; a store: its directory, and the names of the sources taken from it
whole SL u64
whole PW u8

act take_source {  ; TMP: source si's counts (sfx 0) or text (sfx 1): from the arguments, or from the store by name
  shares nmw sdir sfirst sfx si sstep
  when sdir == 1 {
    nmw = SL[si]
    do source_path
    take TMP from path PW
  } else {
    take TMP from arg sfirst + sstep * si + sfx
  }
}

act source_path {  ; PW: SDIR/<name nmw, 16 hex digits>.cnt (sfx 0), .txt (sfx 1) or .rm (sfx 2), and a 0 byte
  shares nmw sfx
  make PW #SDIR + 24
  walk j from 0 to #SDIR { PW[j] = SDIR[j] }
  PW[#SDIR] = 47
  walk j from 0 to 16 {
    v = (nmw >> (60 - 4 * j)) & 15
    when v < 10 { PW[#SDIR + 1 + j] = 48 + v } else { PW[#SDIR + 1 + j] = 87 + v }
  }
  PW[#SDIR + 17] = 46
  when sfx == 0 { PW[#SDIR + 18] = 99  PW[#SDIR + 19] = 110  PW[#SDIR + 20] = 116 }
  else when sfx == 1 { PW[#SDIR + 18] = 116  PW[#SDIR + 19] = 120  PW[#SDIR + 20] = 116 }
  else { PW[#SDIR + 18] = 114  PW[#SDIR + 19] = 109  PW[#SDIR + 20] = 0 }
  PW[#SDIR + 21] = 0
}

act index_texts {  ; every closure of 12 symbols in each source's text, at the first place it stands
  shares fclose hh nsrc xmask xshift
  xn = 0
  walk si from 0 to nsrc { when TLn[si] > fclose { xn += TLn[si] - fclose } }
  xcap = 64
  xshift = 58
  walk {
    close when xcap >= 2 * xn + 2
    xcap = xcap * 2
    xshift -= 1
  }
  xmask = xcap - 1
  make XH xcap
  make XS xcap
  make XP xcap
  walk si from 0 to nsrc {
    tb = TB[si]
    walk p from fclose to TLn[si] {
      hh = 1469598103934665603
      walk fi from tb + p - fclose to tb + p { hh = (hh ^ TX[fi]) * 1099511628211 }
      xs = ((hh ^ ((si + 1) * 0x9e3779b97f4a7c15)) * 0x9e3779b97f4a7c15) >> xshift
      walk {
        when XS[xs] == 0 { XS[xs] = si + 1  XH[xs] = hh  XP[xs] = p  close }
        close when XS[xs] == si + 1 and XH[xs] == hh
        xs = (xs + 1) & xmask
      }
    }
  }
}

act start_reading {
  shares f2L f2at f2p fL fat fheld fkind flen fp fself fshort ftb ftwo gcap gcount gmask gshift pn reading s3cap s3count s3mask s3shift
  shares scap scount smask sshift
  make FV 256
  make TE 256
  make EL 256
  make C2 256
  make TF 256
  make TL 256
  ; the growth table, the closures' tables and the growth entries are kept from one reading to the next (a node
  ; reads many messages): cleared, at the size they grew to, rather than made again
  gcount = 0
  when #G == 0 { make G 4 * 65536 } else { walk q from 0 to #G { G[q] = 0 } }
  gcap = #G / 4
  gmask = gcap - 1
  gshift = 64
  c = gcap
  walk { close when c <= 1  c = c >> 1  gshift -= 1 }
  make GSL 8
  when #PV < 4 * #ms + 65536 { make PV 4 * #ms + 65536 }
  pn = 1
  make HIT 64
  make TRI 64
  scount = 0
  when #SH == 0 { make SH 2 * 65536 } else { walk q from 0 to #SH { SH[q] = 0 } }
  scap = #SH / 2
  smask = scap - 1
  sshift = 64
  c = scap
  walk { close when c <= 1  c = c >> 1  sshift -= 1 }
  fL = 0
  fp = 0
  flen = 0
  fat = 0
  fself = 0
  ftb = 0
  f2L = 0
  f2p = 0
  f2at = 0
  fkind = 0
  fheld = 0
  when ftwo > 0 { make LAST 256  make HIT2 64  make TRI2 64 }
  make GHL 8
  ; reading 4 (SPEC-reading4.md): what the message has grown fades; orders 0 and 1 keep 250, 2 and 3 keep 10, 4 and 5 keep 20
  GHL[0] = 250  GHL[1] = 250  GHL[2] = 10  GHL[3] = 10  GHL[4] = 20  GHL[5] = 20  GHL[6] = 20  GHL[7] = 20
  when reading >= 3 { make OX 1600  make OC 1600  make OS 8  make OEN 8  make ONN 8  make OU 8  make OW 8  make PV3 256 }
  when reading >= 7 { do start7 }
  when fshort > 0 {
    s3count = 0
    when #SH3 == 0 { make SH3 2 * 65536 } else { walk q from 0 to #SH3 { SH3[q] = 0 } }
    s3cap = #SH3 / 2
    s3mask = s3cap - 1
    s3shift = 64
    c = s3cap
    walk { close when c <= 1  c = c >> 1  s3shift -= 1 }
  }
}

act lean {  ; towards the symbol that came next where the reader is following
  shares FS W fL fat favok fb fbase_force fclose flen fp fself fshort ftb fy ly mfav mmax ne
  when fL > 0 and fp < flen {
    when fself == 1 { ly = ms[fp] } else { ly = TX[ftb + fp] }
    ; the favourite: the smallest symbol with the largest frequency (known from freq, unless a lean changed F)
    when favok == 1 {
      lmx = mmax
      when ne < 256 and fb > lmx { lmx = fb }
      fav = 256
      when mmax == lmx { fav = mfav }
    } else {
      lmx = 0
      when ne < 256 { lmx = fb }
      walk lq from 0 to ne { when FV[EL[lq]] > lmx { lmx = FV[EL[lq]] } }
      fav = 256
      walk lq from 0 to ne {
        lx = EL[lq]
        when FV[lx] == lmx and lx < fav { fav = lx }
      }
    }
    when ne < 256 and fb == lmx {
      walk lx from 0 to fav { when TE[lx] == 0 { fav = lx  close } }
    }
    fy = fb
    when TE[ly] == 1 { fy = FV[ly] }
    wy = fy * 1048320 / FS
    band = wy * 4 / 1048320
    when band > 3 { band = 3 }
    fbase = fclose
    when fshort > 0 { fbase = fshort }
    when fbase_force > 0 { fbase = fbase_force }
    bk = (fL - fbase) / 4
    when bk > 7 { bk = 7 }
    ag = 0
    when fav == ly { ag = 1 }
    fat = (bk * 2 + ag) * 4 + band
    W = 1048320 * (HIT[fat] + 1) / (TRI[fat] + 2)
    when W > wy { do lean_apply }
  }
}

act lean_apply {  ; F leans towards symbol ly, as far as W: every other symbol scaled into what is left
  shares FS W favok fb fy ly ne
  favok = 0
  R = 1048320 - W
  So = FS - fy
  when TE[ly] == 0 { TE[ly] = 1  EL[ne] = ly  ne += 1  FV[ly] = fb }
  lsum = 0
  ; FV[lx] * R / So without dividing: FV[lx] <= So, so with rq = R * 2^32 / So (once), FV[lx] * rq / 2^32 is below
  ; the quotient by less than 1 (FV[lx] < 2^32), and one comparison of the remainder settles it
  rq = 0
  when So > 0 { rq = (R << 32) / So }
  walk lq from 0 to ne {
    lx = EL[lq]
    when lx != ly {
      lv = 0
      when So > 0 {
        nv = FV[lx] * R
        lv = FV[lx] * rq >> 32
        when nv - lv * So >= So { lv += 1 }
      }
      FV[lx] = 1 + lv
      lsum += FV[lx]
    }
  }
  lv = 0
  when So > 0 { lv = fb * R / So & 0xffffffff }
  fb = (1 + lv) & 0xffffffff
  lsum += (256 - ne) * fb
  fy = 1048576 - lsum
  when fy > W { fy = W }
  FV[ly] = fy
  FS = lsum + (fy & 0xffffffff)
}

act step_follow {  ; symbol t has been read: the follow moves on, or ends and looks for a new place
  shares fL fat fclose fkind flen fp fself fshort ftb h3 hh nsrc reading s3 s3cap s3count scap scount ss t xmask xshift
  fok = 0
  when fL > 0 and fp < flen {
    when fself == 1 { fc = ms[fp] } else { fc = TX[ftb + fp] }
    when fc == ms[t] { fok = 1 }
    TRI[fat] += 1
    HIT[fat] += fok
  }
  when fok == 1 {
    fp += 1
    when fL < 1000 { fL += 1 }
  } else {
    fL = 0
  }
  when t + 1 >= fclose {
    hh = 1469598103934665603
    walk fi from t + 1 - fclose to t + 1 { hh = (hh ^ ms[fi]) * 1099511628211 }
    sdone = 0
    fL0 = fL
    ; reading 6: the long place is looked for also while a short place is followed (the longest place first, always)
    when fL == 0 or (reading >= 6 and fkind == 2) {
      fL = 0
      do seen_slot
      sdone = 1
      sq = SH[2 * ss + 1]
      when sq != 0 {
        same = 1
        walk fi from 0 to fclose { when ms[sq - fclose + fi] != ms[t + 1 - fclose + fi] { same = 0  close } }
        when same == 1 { fself = 1  fp = sq  fL = fclose  fkind = 1 }
      }
      when fL == 0 {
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
            walk fi from 0 to fclose { when TX[tb + pq - fclose + fi] != ms[t + 1 - fclose + fi] { same = 0  close } }
            when same == 1 { fself = 0  ftb = tb  fp = pq  flen = TLn[si]  fL = fclose  fkind = 1  close }
          }
        }
      }
    }
    ; none found: the short place followed so far stays
    when fL == 0 and fL0 > 0 { fL = fL0 }
    when sdone == 0 { do seen_slot }
    when SH[2 * ss + 1] == 0 { SH[2 * ss] = hh  scount += 1 }
    SH[2 * ss + 1] = t + 1
    when scount * 2 >= scap { do seen_regrow }
  }
  ; reading 2: when nothing as long was found, the most recent place where the last fshort symbols stood
  when fshort > 0 and t + 1 >= fshort {
    h3 = 1469598103934665603
    walk fi from t + 1 - fshort to t + 1 { h3 = (h3 ^ ms[fi]) * 1099511628211 }
    s3done = 0
    when fL == 0 {
      do seen3_slot
      s3done = 1
      sq = SH3[2 * s3 + 1]
      when sq != 0 {
        same = 1
        walk fi from 0 to fshort { when ms[sq - fshort + fi] != ms[t + 1 - fshort + fi] { same = 0  close } }
        when same == 1 { fself = 1  fp = sq  fL = fshort  fkind = 2 }
      }
    }
    when s3done == 0 { do seen3_slot }
    when SH3[2 * s3 + 1] == 0 { SH3[2 * s3] = h3  s3count += 1 }
    SH3[2 * s3 + 1] = t + 1
    when s3count * 2 >= s3cap { do seen3_regrow }
  }
  when fself == 1 { flen = t + 1 }
}

act lean2 {  ; reading 2: the second place leans too, unless the long place is following a held text
  shares f2L f2at f2judged f2p fL fat fbase_force fheld flen fp fself ftwo reading t
  f2judged = 0
  ; fheld: after the last symbol read while the long place followed a held text (0: never)
  when fL > 0 and fp < flen and fself == 0 { fheld = t + 1 }
  ; reading 6: within 24 symbols of following a held text, the second place is quiet (the message is that text's)
  when ftwo == 1 and not (fL > 0 and fp < flen and fself == 0) and not (reading >= 6 and fheld > 0 and t < fheld + 24) {
    f2judged = 1
    sv_L = fL  sv_p = fp  sv_len = flen  sv_self = fself  sv_at = fat
    fL = f2L  fp = f2p  flen = t  fself = 1  fat = f2at
    swap HIT HIT2
    swap TRI TRI2
    fbase_force = 1
    do lean
    fbase_force = 0
    swap HIT HIT2
    swap TRI TRI2
    f2at = fat
    fL = sv_L  fp = sv_p  flen = sv_len  fself = sv_self  fat = sv_at
  }
}

act step_follow2 {  ; symbol t has been read: the second place moves on, or goes to the place after its last reading
  shares f2L f2at f2judged f2p ftwo reading t
  when ftwo > 0 {
    f2ok = 0
    when f2L > 0 and f2p < t {
      when ms[f2p] == ms[t] { f2ok = 1 }
      when f2judged == 1 {
        TRI2[f2at] += 1
        HIT2[f2at] += f2ok
        ; reading 4: the second place's record of how far it held fades, halved once tried 256 times (the long
        ; place's does not: following a held text far is what it has earned)
        when reading >= 4 and TRI2[f2at] > 256 { TRI2[f2at] = TRI2[f2at] >> 1  HIT2[f2at] = HIT2[f2at] >> 1 }
      }
    }
    when f2ok == 1 {
      f2p += 1
      when f2L < 1000 { f2L += 1 }
    } else {
      f2L = 0
      q2 = LAST[ms[t]]
      when q2 != 0 { f2p = q2  f2L = 1 }
    }
    LAST[ms[t]] = t + 1
  }
}

act seen3_slot {  ; s3: where short closure h3 is recorded, or the empty slot where it would be
  shares h3 s3 s3mask s3shift
  s3 = (h3 * 0x9e3779b97f4a7c15) >> s3shift
  walk {
    close when SH3[2 * s3 + 1] == 0
    close when SH3[2 * s3] == h3
    s3 = (s3 + 1) & s3mask
  }
}

act seen3_regrow {
  shares s3cap s3mask s3shift
  sn = s3cap * 2
  make SH4 2 * sn
  s3shift -= 1
  s3mask = sn - 1
  walk sq2 from 0 to s3cap {
    when SH3[2 * sq2 + 1] != 0 {
      s2 = (SH3[2 * sq2] * 0x9e3779b97f4a7c15) >> s3shift
      walk {
        close when SH4[2 * s2 + 1] == 0
        s2 = (s2 + 1) & s3mask
      }
      SH4[2 * s2] = SH3[2 * sq2]
      SH4[2 * s2 + 1] = SH3[2 * sq2 + 1]
    }
  }
  swap SH3 SH4
  s3cap = sn
}

act seen_slot {  ; ss: where closure hh is recorded, or the empty slot where it would be
  shares hh smask ss sshift
  ss = (hh * 0x9e3779b97f4a7c15) >> sshift
  walk {
    close when SH[2 * ss + 1] == 0
    close when SH[2 * ss] == hh
    ss = (ss + 1) & smask
  }
}

act seen_regrow {
  shares scap smask sshift
  sn = scap * 2
  make SH2 2 * sn
  sshift -= 1
  smask = sn - 1
  walk sq2 from 0 to scap {
    when SH[2 * sq2 + 1] != 0 {
      s2 = (SH[2 * sq2] * 0x9e3779b97f4a7c15) >> sshift
      walk {
        close when SH2[2 * s2 + 1] == 0
        s2 = (s2 + 1) & smask
      }
      SH2[2 * s2] = SH[2 * sq2]
      SH2[2 * s2 + 1] = SH[2 * sq2 + 1]
    }
  }
  swap SH SH2
  scap = sn
}

act freq {
  shares FS favok fb gh growing k mfav mmax ne nord nsrc slot t
  walk q from 0 to ne { TE[EL[q]] = 0 }
  ne = 0
  fb = 1
  FS = 256
  mmax = 0
  mfav = 256
  ctx = 0
  gseen = 1
  top = nord
  when t < nord - 1 { top = t + 1 }
  walk a from 0 to top {
    when a > 0 { ctx = ctx | (ms[t - a] << (8 * (a - 1))) }
    k = ctx | (a << 56)
    nt = 0
    ; every source's counts of this view: found among its keys by halving
    nsa = nsrc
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
      when kv != 0 {
        ob = TOp[ix] + 4 * (kv - 1)
        sb = TSp[ix]
        cb = TCp[ix]
        walk i from ST.4[ob] to ST.4[ob + 4] {
          x = ST[sb + i]
          when TF[x] == 0 { TF[x] = 1  C2[x] = ST.4[cb + 4 * i]  TL[nt] = x  nt += 1 } else { C2[x] += ST.4[cb + 4 * i] }
        }
      }
    }
    ; and what this reading has grown under it
    GSL[a] = 0
    when growing == 1 and gseen == 1 {
      do find
      when gh == 0 { gseen = 0 }
      when gh != 0 {
        GSL[a] = slot + 1
        walk j from gh to gh + G[4 * slot + 2] {
          pvv = PV[j]
          x = pvv & 255
          when TF[x] == 0 { TF[x] = 1  C2[x] = pvv >> 8  TL[nt] = x  nt += 1 } else { C2[x] += pvv >> 8 }
        }
      }
    }
    N = 0
    walk q from 0 to nt { N += C2[TL[q]] }
    when N > 0 {
      u = nt
      T2 = (N + u) * FS
      walk q from 0 to nt {
        x = TL[q]
        when TE[x] == 0 { TE[x] = 1  EL[ne] = x  ne += 1  FV[x] = fb }
      }
      nS = 0
      mmax = 0
      mfav = 256
      ; (cx FS + u FV[x]) R / T2 without dividing, while T2 < 2^43: the numerator is at most T2, so with
      ; rq = R * 2^43 / T2 (once) the estimate is below the quotient by less than 1; the remainder settles it
      rq = 0
      when T2 < 0x80000000000 { rq = (1048320 << 43) / T2 }
      walk q from 0 to ne {
        x = EL[q]
        cx = 0
        when TF[x] == 1 { cx = C2[x] }
        nm = cx * FS + u * FV[x]
        when rq != 0 {
          qv = nm * rq >> 43
          when nm * 1048320 - qv * T2 >= T2 { qv += 1 }
        } else { qv = nm * 1048320 / T2 }
        FV[x] = 1 + (qv & 0xffffffff)
        fvx = FV[x]
        nS += fvx
        when fvx > mmax or (fvx == mmax and x < mfav) { mmax = fvx  mfav = x }
      }
      fb = (1 + (u * fb * 1048320 / T2 & 0xffffffff)) & 0xffffffff
      nS += (256 - ne) * fb
      FS = nS
    }
    walk q from 0 to nt { TF[TL[q]] = 0 }
  }
  favok = 1
}

act freq3 {         ; reading 3 (SPEC-reading3.md): every order's counts weighted once; what no order saw, one value
  shares FS favok fb gh growing k mfav mmax ne nord nsrc reading slot t
  walk q from 0 to ne { TE[EL[q]] = 0 }
  ne = 0
  top = nord
  when t < nord - 1 { top = t + 1 }
  ; each order's counts: from every source, and from what this reading has grown
  ctx = 0
  gseen = 1
  ne3 = 0
  walk a from 0 to top {
    when a > 0 { ctx = ctx | (ms[t - a] << (8 * (a - 1))) }
    k = ctx | (a << 56)
    nt = 0
    n3 = 0
    direct = 0
    nsa = nsrc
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
      when kv != 0 {
        ob = TOp[ix] + 4 * (kv - 1)
        sb = TSp[ix]
        cb = TCp[ix]
        walk i from ST.4[ob] to ST.4[ob + 4] {
          x = ST[sb + i]
          when TF[x] == 0 { TF[x] = 1  C2[x] = ST.4[cb + 4 * i]  TL[nt] = x  nt += 1 } else { C2[x] += ST.4[cb + 4 * i] }
        }
      }
    }
    GSL[a] = 0
    when growing == 1 and gseen == 1 {
      do find
      when gh == 0 { gseen = 0 }
      when gh != 0 {
        GSL[a] = slot + 1
        when nt == 0 {
          ; growth alone at this order (the common case without sources): its entries are distinct, so straight in
          direct = 1
          walk j from gh to gh + G[4 * slot + 2] {
            pvv = PV[j]
            OX[ne3 + nt] = pvv & 255
            OC[ne3 + nt] = pvv >> 8
            n3 += pvv >> 8
            nt += 1
          }
        } else {
          walk j from gh to gh + G[4 * slot + 2] {
            pvv = PV[j]
            x = pvv & 255
            when TF[x] == 0 { TF[x] = 1  C2[x] = pvv >> 8  TL[nt] = x  nt += 1 } else { C2[x] += pvv >> 8 }
          }
        }
      }
    }
    OS[a] = ne3
    when direct == 1 { ne3 += nt  nt2 = 0 } else { n3 = 0  nt2 = nt }
    walk q from 0 to nt2 {
      x = TL[q]
      OX[ne3] = x
      OC[ne3] = C2[x]
      n3 += C2[x]
      ne3 += 1
      TF[x] = 0
    }
    OEN[a] = nt
    ONN[a] = n3
    OU[a] = nt
  }
  ; the weights, from the highest order down (in units of 2^40)
  E3 = 0x10000000000
  walk aa from 0 to top {
    a = top - 1 - aa
    OW[a] = 0
    when ONN[a] > 0 {
      ; reading 5 (SPEC-reading5.md): each symbol the view has seen counts twice in the share it leaves the orders below
      kq = 1
      when reading >= 5 { kq = 2 }
      d3 = ONN[a] + kq * OU[a]
      OW[a] = E3 / d3
      E3 = E3 * kq * OU[a] / d3
    }
  }
  base3 = E3 / 256
  ; every symbol some order saw: its sum
  walk a from 0 to top {
    w3 = OW[a]
    walk e from OS[a] to OS[a] + OEN[a] {
      x = OX[e]
      when TE[x] == 0 { TE[x] = 1  EL[ne] = x  ne += 1  PV3[x] = base3 }
      PV3[x] += w3 * OC[e]
    }
  }
  ; the frequencies: one shift each; the favourite on the way
  fb = 1 + (base3 * 1048320 >> 40)
  FS = 0
  mmax = 0
  mfav = 256
  walk q from 0 to ne {
    x = EL[q]
    fvx = 1 + (PV3[x] * 1048320 >> 40)
    FV[x] = fvx
    FS += fvx
    when fvx > mmax or (fvx == mmax and x < mfav) { mmax = fvx  mfav = x }
  }
  FS += (256 - ne) * fb
  favok = 1
}

act find {  ; slot: where view k is held, or the empty slot where it would go; gh: where its entries begin
  shares gh gmask gshift k slot
  slot = (k * 0x9e3779b97f4a7c15) >> gshift
  walk {
    gh = G[4 * slot + 1]
    close when gh == 0
    close when G[4 * slot] == k
    slot = (slot + 1) & gmask
  }
}

act room {  ; pn + rneed entries fit in PV (it grows, keeping every view where it is)
  shares pn rneed
  when pn + rneed > #PV {
    make PV2 2 * #PV + rneed
    walk rq from 0 to pn { PV2[rq] = PV[rq] }
    swap PV PV2
  }
}

act add {  ; symbol t has been read: every view of it, up to 5 before, has seen it once more
  shares fheld gcap gcount gh k nord pn reading rneed slot t
  ctx = 0
  top = nord
  when t < nord - 1 { top = t + 1 }
  x = ms[t]
  walk a from 0 to top {
    when a > 0 { ctx = ctx | (ms[t - a] << (8 * (a - 1))) }
    k = ctx | (a << 56)
    ; the view freq found (slots never move until regrow, which is only after this), else looked for
    when GSL[a] != 0 { slot = GSL[a] - 1  gh = G[4 * slot + 1] } else { do find }
    when gh == 0 {
      ; a view first met: room for 4 entries
      rneed = 4  do room
      G[4 * slot] = k  G[4 * slot + 1] = pn  G[4 * slot + 2] = 0  G[4 * slot + 3] = 4
      pn += 4
      gcount += 1
      gh = pn - 4
    }
    gn = G[4 * slot + 2]
    ge = gh + gn
    vj = 0
    when reading >= 7 and a <= 1 {
      ; reading 7: a dense view says where the symbol stands
      vj = 1
      when a == 1 { vj = 1 + 256 * (1 + ms[t - 1]) }
      j = ge
      when GJ[vj - 1 + x] != 0 { j = gh + GJ[vj - 1 + x] - 1 }
    } else {
      j = gh
      walk {
        close when j == ge
        close when (PV[j] & 255) == x
        j += 1
      }
    }
    when j == ge {
      gc = G[4 * slot + 3] & 0xffffffff
      when gn == gc {
        ; full: the view moves to twice the room
        rneed = 2 * gc  do room
        walk rq from 0 to gn { PV[pn + rq] = PV[gh + rq] }
        G[4 * slot + 1] = pn
        gh = pn
        pn += 2 * gc
        G[4 * slot + 3] = (G[4 * slot + 3] & 0xffffffff00000000) | (2 * gc)
        j = gh + gn
      }
      PV[j] = x
      G[4 * slot + 2] = gn + 1
      when vj != 0 { GJ[vj - 1 + x] = gn + 1 }
    }
    PV[j] += 256
    hv = 0
    ; reading 4: the view's total (kept above its room, in the slot's last word); past its order's limit, every count
    ; halved, rounded up, so that no symbol it has seen is forgotten
    ; reading 6: not within 12 symbols of following a held text (there the message is that text's, not its own)
    when reading >= 4 and not (reading >= 6 and fheld > 0 and t < fheld + 12) {
      gt = (G[4 * slot + 3] >> 32) + 1
      when gt > GHL[a] {
        hv = 1
        gt = 0
        walk rq from gh to gh + G[4 * slot + 2] {
          cq = ((PV[rq] >> 8) + 1) >> 1
          PV[rq] = (cq << 8) | (PV[rq] & 255)
          gt += cq
        }
      }
      G[4 * slot + 3] = (G[4 * slot + 3] & 0xffffffff) | (gt << 32)
    }
    ; reading 7: orders 0 and 1 keep their sums for the 8 decisions (reader7.b), again from the counts if halved
    when reading >= 7 and a <= 1 {
      tb = 0
      when a == 1 { tb = 512 * (1 + ms[t - 1]) }
      when hv == 0 {
        q = 256 + REV[x]
        walk { close when q == 0  GT[tb + q] += 1  q = q >> 1 }
      } else {
        walk q from 1 to 512 { GT[tb + q] = 0 }
        walk rq from gh to gh + G[4 * slot + 2] {
          cq = PV[rq] >> 8
          q = 256 + REV[PV[rq] & 255]
          walk { close when q == 0  GT[tb + q] += cq  q = q >> 1 }
        }
      }
    }
  }
  when gcount * 2 >= gcap { do regrow }
}

act regrow {  ; twice the room for views
  shares gcap gmask gshift
  ncap = gcap * 2
  make G2 4 * ncap
  gshift -= 1
  gmask = ncap - 1
  walk q from 0 to gcap {
    when G[4 * q + 1] != 0 {
      s2 = (G[4 * q] * 0x9e3779b97f4a7c15) >> gshift
      walk {
        close when G2[4 * s2 + 1] == 0
        s2 = (s2 + 1) & gmask
      }
      G2[4 * s2] = G[4 * q]
      G2[4 * s2 + 1] = G[4 * q + 1]
      G2[4 * s2 + 2] = G[4 * q + 2]
      G2[4 * s2 + 3] = G[4 * q + 3]
    }
  }
  swap G G2
  gcap = ncap
}
