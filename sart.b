; sart: what the structure's assembly (sa.b) runs on: 16 registers (and 4 more it works in), each a value band upon
; band (64 bands of room) with its side: at home and above it, or below it. Every operation is the base's own
; (base.b): sides that agree add; sides that differ take the smaller from the larger, the larger's side kept.
; A program assembled by sa calls these acts; between them it holds nothing in the machine's registers.
;   sa_start                     the band walked, the registers made, all at home
;   sa_add   sa_sub   sa_times   register sa_k := sa_i + sa_j, sa_i - sa_j, sa_i * sa_j
;   sa_move                      register sa_k := sa_i
;   sa_step                      register sa_i one step on
;   sa_cmp                       sa_f: the order of registers sa_i, sa_j (0 before, 1 the same, 2 after)
;   sa_home                      sa_f: 1 if register sa_i is at home
;   sa_turn                      registers sa_i .. sa_i + 3, a twist (1, zeta, zeta^2, zeta^3), times zeta
;   sa_say                       register sa_i written in decimal (a - before it when below home)
;   sa_read  sa_write            a text from / to the file of argument sa_n, the cells from register sa_j
;   sa_readp sa_writep           a file of positions: each value as how many bands it has, then those bands, a pair
;                                in 4 bits
;   sa_load  sa_store            register sa_k := cell (register sa_j); cell (register sa_j) := register sa_i
;   sa_bands                     register sa_i closed at sa_n bands
;   sa_high                      register sa_i without its lowest sa_n bands
use "base.b"

whole SR u8         ; the registers: 64 bands each
whole SN u64        ; how many bands each holds
whole SS u8         ; each one's side: 0 at home or above, 1 below

act sa_start {
  shares na nb nr vd
  do base_start
  make SR 64 * 20
  make SN 20
  make SS 20
  do sa_mem_start
}
act sa_ld_a {
  shares na sa_i
  walk j from 0 to SN[sa_i] { VA[j] = SR[64 * sa_i + j] }
  na = SN[sa_i]
}
act sa_ld_b {
  shares nb sa_j
  walk j from 0 to SN[sa_j] { VB[j] = SR[64 * sa_j + j] }
  nb = SN[sa_j]
}
act sa_st_r {  ; register sa_k := VR, on side ssr (home has no side)
  shares nr sa_k ssr
  walk j from 0 to nr { SR[64 * sa_k + j] = VR[j] }
  SN[sa_k] = nr
  SS[sa_k] = ssr
  when nr == 0 { SS[sa_k] = 0 }
}
act sa_sadd {  ; register sa_k := sa_i + sa_j, sa_j's side turned over when sneg is 1
  shares na nb nr sa_i sa_j sa_k sneg ssr vo
  local si sj t
  do sa_ld_a
  do sa_ld_b
  si = SS[sa_i]
  sj = SS[sa_j] ^ sneg
  when nb == 0 { sj = 0 }
  when si == sj {
    do v_add
    ssr = si
  } else {
    do v_order
    when vo != 0 {
      do v_take
      ssr = si
    } else {
      ; the larger is b: b less a, on b's side
      swap VA VB
      t = na  na = nb  nb = t
      do v_take
      ssr = sj
    }
  }
  do sa_st_r
}
act sa_add {
  shares na nb nr sa_i sa_j sa_k sneg ssr vo
  sneg = 0
  do sa_sadd
}
act sa_sub {
  shares na nb nr sa_i sa_j sa_k sneg ssr vo
  sneg = 1
  do sa_sadd
}
act sa_times {
  shares na nb nr sa_i sa_j sa_k ssr
  do sa_ld_a
  do sa_ld_b
  do v_times
  ssr = SS[sa_i] ^ SS[sa_j]
  do sa_st_r
}
act sa_move {
  shares nr sa_i sa_k ssr
  walk j from 0 to SN[sa_i] { VR[j] = SR[64 * sa_i + j] }
  nr = SN[sa_i]
  ssr = SS[sa_i]
  do sa_st_r
}
act sa_step {  ; register sa_i one step on: one added (register 19 holds one)
  shares na nb nr sa_i sa_j sa_k sneg ssr vo
  local ti tj tk
  ti = sa_i  tj = sa_j  tk = sa_k
  SR[64 * 19] = PC[1]
  SN[19] = 1
  SS[19] = 0
  sa_k = sa_i
  sa_j = 19
  sneg = 0
  do sa_sadd
  sa_i = ti  sa_j = tj  sa_k = tk
}
act sa_cmp {
  shares na nb sa_f sa_i sa_j vo
  local si sj
  si = SS[sa_i]
  sj = SS[sa_j]
  when si != sj {
    when si == 1 { sa_f = 0 } else { sa_f = 2 }
  } else {
    do sa_ld_a
    do sa_ld_b
    do v_order
    sa_f = vo
    ; below home, the larger stands before
    when si == 1 { sa_f = 2 - vo }
  }
}
act sa_home {
  shares sa_f sa_i
  sa_f = 0
  when SN[sa_i] == 0 { sa_f = 1 }
}
act sa_turn {  ; (z0, z1, z2, z3) times zeta: (-z3, z0, z1 + z3, z2), as zeta^4 = zeta^2 - 1
  shares na nb nr sa_i sa_j sa_k sneg ssr vo
  local b
  b = sa_i
  ; z0 .. z3 kept in registers 16 .. 19
  walk m from 0 to 4 { sa_i = b + m  sa_k = 16 + m  do sa_move }
  ; z1 + z3 into z2's place, z2 into z3's, z0 into z1's
  sa_i = 17  sa_j = 19  sa_k = b + 2  sneg = 0  do sa_sadd
  sa_i = 18  sa_k = b + 3  do sa_move
  sa_i = 16  sa_k = b + 1  do sa_move
  ; -z3 into z0's place: home less z3
  SN[16] = 0
  SS[16] = 0
  sa_i = 16  sa_j = 19  sa_k = b  sneg = 1  do sa_sadd
  sa_i = b
}
act sa_say {
  shares na nb nr ntx sa_i vd vo
  do sa_ld_a
  when SS[sa_i] == 1 { say "-" }
  do v_write
  say raw VTX ntx
}

; ---- memory: cells of up to 8 bands; texts in and out ----
; Two million cells. A file's bytes become positions at the edge: a value stepped from home once per byte gives each byte's bands (BV),
; and the same walk gives each bands' byte back (VBY). A cell holds 8 bands. An address is a value; where its cell is
; in the machine's memory is the one step taken from the structure into the machine.
whole MEM u8        ; the cells, 8 bands each
whole BV u32        ; per byte: its 4 bands, a pair a byte
whole VBY u16       ; per 3 bands (band0 | band1 << 4 | band2 << 8): the byte
whole SFA u8        ; a file's bytes
whole SFP u8        ; a path, and a 0
whole SFQ u8        ; an argument

act sa_mem_start {  ; the byte walk, and a memory of cells
  shares na nb nr vd
  local c
  make BV 256
  make VBY 4096
  make MEM 8 * 2097152
  na = 0
  walk b from 0 to 256 {
    c = PC[0] | (PC[0] << 8) | (PC[0] << 16) | (PC[0] << 24)
    walk j from 0 to na { c = (c & ~(255 << (8 * j))) | (VA[j] << (8 * j)) }
    BV[b] = c
    VBY[(c & 15) | (((c >> 8) & 15) << 4) | (((c >> 16) & 15) << 8)] = b
    vd = 1  do v_small
    do v_add
    do v_ra
  }
}
act sa_addr {  ; sa_at: the cell register sa_j's value names (the machine's place for it)
  shares sa_at sa_j
  sa_at = 0
  walk k from 0 to SN[sa_j] { sa_at = sa_at * 12 + PS[SR[64 * sa_j + SN[sa_j] - 1 - k]] }
}
act sa_load {  ; register sa_k := the cell at register sa_j
  shares sa_at sa_j sa_k
  do sa_addr
  n = 0
  walk m from 0 to 8 { SR[64 * sa_k + m] = MEM[8 * sa_at + m]  when MEM[8 * sa_at + m] != PC[0] { n = m + 1 } }
  SN[sa_k] = n
  SS[sa_k] = 0
}
act sa_store {  ; the cell at register sa_j := register sa_i (its lowest 8 bands)
  shares sa_at sa_i sa_j
  do sa_addr
  walk m from 0 to 8 {
    MEM[8 * sa_at + m] = PC[0]
    when m < SN[sa_i] { MEM[8 * sa_at + m] = SR[64 * sa_i + m] }
  }
}
act sa_bands {  ; register sa_i closed at sa_n bands: what lies above them, dropped
  shares sa_i sa_n
  when SN[sa_i] > sa_n {
    n = sa_n
    walk { close when n == 0  close when SR[64 * sa_i + n - 1] != PC[0]  n -= 1 }
    SN[sa_i] = n
    when n == 0 { SS[sa_i] = 0 }
  }
}
act sa_high {  ; register sa_i without its lowest sa_n bands
  shares sa_i sa_n
  n = SN[sa_i]
  when n <= sa_n { SN[sa_i] = 0  SS[sa_i] = 0 } else {
    walk j from sa_n to n { SR[64 * sa_i + j - sa_n] = SR[64 * sa_i + j] }
    SN[sa_i] = n - sa_n
  }
}
act sa_path {  ; SFP: program argument sa_n, and a 0
  shares sa_n
  name SFQ from arg sa_n
  make SFP #SFQ + 1
  walk j from 0 to #SFQ { SFP[j] = SFQ[j] }
  SFP[#SFQ] = 0
}
act sa_count {  ; register sa_k := sc0, counted on the structure one step at a time
  shares na nb nr sa_k sc0 vd
  na = 0
  walk p from 0 to sc0 {
    vd = 1  do v_small
    do v_add
    do v_ra
  }
  walk j from 0 to na { SR[64 * sa_k + j] = VA[j] }
  SN[sa_k] = na
  SS[sa_k] = 0
}
act sa_read {  ; the text named by argument sa_n into the cells from (register sa_j) on; register sa_k: how many
  shares na nb nr sa_at sa_j sa_k sa_n sc0 vd
  local c
  do sa_path
  take SFA from path SFP
  do sa_addr
  when sa_at + #SFA > #MEM / 8 { say "sa: a text larger than the cells\n"  end 1 }
  walk p from 0 to #SFA {
    c = BV[SFA[p]]
    walk m from 0 to 4 { MEM[8 * (sa_at + p) + m] = (c >> (8 * m)) & 255 }
    walk m from 4 to 8 { MEM[8 * (sa_at + p) + m] = PC[0] }
  }
  sc0 = #SFA  do sa_count
}
act sa_write {  ; the cells from (register sa_j), (register sa_i) of them, to the file named by argument sa_n, a byte each
  shares sa_at sa_i sa_j sa_n
  local n a0 q
  a0 = sa_j
  sa_j = sa_i
  do sa_addr
  n = sa_at
  sa_j = a0
  do sa_addr
  make SFA n
  walk p from 0 to n {
    q = 8 * (sa_at + p)
    SFA[p] = VBY[MEM[q] | (MEM[q + 1] << 4) | (MEM[q + 2] << 8)]
  }
  do sa_path
  give SFA n to path SFP
}
act sa_readp {  ; a file of positions into the cells from (register sa_j) on; register sa_k: how many values.
  ; A pair is 4 bits: two to a byte, the low half first. Each value: how many bands it has (a pair, that many steps
  ; from home), then its bands, the lowest first; 15 (no pair) after the last, when a half byte is left over
  shares na nb nr sa_at sa_j sa_k sa_n sc0 vd
  local q n c nn x
  do sa_path
  take SFA from path SFP
  do sa_addr
  nn = 2 * #SFA
  q = 0
  c = 0
  walk {
    close when q >= nn
    x = (SFA[q >> 1] >> (4 * (q & 1))) & 15
    close when x == 15
    n = PS[x]
    when n > 8 or q + 1 + n > nn { say "sa: not a file of positions\n"  end 1 }
    when sa_at + c >= #MEM / 8 { say "sa: more positions than the cells\n"  end 1 }
    walk m from 0 to 8 { MEM[8 * (sa_at + c) + m] = PC[0] }
    walk m from 0 to n { MEM[8 * (sa_at + c) + m] = (SFA[(q + 1 + m) >> 1] >> (4 * ((q + 1 + m) & 1))) & 15 }
    q += 1 + n
    c += 1
  }
  sc0 = c  do sa_count
}
act sa_writep {  ; the cells from (register sa_j), (register sa_i) of them, to the file named by argument sa_n, as
  ; positions: each value as how many bands it has (a pair), then those bands; two pairs to a byte
  shares sa_at sa_i sa_j sa_n
  local n a0 q b k
  a0 = sa_j
  sa_j = sa_i
  do sa_addr
  n = sa_at
  sa_j = a0
  do sa_addr
  make SFA (9 * n + 2) / 2
  q = 0
  walk p from 0 to n {
    b = 8 * (sa_at + p)
    k = 8
    walk { close when k == 0  close when MEM[b + k - 1] != PC[0]  k -= 1 }
    SFA[q >> 1] = SFA[q >> 1] | (PC[k] << (4 * (q & 1)))
    q += 1
    walk m from 0 to k {
      SFA[q >> 1] = SFA[q >> 1] | (MEM[b + m] << (4 * (q & 1)))
      q += 1
    }
  }
  when (q & 1) == 1 { SFA[q >> 1] = SFA[q >> 1] | (15 << 4)  q += 1 }
  do sa_path
  give SFA q / 2 to path SFP
}
