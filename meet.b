; meet: a node, in B. Two nodes meet as SPEC section 7 says, whatever each is written in (B or C):
;   bmeet STORE listen PORT SECONDS [ADDRESS]    meet every node that arrives at PORT (every interface), listening
;                                                again after each, until a meeting changes nothing or SECONDS pass
;                                                with no one arriving;
;                                                ADDRESS (host:port): where others may reach this node, told to peers
;   bmeet STORE reach A.B.C.D PORT               reach the node at that IPv4 address and port
;   bmeet STORE known                            meet every peer it knows, in turn, where each said it can be reached,
;                                                and again while a round changed anything
;   bmeet STORE ask QUERY                        where the text in file QUERY stands in what this node holds, and what
;                                                follows there (ask.b)
;   bmeet STORE wake                             rebuild every source's counts from its text, and the sources held as
;                                                their remainder, and leave them so (until the node next rests), for
;                                                whatever reads the store's files
; At rest a store holds each source as its text alone (NAME.txt), or as its remainder (NAME.rm); the counts the
; meeting reads (NAME.cnt) are the text's, made when the node wakes.
; Each says who it is, where it can be reached, whom it knows and what it holds; each proves it holds the key behind
; its id; then each gives what the other lacks, read against what both hold (the remainder only), the lower id first;
; each leaves knowing everyone the other knew. A source is accepted only if its own counts give its name.
; Two B nodes read the exchange with the highest reading both read (each says so in its address's last byte: 8 to 2);
; with a C node, reading 1.
use "coder.b"
use "counts.b"
use "ed25519.b"
use "ask.b"

whole ARG u8
whole SDIR0 u8      ; the store's directory and a 0 byte
whole ADDR u8       ; where this node may be reached (96 bytes, zero-padded)
whole FN u8         ; a file name in the store
whole DL u8         ; the store's entries
whole NL u64        ; the names of the sources this node holds, ascending
whole THEIRS u64    ; the names the other holds
whole ME u8         ; this node's id: its public key, 64 hex digits
whole KF u8
whole KW u8
whole PI u8         ; peers: ids (64 each) and addresses (96 each, zero-padded)
whole PA u8
whole CH1 u8        ; the challenges: this node's, the other's
whole CH2 u8
whole GW u8         ; what this node writes: its greeting, a source's header
whole TI u8         ; what the other said: its id, address, peers, sources, signature
whole TA u8
whole T4 u8
whole TP u8
whole TN u8
whole TSG u8
whole TPK u8
whole MYPK u8
whole H8 u8
whole PF u8
whole GOT u64       ; the names received in this meeting, ascending
whole NOW u64
whole NL2 u64
whole GOT2 u64       ; what this node holds after it: what it held merged with what it received
whole RQ u64        ; sources taken in this meeting to be held as their remainder
whole RMF u8        ; a remainder file
whole HVN u64       ; the store at waking: the names whose counts are there, and those held as remainder
whole RNN u64
whole RDN u8
whole AQ u8         ; a query
whole AT2 u8
whole TXN u64       ; the store at waking: the names whose text is there

; ---- small acts on bytes ----
act fixed_path {    ; PW: SDIR/FN and a 0 byte
  make PW #SDIR + #FN + 2
  walk j from 0 to #SDIR { PW[j] = SDIR[j] }
  PW[#SDIR] = 47
  walk j from 0 to #FN { PW[#SDIR + 1 + j] = FN[j] }
  PW[#SDIR + 1 + #FN] = 0
}

act hexdigit {  ; hv: the value of hex digit hc, or 16 if it is not one
  shares hc hv
  hv = 16
  when hc >= 48 and hc <= 57 { hv = hc - 48 }
  when hc >= 97 and hc <= 102 { hv = hc - 87 }
}

act decimal {  ; dv: ARG read as a decimal number
  shares dv
  dv = 0
  walk j from 0 to #ARG { dv = dv * 10 + ARG[j] - 48 }
}

; ---- the store ----
whole FNM u8        ; a file's name, to say it
whole HX u8

act cnt_name {  ; cn: the name TMP's counts give (as the reader names a source: n, m, K, O, S, C per order); cok: 0 if
  ; TMP is too short for the tables it says it holds
  shares cn cok
  cok = 1
  cn = 0
  when #TMP < 112 { cok = 0 }
  when cok == 1 {
    q = 112
    h = 1469598103934665603
    walk a from 0 to 6 {
      na = TMP.8[16 + 16 * a]
      ma = TMP.8[24 + 16 * a]
      kp = q
      cp = kp + 8 * na
      op = cp + 4 * ma
      sp = op + 4 * (na + 1)
      q = sp + ma
      q += (8 - (q - kp) % 8) % 8
      ; tables larger than the file: not counts at all
      when na > #TMP or ma > #TMP or sp + ma > #TMP { cok = 0  close }
      walk j from 16 + 16 * a to 32 + 16 * a { h = (h ^ TMP[j]) * 1099511628211 }
      walk j from kp to kp + 8 * na { h = (h ^ TMP[j]) * 1099511628211 }
      walk j from op to op + 4 * (na + 1) { h = (h ^ TMP[j]) * 1099511628211 }
      walk j from sp to sp + ma { h = (h ^ TMP[j]) * 1099511628211 }
      walk j from cp to cp + 4 * ma { h = (h ^ TMP[j]) * 1099511628211 }
    }
    cn = h
  }
}

act load_store {  ; the sources held: every NAME.cnt whose counts give NAME (any other is skipped, and said so)
  shares cn cok haskey haspeers hc hv nhold nmw sfx
  list DL from path SDIR0
  make NL 4096
  make FNM 24
  text HX "0123456789abcdef"
  nhold = 0
  haskey = 0
  haspeers = 0
  q = 0
  walk {
    close when q >= #DL
    nb0 = q + 19
    ln = 0
    walk { close when DL[nb0 + ln] == 0  ln += 1 }
    when ln == 20 and DL[nb0 + 16] == 46 and DL[nb0 + 17] == 99 and DL[nb0 + 18] == 110 and DL[nb0 + 19] == 116 {
      v = 0
      okh = 1
      walk j from 0 to 16 {
        hc = DL[nb0 + j]
        do hexdigit
        when hv == 16 { okh = 0 }
        v = (v << 4) | (hv & 15)
      }
      when okh == 1 and nhold < 4096 {
        nmw = v
        sfx = 0
        do source_path
        take TMP from path PW
        do cnt_name
        when cok == 1 and cn == v { NL[nhold] = v  nhold += 1 } else {
          walk j from 0 to 20 { FNM[j] = DL[nb0 + j] }
          say "  skipping "
          say raw FNM 20
          say ": its content does not match its name\n"
        }
      }
    }
    when ln == 8 {
      text FN "node.key"
      same = 1
      walk j from 0 to 8 { when DL[nb0 + j] != FN[j] { same = 0 } }
      when same == 1 { haskey = 1 }
    }
    when ln == 9 {
      text FN "peers.txt"
      same = 1
      walk j from 0 to 9 { when DL[nb0 + j] != FN[j] { same = 0 } }
      when same == 1 { haspeers = 1 }
    }
    q += DL.2[q + 16]
  }
  ; ascending
  walk ni from 1 to nhold {
    nj = ni
    walk {
      close when nj == 0
      close when NL[nj - 1] <= NL[nj]
      tv = NL[nj]  NL[nj] = NL[nj - 1]  NL[nj - 1] = tv
      nj -= 1
    }
  }
}

act load_key {  ; the node's key: its seed (never shown) into BY[0..32), its public key into BY[32..64) and ME
  shares haskey hc hv
  text FN "node.key"
  do fixed_path
  when haskey == 1 {
    take KF from path PW
    when #KF < 64 { say "node.key is not a key\n"  end 1 }
    walk j from 0 to 32 {
      hc = KF[2 * j]
      do hexdigit
      hi4 = hv
      hc = KF[2 * j + 1]
      do hexdigit
      when hi4 == 16 or hv == 16 { say "node.key is not a key\n"  end 1 }
      BY[j] = (hi4 << 4) | hv
    }
  } else {
    random KF 32
    make KW 65
    walk j from 0 to 32 {
      BY[j] = KF[j]
      v = KF[j] >> 4
      when v < 10 { KW[2 * j] = 48 + v } else { KW[2 * j] = 87 + v }
      v = KF[j] & 15
      when v < 10 { KW[2 * j + 1] = 48 + v } else { KW[2 * j + 1] = 87 + v }
    }
    KW[64] = 10
    give KW 65 to path PW secret
  }
  do ed_public
  make ME 65
  walk j from 0 to 32 {
    v = BY[32 + j] >> 4
    when v < 10 { ME[2 * j] = 48 + v } else { ME[2 * j] = 87 + v }
    v = BY[32 + j] & 15
    when v < 10 { ME[2 * j + 1] = 48 + v } else { ME[2 * j + 1] = 87 + v }
  }
  ME[64] = 10
  text FN "node.id"
  do fixed_path
  give ME 65 to path PW
}

act load_peers {  ; peers.txt: "id address" a line, "-" for none
  shares haspeers np
  make PI 1024 * 64
  make PA 1024 * 96
  np = 0
  when haspeers == 1 {
    text FN "peers.txt"
    do fixed_path
    take PF from path PW
    q = 0
    walk {
      close when q + 64 > #PF or np >= 1024
      walk j from 0 to 64 { PI[64 * np + j] = PF[q + j] }
      q += 65
      ln = 0
      walk {
        close when q >= #PF
        close when PF[q] == 10
        when ln < 95 { PA[96 * np + ln] = PF[q]  ln += 1 }
        q += 1
      }
      q += 1
      np += 1
    }
  }
}

act add_peer {  ; the peer in AP_ID[0..64) at AP_AD (96, zero-padded): known from now on
  shares np
  same = 1
  walk j from 0 to 64 { when GW[j] != ME[j] { same = 0 } }
  when same == 0 {
    found = 1024
    walk pi2 from 0 to np {
      sm = 1
      walk j from 0 to 64 { when PI[64 * pi2 + j] != GW[j] { sm = 0 } }
      when sm == 1 { found = pi2  close }
    }
    empty = 1
    when GW[64] != 0 and not (GW[64] == 45 and GW[65] == 0) { empty = 0 }
    when found < 1024 {
      when empty == 0 { walk j from 0 to 96 { PA[96 * found + j] = GW[64 + j] } }
    } else {
      when np < 1024 {
        walk j from 0 to 64 { PI[64 * np + j] = GW[j] }
        walk j from 0 to 96 { PA[96 * np + j] = GW[64 + j] }
        when GW[64] == 0 { PA[96 * np] = 45 }
        np += 1
      }
    }
  }
}

act save_peers {
  shares np
  make PF np * 162 + 1
  q = 0
  walk pi2 from 0 to np {
    walk j from 0 to 64 { PF[q + j] = PI[64 * pi2 + j] }
    PF[q + 64] = 32
    q += 65
    when PA[96 * pi2] == 0 { PF[q] = 45  q += 1 }
    walk j from 0 to 96 {
      close when PA[96 * pi2 + j] == 0
      PF[q] = PA[96 * pi2 + j]
      q += 1
    }
    PF[q] = 10
    q += 1
  }
  text FN "peers.txt"
  do fixed_path
  give PF q to path PW
}

; ---- the meeting ----
act meeting {
  shares cname cpos fclose fshort ftwo growing hc hv link mn n nhold nmw nord np nsrc op reading sdir sfx state stexts
  shares gave got knc kncap knd knk knn nrq vok
  ; 1. a challenge each way
  random CH1 32
  pass CH1 32 to link
  hear CH2 32 from link
  ; 2. who each is, where it can be reached, whom it knows, what it holds
  make GW 168 + 161 * np + 8 * nhold
  walk j from 0 to 64 { GW[j] = ME[j] }
  walk j from 0 to 96 { GW[64 + j] = ADDR[j] }
  GW.4[160] = np
  q = 164
  walk pi2 from 0 to np {
    walk j from 0 to 64 { GW[q + j] = PI[64 * pi2 + j] }
    GW[q + 64] = 0
    walk j from 0 to 96 { GW[q + 65 + j] = PA[96 * pi2 + j] }
    q += 161
  }
  GW.4[q] = nhold
  q += 4
  walk ni from 0 to nhold { GW.8[q + 8 * ni] = NL[ni] }
  q += 8 * nhold
  pass GW q to link
  wire = q
  hear TI 64 from link
  hear TA 96 from link
  hear T4 4 from link
  tk = T4.4[0]
  when tk > 1024 { say "  a greeting with too many peers: meeting stopped\n"  end 1 }
  hear TP 161 * tk from link
  hear T4 4 from link
  tn = T4.4[0]
  when tn > 4096 { say "  a greeting with too many sources: meeting stopped\n"  end 1 }
  hear TN 8 * tn from link
  make THEIRS tn + 1
  walk j from 0 to tn { THEIRS[j] = TN.8[8 * j] }
  ; 3. each proves it holds the key behind the id it claims
  make TPK 32
  okid = 1
  walk j from 0 to 32 {
    hc = TI[2 * j]
    do hexdigit
    hi4 = hv
    hc = TI[2 * j + 1]
    do hexdigit
    when hi4 == 16 or hv == 16 { okid = 0 }
    TPK[j] = (hi4 << 4) | hv
  }
  make MM 160
  mn = 160
  walk j from 0 to 32 { MM[j] = CH2[j] }
  walk j from 0 to 64 { MM[32 + j] = ME[j]  MM[96 + j] = TI[j] }
  do ed_sign
  make GW 64
  walk j from 0 to 64 { GW[j] = BY[64 + j] }
  pass GW 64 to link
  hear TSG 64 from link
  make MYPK 32
  walk j from 0 to 32 { MYPK[j] = BY[32 + j]  BY[32 + j] = TPK[j] }
  walk j from 0 to 64 { BY[64 + j] = TSG[j] }
  walk j from 0 to 32 { MM[j] = CH1[j] }
  walk j from 0 to 64 { MM[32 + j] = TI[j]  MM[96 + j] = ME[j] }
  vok = 0
  when okid == 1 { do ed_verify }
  walk j from 0 to 32 { BY[32 + j] = MYPK[j] }
  when vok == 0 {
    say "  @"
    say raw TI 12
    say " could not prove it holds the key for the id it claims: meeting stopped\n"
    end 1
  }
  ; 4. what both hold: the state every remainder is read against
  make SL nhold + 1
  nshared = 0
  walk ni from 0 to nhold {
    walk j from 0 to tn { when THEIRS[j] == NL[ni] { SL[nshared] = NL[ni]  nshared += 1  close } }
  }
  sdir = 1
  stexts = 1
  nsrc = nshared
  ; both read reading 2 (each said so in its address's last byte): the exchange is read with it; else with reading 1
  nord = 6
  fclose = 12
  ; the highest reading both read: 8 (SPEC-reading8.md), 7 (SPEC-reading7.md), 6 (SPEC-reading6.md), 5 (SPEC-reading5.md), 4 (SPEC-reading4.md), 3 (SPEC-reading3.md), 2 (SPEC-reading2.md), or 1 (SPEC 4: a C node)
  reading = 1  fshort = 0  ftwo = 0
  when TA[95] >= 2 { reading = 2  fshort = 3  ftwo = 1 }
  when TA[95] >= 3 { reading = 3 }
  when TA[95] >= 4 { reading = 4 }
  when TA[95] >= 5 { reading = 5 }
  when TA[95] >= 6 { reading = 6 }
  when TA[95] >= 7 { reading = 7 }
  when TA[95] >= 8 { reading = 8 }
  do open_sources
  ; what this node knows: every text it holds, on the structure (know.b), to read what it takes against
  kncap = 0
  walk ni from 0 to nhold { nmw = NL[ni]  sfx = 1  do source_path  take KNT from path PW  kncap += #KNT }
  kncap += 1
  do know_start
  walk ni from 0 to nhold { nmw = NL[ni]  sfx = 1  do source_path  take KNT from path PW  do know_hold }
  took = 0
  tknown = 0
  tnew = 0
  ; 5. each gives what the other lacks; the lower id first
  first = 0
  walk j from 0 to 64 {
    when ME[j] < TI[j] { first = 1  close }
    close when ME[j] > TI[j]
  }
  gave = 0
  got = 0
  make GOT tn + 1
  make RQ tn + 1
  nrq = 0
  walk round from 0 to 2 {
    when (round == 0) == (first == 1) {
      walk ni from 0 to nhold {
        held = 0
        walk j from 0 to tn { when THEIRS[j] == NL[ni] { held = 1  close } }
        next when held == 1
        nmw = NL[ni]
        sfx = 1
        do source_path
        take ms from path PW
        n = #ms
        growing = 1
        do start_reading
        do encode
        make GW 16
        GW.8[0] = NL[ni]
        GW.8[8] = op
        pass GW 16 to link
        pass out op to link
        wire += 16 + op
        gave += 1
      }
      make GW 8
      pass GW 8 to link
      wire += 8
    } else {
      walk {
        hear H8 8 from link
        sid = H8.8[0]
        close when sid == 0
        hear H8 8 from link
        hear bm H8.8[0] from link
        growing = 1
        when #bm < 19 or bm[0] != 66 or bm[1] != 77 or bm.8[3] != state or (bm[2] & 63) != 1 + 2 * (reading - 1) {
          say "  a remainder that does not read against our shared state: refused\n"
          next
        }
        n = bm.8[11]
        do decode
        make CS n
        walk j from 0 to n { CS[j] = ms[j] }
        do count_text
        when cname != sid {
          say "  a source that does not give its name: refused\n"
          next
        }
        nmw = sid
        sfx = 0
        do source_path
        give CO cpos to path PW
        sfx = 1
        do source_path
        give CS n to path PW
        GOT[got] = sid
        got += 1
        ; what of it this node knew, and what is new to it; from now on it knows it
        make KNT n
        walk j from 0 to n { KNT[j] = CS[j] }
        do know_read
        took += knn
        tknown += knk
        tnew += knd
        walk j from 0 to 12 { FNM[j] = HX[(sid >> (60 - 4 * j)) & 15] }
        say "    took ", raw FNM 12, ": ", knn, " symbols, ", knk, " known, ", knd, " new\n"
        ; known almost entirely (9 in 10): held as its remainder against what this node held
        when nhold > 0 and knn > 0 and 10 * knk >= 9 * knn { RQ[nrq] = sid  nrq += 1 }
      }
    }
  }
  ; 6. each leaves knowing everyone the other knew
  make GW 160
  walk j from 0 to 64 { GW[j] = TI[j] }
  walk j from 0 to 96 { GW[64 + j] = TA[j] }
  do add_peer
  walk tp from 0 to tk {
    walk j from 0 to 64 { GW[j] = TP[161 * tp + j] }
    walk j from 0 to 96 { GW[64 + j] = TP[161 * tp + 65 + j] }
    do add_peer
  }
  do save_peers
  ; what this node holds now, and its state's name
  walk gi from 1 to got {
    gj = gi
    walk {
      close when gj == 0
      close when GOT[gj - 1] <= GOT[gj]
      tv = GOT[gj]  GOT[gj] = GOT[gj - 1]  GOT[gj - 1] = tv
      gj -= 1
    }
  }
  make NL2 nhold
  walk ni from 0 to nhold { NL2[ni] = NL[ni] }
  make GOT2 got
  walk gi from 0 to got { GOT2[gi] = GOT[gi] }
  merge NOW NL2 GOT2
  after = 1469598103934665603
  walk ni from 0 to #NOW {
    nm = NOW[ni]
    walk j from 0 to 8 { after = (after ^ ((nm >> (8 * j)) & 255)) * 1099511628211 }
  }
  say "  met @"
  say raw TI 12
  say " (proved): gave ", gave, ", got ", got, " sources; ", wire, " bytes from me on the wire; I now know ", np, " peers; reading ", reading, "\n"
  say "  state ", hex after 16, " (", #NOW, " sources)\n"
  when nrq > 0 { do keep_remainders }
  when took > 0 { say "  took ", took, " symbols: ", tknown, " known (", 1000 * tknown / took, " per thousand), ", tnew, " new (", 1000 * tnew / took, " per thousand)\n" }
}

; ---- sources held as their remainder ----
; A source this node took that it already knew almost entirely (9 in 10 of its symbols known) is held as its remainder,
; when that is smaller than its text:
; NAME.rm is the base (how many sources, their names) and the source read against them (reading 8), which is all of it
; this node did not know. Its text and counts are rebuilt from it when the node wakes, and dropped when it rests.

act dl_name {  ; dv: the name in DL's entry at nb0 (16 hex digits), dok 0 if it is not one
  shares dok dv hc hv nb0
  dv = 0
  dok = 1
  walk j from 0 to 16 {
    hc = DL[nb0 + j]
    do hexdigit
    when hv == 16 { dok = 0 }
    dv = (dv << 4) | (hv & 15)
  }
}

act dl_scan {  ; HVN (nhv): every NAME.cnt in the store; TXN (ntx): every NAME.txt; RNN (nrn): every NAME.rm
  shares dok dv nb0 nhv nrn ntx
  list DL from path SDIR0
  make HVN 4096
  make TXN 4096
  make RNN 4096
  nhv = 0
  ntx = 0
  nrn = 0
  q = 0
  walk {
    close when q >= #DL
    nb0 = q + 19
    ln = 0
    walk { close when DL[nb0 + ln] == 0  ln += 1 }
    when ln == 20 and DL[nb0 + 16] == 46 and DL[nb0 + 17] == 99 and DL[nb0 + 18] == 110 and DL[nb0 + 19] == 116 {
      do dl_name
      when dok == 1 and nhv < 4096 { HVN[nhv] = dv  nhv += 1 }
    }
    when ln == 20 and DL[nb0 + 16] == 46 and DL[nb0 + 17] == 116 and DL[nb0 + 18] == 120 and DL[nb0 + 19] == 116 {
      do dl_name
      when dok == 1 and ntx < 4096 { TXN[ntx] = dv  ntx += 1 }
    }
    when ln == 19 and DL[nb0 + 16] == 46 and DL[nb0 + 17] == 114 and DL[nb0 + 18] == 109 {
      do dl_name
      when dok == 1 and nrn < 4096 { RNN[nrn] = dv  nrn += 1 }
    }
    q += DL.2[q + 16]
  }
}

act as_eight {  ; the state every remainder at rest is read with: reading 8, the sources SL[0 .. nsrc) from the store
  shares fclose fshort ftwo nord reading sdir stexts
  sdir = 1
  stexts = 1
  reading = 8
  nord = 6
  fclose = 12
  fshort = 3
  ftwo = 1
  do open_sources
}

act keep_remainders {  ; each source in RQ, read against all this node held before the meeting (NL): NAME.rm, once
  ; its remainder is read back to the very text
  shares growing n nhold nmw nrq nsrc op sfx state
  make SL nhold + 1
  walk ni from 0 to nhold { SL[ni] = NL[ni] }
  nsrc = nhold
  do as_eight
  walk r from 0 to nrq {
    rn = RQ[r]
    nmw = rn
    sfx = 1
    do source_path
    take ms from path PW
    n = #ms
    make CS n
    walk j from 0 to n { CS[j] = ms[j] }
    growing = 1
    do start_reading
    do encode
    make bm op
    walk j from 0 to op { bm[j] = out[j] }
    growing = 1
    do decode
    same = 1
    walk j from 0 to n { when ms[j] != CS[j] { same = 0  close } }
    walk j from 0 to 12 { FNM[j] = HX[(rn >> (60 - 4 * j)) & 15] }
    when same == 1 and 4 + 8 * nhold + op >= n {
      say "    ", raw FNM 12, ": its remainder (", 4 + 8 * nhold + op, " bytes) is no smaller than its text; held as text\n"
    }
    when same == 1 and 4 + 8 * nhold + op < n {
      make RMF 4 + 8 * nhold + op
      RMF.4[0] = nhold
      walk ni from 0 to nhold { RMF.8[4 + 8 * ni] = NL[ni] }
      walk j from 0 to op { RMF[4 + 8 * nhold + j] = bm[j] }
      nmw = rn
      sfx = 2
      do source_path
      give RMF #RMF to path PW
      say "    holds ", raw FNM 12, " as its remainder: ", #RMF, " bytes for ", n, " symbols\n"
    }
    when same == 0 {
      say "    ", raw FNM 12, ": its remainder does not read back to it; held as text\n"
    }
  }
}

act wake_store {  ; every source held as its remainder whose text is not there: rebuilt, each once all its base is
  shares cname cpos growing n nhv nmw nrn nsrc ntx sfx state
  do dl_scan
  ; every text whose counts are not there: counted, if they give its name (a source is held as its text alone)
  walk ti from 0 to ntx {
    tv = TXN[ti]
    there = 0
    walk j from 0 to nhv { when HVN[j] == tv { there = 1  close } }
    next when there == 1
    nmw = tv
    sfx = 1
    do source_path
    take CS from path PW
    do count_text
    when cname == tv {
      nmw = tv
      sfx = 0
      do source_path
      give CO cpos to path PW
      HVN[nhv] = tv
      nhv += 1
    } else {
      walk j from 0 to 12 { FNM[j] = HX[(tv >> (60 - 4 * j)) & 15] }
      say "  ", raw FNM 12, ": its text does not give its name: not held\n"
    }
  }
  make RDN nrn + 1
  make SL 1
  opened = 0
  walk ri from 0 to nrn {
    walk j from 0 to nhv { when HVN[j] == RNN[ri] { RDN[ri] = 1  close } }
  }
  walk {
    moved = 0
    walk ri from 0 to nrn {
      next when RDN[ri] != 0
      rn = RNN[ri]
      nmw = rn
      sfx = 2
      do source_path
      take RMF from path PW
      nb = 0
      okr = 0
      when #RMF >= 4 { nb = RMF.4[0] }
      when #RMF >= 4 + 8 * nb + 19 and nb <= 4096 { okr = 1 }
      ; its base must all be here
      when okr == 1 {
        walk b from 0 to nb {
          v = RMF.8[4 + 8 * b]
          there = 0
          walk j from 0 to nhv { when HVN[j] == v { there = 1  close } }
          when there == 0 { okr = 2 }
        }
      }
      when okr == 0 { RDN[ri] = 2 }
      when okr == 1 {
        ; the same base as the last one read: it stands open already (a meeting's remainders share theirs)
        same = 0
        when opened == 1 and nb == nsrc {
          same = 1
          walk b from 0 to nb { when SL[b] != RMF.8[4 + 8 * b] { same = 0  close } }
        }
        when same == 0 {
          make SL nb + 1
          walk b from 0 to nb { SL[b] = RMF.8[4 + 8 * b] }
          nsrc = nb
          do as_eight
          opened = 1
        }
        make bm #RMF - 4 - 8 * nb
        walk j from 0 to #bm { bm[j] = RMF[4 + 8 * nb + j] }
        RDN[ri] = 2
        when bm[0] == 66 and bm[1] == 77 and bm.8[3] == state and (bm[2] & 63) == 15 {
          n = bm.8[11]
          growing = 1
          do decode
          make CS n
          walk j from 0 to n { CS[j] = ms[j] }
          do count_text
          when cname == rn {
            nmw = rn
            sfx = 0
            do source_path
            give CO cpos to path PW
            sfx = 1
            do source_path
            give CS n to path PW
            HVN[nhv] = rn
            nhv += 1
            RDN[ri] = 1
            moved = 1
          }
        }
      }
    }
    close when moved == 0
  }
  walk ri from 0 to nrn {
    when RDN[ri] != 1 {
      walk j from 0 to 12 { FNM[j] = HX[(RNN[ri] >> (60 - 4 * j)) & 15] }
      say "  ", raw FNM 12, ": its remainder does not read back to it: not held\n"
    }
  }
}

act rest_store {  ; every source held as its remainder: its text and counts dropped; every other source whose counts
  ; give its name and whose text is there: its counts dropped. All of it is rebuilt when the node wakes.
  shares cn cok nhv nmw nrn ntx sfx
  do dl_scan
  walk hi from 0 to nhv {
    hn = HVN[hi]
    rm = 0
    walk j from 0 to nrn { when RNN[j] == hn { rm = 1  close } }
    tx = 0
    walk j from 0 to ntx { when TXN[j] == hn { tx = 1  close } }
    when rm == 0 and tx == 1 {
      nmw = hn
      sfx = 0
      do source_path
      take TMP from path PW
      do cnt_name
      when cok == 1 and cn == hn { drop path PW }
    }
  }
  walk ri from 0 to nrn {
    there = 0
    walk j from 0 to nhv { when HVN[j] == RNN[ri] { there = 1  close } }
    when there == 1 {
      nmw = RNN[ri]
      sfx = 0
      do source_path
      drop path PW
      sfx = 1
      do source_path
      drop path PW
    }
  }
}

act place_of {  ; g, a place in AT -> FNM (its source's name, 12 hex digits), ln (its line)
  shares g ln nhold
  si = 0
  walk j from 0 to nhold { when ASB[j] <= g { si = j } }
  ln = 1
  walk j from ASB[si] to g { when AT[j] == 10 { ln += 1 } }
  nm = NL[si]
  walk j from 0 to 12 { FNM[j] = HX[(nm >> (60 - 4 * j)) & 15] }
}

; ---- the node ----
name SDIR from arg 1
make SDIR0 #SDIR + 1
walk j from 0 to #SDIR { SDIR0[j] = SDIR[j] }
SDIR0[#SDIR] = 0
make BY 1024
do ed_init
text HX "0123456789abcdef"
make FNM 24
do wake_store
; wake: only that; the store holds every source's text and counts until the node next rests
name ARG from arg 2
when ARG[0] == 119 { end 0 }
do load_store
; ask QUERY: where the query stands in what this node holds, and what follows there
when ARG[0] == 97 {
  take AQ from arg 3
  akcap = 1
  walk ni from 0 to nhold { nmw = NL[ni]  sfx = 1  do source_path  take KNT from path PW  akcap += #KNT }
  aknsrc = nhold
  do ask_start
  walk ni from 0 to nhold { nmw = NL[ni]  sfx = 1  do source_path  take KNT from path PW  aksrc = ni  do ask_hold }
  make KNT #AQ
  walk j from 0 to #AQ { KNT[j] = AQ[j] }
  do ask_read
  ; its parts: each stretch standing one symbol after another in a held text, of 6 symbols or more, in order
  n = #AQ
  parts = 0
  inparts = 0
  last = 0
  make RDN n + 1
  walk p from 0 to n {
    r = AKR[p]
    ends = 0
    when r >= 6 { ends = 1 }
    when ends == 1 and p + 1 < n { when AKR[p + 1] == r + 1 { ends = 0 } }
    when ends == 1 { parts += 1  walk j from p + 1 - r to p + 1 { RDN[j] = 1 } }
  }
  walk j from 0 to n { inparts += RDN[j] }
  say "the query: ", n, " symbols; ", inparts, " stand in what this node holds, in ", parts, " part"
  when parts != 1 { say "s" }
  say "; ", n - inparts, " stand nowhere\n"
  walk p from 0 to n {
    r = AKR[p]
    ends = 0
    when r >= 6 { ends = 1 }
    when ends == 1 and p + 1 < n { when AKR[p + 1] == r + 1 { ends = 0 } }
    when ends == 1 {
      g = AKG[p]
      do place_of
      make AT2 r
      walk j from 0 to r {
        c = AQ[p + 1 - r + j]
        when c == 10 { c = 32 }
        AT2[j] = c
      }
      say "  \"", raw AT2 r, "\"  ", r, " symbols, in ", raw FNM 12, " at line ", ln, "\n"
    }
  }
  ; what follows: each next symbol from the place where all said so far stands longest (ask_follow)
  when n > 0 and AKR[n - 1] >= 6 {
    make ANS n
    walk j from 0 to n { ANS[j] = AQ[j] }
    aklen = 400
    do ask_follow
    when #ANS > n {
      g = akfrom
      do place_of
      say "  what follows, from ", raw FNM 12, " at line ", ln
      when akpass > 0 { say ", passing to ", akpass, " other places" }
      say ":\n"
      make AQ #ANS - n
      walk j from n to #ANS { AQ[j - n] = ANS[j] }
      say raw AQ #ANS - n
      say "\n"
      walk pi from 0 to akpass {
        g = APG[pi]
        do place_of
        say "  after ", APS[pi], " symbols it passes to ", raw FNM 12, " at line ", ln, "\n"
      }
    } else { say "  nothing held follows it\n" }
  } else { say "  its end stands nowhere: nothing this node holds follows it\n" }
  do rest_store
  end 0
}
do load_key
do load_peers
make ADDR 96
ADDR[95] = 8        ; this node reads readings 8 to 2: told in the address's last byte, which a C node reads as 0
name ARG from arg 2
when ARG[0] == 108 {
  alen = 0
  when args > 5 {
    name ARG from arg 5
    walk j from 0 to #ARG { when j < 95 { ADDR[j] = ARG[j]  alen = j + 1 } }
  }
  name ARG from arg 3
  do decimal
  port = dv
  name ARG from arg 4
  do decimal
  secs = dv
  say "node "
  say raw ME 12
  when ADDR[0] != 0 { say " (reachable while it chooses, as ", raw ADDR alen, ")\n" } else { say " (listening)\n" }
  ; it meets whoever arrives, and listens again, until a meeting changes nothing (both held the same: what it knows
  ; has closed) or SECONDS pass with no one arriving
  met = 0
  walk {
    meet link listen port for secs
    when link == 0xffffffffffffffff {
      when met == 0 { say "  no node arrived\n" } else { say "  no other node arrived: stops listening\n" }
      close
    }
    do meeting
    part link
    met += 1
    when gave == 0 and got == 0 { say "  the meeting changed nothing: stops listening\n"  close }
    do load_store
  }
  do rest_store
  end 0
} else when ARG[0] == 107 {
  ; it meets every peer it knows, in turn, where each said it can be reached; and again while a round changed anything:
  ; what the nodes know closes through who has met whom, with no search
  say "node "
  say raw ME 12
  say " (meeting those it knows)\n"
  rounds = 0
  walk {
    changed = 0
    pk = 0
    walk {
      close when pk >= np
      ; the peer's address, A.B.C.D:PORT
      ip = 0
      part8 = 0
      port = 0
      dots = 0
      inport = 0
      okad = 1
      j = 0
      walk {
        close when j >= 95
        c = PA[96 * pk + j]
        close when c == 0
        when c == 58 { inport = 1 }
        else when c == 46 and inport == 0 { ip = (ip << 8) | part8  part8 = 0  dots += 1 }
        else when c >= 48 and c <= 57 { when inport == 1 { port = port * 10 + c - 48 } else { part8 = part8 * 10 + c - 48 } }
        else { okad = 0 }
        j += 1
      }
      ip = (ip << 8) | part8
      walk q from 0 to 12 { FNM[q] = PI[64 * pk + q] }
      when okad == 1 and dots == 3 and inport == 1 and port > 0 {
        meet link reach ip port
        when link == 0xffffffffffffffff { say "  @", raw FNM 12, " not there now\n" } else {
          do meeting
          part link
          when gave > 0 or got > 0 { changed = 1 }
          do load_store
        }
      }
      pk += 1
    }
    rounds += 1
    close when changed == 0
  }
  say "  a round changed nothing: what it knows has closed (", rounds, " rounds)\n"
  do rest_store
  end 0
} else {
  name ARG from arg 3
  ip = 0
  part8 = 0
  walk j from 0 to #ARG {
    when ARG[j] == 46 { ip = (ip << 8) | part8  part8 = 0 } else { part8 = part8 * 10 + ARG[j] - 48 }
  }
  ip = (ip << 8) | part8
  name ARG from arg 4
  do decimal
  port = dv
  say "node "
  say raw ME 12
  say " (not listening)\n"
  meet link reach ip port
  when link == 0xffffffffffffffff { say "  not there now\n"  do rest_store  end 0 }
}
do meeting
part link
do rest_store
