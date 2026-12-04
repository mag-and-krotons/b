; node: a store (hold.b) that meets others. Two nodes meet: each says the names of the texts it holds; what both hold,
; their texts one after another in their names' order, is the base; each gives the other every text it lacks as its
; remainder against the base (rem.b), the one that reached first giving first; a text is taken only if, made again
; from its remainder, it gives the name it was given under. Both leave in one state: the names they hold, folded.
;   node STORE listen PORT SECONDS     meet whoever arrives, again after each, until a meeting changes nothing or
;                                      SECONDS pass with no one arriving
;   node STORE reach A.B.C.D PORT      reach the node there
;   node STORE put FILE ...            hold those texts (each under its name)
;   node STORE look                    what it holds: how many texts, how many symbols, its state
; A meeting on the stream: the count of names (8 bytes) and the names (8 each); then, from the one giving, the count of
; texts given (8), and each: its name (8), its remainder's length (8), the remainder.
use "hold.b"
use "rem.b"

whole ARG u8
whole GW u8         ; what this node passes
whole H8 u8         ; what it hears: 8 bytes at a time
whole THEIRS u64    ; the names the other holds
whole GIVE u64      ; what this node gives
whole SH u64        ; what both hold

act decimal {  ; dv: ARG as a decimal number
  shares dv
  dv = 0
  walk j from 0 to #ARG { dv = dv * 10 + ARG[j] - 48 }
}

act hear8 {  ; hv8: the next 8 bytes from the stream
  shares hv8 link
  hear H8 8 from link
  hv8 = H8.8[0]
}
act pass8 {  ; pv8 onto the stream
  shares link pv8
  make GW 8
  GW.8[0] = pv8
  pass GW 8 to link
}

act give_all {  ; every text the other lacks, as its remainder against the base
  shares bd bv gave hname knkey knt knw link ngive pv8 rf rkey rm rmask rq rs rshift v8 w0 w1 w2 w3 wire z0 z1 z2 z3
  pv8 = ngive  do pass8
  wire += 8
  walk g from 0 to ngive {
    i = GIVE[g]
    make KNT HL[i]
    walk j from 0 to HL[i] { KNT[j] = HT[HO[i] + j] }
    do rem_make
    pv8 = HN[i]  do pass8
    pv8 = rm  do pass8
    pass RM rm to link
    wire += 16 + rm
  }
  gave = ngive
}

act take_all {  ; every text the other gives: made again from its remainder; taken if it gives its name
  shares bd bv got hname hv8 knkey knt knw link rbad rm rok rq0 rv w0 w1 w2 w3
  local n nm len
  do hear8  n = hv8
  when n > 1 << 20 { say "  too many texts given: meeting stopped\n"  end 1 }
  walk g from 0 to n {
    do hear8  nm = hv8
    do hear8  len = hv8
    when len > 1 << 34 { say "  a remainder too long: meeting stopped\n"  end 1 }
    hear RM len from link
    rm = len
    do rem_read
    when rok == 0 { say "  a remainder that does not read against what both hold: not taken\n"  next }
    do text_name
    when hname != nm { say "  a text that does not give the name it came under: not taken\n"  next }
    do hold_put
    got += 1
  }
}

act meeting {  ; the meeting on stream link; first: 1 if this node reached the other
  shares bd bv first gave got hname hstate hv8 knkey knt knw link ngive nheld pv8 rbad rf rkey rm rmask rok rq rq0
  shares rs rshift rv v8 w0 w1 w2 w3 wire z0 z1 z2 z3
  local tn q ns i j
  gave = 0
  got = 0
  wire = 0
  ; the names each holds
  make GW 8 + 8 * nheld
  GW.8[0] = nheld
  walk i0 from 0 to nheld { GW.8[8 + 8 * i0] = HN[i0] }
  pass GW 8 + 8 * nheld to link
  wire += 8 + 8 * nheld
  do hear8  tn = hv8
  when tn > 1 << 20 { say "  too many names: meeting stopped\n"  end 1 }
  hear H8 8 * tn from link
  make THEIRS tn + 1
  walk i0 from 0 to tn { THEIRS[i0] = H8.8[8 * i0] }
  ; what both hold (both ascending), and what this node gives
  make SH nheld + 1
  make GIVE nheld + 1
  ns = 0
  ngive = 0
  j = 0
  walk i0 from 0 to nheld {
    walk { close when j >= tn  close when THEIRS[j] >= HN[i0]  j += 1 }
    when j < tn and THEIRS[j] == HN[i0] { SH[ns] = i0  ns += 1 } else { GIVE[ngive] = i0  ngive += 1 }
  }
  ; the base: what both hold, their texts one after another
  q = 0
  walk s0 from 0 to ns { q += HL[SH[s0]] }
  make RB q
  q = 0
  walk s0 from 0 to ns {
    i = SH[s0]
    walk k from 0 to HL[i] { RB[q + k] = HT[HO[i] + k] }
    q += HL[i]
  }
  do rem_base
  ; the one that reached gives first
  when first == 1 { do give_all  do take_all } else { do take_all  do give_all }
  do hold_load
  do hold_state
  say "  met: gave ", gave, ", got ", got, " texts; ", wire, " bytes from here on the wire\n"
  say "  state ", hex hstate 16, " (", nheld, " texts)\n"
}

; ---- the node ----
name ARG from arg 1
make HDIR0 #ARG + 1
walk j from 0 to #ARG { HDIR0[j] = ARG[j] }
HDIR0[#ARG] = 0
dir path HDIR0
do hold_load
name ARG from arg 2
when ARG[0] == 112 {
  walk i from 3 to args {
    take KNT from arg i
    do hold_put
  }
  do hold_load
}
when ARG[0] == 112 or (ARG[0] == 108 and ARG[1] == 111) {
  do hold_state
  say nheld, " texts held, ", #HT, " symbols; state ", hex hstate 16, "\n"
  end 0
}
when ARG[0] == 108 {
  name ARG from arg 3
  do decimal
  port = dv
  name ARG from arg 4
  do decimal
  secs = dv
  say "node (listening at ", port, ")\n"
  met = 0
  walk {
    meet link listen port for secs
    when link == 0xffffffffffffffff {
      when met == 0 { say "  no node arrived\n" } else { say "  no other node arrived: stops listening\n" }
      close
    }
    first = 0
    do meeting
    part link
    met += 1
    when gave == 0 and got == 0 { say "  the meeting changed nothing: stops listening\n"  close }
  }
} else {
  name ARG from arg 3
  ip = 0
  pt = 0
  walk j from 0 to #ARG {
    when ARG[j] == 46 { ip = (ip << 8) | pt  pt = 0 } else { pt = pt * 10 + ARG[j] - 48 }
  }
  ip = (ip << 8) | pt
  name ARG from arg 4
  do decimal
  port = dv
  say "node (reaching)\n"
  meet link reach ip port
  when link == 0xffffffffffffffff { say "  not there now\n"  end 0 }
  first = 1
  do meeting
  part link
}
