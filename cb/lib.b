; cb/lib: the C library the programs cb builds are given, in B, on Linux alone. Every function is a B act c_NAME: its
; arguments in CA (as cb puts them, each 64 bits), how many in cnarg, its value in cret. C's memory is seen through
; views (a whole is only where it begins and how many it holds); Linux is reached by sys.
;
; Memory: blocks of 2^k bytes (k >= 5), 16 of them a header holding k; a freed block is the next of its size given.
; A FILE: 8 words: fd, buffer, its size, bytes in it, read position, read end, flags (1 read, 2 write, 4 unbuffered,
; 8 at the end, 16 an error), 0.

use "big.b"
use "float.b"

whole CA u64        ; the arguments
whole FLH u64       ; per size 2^k: the first free block
whole PB u8         ; what printf and its kin have written, and what sscanf reads
whole VA u8         ; views of C's memory
whole VB u8
whole VC u8
whole VW u64
whole VX u64
whole NB u8         ; a number's digits

act c_init {  ; the library ready: arguments, memory, the three standard files
  shares cenvp cerrno cret cnarg cstderr cstdin cstdout hcur hend fd0 fl0 hn hp nb1 nb2 nb3
  make CA 64
  make FLH 64
  do bg_start
  make PB 4096
  make NB 64
  hcur = 0
  hend = 0
  cerrno = 0
  cret = 0
  cnarg = 0
  cenvp = 0
  fd0 = 0  fl0 = 1  do file_new  cstdin = hp
  fd0 = 1  fl0 = 2  do file_new  cstdout = hp
  fd0 = 2  fl0 = 6  do file_new  cstderr = hp
}

; ---- memory ----
act h_alloc {  ; hp: room for hn bytes (a block of 2^k, its header before hp)
  shares hcur hend hn hp
  k = 5
  walk { close when (1 << k) >= hn + 16  k += 1 }
  sz = 1 << k
  b = 0
  when FLH[k] != 0 {
    b = FLH[k] - 16
    view VW from FLH[k] for 1
    FLH[k] = VW[0]
  } else {
    when hend - hcur < sz {
      ; a new region from the system: at least a megabyte
      rs = sz
      when rs < 1048576 { rs = 1048576 }
      sys a 9, 0, rs, 3, 34, 18446744073709551615, 0
      when a < 0xfffffffffffff000 {
        hcur = a
        hend = a + rs
      }
    }
    when hend - hcur >= sz {
      b = hcur
      hcur += sz
    }
  }
  ; none: 0, as malloc says when there is no memory
  hp = 0
  when b != 0 {
    view VW from b for 2
    VW[0] = k
    hp = b + 16
  }
}
act h_free {  ; the block at hp is free: the next of its size given
  shares hp
  when hp != 0 {
    view VW from hp - 16 for 3
    k = VW[0]
    VW[2] = FLH[k]
    FLH[k] = hp
  }
}
act c_malloc {
  shares cret hn hp
  hn = CA[0]
  do h_alloc
  cret = hp
}
act c_calloc {  ; zero, even a block given before
  shares cret hn hp
  hn = CA[0] * CA[1]
  do h_alloc
  view VA from hp for hn
  walk j from 0 to hn { VA[j] = 0 }
  cret = hp
}
act c_free {
  shares hp
  hp = CA[0]
  do h_free
}
act c_realloc {  ; the same block if it holds n bytes; else a new one, what was there copied, the old one freed
  shares cret hn hp
  p = CA[0]
  n = CA[1]
  when p == 0 {
    hn = n  do h_alloc  cret = hp
  } else {
    view VW from p - 16 for 1
    cap = (1 << VW[0]) - 16
    when cap >= n { cret = p } else {
      hn = n  do h_alloc
      view VA from p for cap
      view VB from hp for cap
      walk j from 0 to cap { VB[j] = VA[j] }
      q = hp
      hp = p  do h_free
      cret = q
    }
  }
}

; ---- bytes and strings ----
act c_memcpy {
  shares cret
  d = CA[0]
  s = CA[1]
  n = CA[2]
  view VA from s for n
  view VB from d for n
  walk j from 0 to n { VB[j] = VA[j] }
  cret = d
}
act c_memset {
  shares cret
  d = CA[0]
  c = CA[1] & 255
  n = CA[2]
  view VB from d for n
  walk j from 0 to n { VB[j] = c }
  cret = d
}
act c_memcmp {  ; the first byte that differs, as unsigned: negative, 0 or positive
  shares cret
  n = CA[2]
  view VA from CA[0] for n
  view VB from CA[1] for n
  r = 0
  walk j from 0 to n { when VA[j] != VB[j] { r = VA[j] - VB[j]  close } }
  cret = r
}
act str_len {  ; sl: the length of the string at sp
  shares sl sp
  view VC from sp for 1 << 40
  sl = 0
  walk { close when VC[sl] == 0  sl += 1 }
}
act c_strlen {
  shares cret sl sp
  sp = CA[0]
  do str_len
  cret = sl
}
act c_strcmp {
  shares cret
  view VA from CA[0] for 1 << 40
  view VB from CA[1] for 1 << 40
  j = 0
  walk { close when VA[j] != VB[j] or VA[j] == 0  j += 1 }
  cret = VA[j] - VB[j]
}
act c_strncmp {
  shares cret
  n = CA[2]
  view VA from CA[0] for 1 << 40
  view VB from CA[1] for 1 << 40
  r = 0
  walk j from 0 to n {
    when VA[j] != VB[j] { r = VA[j] - VB[j]  close }
    close when VA[j] == 0
  }
  cret = r
}

; ---- doubles (cb's code calls these for every operation on a double) ----
act c_dadd {
  shares cret dexp dneg dres dsgn dsig djm djn dk de dm ds dux dx dy
  dx = CA[0]  dy = CA[1]  do fl_add  cret = dres
}
act c_dsub {
  shares cret dexp dneg dres dsgn dsig djm djn dk de dm ds dux dx dy
  dx = CA[0]  dy = CA[1]  do fl_sub  cret = dres
}
act c_dmul {
  shares cret dexp dres dsgn dsig djm djn dk de dm ds dux dx dy
  dx = CA[0]  dy = CA[1]  do fl_mul  cret = dres
}
act c_ddiv {
  shares cret dexp dres dsgn dsig djm djn dk de dm ds dux dx dy
  dx = CA[0]  dy = CA[1]  do fl_div  cret = dres
}
act c_dcmp {
  shares cret dcmp dk de dm ds dux dx dy
  dx = CA[0]  dy = CA[1]  do fl_cmp  cret = dcmp
}
act c_dnz {  ; 1 if not zero (not a number counts as not zero)
  shares cret
  cret = 0
  when (CA[0] & 0x7fffffffffffffff) != 0 { cret = 1 }
}
act c_i2d {
  shares cret dexp dres dsgn dsig djm djn dv
  dv = CA[0]  do fl_i2d  cret = dres
}
act c_u2d {
  shares cret dexp dres dsgn dsig djm djn dv
  dv = CA[0]  do fl_u2d  cret = dres
}
act c_d2i {
  shares cret dk de dm ds dux dv dx
  dx = CA[0]  do fl_d2i  cret = dv
}
act c_d2u {
  shares cret dk de dm ds dux dv dx
  dx = CA[0]  do fl_d2u  cret = dv
}
act c_log2 {  ; log2 x: e + log2 m (x = m * 2^e, m in [1, 2)), log2 m = 2 atanh((m - 1) / (m + 1)) / ln 2, in doubles
  shares cret dexp dneg dres dsgn dsig djm djn dk de dm ds dux dv dx dy
  local x k m s s2 t sum n
  x = CA[0]
  dux = x  do fl_unpack
  when dk == 3 or (ds == 1 and dk != 0) { cret = 0x7ff8000000000000 }
  else when dk == 0 { cret = 0xfff0000000000000 }
  else when dk == 2 { cret = x }
  else {
    ; m in [1, 2): the exponent set to 1023
    walk { close when dm >= 0x10000000000000  dm = dm << 1  de -= 1 }
    k = de - 1023
    m = 0x3ff0000000000000 | (dm & 0xfffffffffffff)
    dx = m  dy = 0x3ff0000000000000  do fl_sub  t = dres
    dx = m  dy = 0x3ff0000000000000  do fl_add
    dx = t  dy = dres  do fl_div  s = dres
    dx = s  dy = s  do fl_mul  s2 = dres
    ; s + s^3/3 + s^5/5 + ...: until a term no longer changes the sum
    sum = s
    t = s
    n = 1
    walk {
      dx = t  dy = s2  do fl_mul  t = dres
      n += 2
      dv = n  do fl_i2d
      dx = t  dy = dres  do fl_div
      dx = sum  dy = dres  do fl_add
      close when dres == sum
      sum = dres
    }
    ; times 2 / ln 2, plus k
    dx = sum  dy = 0x40071547652b82fe  do fl_mul
    t = dres
    dv = k  do fl_i2d
    dx = dres  dy = t  do fl_add
    cret = dres
  }
}

; ---- files ----
act file_new {  ; hp: a FILE for fd fd0, flags fl0 (writing and buffered: 65536 bytes of buffer)
  shares fd0 fl0 hcur hend hn hp
  hn = 64
  do h_alloc
  f = hp
  bufp = 0
  when (fl0 & 2) != 0 and (fl0 & 4) == 0 {
    hn = 65536
    do h_alloc
    bufp = hp
  }
  view VX from f for 8
  VX[0] = fd0  VX[1] = bufp  VX[2] = 65536  VX[3] = 0  VX[4] = 0  VX[5] = 0  VX[6] = fl0  VX[7] = 0
  hp = f
}
act write_all {  ; the wn bytes at wp to fd wfd, however many calls it takes; wok 0 if one failed
  shares wfd wn wok wp
  q = wp
  r = wn
  wok = 1
  walk {
    close when r == 0
    sys k 1, wfd, q, r
    when k >= 0x8000000000000000 { wok = 0  close }
    q += k
    r -= k
  }
}
act file_flush {  ; what file ff holds, written
  shares ff wfd wn wok wp
  view VX from ff for 8
  when VX[3] > 0 {
    wfd = VX[0]  wp = VX[1]  wn = VX[3]
    do write_all
    view VX from ff for 8
    VX[3] = 0
    when wok == 0 { VX[6] = VX[6] | 16 }
  }
}
act file_put {  ; the fn bytes at fpb to file ff: through its buffer, or straight out
  shares ff fn fpb wfd wn wok wp
  view VX from ff for 8
  when VX[1] == 0 {
    wfd = VX[0]  wp = fpb  wn = fn
    do write_all
    when wok == 0 { view VX from ff for 8  VX[6] = VX[6] | 16 }
  } else {
    when VX[3] + fn > VX[2] { do file_flush  view VX from ff for 8 }
    when fn > VX[2] {
      wfd = VX[0]  wp = fpb  wn = fn
      do write_all
    } else {
      view VA from fpb for fn
      view VB from VX[1] + VX[3] for fn
      walk j from 0 to fn { VB[j] = VA[j] }
      VX[3] += fn
    }
  }
}
act c_fflush {
  shares cret cstdout ff wfd wn wok wp
  ff = CA[0]
  when ff == 0 { ff = cstdout }
  do file_flush
  cret = 0
}
act c_exit {  ; stdout written out, then the end
  shares cstdout ff wfd wn wok wp
  st = CA[0]
  ff = cstdout
  do file_flush
  sys z 231, st & 255
}

; ---- formatting (the printf family) ----
act pb_put {  ; byte pc0 onto PB
  shares npb pc0
  when npb >= #PB {
    make VC #PB
    walk j from 0 to #PB { VC[j] = PB[j] }
    make PB 2 * #VC
    walk j from 0 to #VC { PB[j] = VC[j] }
  }
  PB[npb] = pc0
  npb += 1
}
act pad {  ; pn bytes pc0
  shares npb pc0 pn
  walk j from 0 to pn { do pb_put }
}
act fmt_run {  ; the format at fp, its arguments from CA[fa] on, onto PB (npb bytes)
  shares ba bb bc bd bix bk bn bt bv dk de dm ds dux fa fp nb1 nb2 nb3 npb pc0 pn sl sp
  local q ai c minus zero plus space alt width prec lng conv v neg nd b0 up s0 n0 str sh rb sb
  npb = 0
  sp = fp
  do str_len
  view VA from fp for sl + 1
  ai = fa
  q = 0
  walk {
    c = VA[q]
    close when c == 0
    when c != 37 { pc0 = c  do pb_put  q += 1  next }
    q += 1
    ; flags
    minus = 0  zero = 0  plus = 0  space = 0  alt = 0
    walk {
      c = VA[q]
      when c == 45 { minus = 1 } else when c == 48 { zero = 1 } else when c == 43 { plus = 1 }
      else when c == 32 { space = 1 } else when c == 35 { alt = 1 } else { close }
      q += 1
    }
    ; width, precision (* takes an argument)
    width = 0
    when VA[q] == 42 {
      width = CA[ai]  ai += 1  q += 1
      when width >= 0x80000000 and width < 0x100000000 { width = width | 0xffffffff00000000 }
      when width >= 0x8000000000000000 { minus = 1  width = 0 - width }
    }
    walk { close when VA[q] < 48 or VA[q] > 57  width = width * 10 + VA[q] - 48  q += 1 }
    prec = 0xffffffffffffffff
    when VA[q] == 46 {
      q += 1
      prec = 0
      when VA[q] == 42 { prec = CA[ai] & 0xffffffff  ai += 1  q += 1 }
      walk { close when VA[q] < 48 or VA[q] > 57  prec = prec * 10 + VA[q] - 48  q += 1 }
    }
    ; length: hh 1, h 2, none 4, l ll z j t 8
    lng = 4
    walk {
      c = VA[q]
      when c == 104 { when lng == 2 { lng = 1 } else { lng = 2 } }
      else when c == 108 or c == 122 or c == 106 or c == 116 { lng = 8 }
      else { close }
      q += 1
    }
    conv = VA[q]
    q += 1
    when conv == 37 { pc0 = 37  do pb_put  next }
    when conv == 99 {
      when minus == 0 and width > 1 { pc0 = 32  pn = width - 1  do pad }
      pc0 = CA[ai] & 255  ai += 1  do pb_put
      when minus == 1 and width > 1 { pc0 = 32  pn = width - 1  do pad }
      next
    }
    when conv == 115 {
      str = CA[ai]
      ai += 1
      when str == 0 {
        ; as glibc writes it
        text VC "(null)"
        make NB 64
        walk j from 0 to 6 { NB[j] = VC[j] }
        str = @NB
      }
      sp = str
      do str_len
      n0 = sl
      when prec < n0 { n0 = prec }
      view VB from str for n0
      when minus == 0 and width > n0 { pc0 = 32  pn = width - n0  do pad }
      walk j from 0 to n0 { pc0 = VB[j]  do pb_put }
      when minus == 1 and width > n0 { pc0 = 32  pn = width - n0  do pad }
      next
    }
    when conv == 100 or conv == 105 or conv == 117 or conv == 120 or conv == 88 or conv == 111 or conv == 112 {
      v = CA[ai]
      ai += 1
      when conv == 112 { lng = 8 }
      ; the argument at its length: signed (d, i) or unsigned
      neg = 0
      when lng < 8 {
        when conv == 100 or conv == 105 {
          v = v & ((1 << (8 * lng)) - 1)
          when (v >> (8 * lng - 1)) == 1 { v = (1 << (8 * lng)) - v  neg = 1 }
        } else { v = v & ((1 << (8 * lng)) - 1) }
      } else when (conv == 100 or conv == 105) and v >= 0x8000000000000000 { v = 0 - v  neg = 1 }
      b0 = 10
      when conv == 120 or conv == 88 or conv == 112 { b0 = 16 }
      when conv == 111 { b0 = 8 }
      up = 0
      when conv == 88 { up = 1 }
      nd = 0
      when not (v == 0 and prec == 0) {
        walk {
          d = v % b0
          when d < 10 { NB[nd] = 48 + d } else when up == 1 { NB[nd] = 55 + d } else { NB[nd] = 87 + d }
          nd += 1
          v = v / b0
          close when v == 0
        }
      }
      ; the sign or prefix, the precision's zeros, the width
      s0 = 0
      when neg == 1 or plus == 1 or space == 1 { s0 = 1 }
      when conv == 112 or (alt == 1 and b0 == 16) { s0 = 2 }
      n0 = nd
      when prec != 0xffffffffffffffff and prec > nd { n0 = prec }
      when zero == 1 and minus == 0 and prec == 0xffffffffffffffff and width > n0 + s0 { n0 = width - s0 }
      when minus == 0 and width > n0 + s0 { pc0 = 32  pn = width - n0 - s0  do pad }
      when neg == 1 { pc0 = 45  do pb_put } else when plus == 1 { pc0 = 43  do pb_put } else when space == 1 { pc0 = 32  do pb_put }
      when s0 == 2 { pc0 = 48  do pb_put  pc0 = 120  when up == 1 { pc0 = 88 }  do pb_put }
      pc0 = 48  pn = n0 - nd  do pad
      walk j from 0 to nd { pc0 = NB[nd - 1 - j]  do pb_put }
      when minus == 1 and width > n0 + s0 { pc0 = 32  pn = width - n0 - s0  do pad }
      next
    }
    when conv == 102 or conv == 70 {
      ; f: the double's exact value times 10^prec, rounded half to even, its digits with the point placed
      v = CA[ai]
      ai += 1
      when prec == 0xffffffffffffffff { prec = 6 }
      dux = v  do fl_unpack
      nd = 0
      when dk >= 2 {
        when dk == 3 { text VC "nan" } else { text VC "inf" }
        when conv == 70 { when dk == 3 { text VC "NAN" } else { text VC "INF" } }
        walk j from 0 to 3 { NB[2 - j] = VC[j] }
        nd = 3
      } else {
        bv = dm  do bg_set
        walk j from 0 to prec { bk = 10  do bg_mul }
        when de >= 1075 { bn = de - 1075  do bg_shl } else {
          sh = 1075 - de
          bix = sh - 1  do bg_bit  rb = bt
          bix = sh - 1  do bg_below  sb = ba
          bn = sh  do bg_shr
          bix = 0  do bg_bit
          when rb == 1 and (sb == 1 or bt == 1) { bk = 1  do bg_add }
        }
        walk {
          do bg_div10
          when nd >= #NB {
            make VC #NB
            walk j from 0 to #NB { VC[j] = NB[j] }
            make NB 2 * #VC
            walk j from 0 to #VC { NB[j] = VC[j] }
          }
          NB[nd] = 48 + bd
          nd += 1
          close when nb1 == 0 and nd > prec
        }
      }
      ; NB holds the digits, lowest first: nd of them, prec after the point (none for inf and nan)
      neg = ds
      s0 = 0
      when neg == 1 or plus == 1 or space == 1 { s0 = 1 }
      n0 = nd
      when dk < 2 and (prec > 0 or alt == 1) { n0 += 1 }
      when zero == 1 and minus == 0 and dk < 2 and width > n0 + s0 { pc0 = 48 } else { pc0 = 32 }
      when minus == 0 and width > n0 + s0 and pc0 == 32 { pn = width - n0 - s0  do pad }
      when neg == 1 { pc0 = 45  do pb_put } else when plus == 1 { pc0 = 43  do pb_put } else when space == 1 { pc0 = 32  do pb_put }
      when zero == 1 and minus == 0 and dk < 2 and width > n0 + s0 { pc0 = 48  pn = width - n0 - s0  do pad }
      walk j from 0 to nd {
        when dk < 2 and j == nd - prec and (prec > 0 or alt == 1) { pc0 = 46  do pb_put }
        pc0 = NB[nd - 1 - j]  do pb_put
      }
      when dk < 2 and prec == 0 and alt == 1 { pc0 = 46  do pb_put }
      when minus == 1 and width > n0 + s0 { pc0 = 32  pn = width - n0 - s0  do pad }
      next
    }
    ; anything else (e, g among them): not yet, said and stopped
    view VC from fp + q - 1 for 1
    say "cb's C library: a format it does not give yet: %", raw VC 1, "\n"
    end 1
  }
}
act c_printf {
  shares cret cstdout fa ff fn fp fpb npb pc0 pn sl sp wfd wn wok wp
  fp = CA[0]  fa = 1  do fmt_run
  ff = cstdout  fpb = @PB  fn = npb  do file_put
  cret = npb
}
act c_fprintf {
  shares cret fa ff fn fp fpb npb pc0 pn sl sp wfd wn wok wp
  fp = CA[1]  fa = 2  do fmt_run
  ff = CA[0]  fpb = @PB  fn = npb  do file_put
  cret = npb
}
act c_sprintf {
  shares cret fa fp npb pc0 pn sl sp
  fp = CA[1]  fa = 2  do fmt_run
  view VB from CA[0] for npb + 1
  walk j from 0 to npb { VB[j] = PB[j] }
  VB[npb] = 0
  cret = npb
}
act c_snprintf {  ; at most n - 1 bytes and a 0; its value: what the whole would have been
  shares cret fa fp npb pc0 pn sl sp
  n = CA[1]
  fp = CA[2]  fa = 3  do fmt_run
  when n > 0 {
    k = npb
    when k > n - 1 { k = n - 1 }
    view VB from CA[0] for k + 1
    walk j from 0 to k { VB[j] = PB[j] }
    VB[k] = 0
  }
  cret = npb
}
act c_putchar {
  shares cret cstdout ff fn fpb wfd wn wok wp
  PB[0] = CA[0] & 255
  ff = cstdout  fpb = @PB  fn = 1  do file_put
  cret = CA[0] & 255
}

; ---- reading (sscanf) ----
act is_space {  ; ys: c0 is white space
  shares c0 ys
  ys = 0
  when c0 == 32 or (c0 >= 9 and c0 <= 13) { ys = 1 }
}
act c_sscanf {  ; what the format at CA[1] reads from the string at CA[0]: d i u x X s c, widths, hh h l ll z
  shares c0 cret sl sp ys
  local q i ai c n got lng width conv v neg dgt anyd b0 dst
  sp = CA[0]  do str_len
  view VB from CA[0] for sl + 1
  sp = CA[1]  do str_len
  view VA from CA[1] for sl + 1
  q = 0
  i = 0
  ai = 2
  n = 0
  got = 0
  walk {
    c = VA[q]
    close when c == 0
    c0 = c  do is_space
    when ys == 1 {
      walk { c0 = VB[i]  do is_space  close when ys == 0  i += 1 }
      q += 1
      next
    }
    when c != 37 {
      close when VB[i] != c
      i += 1
      q += 1
      next
    }
    q += 1
    width = 0
    walk { close when VA[q] < 48 or VA[q] > 57  width = width * 10 + VA[q] - 48  q += 1 }
    lng = 4
    walk {
      c = VA[q]
      when c == 104 { when lng == 2 { lng = 1 } else { lng = 2 } }
      else when c == 108 or c == 122 or c == 106 { lng = 8 }
      else { close }
      q += 1
    }
    conv = VA[q]
    q += 1
    when width == 0 { width = 1 << 40 }
    when conv == 99 {
      when VB[i] == 0 { close }
      when width == 1 << 40 { width = 1 }
      view VC from CA[ai] for width
      walk j from 0 to width { close when VB[i] == 0  VC[j] = VB[i]  i += 1 }
      ai += 1
      n += 1
      next
    }
    ; s and the numbers skip white space first
    walk { c0 = VB[i]  do is_space  close when ys == 0  i += 1 }
    when VB[i] == 0 { close }
    got = 1
    when conv == 115 {
      dst = CA[ai]
      k = 0
      walk {
        c0 = VB[i]
        close when c0 == 0 or k >= width
        do is_space
        close when ys == 1
        view VC from dst + k for 1
        VC[0] = c0
        k += 1
        i += 1
      }
      view VC from dst + k for 1
      VC[0] = 0
      ai += 1
      n += 1
      next
    }
    b0 = 10
    when conv == 120 or conv == 88 { b0 = 16 }
    neg = 0
    k = 0
    when (VB[i] == 45 or VB[i] == 43) and width > 0 {
      when VB[i] == 45 { neg = 1 }
      i += 1
      k += 1
    }
    when b0 == 16 and width - k >= 2 and VB[i] == 48 and (VB[i + 1] == 120 or VB[i + 1] == 88) { i += 2  k += 2 }
    v = 0
    anyd = 0
    walk {
      close when k >= width
      c = VB[i]
      dgt = 99
      when c >= 48 and c <= 57 { dgt = c - 48 }
      when b0 == 16 and c >= 97 and c <= 102 { dgt = c - 87 }
      when b0 == 16 and c >= 65 and c <= 70 { dgt = c - 55 }
      close when dgt >= b0
      v = v * b0 + dgt
      anyd = 1
      i += 1
      k += 1
    }
    when anyd == 0 { close }
    when neg == 1 { v = 0 - v }
    dst = CA[ai]
    when lng == 1 { view VC from dst for 1  VC[0] = v & 255 }
    else when lng == 2 { view VC from dst for 2  VC[0] = v & 255  VC[1] = (v >> 8) & 255 }
    else when lng == 4 { view VC from dst for 4  walk j from 0 to 4 { VC[j] = (v >> (8 * j)) & 255 } }
    else { view VW from dst for 1  VW[0] = v }
    ai += 1
    n += 1
  }
  ; nothing read and the input over: EOF
  when n == 0 and got == 0 and VB[i] == 0 { n = 0xffffffffffffffff }
  cret = n
}

; ---- errors ----
act sys_ret {  ; cret: sr as C gives it: -1 with errno set where Linux said no, else sr
  shares cerrno cret sr
  when sr >= 0xfffffffffffff001 { cerrno = 0 - sr  cret = 0xffffffffffffffff } else { cret = sr }
}
act errtext {  ; VC: what glibc says for errno en0
  shares en0
  when en0 == 1 { text VC "Operation not permitted" } else when en0 == 2 { text VC "No such file or directory" }
  else when en0 == 4 { text VC "Interrupted system call" } else when en0 == 5 { text VC "Input/output error" }
  else when en0 == 9 { text VC "Bad file descriptor" } else when en0 == 11 { text VC "Resource temporarily unavailable" }
  else when en0 == 12 { text VC "Cannot allocate memory" } else when en0 == 13 { text VC "Permission denied" }
  else when en0 == 17 { text VC "File exists" } else when en0 == 20 { text VC "Not a directory" }
  else when en0 == 21 { text VC "Is a directory" } else when en0 == 22 { text VC "Invalid argument" }
  else when en0 == 24 { text VC "Too many open files" } else when en0 == 28 { text VC "No space left on device" }
  else when en0 == 32 { text VC "Broken pipe" } else when en0 == 36 { text VC "File name too long" }
  else when en0 == 98 { text VC "Address already in use" } else when en0 == 99 { text VC "Cannot assign requested address" }
  else when en0 == 101 { text VC "Network is unreachable" } else when en0 == 104 { text VC "Connection reset by peer" }
  else when en0 == 107 { text VC "Transport endpoint is not connected" } else when en0 == 110 { text VC "Connection timed out" }
  else when en0 == 111 { text VC "Connection refused" } else when en0 == 113 { text VC "No route to host" }
  else when en0 == 115 { text VC "Operation now in progress" } else when en0 == 0 { text VC "Success" }
  else {
    ; as glibc: Unknown error N
    text VC "Unknown error "
    v = en0
    nd = 0
    walk { NB[nd] = 48 + v % 10  nd += 1  v = v / 10  close when v == 0 }
    make VB #VC + nd
    walk j from 0 to #VC { VB[j] = VC[j] }
    walk j from 0 to nd { VB[#VC + j] = NB[nd - 1 - j] }
    make VC #VB
    walk j from 0 to #VB { VC[j] = VB[j] }
  }
}
act c_perror {  ; to stderr: "s: what errno says" (just what it says, when s is empty or null)
  shares cerrno cstderr en0 ff fn fpb npb pc0 sl sp wfd wn wok wp
  local s e
  e = cerrno
  s = CA[0]
  npb = 0
  when s != 0 {
    sp = s  do str_len
    view VA from s for sl
    when sl > 0 {
      walk j from 0 to sl { pc0 = VA[j]  do pb_put }
      pc0 = 58  do pb_put
      pc0 = 32  do pb_put
    }
  }
  en0 = e  do errtext
  walk j from 0 to #VC { pc0 = VC[j]  do pb_put }
  pc0 = 10  do pb_put
  ff = cstderr  fpb = @PB  fn = npb  do file_put
}

; ---- Linux, as C calls it ----
act c_open {
  shares cerrno cret sr
  sys sr 2, CA[0], CA[1], CA[2]  do sys_ret
}
act c_close {
  shares cerrno cret sr
  sys sr 3, CA[0]  do sys_ret
}
act c_read {
  shares cerrno cret sr
  sys sr 0, CA[0], CA[1], CA[2]  do sys_ret
}
act c_write {
  shares cerrno cret sr
  sys sr 1, CA[0], CA[1], CA[2]  do sys_ret
}
act c_mmap {
  shares cerrno cret sr
  sys sr 9, CA[0], CA[1], CA[2] & 0xffffffff, CA[3] & 0xffffffff, CA[4] & 0xffffffff, CA[5]  do sys_ret
}
act c_munmap {
  shares cerrno cret sr
  sys sr 11, CA[0], CA[1]  do sys_ret
}
act c_stat {
  shares cerrno cret sr
  sys sr 4, CA[0], CA[1]  do sys_ret
}
act c_fstat {
  shares cerrno cret sr
  sys sr 5, CA[0], CA[1]  do sys_ret
}
act c_getenv {  ; the value after NAME= in the environment, or 0
  shares cenvp cret sl sp
  local nm e v
  sp = CA[0]  do str_len
  nm = sl
  view VA from CA[0] for nm
  cret = 0
  view VW from cenvp for 1 << 30
  walk i from 0 to 1 << 30 {
    e = VW[i]
    close when e == 0
    view VB from e for nm + 1
    ok = 1
    walk j from 0 to nm { when VB[j] != VA[j] { ok = 0  close } }
    when ok == 1 and VB[nm] == 61 { cret = e + nm + 1  close }
  }
}

; ---- more strings ----
act c_strchr {  ; the first c in s (its 0 counts), or 0
  shares cret
  c = CA[1] & 255
  view VA from CA[0] for 1 << 40
  cret = 0
  j = 0
  walk {
    when VA[j] == c { cret = CA[0] + j  close }
    close when VA[j] == 0
    j += 1
  }
}
act c_strrchr {
  shares cret
  c = CA[1] & 255
  view VA from CA[0] for 1 << 40
  cret = 0
  j = 0
  walk {
    when VA[j] == c { cret = CA[0] + j }
    close when VA[j] == 0
    j += 1
  }
}
act c_strstr {  ; the first place needle stands in haystack (the empty needle: haystack itself)
  shares cret sl sp
  local h nl
  sp = CA[1]  do str_len  nl = sl
  sp = CA[0]  do str_len
  h = sl
  view VA from CA[0] for h + 1
  view VB from CA[1] for nl + 1
  cret = 0
  when nl <= h {
    walk q from 0 to h - nl + 1 {
      ok = 1
      walk j from 0 to nl { when VA[q + j] != VB[j] { ok = 0  close } }
      when ok == 1 { cret = CA[0] + q  close }
    }
  }
}
act c_strcpy {
  shares cret sl sp
  sp = CA[1]  do str_len
  view VA from CA[1] for sl + 1
  view VB from CA[0] for sl + 1
  walk j from 0 to sl + 1 { VB[j] = VA[j] }
  cret = CA[0]
}
act c_strncpy {  ; n bytes: the string's, then zeros
  shares cret
  n = CA[2]
  view VA from CA[1] for 1 << 40
  view VB from CA[0] for n
  z = 0
  walk j from 0 to n {
    when z == 0 and VA[j] == 0 { z = 1 }
    when z == 1 { VB[j] = 0 } else { VB[j] = VA[j] }
  }
  cret = CA[0]
}
act c_strdup {
  shares cret hn hp sl sp
  sp = CA[0]  do str_len
  hn = sl + 1  do h_alloc
  when hp != 0 {
    view VA from CA[0] for sl + 1
    view VB from hp for sl + 1
    walk j from 0 to sl + 1 { VB[j] = VA[j] }
  }
  cret = hp
}
act c_isspace {
  shares c0 cret ys
  c0 = CA[0] & 255  do is_space
  cret = ys
}
act to_num {  ; tv: the decimal number the string at tsp begins with (white space, a sign), as C's atoll reads it
  shares c0 tsp tv ys
  view VA from tsp for 1 << 40
  j = 0
  walk { c0 = VA[j]  do is_space  close when ys == 0  j += 1 }
  neg = 0
  when VA[j] == 45 { neg = 1  j += 1 } else when VA[j] == 43 { j += 1 }
  tv = 0
  walk { close when VA[j] < 48 or VA[j] > 57  tv = tv * 10 + VA[j] - 48  j += 1 }
  when neg == 1 { tv = 0 - tv }
}
act c_atoi {
  shares c0 cret tsp tv ys
  tsp = CA[0]  do to_num
  cret = tv & 0xffffffff
  when cret >= 0x80000000 { cret = cret | 0xffffffff00000000 }
}
act c_atoll {
  shares c0 cret tsp tv ys
  tsp = CA[0]  do to_num
  cret = tv
}

; ---- files ----
act c_fopen {  ; r, rb: reading; w, wb: writing, made empty (0644 before the umask)
  shares cerrno cret fd0 fl0 hcur hend hn hp sr
  view VA from CA[1] for 2
  fl = 0
  when VA[0] == 114 { fl = 1  sys sr 2, CA[0], 0, 0 }
  else when VA[0] == 119 { fl = 2  sys sr 2, CA[0], 577, 420 }
  else when VA[0] == 97 { fl = 2  sys sr 2, CA[0], 1089, 420 }
  else { sr = 0xffffffffffffffea }
  do sys_ret
  when cret != 0xffffffffffffffff {
    fd0 = cret  fl0 = fl  do file_new
    f = hp
    when fl == 1 {
      ; a reading file: its own buffer
      hn = 65536  do h_alloc
      view VX from f for 8
      VX[1] = hp
    }
    cret = f
  } else { cret = 0 }
}
act c_fclose {
  shares cret ff hp wfd wn wok wp
  ff = CA[0]
  view VX from ff for 8
  when (VX[6] & 2) != 0 { do file_flush }
  view VX from ff for 8
  sys z 3, VX[0]
  when VX[1] != 0 { hp = VX[1]  do h_free }
  hp = ff  do h_free
  cret = 0
}
act file_fill {  ; ff's buffer, read again from its file; fgot: how many bytes came
  shares fgot ff
  view VX from ff for 8
  sys k 0, VX[0], VX[1], VX[2]
  view VX from ff for 8
  VX[4] = 0
  VX[5] = 0
  fgot = 0
  when k >= 0x8000000000000000 { VX[6] = VX[6] | 16 } else when k == 0 { VX[6] = VX[6] | 8 } else { VX[5] = k  fgot = k }
}
act c_fread {  ; size * n bytes into p, as many whole items as came
  shares cret ff fgot
  local p want got
  p = CA[0]
  want = CA[1] * CA[2]
  ff = CA[3]
  got = 0
  walk {
    close when got >= want
    view VX from ff for 8
    when VX[4] >= VX[5] {
      do file_fill
      close when fgot == 0
      view VX from ff for 8
    }
    k = VX[5] - VX[4]
    when k > want - got { k = want - got }
    view VA from VX[1] + VX[4] for k
    view VB from p + got for k
    walk j from 0 to k { VB[j] = VA[j] }
    VX[4] += k
    got += k
  }
  cret = 0
  when CA[1] != 0 { cret = got / CA[1] }
}
act c_fgetc {
  shares cret ff fgot
  ff = CA[0]
  view VX from ff for 8
  when VX[4] >= VX[5] { do file_fill  view VX from ff for 8 }
  when VX[4] < VX[5] {
    view VA from VX[1] + VX[4] for 1
    cret = VA[0]
    VX[4] += 1
  } else { cret = 0xffffffffffffffff }
}
act c_fgets {  ; up to n - 1 bytes, to and with a newline, and a 0; 0 if nothing came
  shares cret ff fgot
  local p n k c
  p = CA[0]
  n = CA[1] & 0xffffffff
  ff = CA[2]
  k = 0
  walk {
    close when k + 1 >= n
    view VX from ff for 8
    when VX[4] >= VX[5] {
      do file_fill
      close when fgot == 0
      view VX from ff for 8
    }
    view VA from VX[1] + VX[4] for 1
    c = VA[0]
    VX[4] += 1
    view VB from p + k for 1
    VB[0] = c
    k += 1
    close when c == 10
  }
  cret = 0
  when k > 0 or n == 1 {
    view VB from p + k for 1
    VB[0] = 0
    cret = p
  }
}
act c_fwrite {
  shares cret ff fn fpb wfd wn wok wp
  ff = CA[3]
  fpb = CA[0]
  fn = CA[1] * CA[2]
  do file_put
  cret = CA[2]
  view VX from ff for 8
  when (VX[6] & 16) != 0 { cret = 0 }
}
act c_fputc {
  shares cret ff fn fpb wfd wn wok wp
  PB[0] = CA[0] & 255
  ff = CA[1]  fpb = @PB  fn = 1  do file_put
  cret = CA[0] & 255
}
act c_ftell {  ; where the file is, as C sees it: what is buffered counted
  shares cerrno cret sr
  fh = CA[0]
  view VX from fh for 8
  sys sr 8, VX[0], 0, 1
  do sys_ret
  when cret != 0xffffffffffffffff {
    view VX from fh for 8
    when (VX[6] & 1) != 0 { cret = cret - (VX[5] - VX[4]) } else { cret = cret + VX[3] }
  }
}
act c_fseek {  ; what is written out first, what was read ahead forgotten
  shares cerrno cret ff sr wfd wn wok wp
  ff = CA[0]
  view VX from ff for 8
  when (VX[6] & 2) != 0 { do file_flush }
  view VX from ff for 8
  off = CA[1]
  wh = CA[2] & 0xffffffff
  when wh == 1 and (VX[6] & 1) != 0 { off = off - (VX[5] - VX[4]) }
  VX[4] = 0
  VX[5] = 0
  VX[6] = VX[6] & 0xfffffffffffffff7
  sys sr 8, VX[0], off, wh
  do sys_ret
  when cret != 0xffffffffffffffff { cret = 0 }
}

; ---- qsort: merged in order, the comparison done by C's own function (call) ----
act q_cmp {  ; qr: what the comparison says of the items at qa and qb (as an int: negative, 0, positive)
  shares cret qa qb qf qr
  CA[0] = qa
  CA[1] = qb
  call qf
  qr = cret & 0xffffffff
}
act q_copy {  ; qz bytes from qs to qd
  shares qd qs qz
  view VA from qs for qz
  view VB from qd for qz
  walk j from 0 to qz { VB[j] = VA[j] }
}
act c_qsort {
  shares cret hn hp qa qb qd qf qr qs qz
  local base n sz tmp w lo mid hi i j k src dst t
  base = CA[0]
  n = CA[1]
  sz = CA[2]
  qf = CA[3]
  when n > 1 and sz > 0 {
    hn = n * sz  do h_alloc
    tmp = hp
    src = base
    dst = tmp
    w = 1
    walk {
      close when w >= n
      lo = 0
      walk {
        close when lo >= n
        mid = lo + w
        when mid > n { mid = n }
        hi = lo + 2 * w
        when hi > n { hi = n }
        i = lo
        j = mid
        k = lo
        walk {
          close when i >= mid and j >= hi
          when i < mid and j < hi {
            qa = src + i * sz  qb = src + j * sz  do q_cmp
            ; the left first when they are equal: in order
            when qr >= 0x80000000 or qr == 0 { qs = qa  i += 1 } else { qs = qb  j += 1 }
          } else when i < mid { qs = src + i * sz  i += 1 } else { qs = src + j * sz  j += 1 }
          qd = dst + k * sz  qz = sz  do q_copy
          k += 1
        }
        lo = hi
      }
      t = src  src = dst  dst = t
      w = w * 2
    }
    when src != base { qs = src  qd = base  qz = n * sz  do q_copy }
    hp = tmp  do h_free
  }
  cret = 0
}
