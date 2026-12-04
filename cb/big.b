; cb/big: whole numbers larger than 64 bits, for what doubles need exactly: a decimal constant into the nearest double
; (cb), and a double's exact decimal digits (the library's %f). A number is held in a whole of u64, 32 bits a word,
; the lowest first; BG1 is worked on, BG2 is a second operand. swap moves numbers between them.
;
;   bg_set    BG1 := bv (any u64)              bg_mul    BG1 := BG1 * bk (bk < 2^32)
;   bg_add    BG1 := BG1 + bk (bk < 2^32)      bg_shl    BG1 := BG1 * 2^bn          bg_shr   BG1 := BG1 / 2^bn
;   bg_bits   bb: BG1's bits (0 for 0)         bg_cmp    bc: 0 if BG1 < BG2, 1 if equal, 2 if greater
;   bg_sub    BG1 := BG1 - BG2 (BG1 >= BG2)    bg_div10  BG1 := BG1 / 10, bd: the remainder
;   bg_low    bv: BG1's lowest 64 bits         bg_copy   BG2 := BG1
;   bg_save   BG3 := BG1                       bg_load   BG1 := BG3
;   bg_bit    bt: BG1's bit bix                 bg_below  ba: 1 if any of BG1's bits below bix is 1

whole BG1 u64
whole BG2 u64
whole BG3 u64

act bg_start {
  shares nb1 nb2 nb3
  make BG1 512
  make BG2 512
  make BG3 512
  nb1 = 0
  nb2 = 0
  nb3 = 0
}
act bg_trim {  ; nb1: no high zero words
  shares nb1
  walk { close when nb1 == 0  close when BG1[nb1 - 1] != 0  nb1 -= 1 }
}
act bg_set {
  shares bgv nb1
  BG1[0] = bgv & 0xffffffff
  BG1[1] = bgv >> 32
  nb1 = 2
  do bg_trim
}
act bg_mul {
  shares bk nb1
  c = 0
  walk i from 0 to nb1 {
    v = BG1[i] * bk + c
    BG1[i] = v & 0xffffffff
    c = v >> 32
  }
  when c != 0 { BG1[nb1] = c  nb1 += 1 }
}
act bg_add {
  shares bk nb1
  c = bk
  i = 0
  walk {
    close when c == 0
    when i >= nb1 { BG1[i] = 0  nb1 = i + 1 }
    v = BG1[i] + c
    BG1[i] = v & 0xffffffff
    c = v >> 32
    i += 1
  }
}
act bg_shl {
  shares bn nb1
  w = bn / 32
  s = bn % 32
  when nb1 > 0 {
    BG1[nb1 + w] = 0
    walk k from 0 to nb1 {
      i = nb1 - 1 - k
      v = BG1[i] << s
      BG1[i + w + 1] = BG1[i + w + 1] | (v >> 32)
      BG1[i + w] = v & 0xffffffff
    }
    walk i from 0 to w { BG1[i] = 0 }
    nb1 = nb1 + w + 1
    do bg_trim
  }
}
act bg_shr {
  shares bn nb1
  w = bn / 32
  s = bn % 32
  when w >= nb1 { nb1 = 0 } else {
    walk i from 0 to nb1 - w {
      v = BG1[i + w] >> s
      when s > 0 and i + w + 1 < nb1 { v = v | ((BG1[i + w + 1] << (32 - s)) & 0xffffffff) }
      BG1[i] = v
    }
    nb1 = nb1 - w
    do bg_trim
  }
}
act bg_bits {
  shares bb nb1
  bb = 0
  when nb1 > 0 {
    v = BG1[nb1 - 1]
    n = 0
    walk { close when v == 0  v = v >> 1  n += 1 }
    bb = 32 * (nb1 - 1) + n
  }
}
act bg_cmp {
  shares bc nb1 nb2
  bc = 1
  when nb1 < nb2 { bc = 0 } else when nb1 > nb2 { bc = 2 } else {
    walk k from 0 to nb1 {
      i = nb1 - 1 - k
      when BG1[i] < BG2[i] { bc = 0  close }
      when BG1[i] > BG2[i] { bc = 2  close }
    }
  }
}
act bg_sub {
  shares nb1 nb2
  br = 0
  walk i from 0 to nb1 {
    b0 = br
    when i < nb2 { b0 += BG2[i] }
    when BG1[i] >= b0 { BG1[i] = BG1[i] - b0  br = 0 } else { BG1[i] = BG1[i] + 0x100000000 - b0  br = 1 }
  }
  do bg_trim
}
act bg_div10 {
  shares bd nb1
  r = 0
  walk k from 0 to nb1 {
    i = nb1 - 1 - k
    v = (r << 32) | BG1[i]
    BG1[i] = v / 10
    r = v % 10
  }
  bd = r
  do bg_trim
}
act bg_low {
  shares bgv nb1
  bgv = 0
  when nb1 > 0 { bgv = BG1[0] }
  when nb1 > 1 { bgv = bgv | (BG1[1] << 32) }
}
act bg_copy {
  shares nb1 nb2
  walk i from 0 to nb1 { BG2[i] = BG1[i] }
  nb2 = nb1
}
act bg_swap {  ; BG1 and BG2 change places
  shares nb1 nb2
  swap BG1 BG2
  t = nb1
  nb1 = nb2
  nb2 = t
}
act bg_save {
  shares nb1 nb3
  walk i from 0 to nb1 { BG3[i] = BG1[i] }
  nb3 = nb1
}
act bg_load {
  shares nb1 nb3
  walk i from 0 to nb3 { BG1[i] = BG3[i] }
  nb1 = nb3
}
act bg_bit {
  shares bix bt nb1
  bt = 0
  when bix / 32 < nb1 { bt = (BG1[bix / 32] >> (bix % 32)) & 1 }
}
act bg_below {
  shares ba bix nb1
  ba = 0
  walk i from 0 to nb1 {
    close when 32 * i >= bix
    m = 0xffffffff
    when 32 * i + 32 > bix { m = (1 << (bix - 32 * i)) - 1 }
    when (BG1[i] & m) != 0 { ba = 1  close }
  }
}
