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
use "base.b"

whole SR u8         ; the registers: 64 bands each
whole SN u64        ; how many bands each holds
whole SS u8         ; each one's side: 0 at home or above, 1 below

act sa_start {
  shares na nb nr
  do base_start
  make SR 64 * 20
  make SN 20
  make SS 20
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
