; ed25519: Ed25519 (RFC 8032), in B, step for step as the C kernel's ed25519.c: integers modulo p = 2^255 - 19 as
; sixteen 16-bit limbs (values read as signed: >>> keeps the sign), the curve's constants computed from their
; definitions, a ladder for multiplying points, and scalars reduced modulo L.
;
; Bytes live in BY: seed BY[0..32), public key BY[32..64), signature BY[64..128); the message is MM[0 .. mn).
;   do ed_init  (once)     do ed_public: seed -> public key     do ed_sign: -> signature     do ed_verify: -> vok
use "sha512.b"

whole FE u64        ; field elements, 16 limbs each: element e is FE[16 e .. 16 e + 16)
whole TT u64        ; a product before it is reduced
whole XL u64        ; a scalar before it is reduced modulo L
whole LL u64        ; L, little-endian bytes
whole MM u8         ; the message signed or verified

; elements: 0 zero, 1 one, 2 d, 3 2d, 4 the square root of -1, 5-8 the base point (X, Y, Z, T); 9-44 working room;
; points: 22 and 26 the ladder's, 45 R, 49 A, 53 sB, 57 kA

act fe_set {
  shares fo fv
  walk i from 0 to 16 { FE[16 * fo + i] = 0 }  FE[16 * fo] = fv
}
act fe_copy {
  shares fa fo
  walk i from 0 to 16 { FE[16 * fo + i] = FE[16 * fa + i] }
}
act fe_add {
  shares fa fb fo
  walk i from 0 to 16 { FE[16 * fo + i] = FE[16 * fa + i] + FE[16 * fb + i] }
}
act fe_sub {
  shares fa fb fo
  walk i from 0 to 16 { FE[16 * fo + i] = FE[16 * fa + i] - FE[16 * fb + i] }
}

act fe_carry {
  shares fo
  walk i from 0 to 16 {
    c = FE[16 * fo + i] >>> 16
    FE[16 * fo + i] -= c * 65536
    when i < 15 { FE[16 * fo + i + 1] += c } else { FE[16 * fo] += 38 * c }      ; 2^256 = 38 (mod p)
  }
}

act fe_mul {
  shares fa fb fo
  walk i from 0 to 31 { TT[i] = 0 }
  oa = 16 * fa
  ob = 16 * fb
  walk i from 0 to 16 {
    ai = FE[oa + i]
    walk j from 0 to 16 { TT[i + j] += ai * FE[ob + j] }
  }
  walk i from 0 to 15 { TT[i] += 38 * TT[i + 16] }
  walk i from 0 to 16 { FE[16 * fo + i] = TT[i] }
  do fe_carry
  do fe_carry
}

act fe_pow {  ; fo = fa ^ (the exponent at BY[eo .. eo + 32), little-endian)
  shares eo fa fb fo fv
  pw_o = fo
  pw_a = fa
  fo = 10  fa = pw_a  do fe_copy
  fo = 9  fv = 1  do fe_set
  walk pi from 0 to 256 {
    pb = 255 - pi
    fo = 9  fa = 9  fb = 9  do fe_mul
    when (BY[eo + pb / 8] >> (pb & 7)) & 1 == 1 { fo = 9  fa = 9  fb = 10  do fe_mul }
  }
  fo = pw_o  fa = 9  do fe_copy
}

act fe_inv {
  shares eo
  eo = 896  do fe_pow
}

act fe_pack {  ; element fa -> BY[po .. po + 32)
  shares fa fo po
  pk_a = fa
  fo = 11  fa = pk_a  do fe_copy
  do fe_carry
  do fe_carry
  do fe_carry
  walk pk from 0 to 2 {                     ; subtract p while it fits
    FE[192] = FE[176] - 0xffed
    walk i from 1 to 15 {
      FE[192 + i] = FE[176 + i] - 0xffff - ((FE[192 + i - 1] >>> 16) & 1)
      FE[192 + i - 1] = FE[192 + i - 1] & 0xffff
    }
    FE[207] = FE[191] - 0x7fff - ((FE[206] >>> 16) & 1)
    borrow = (FE[207] >>> 16) & 1
    FE[206] = FE[206] & 0xffff
    when borrow == 0 { fo = 11  fa = 12  do fe_copy }
  }
  walk i from 0 to 16 { BY[po + 2 * i] = FE[176 + i]  BY[po + 2 * i + 1] = FE[176 + i] >> 8 }
}

act fe_unpack {  ; BY[po .. po + 32) -> element fo
  shares fo po
  walk i from 0 to 16 { FE[16 * fo + i] = BY[po + 2 * i] + (BY[po + 2 * i + 1] << 8) }
  FE[16 * fo + 15] = FE[16 * fo + 15] & 0x7fff
}

act fe_eq {  ; feq: whether elements fa and fb are the same integer modulo p
  shares fa fb feq po
  eq_a = fa
  eq_b = fb
  fa = eq_a  po = 384  do fe_pack
  fa = eq_b  po = 416  do fe_pack
  feq = 1
  walk i from 0 to 32 { when BY[384 + i] != BY[416 + i] { feq = 0 } }
}

act fe_parity {
  shares fpar po
  po = 384  do fe_pack  fpar = BY[384] & 1
}

act ge_add {  ; point gp += point gq
  shares fa fb fo gp gq
  ap = gp
  aq = gq
  fo = 13  fa = ap + 1  fb = ap  do fe_sub
  fo = 17  fa = aq + 1  fb = aq  do fe_sub
  fo = 13  fa = 13  fb = 17  do fe_mul
  fo = 14  fa = ap  fb = ap + 1  do fe_add
  fo = 17  fa = aq  fb = aq + 1  do fe_add
  fo = 14  fa = 14  fb = 17  do fe_mul
  fo = 15  fa = ap + 3  fb = aq + 3  do fe_mul
  fo = 15  fa = 15  fb = 3  do fe_mul
  fo = 16  fa = ap + 2  fb = aq + 2  do fe_mul
  fo = 16  fa = 16  fb = 16  do fe_add
  fo = 18  fa = 14  fb = 13  do fe_sub
  fo = 19  fa = 16  fb = 15  do fe_sub
  fo = 20  fa = 16  fb = 15  do fe_add
  fo = 21  fa = 14  fb = 13  do fe_add
  fo = ap  fa = 18  fb = 19  do fe_mul
  fo = ap + 1  fa = 21  fb = 20  do fe_mul
  fo = ap + 2  fa = 20  fb = 19  do fe_mul
  fo = ap + 3  fa = 18  fb = 21  do fe_mul
}

act ge_cswap {  ; points gp and gq exchange when gbit is 1, the same work either way
  shares gbit gp gq
  mask = 0 - gbit
  walk ck from 0 to 64 {
    tv = mask & (FE[16 * gp + ck] ^ FE[16 * gq + ck])
    FE[16 * gp + ck] = FE[16 * gp + ck] ^ tv
    FE[16 * gq + ck] = FE[16 * gq + ck] ^ tv
  }
}

act ge_mul {  ; point go = (the scalar at BY[so .. so + 32)) times point gbase, by a ladder
  shares fa fo fv gbase gbit go gp gq so
  mo = go
  mb = gbase
  ms0 = so
  walk mk from 0 to 4 { fo = 26 + mk  fa = mb + mk  do fe_copy }
  fo = 22  fv = 0  do fe_set
  fo = 23  fv = 1  do fe_set
  fo = 24  fv = 1  do fe_set
  fo = 25  fv = 0  do fe_set
  walk mi from 0 to 256 {
    mi2 = 255 - mi
    mbit = (BY[ms0 + mi2 / 8] >> (mi2 & 7)) & 1
    gp = 22  gq = 26  gbit = mbit  do ge_cswap
    gp = 26  gq = 22  do ge_add
    gp = 22  gq = 22  do ge_add
    gp = 22  gq = 26  gbit = mbit  do ge_cswap
  }
  walk mk from 0 to 4 { fo = mo + mk  fa = 22 + mk  do fe_copy }
}

act ge_pack {  ; point gp -> BY[po .. po + 32)
  shares fa fb fo fpar gp po
  kp = gp
  kpo = po
  fo = 30  fa = kp + 2  do fe_inv
  fo = 31  fa = kp  fb = 30  do fe_mul
  fo = 32  fa = kp + 1  fb = 30  do fe_mul
  fa = 32  po = kpo  do fe_pack
  fa = 31  do fe_parity
  BY[kpo + 31] = BY[kpo + 31] ^ (fpar << 7)
}

act ge_unpack {  ; BY[po .. po + 32) -> point go; gok: whether it is a point (RFC 8032, 5.1.3)
  shares eo fa fb feq fo fpar fv go gok po
  uo = go
  upo = po
  sgn = BY[upo + 31] >> 7
  fo = 33  po = upo  do fe_unpack
  fo = 34  fa = 33  fb = 33  do fe_mul
  fo = 35  fa = 34  fb = 2  do fe_mul
  fo = 34  fa = 34  fb = 1  do fe_sub
  fo = 35  fa = 35  fb = 1  do fe_add
  fo = 36  fa = 35  fb = 35  do fe_mul
  fo = 36  fa = 36  fb = 35  do fe_mul
  fo = 37  fa = 36  fb = 36  do fe_mul
  fo = 37  fa = 37  fb = 35  do fe_mul
  fo = 38  fa = 34  fb = 37  do fe_mul
  fo = 38  fa = 38  eo = 928  do fe_pow
  fo = 38  fa = 38  fb = 36  do fe_mul
  fo = 38  fa = 38  fb = 34  do fe_mul
  fo = 39  fa = 38  fb = 38  do fe_mul
  fo = 39  fa = 39  fb = 35  do fe_mul
  gok = 1
  fa = 39  fb = 34  do fe_eq
  when feq == 0 {
    fo = 41  fa = 0  fb = 34  do fe_sub
    fa = 39  fb = 41  do fe_eq
    when feq == 0 { gok = 0 } else { fo = 38  fa = 38  fb = 4  do fe_mul }
  }
  when gok == 1 {
    fa = 38  fb = 0  do fe_eq
    when feq == 1 and sgn == 1 { gok = 0 }
  }
  when gok == 1 {
    fa = 38  do fe_parity
    when fpar != sgn { fo = 38  fa = 0  fb = 38  do fe_sub }
    fo = uo  fa = 38  do fe_copy
    fo = uo + 1  fa = 33  do fe_copy
    fo = uo + 2  fv = 1  do fe_set
    fo = uo + 3  fa = 38  fb = 33  do fe_mul
  }
}

act modL {  ; XL (64 signed values) -> BY[po .. po + 32), modulo L
  shares po
  walk li from 0 to 32 {
    l1 = 63 - li
    carry = 0
    walk lj from l1 - 32 to l1 - 12 {
      XL[lj] += carry - 16 * XL[l1] * LL[lj - (l1 - 32)]
      carry = (XL[lj] + 128) >>> 8
      XL[lj] -= carry * 256
    }
    XL[l1 - 12] += carry
    XL[l1] = 0
  }
  carry = 0
  walk lj from 0 to 32 {
    XL[lj] += carry - (XL[31] >>> 4) * LL[lj]
    carry = XL[lj] >>> 8
    XL[lj] = XL[lj] & 255
  }
  walk lj from 0 to 32 { XL[lj] -= carry * LL[lj] }
  walk lj from 0 to 32 {
    XL[lj + 1] += XL[lj] >>> 8
    BY[po + lj] = XL[lj] & 255
  }
}

act reduce64 {  ; BY[ho .. ho + 64) -> BY[po .. po + 32), modulo L
  shares ho
  walk lj from 0 to 64 { XL[lj] = BY[ho + lj] }
  do modL
}

act ed_init {
  shares eo fa fb fo fv go po
  make FE 64 * 16
  make TT 32
  make XL 72
  make LL 32
  LL[0] = 0xed  LL[1] = 0xd3  LL[2] = 0xf5  LL[3] = 0x5c  LL[4] = 0x1a  LL[5] = 0x63  LL[6] = 0x12  LL[7] = 0x58
  LL[8] = 0xd6  LL[9] = 0x9c  LL[10] = 0xf7  LL[11] = 0xa2  LL[12] = 0xde  LL[13] = 0xf9  LL[14] = 0xde  LL[15] = 0x14
  LL[31] = 0x10
  ; exponents: p - 2 (896), (p - 5) / 8 (928), (p - 1) / 4 (960)
  walk i from 0 to 32 { BY[896 + i] = 0xff  BY[928 + i] = 0xff  BY[960 + i] = 0xff }
  BY[896] = 0xeb  BY[927] = 0x7f
  BY[928] = 0xfd  BY[959] = 0x0f
  BY[960] = 0xfb  BY[991] = 0x1f
  do sha512_start
  fo = 0  fv = 0  do fe_set
  fo = 1  fv = 1  do fe_set
  fo = 42  fv = 121665  do fe_set
  fo = 42  fa = 0  fb = 42  do fe_sub
  fo = 43  fv = 121666  do fe_set
  fo = 43  fa = 43  do fe_inv
  fo = 2  fa = 42  fb = 43  do fe_mul               ; d = -121665/121666
  fo = 3  fa = 2  fb = 2  do fe_add
  fo = 42  fv = 2  do fe_set
  fo = 4  fa = 42  eo = 960  do fe_pow              ; 2^((p-1)/4)
  fo = 42  fv = 4  do fe_set
  fo = 43  fv = 5  do fe_set
  fo = 43  fa = 43  do fe_inv
  fo = 44  fa = 42  fb = 43  do fe_mul              ; the base point: y = 4/5 ...
  fa = 44  po = 352  do fe_pack
  go = 5  po = 352  do ge_unpack                    ; ... and x even
}

act ed_expand {  ; the seed's hash: the scalar a (BY[128..160)) and the prefix (BY[160..192))
  shares bo hn
  make HM 32
  walk i from 0 to 32 { HM[i] = BY[i] }
  hn = 32
  bo = 192
  do sha512
  walk i from 0 to 64 { BY[128 + i] = BY[192 + i] }
  BY[128] = BY[128] & 248
  BY[159] = (BY[159] & 127) | 64
}

act ed_public {
  shares gbase go gp po so
  do ed_expand
  go = 45  gbase = 5  so = 128  do ge_mul
  gp = 45  po = 32  do ge_pack
}

act ed_sign {
  shares bo gbase go gp hn ho mn po so
  do ed_expand
  make HM 32 + mn                                   ; r = H(prefix || m)
  walk i from 0 to 32 { HM[i] = BY[160 + i] }
  walk i from 0 to mn { HM[32 + i] = MM[i] }
  hn = 32 + mn
  bo = 192
  do sha512
  ho = 192  po = 256  do reduce64
  go = 45  gbase = 5  so = 256  do ge_mul
  gp = 45  po = 64  do ge_pack                       ; R
  make HM 64 + mn                                   ; k = H(R || A || m)
  walk i from 0 to 32 { HM[i] = BY[64 + i]  HM[32 + i] = BY[32 + i] }
  walk i from 0 to mn { HM[64 + i] = MM[i] }
  hn = 64 + mn
  bo = 192
  do sha512
  ho = 192  po = 288  do reduce64
  walk i from 0 to 72 { XL[i] = 0 }
  walk i from 0 to 32 { XL[i] = BY[256 + i] }
  walk zi from 0 to 32 { walk zj from 0 to 32 { XL[zi + zj] += BY[288 + zi] * BY[128 + zj] } }
  po = 96  do modL                                  ; S = r + k a (mod L)
}

act ed_verify {
  shares bo fa fb fo gbase go gok gp gq hn ho mn po so vok
  vok = 0
  go = 49  po = 32  do ge_unpack
  blw = 0
  walk vi from 0 to 32 {
    v2 = 31 - vi
    when BY[96 + v2] < LL[v2] { blw = 1  close }
    close when BY[96 + v2] > LL[v2]
  }
  when gok == 1 and blw == 1 {
    make HM 64 + mn
    walk i from 0 to 64 { HM[i] = BY[64 + i] }
    walk i from 0 to 32 { HM[32 + i] = BY[32 + i] }
    walk i from 0 to mn { HM[64 + i] = MM[i] }
    hn = 64 + mn
    bo = 192
    do sha512
    ho = 192  po = 288  do reduce64
    fo = 49  fa = 0  fb = 49  do fe_sub             ; -A
    fo = 52  fa = 0  fb = 52  do fe_sub
    go = 53  gbase = 5  so = 96  do ge_mul           ; S B
    go = 57  gbase = 49  so = 288  do ge_mul         ; k (-A)
    gp = 53  gq = 57  do ge_add
    gp = 53  po = 320  do ge_pack                    ; must be R
    vok = 1
    walk i from 0 to 32 { when BY[320 + i] != BY[64 + i] { vok = 0 } }
  }
}
