; unpack: the files a machine passed out on its second serial line (each: its name, a 0, its size in 8 bytes, its bytes)
; written as files, so they can be looked at and compared.
;   bin/b tools/unpack.b unpack && ./unpack PASSED PREFIX     each file to PREFIX and its name
whole F u8
whole PFX u8
whole P u8
whole D u8
take F from arg 1
name PFX from arg 2
i = 0
walk {
  close when i >= #F
  s = i
  walk { close when i >= #F  close when F[i] == 0  i += 1 }
  close when i + 9 > #F
  n = 0
  walk k from 0 to 8 { n = n | (F[i + 1 + k] << (8 * k)) }
  close when i + 9 + n > #F
  make P #PFX + (i - s) + 1
  walk j from 0 to #PFX { P[j] = PFX[j] }
  walk j from 0 to i - s { P[#PFX + j] = F[s + j] }
  P[#PFX + i - s] = 0
  make D n
  walk j from 0 to n { D[j] = F[i + 9 + j] }
  give D n to path P
  say raw P #P - 1, " ", n, "\n"
  i = i + 9 + n
}
