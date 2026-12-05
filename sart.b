; sart: what the structure's assembly (sa.b) runs on, besides its own machine code (sam.s). 21 registers (16, 4 more it
; works in, and one holding one step), each a value band upon band, 64 bands of room: each band its pair (place |
; quarter << 2) in 4 bits, 16 bands to a machine word, the lowest first; and its side: at home and above it, or below.
; The cells: 8 bands each, in 32 bits. The tables the machine code reads, each walked from the band (base.b) at the start:
;   MA   per lap, two bands, two bands: the two bands added, and the lap carried on
;   MK   per owed, two bands, two bands: the second taken from the first, and what is owed above
;   OB   per two bands: how many steps from home they stand together (the order of the band)
;   MP   per two bands, two bands: one times the other, four bands (by the band's own times, v_times)
; What runs here, called by name:
;   sa_start                     the band walked, the tables, the registers and the cells
;   sa_times                     register sa_k := sa_i * sa_j
;   sa_say                       register sa_i written in decimal (a - before it when below home)
;   sa_high                      register sa_i without its lowest sa_n bands
;   sa_read  sa_write            a text from / to the file of argument sa_n, the cells from register sa_j
;   sa_readp sa_writep           a file of positions: each value as how many bands it has, then those bands, a pair
;                                in 4 bits
;   sa_arg                       program argument sa_n's bytes into the cells from register sa_j; register sa_k: how many
;   sa_listen  sa_reach          register sa_k := a stream: whoever arrives at port (sa_i) within (sa_j) seconds; the
;                                node at address (sa_i), port (sa_j); sa_f 1 if none
;   sa_pass  sa_hear             onto / from the stream (sa_i): the cells from (sa_j), (sa_k) of them, as positions and
;                                their end / the positions until their end, register sa_k: how many; sa_f 1 if it broke
;   sa_part                      the stream (sa_i) ended
;   sa_sayb                      the cells from (register sa_j), (register sa_i) of them, said as bytes
use "base.b"

whole SR u64        ; the registers: 4 words each, 16 bands a word
whole SS u8         ; each one's side: 0 at home or above, 1 below
whole MA u16
whole MK u16
whole OB u8
whole MP u16
whole MW u64        ; a product being made: 136 bytes of bands

act sa_start {
  shares na nb nr vd
  do base_start
  make SR 4 * 21
  make SS 21
  ; register 20: one step from home
  SR[80] = PC[1]
  do sa_tables
  do sa_mem_start
}
act sa_tables {  ; MA, MK, OB, MP: two bands at a time, from the band's own adding, taking and times
  shares na nb nr
  local l o r s0 b x y m out
  make MA 131072
  make MK 131072
  make OB 256
  walk x from 0 to 256 { OB[x] = PS[x >> 4] * 12 + PS[x & 15] }
  walk l0 from 0 to 2 {
    walk a from 0 to 256 {
      walk bb from 0 to 256 {
        ; adding: the low band, then the high, the lap carried
        l = l0
        out = 0
        walk m from 0 to 2 {
          x = (a >> (4 * m)) & 15
          y = (bb >> (4 * m)) & 15
          r = AT[x * 16 + y]
          when l == 1 {
            s0 = ST[r & 15]
            when s0 >= 16 { r = (s0 & 15) | 16 } else { r = (s0 & 15) | (r & 16) }
          }
          out = out | ((r & 15) << (4 * m))
          l = r >> 4
        }
        MA[(l0 << 16) | (a << 8) | bb] = out | (l << 8)
        ; taking: what is owed from below taken first; no lap passed: one owed above
        o = l0
        out = 0
        walk m from 0 to 2 {
          x = (a >> (4 * m)) & 15
          b = (bb >> (4 * m)) & 15
          when o == 1 {
            s0 = ST[b]
            b = s0 & 15
            o = s0 >> 4
          }
          r = AT[x * 16 + RT[b]]
          when b == PC[0] { r = x | 16 }
          out = out | ((r & 15) << (4 * m))
          when (r >> 4) == 0 { o = 1 }
        }
        MK[(l0 << 16) | (a << 8) | bb] = out | (o << 8)
      }
    }
  }
  ; times: every two bands by every two bands (each band a pair: a place of 3 and a quarter of 4)
  make MP 65536
  make MW 17
  walk a from 0 to 256 {
    when (a & 3) != 3 and ((a >> 4) & 3) != 3 {
      walk bb from 0 to 256 {
        when (bb & 3) != 3 and ((bb >> 4) & 3) != 3 {
          VA[0] = a & 15  VA[1] = a >> 4  na = 2
          VB[0] = bb & 15  VB[1] = bb >> 4  nb = 2
          do v_times
          out = 0
          walk m from 0 to nr { out = out | (VR[m] << (4 * m)) }
          MP[(a << 8) | bb] = out
        }
      }
    }
  }
}
act sa_ld_a {  ; VA := register sa_i's bands
  shares na sa_i
  na = 0
  walk j from 0 to 64 {
    VA[j] = (SR[4 * sa_i + (j >> 4)] >> (4 * (j & 15))) & 15
    when VA[j] != PC[0] { na = j + 1 }
  }
}
act sa_ld_b {
  shares nb sa_j
  nb = 0
  walk j from 0 to 64 {
    VB[j] = (SR[4 * sa_j + (j >> 4)] >> (4 * (j & 15))) & 15
    when VB[j] != PC[0] { nb = j + 1 }
  }
}
act sa_st_r {  ; register sa_k := VR (its lowest 64 bands), on side ssr (home has no side)
  shares nr sa_k ssr
  local n
  walk w from 0 to 4 { SR[4 * sa_k + w] = 0 }
  n = nr
  when n > 64 { n = 64 }
  walk j from 0 to n { SR[4 * sa_k + (j >> 4)] = SR[4 * sa_k + (j >> 4)] | (VR[j] << (4 * (j & 15))) }
  SS[sa_k] = ssr
  when SR[4 * sa_k] == 0 and SR[4 * sa_k + 1] == 0 and SR[4 * sa_k + 2] == 0 and SR[4 * sa_k + 3] == 0 { SS[sa_k] = 0 }
}
act sa_times {
  shares na nb nr sa_i sa_j sa_k ssr
  do sa_ld_a
  do sa_ld_b
  do v_times
  ssr = SS[sa_i] ^ SS[sa_j]
  do sa_st_r
}
act sa_say {
  shares na nb nr ntx sa_i vd vo
  do sa_ld_a
  when SS[sa_i] == 1 { say "-" }
  do v_write
  say raw VTX ntx
}
act sa_high {  ; register sa_i without its lowest sa_n bands
  shares na nr sa_i sa_k sa_n ssr
  local k0
  do sa_ld_a
  nr = 0
  when na > sa_n { walk j from sa_n to na { VR[j - sa_n] = VA[j] }  nr = na - sa_n }
  k0 = sa_k
  sa_k = sa_i
  ssr = SS[sa_i]
  do sa_st_r
  sa_k = k0
}

; ---- memory: cells of 8 bands; texts in and out ----
; A file's bytes become positions at the edge: a value stepped from home once per byte gives each byte's bands (BV),
; and the same walk gives each bands' byte back (VBY). An address is a value; where its cell is in the machine's memory
; is the one step taken from the structure into the machine.
whole MEM u32       ; the cells, 8 bands each
whole BV u32        ; per byte: its bands, 4 bits each
whole VBY u16       ; per 3 bands (their 12 bits): the byte
whole SFA u8        ; a file's bytes
whole SFP u8        ; a path, and a 0
whole SFQ u8        ; an argument
whole SIN u8        ; what a stream has given, not yet read

act sa_mem_start {  ; the byte walk, and a memory of cells
  shares na nb nr sa_cells vd
  local c
  make BV 256
  make VBY 4096
  make MEM 11534336
  sa_cells = #MEM
  make SIN 65536
  na = 0
  walk b from 0 to 256 {
    c = 0
    walk j from 0 to na { c = c | (VA[j] << (4 * j)) }
    BV[b] = c
    VBY[c & 4095] = b
    vd = 1  do v_small
    do v_add
    do v_ra
  }
}
act sa_addr {  ; sa_at: the cell register sa_j's value names (the machine's place for it)
  shares sa_at sa_j
  sa_at = 0
  walk k from 0 to 64 { sa_at = sa_at * 12 + PS[(SR[4 * sa_j + ((63 - k) >> 4)] >> (4 * ((63 - k) & 15))) & 15] }
}
act sa_int {  ; sint: the count register sa_x's value names (its bands read as the steps they stand from home)
  shares sa_x sint
  sint = 0
  walk k from 0 to 64 { sint = sint * 12 + PS[(SR[4 * sa_x + ((63 - k) >> 4)] >> (4 * ((63 - k) & 15))) & 15] }
}
act sa_path {  ; SFP: program argument sa_n, and a 0
  shares sa_n
  name SFQ from arg sa_n
  make SFP #SFQ + 1
  walk j from 0 to #SFQ { SFP[j] = SFQ[j] }
  SFP[#SFQ] = 0
}
act sa_count {  ; register sa_k := sc0, counted on the structure one step at a time
  shares na nb nr sa_k sc0 ssr vd
  na = 0
  walk p from 0 to sc0 {
    vd = 1  do v_small
    do v_add
    do v_ra
  }
  walk j from 0 to na { VR[j] = VA[j] }
  nr = na
  ssr = 0
  do sa_st_r
}
act sa_read {  ; the text named by argument sa_n into the cells from (register sa_j) on; register sa_k: how many
  shares na nb nr sa_at sa_j sa_k sa_n sc0 vd
  local c
  do sa_path
  take SFA from path SFP
  do sa_bytes
}
act sa_bytes {  ; SFA's bytes into the cells from (register sa_j) on, each the position its walk from home reaches
  shares na nb nr sa_at sa_j sa_k sc0 vd
  local c
  do sa_addr
  when sa_at + #SFA > #MEM { say "sa: a text larger than the cells\n"  end 1 }
  walk p from 0 to #SFA {
    MEM[sa_at + p] = BV[SFA[p]]
  }
  sc0 = #SFA  do sa_count
}
act sa_arg {  ; program argument sa_n's bytes into the cells from (register sa_j); register sa_k: how many
  shares sa_n
  name SFQ from arg sa_n
  make SFA #SFQ
  walk j from 0 to #SFQ { SFA[j] = SFQ[j] }
  do sa_bytes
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
  walk p from 0 to n { SFA[p] = VBY[MEM[sa_at + p] & 4095] }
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
    when sa_at + c >= #MEM { say "sa: more positions than the cells\n"  end 1 }
    x = 0
    walk m from 0 to n { x = x | (((SFA[(q + 1 + m) >> 1] >> (4 * ((q + 1 + m) & 1))) & 15) << (4 * m)) }
    MEM[sa_at + c] = x
    q += 1 + n
    c += 1
  }
  sc0 = c  do sa_count
}
act sa_writep {  ; the cells from (register sa_j), (register sa_i) of them, to the file named by argument sa_n, as
  ; positions: each value as how many bands it has (a pair), then those bands; two pairs to a byte
  shares pend pn pq sa_at sa_i sa_j sa_n
  local n a0
  a0 = sa_j
  sa_j = sa_i
  do sa_addr
  n = sa_at
  sa_j = a0
  do sa_addr
  pn = n  pend = 0  do sa_pack
  do sa_path
  give SFA pq to path SFP
}
act sa_pack {  ; SFA: the cells from sa_at, pn of them, as positions, two to a byte; pq: how many bytes. With pend 1,
  ; their end after them: 15 where the next value's count would be (and 15 again to fill its byte)
  shares pend pn pq sa_at
  local q b k
  make SFA (9 * pn + 4) / 2
  q = 0
  walk p from 0 to pn {
    b = MEM[sa_at + p]
    k = 8
    walk { close when k == 0  close when ((b >> (4 * (k - 1))) & 15) != PC[0]  k -= 1 }
    SFA[q >> 1] = SFA[q >> 1] | (PC[k] << (4 * (q & 1)))
    q += 1
    walk m from 0 to k {
      SFA[q >> 1] = SFA[q >> 1] | (((b >> (4 * m)) & 15) << (4 * (q & 1)))
      q += 1
    }
  }
  when pend == 1 { SFA[q >> 1] = SFA[q >> 1] | (15 << (4 * (q & 1)))  q += 1 }
  when (q & 1) == 1 { SFA[q >> 1] = SFA[q >> 1] | (15 << 4)  q += 1 }
  pq = q / 2
}

; ---- streams ----
act sa_stream {  ; register sa_k := the stream sint (counted from home); sa_f 1 if there is none
  shares na nb nr sa_f sa_k sc0 sint sin_n sin_p vd
  sa_f = 0
  when sint == 0xffffffffffffffff { sa_f = 1  sint = 0 }
  sin_n = 0  sin_p = 0
  sc0 = sint  do sa_count
}
act sa_listen {
  shares sa_i sa_j sa_x sint
  local port secs lk
  sa_x = sa_i  do sa_int  port = sint
  sa_x = sa_j  do sa_int  secs = sint
  meet lk listen port for secs
  sint = lk
  do sa_stream
}
act sa_reach {
  shares sa_i sa_j sa_x sint
  local ip port lk
  sa_x = sa_i  do sa_int  ip = sint
  sa_x = sa_j  do sa_int  port = sint
  meet lk reach ip port
  sint = lk
  do sa_stream
}
act sa_part {
  shares sa_i sa_x sint sin_n sin_p
  local lk
  sa_x = sa_i  do sa_int  lk = sint
  part lk
  sin_n = 0  sin_p = 0
}
act sa_pass {  ; the cells from (register sa_j), (register sa_k) of them, onto the stream (register sa_i), and their end
  shares pend pn pq sa_at sa_f sa_i sa_j sa_k sa_x sint
  local fd o w
  sa_x = sa_i  do sa_int  fd = sint
  sa_x = sa_k  do sa_int  pn = sint
  do sa_addr
  when sa_at + pn > #MEM { pn = #MEM - sa_at }
  pend = 1  do sa_pack
  sa_f = 0
  o = 0
  walk {
    close when o >= pq
    ; sent without a signal if the other has gone (16384): then the stream broke
    sys w 44, fd, @SFA + o, pq - o, 16384, 0, 0
    when w == 0 or w > pq - o { sa_f = 1  close }
    o += w
  }
}
act sa_nib {  ; nib: the stream's next half byte (15 if it broke)
  shares nib sin_fd sin_half sin_n sin_p
  local r
  when sin_half == 0 {
    when sin_p >= sin_n {
      sys r 0, sin_fd, @SIN, #SIN
      sin_p = 0
      sin_n = 0
      when r != 0 and r <= #SIN { sin_n = r }
    }
    when sin_p >= sin_n { nib = 16 } else { nib = SIN[sin_p] & 15  sin_half = 1 }
  } else {
    nib = SIN[sin_p] >> 4
    sin_half = 0
    sin_p += 1
  }
}
act sa_hear {  ; from the stream (register sa_i), the positions until their end into the cells from (register sa_j);
  ; register sa_k: how many. sa_f 1 if the stream broke or what came was not positions
  shares na nb nr nib sa_at sa_f sa_i sa_j sa_k sa_x sc0 sin_fd sin_half sin_n sin_p sint vd
  local c n b
  sa_x = sa_i  do sa_int  sin_fd = sint
  do sa_addr
  sa_f = 0
  sin_half = 0
  c = 0
  walk {
    do sa_nib
    when nib == 16 { sa_f = 1  close }
    when nib == 15 {
      ; the end: the rest of its byte too
      when sin_half == 1 { sin_half = 0  sin_p += 1 }
      close
    }
    ; a pair's place is one of 3: a half byte whose lowest two are both set is no position
    when (nib & 3) == 3 { sa_f = 1  close }
    n = PS[nib]
    when n > 8 or sa_at + c >= #MEM { sa_f = 1  close }
    b = 0
    walk m from 0 to n {
      do sa_nib
      when (nib & 3) == 3 or nib > 15 { sa_f = 1  close }
      b = b | (nib << (4 * m))
    }
    close when sa_f == 1
    MEM[sa_at + c] = b
    c += 1
  }
  sc0 = c  do sa_count
}
act sa_sayb {  ; the cells from (register sa_j), (register sa_i) of them, said as bytes
  shares sa_at sa_i sa_j
  local n a0
  a0 = sa_j
  sa_j = sa_i
  do sa_addr
  n = sa_at
  sa_j = a0
  do sa_addr
  make SFA n
  walk p from 0 to n { SFA[p] = VBY[MEM[sa_at + p] & 4095] }
  say raw SFA n
}
