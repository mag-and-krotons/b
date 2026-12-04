; under: B directly on Linux, under anything built on it. sys calls Linux; @W is where a whole begins; view makes a whole
; of any memory (a whole is only where it begins and how many it holds)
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

