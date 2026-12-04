; under: B directly on Linux, under anything built on it. sys calls Linux; @W is where a whole begins; view makes a whole
; of any memory (a whole is only where it begins and how many it holds); call does code at an address, made by
; anything, as an act
whole M u8
whole V u8
whole Q u64
text M "hello from a raw write\n"
sys n 1, 1, @M, #M
say "write gave ", n, "\n"
; a view into M: reading and writing through it is reading and writing M
view V from @M + 6 for 4
say raw V #V, "\n"
V[0] = 70
say raw M #M
; memory from the system, seen as a whole of u64
sys a 9, 0, 4096, 3, 34, 18446744073709551615, 0
view Q from a for 512
Q[3] = 77
say "mapped: ", Q[3], ", on a page: ", (a & 4095) == 0, "\n"
sys p 39
act inner {
  shares r
  sys r 39
}
do inner
say "the same process, from an act: ", r == p, "\n"
; a view moved on every step of a walk
s = 0
walk k from 0 to 8 {
  view V from @M + 7 - k for 1
  s = s * 256 + V[0]
}
say "a view moved in a walk: ", s == 0x7246206f6c6c6568, "\n"

; call: machine code put in a page of its own, zeroing every register a position may be held in, then returning; a
; walk around it, in an act done from another walk, must come through whole
whole CODE u8
sys pg 9, 0, 4096, 7, 34, 18446744073709551615, 0
view CODE from pg for 64
q = 0
act put {
  shares bb0 q
  CODE[q] = bb0
  q += 1
}
act put3 {
  shares b1 b2 b3 bb0
  bb0 = b1  do put  bb0 = b2  do put  bb0 = b3  do put
}
b1 = 0x48  b2 = 0x31  b3 = 0xdb  do put3
b1 = 0x48  b2 = 0x31  b3 = 0xf6  do put3
b1 = 0x48  b2 = 0x31  b3 = 0xff  do put3
b1 = 0x4d  b2 = 0x31  b3 = 0xc0  do put3
b1 = 0x4d  b2 = 0x31  b3 = 0xc9  do put3
b1 = 0x4d  b2 = 0x31  b3 = 0xd2  do put3
b1 = 0x4d  b2 = 0x31  b3 = 0xe4  do put3
b1 = 0x4d  b2 = 0x31  b3 = 0xed  do put3
b1 = 0x4d  b2 = 0x31  b3 = 0xf6  do put3
b1 = 0x4d  b2 = 0x31  b3 = 0xff  do put3
bb0 = 0xc3  do put
act around {
  shares pg s1
  s1 = 0
  a = 5
  b = 7
  walk i from 0 to 10 {
    c = i * 3
    call pg
    s1 = s1 + i + a + b + c
  }
}
total = 0
walk k from 0 to 4 {
  d = k * 100
  do around
  total = total + s1 + d + k
}
say "code at an address, every register zeroed in it: ", total == 1806, "\n"
