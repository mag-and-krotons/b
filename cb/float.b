; cb/float: IEEE-754 doubles in whole numbers, rounded to the nearest (ties to even) as the machine rounds them, for the
; C library (lib.b). A double is its 64 bits. Every result is made by fl_round from a sign, an exponent and a
; significand whose leading 1 is at bit 62: value = m * 2^(e - 1085), e biased as the double's own (signed, held in
; 64 bits); the bits below the 53 kept are folded into the lowest (sticky) before rounding.
;
;   fl_add fl_sub fl_mul fl_div   dx, dy -> dres          fl_cmp: dcmp 0 less, 1 equal, 2 greater, 3 unordered
;   fl_i2d (signed dv) fl_u2d (dv) -> dres                fl_d2i fl_d2u: dx -> dv, toward zero

act fl_jam {  ; jm := jm / 2^jn, any bit shifted out kept in the lowest
  shares djm djn
  when djn >= 64 {
    when djm != 0 { djm = 1 }
  } else when djn > 0 {
    lo = djm & ((1 << djn) - 1)
    djm = djm >> djn
    when lo != 0 { djm = djm | 1 }
  }
}
act fl_norm {  ; fm, fe: fm's leading 1 brought to bit 62 (fm not 0), the value kept
  shares dexp dsig djm djn
  walk { close when dsig >= 0x4000000000000000  dsig = dsig << 1  dexp -= 1 }
  when dsig >= 0x8000000000000000 { djm = dsig  djn = 1  do fl_jam  dsig = djm  dexp += 1 }
}
act fl_round {  ; fr: the double nearest sign fs, exponent fe, significand fm (leading 1 at bit 62, or fm 0)
  shares dexp dsig dres dsgn djm djn
  when dsig == 0 { dres = dsgn << 63 } else {
    neg = 0
    when dexp >= 0x8000000000000000 or dexp == 0 { neg = 1 }
    when neg == 0 and dexp >= 2047 { dres = (dsgn << 63) | 0x7ff0000000000000 } else {
      sub = 0
      when neg == 1 {
        ; below the normal: as a subnormal, exponent 0, shifted down by 1 - e
        djm = dsig  djn = 1 - dexp  do fl_jam  dsig = djm
        dexp = 0
        sub = 1
      }
      lo = dsig & 0x3ff
      m = (dsig + 0x200) >> 10
      when lo == 0x200 { m = m & 0xfffffffffffffffe }
      when sub == 1 {
        ; a subnormal that rounded up to the smallest normal
        when m >= 0x10000000000000 { dexp = 1 }
        dres = (dsgn << 63) | (dexp << 52) | (m & 0xfffffffffffff)
      } else {
        when m >= 0x20000000000000 { m = m >> 1  dexp += 1 }
        when dexp >= 2047 { dres = (dsgn << 63) | 0x7ff0000000000000 } else { dres = (dsgn << 63) | (dexp << 52) | (m & 0xfffffffffffff) }
      }
    }
  }
}
act fl_unpack {  ; ux -> us (sign), ue (biased exponent, 1 for a subnormal), um (53 bits with the leading 1 if normal),
  ; uk: 0 zero, 1 finite, 2 infinite, 3 not a number
  shares dk de dm ds dux
  ds = dux >> 63
  de = (dux >> 52) & 2047
  dm = dux & 0xfffffffffffff
  dk = 1
  when de == 2047 { when dm == 0 { dk = 2 } else { dk = 3 } }
  else when de == 0 { when dm == 0 { dk = 0 } else { de = 1 } }
  else { dm = dm | 0x10000000000000 }
}
act fl_addsub {  ; fr := fx + fy, or fx - fy when fneg is 1
  shares dexp dsig dneg dres dsgn dx dy djm djn dk de dm ds dux
  local sa ea ma ka sb eb mb kb
  dux = dx  do fl_unpack  sa = ds  ea = de  ma = dm  ka = dk
  dux = dy  do fl_unpack  sb = ds ^ dneg  eb = de  mb = dm  kb = dk
  when ka == 3 or kb == 3 { dres = 0x7ff8000000000000 }
  else when ka == 2 and kb == 2 { when sa == sb { dres = dx } else { dres = 0xfff8000000000000 } }
  else when ka == 2 { dres = dx }
  else when kb == 2 { dres = (sb << 63) | 0x7ff0000000000000 }
  else when ka == 0 and kb == 0 { dres = (sa & sb) << 63 }
  else when ka == 0 { dres = (sb << 63) | (dy & 0x7fffffffffffffff) }
  else when kb == 0 { dres = dx }
  else {
    ; both finite, not zero: leading 1 at bit 61, value = m * 2^(e + 1 - 1085)
    ma = ma << 9  mb = mb << 9
    ea += 1  eb += 1
    when ea > eb { djm = mb  djn = ea - eb  do fl_jam  mb = djm  eb = ea }
    else when eb > ea { djm = ma  djn = eb - ea  do fl_jam  ma = djm  ea = eb }
    dexp = ea
    when sa == sb { dsig = ma + mb  dsgn = sa }
    else when ma >= mb { dsig = ma - mb  dsgn = sa }
    else { dsig = mb - ma  dsgn = sb }
    when dsig == 0 { dres = 0 } else {
      do fl_norm
      do fl_round
    }
  }
}
act fl_add {
  shares dneg
  dneg = 0
  do fl_addsub
}
act fl_sub {
  shares dneg
  dneg = 1
  do fl_addsub
}
act fl_mul {  ; fr := fx * fy
  shares dexp dsig dres dsgn dx dy djm djn dk de dm ds dux
  local sa ea ma ka eb mb kb a1 a0 b1 b0 p0 p1 p2 p3 hi lo t c n sh
  dux = dx  do fl_unpack  sa = ds  ea = de  ma = dm  ka = dk
  dux = dy  do fl_unpack  dsgn = sa ^ ds  eb = de  mb = dm  kb = dk
  when ka == 3 or kb == 3 { dres = 0x7ff8000000000000 }
  else when (ka == 2 and kb == 0) or (ka == 0 and kb == 2) { dres = 0xfff8000000000000 }
  else when ka == 2 or kb == 2 { dres = (dsgn << 63) | 0x7ff0000000000000 }
  else when ka == 0 or kb == 0 { dres = dsgn << 63 }
  else {
    ; the 106-bit product, in 32-bit pieces
    a1 = ma >> 32  a0 = ma & 0xffffffff
    b1 = mb >> 32  b0 = mb & 0xffffffff
    p0 = a0 * b0
    p1 = a0 * b1
    p2 = a1 * b0
    p3 = a1 * b1
    t = (p0 >> 32) + (p1 & 0xffffffff) + (p2 & 0xffffffff)
    lo = (p0 & 0xffffffff) | ((t & 0xffffffff) << 32)
    hi = p3 + (p1 >> 32) + (p2 >> 32) + (t >> 32)
    ; down to 64 bits, leading 1 at bit 62 (what falls off, kept in the lowest)
    n = 0
    when hi != 0 { c = hi  walk { close when c == 0  c = c >> 1  n += 1 }  n += 64 } else {
      c = lo  walk { close when c == 0  c = c >> 1  n += 1 }
    }
    ; value = (hi:lo) * 2^(ea + eb - 2150)
    when n > 63 {
      sh = n - 63
      dsig = (lo >> sh) | (hi << (64 - sh))
      when sh == 64 { dsig = hi }
      when (lo & ((1 << sh) - 1)) != 0 { dsig = dsig | 1 }
      dexp = ea + eb - 2150 + sh + 1085
    } else {
      dsig = lo
      dexp = ea + eb - 2150 + 1085
    }
    do fl_norm
    do fl_round
  }
}
act fl_div {  ; fr := fx / fy
  shares dexp dsig dres dsgn dx dy djm djn dk de dm ds dux
  local sa ea ma ka eb mb kb q r
  dux = dx  do fl_unpack  sa = ds  ea = de  ma = dm  ka = dk
  dux = dy  do fl_unpack  dsgn = sa ^ ds  eb = de  mb = dm  kb = dk
  when ka == 3 or kb == 3 { dres = 0x7ff8000000000000 }
  else when (ka == 2 and kb == 2) or (ka == 0 and kb == 0) { dres = 0xfff8000000000000 }
  else when ka == 2 or kb == 0 { dres = (dsgn << 63) | 0x7ff0000000000000 }
  else when ka == 0 or kb == 2 { dres = dsgn << 63 }
  else {
    ; subnormals brought to 53 bits
    walk { close when ma >= 0x10000000000000  ma = ma << 1  ea -= 1 }
    walk { close when mb >= 0x10000000000000  mb = mb << 1  eb -= 1 }
    ; q = floor(ma * 2^62 / mb), 63 bits of it, what remains kept in the lowest
    q = 0
    r = ma
    walk i from 0 to 63 {
      q = q << 1
      when r >= mb { r = r - mb  q = q | 1 }
      r = r << 1
    }
    when r != 0 { q = q | 1 }
    dsig = q
    dexp = ea - eb + 1023
    do fl_norm
    do fl_round
  }
}
act fl_cmp {  ; fc: 0 fx < fy, 1 equal, 2 greater, 3 either not a number
  shares dcmp dx dy dk de dm ds dux
  local ka kb sa sb ax ay
  dux = dx  do fl_unpack  ka = dk  sa = ds
  dux = dy  do fl_unpack  kb = dk  sb = ds
  ax = dx & 0x7fffffffffffffff
  ay = dy & 0x7fffffffffffffff
  when ka == 3 or kb == 3 { dcmp = 3 }
  else when ax == 0 and ay == 0 { dcmp = 1 }
  else when sa != sb { when sa == 1 { dcmp = 0 } else { dcmp = 2 } }
  else when ax == ay { dcmp = 1 }
  else when (ax < ay) == (sa == 0) { dcmp = 0 }
  else { dcmp = 2 }
}
act fl_u2d {  ; fr: the double nearest the unsigned fv
  shares dexp dsig dres dsgn dv djm djn
  dsgn = 0
  when dv == 0 { dres = 0 } else {
    dsig = dv
    dexp = 1085
    do fl_norm
    do fl_round
  }
}
act fl_i2d {  ; fr: the double nearest the signed fv
  shares dexp dsig dres dsgn dv djm djn
  when dv == 0 { dres = 0 } else {
    dsgn = 0
    dsig = dv
    when dv >= 0x8000000000000000 { dsgn = 1  dsig = 0 - dv }
    dexp = 1085
    do fl_norm
    do fl_round
  }
}
act fl_d2u {  ; fv: fx toward zero, as an unsigned whole number (what does not fit is C's undefined: what falls out)
  shares dv dx dk de dm ds dux
  dux = dx  do fl_unpack
  dv = 0
  when dk == 1 and de >= 1023 {
    when de >= 1075 {
      when de - 1075 < 64 { dv = dm << (de - 1075) }
    } else { dv = dm >> (1075 - de) }
  }
}
act fl_d2i {  ; fv: fx toward zero, as a signed whole number
  shares dv dx dk de dm ds dux
  do fl_d2u
  when ds == 1 { dv = 0 - dv }
}
