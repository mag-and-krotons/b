; common: the number given as argument an, into av
whole ARGW u8
act argnum {
  shares an av
  name ARGW from arg an
  av = 0
  walk j from 0 to #ARGW { av = av * 10 + ARGW[j] - 48 }
}
