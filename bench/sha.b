; sha: SHA-512 of a file (whole blocks read 8 bytes to a word), the same loop as sha.c
whole M u8
whole K5 u64
whole HH u64
whole WW u64
whole PADB u8
take M from arg 1
n = #M
make K5 80
make HH 8
make WW 80
K5[0] = 0x428a2f98d728ae22
K5[1] = 0x7137449123ef65cd
K5[2] = 0xb5c0fbcfec4d3b2f
K5[3] = 0xe9b5dba58189dbbc
K5[4] = 0x3956c25bf348b538
K5[5] = 0x59f111f1b605d019
K5[6] = 0x923f82a4af194f9b
K5[7] = 0xab1c5ed5da6d8118
K5[8] = 0xd807aa98a3030242
K5[9] = 0x12835b0145706fbe
K5[10] = 0x243185be4ee4b28c
K5[11] = 0x550c7dc3d5ffb4e2
K5[12] = 0x72be5d74f27b896f
K5[13] = 0x80deb1fe3b1696b1
K5[14] = 0x9bdc06a725c71235
K5[15] = 0xc19bf174cf692694
K5[16] = 0xe49b69c19ef14ad2
K5[17] = 0xefbe4786384f25e3
K5[18] = 0x0fc19dc68b8cd5b5
K5[19] = 0x240ca1cc77ac9c65
K5[20] = 0x2de92c6f592b0275
K5[21] = 0x4a7484aa6ea6e483
K5[22] = 0x5cb0a9dcbd41fbd4
K5[23] = 0x76f988da831153b5
K5[24] = 0x983e5152ee66dfab
K5[25] = 0xa831c66d2db43210
K5[26] = 0xb00327c898fb213f
K5[27] = 0xbf597fc7beef0ee4
K5[28] = 0xc6e00bf33da88fc2
K5[29] = 0xd5a79147930aa725
K5[30] = 0x06ca6351e003826f
K5[31] = 0x142929670a0e6e70
K5[32] = 0x27b70a8546d22ffc
K5[33] = 0x2e1b21385c26c926
K5[34] = 0x4d2c6dfc5ac42aed
K5[35] = 0x53380d139d95b3df
K5[36] = 0x650a73548baf63de
K5[37] = 0x766a0abb3c77b2a8
K5[38] = 0x81c2c92e47edaee6
K5[39] = 0x92722c851482353b
K5[40] = 0xa2bfe8a14cf10364
K5[41] = 0xa81a664bbc423001
K5[42] = 0xc24b8b70d0f89791
K5[43] = 0xc76c51a30654be30
K5[44] = 0xd192e819d6ef5218
K5[45] = 0xd69906245565a910
K5[46] = 0xf40e35855771202a
K5[47] = 0x106aa07032bbd1b8
K5[48] = 0x19a4c116b8d2d0c8
K5[49] = 0x1e376c085141ab53
K5[50] = 0x2748774cdf8eeb99
K5[51] = 0x34b0bcb5e19b48a8
K5[52] = 0x391c0cb3c5c95a63
K5[53] = 0x4ed8aa4ae3418acb
K5[54] = 0x5b9cca4f7763e373
K5[55] = 0x682e6ff3d6b2b8a3
K5[56] = 0x748f82ee5defb2fc
K5[57] = 0x78a5636f43172f60
K5[58] = 0x84c87814a1f0ab72
K5[59] = 0x8cc702081a6439ec
K5[60] = 0x90befffa23631e28
K5[61] = 0xa4506cebde82bde9
K5[62] = 0xbef9a3f7b2c67915
K5[63] = 0xc67178f2e372532b
K5[64] = 0xca273eceea26619c
K5[65] = 0xd186b8c721c0c207
K5[66] = 0xeada7dd6cde0eb1e
K5[67] = 0xf57d4f7fee6ed178
K5[68] = 0x06f067aa72176fba
K5[69] = 0x0a637dc5a2c898a6
K5[70] = 0x113f9804bef90dae
K5[71] = 0x1b710b35131c471b
K5[72] = 0x28db77f523047d84
K5[73] = 0x32caab7b40c72493
K5[74] = 0x3c9ebe0a15c9bebc
K5[75] = 0x431d67c49c100d4c
K5[76] = 0x4cc5d4becb3e42b6
K5[77] = 0x597f299cfc657e2a
K5[78] = 0x5fcb6fab3ad6faec
K5[79] = 0x6c44198c4a475817
HH[0] = 0x6a09e667f3bcc908
HH[1] = 0xbb67ae8584caa73b
HH[2] = 0x3c6ef372fe94f82b
HH[3] = 0xa54ff53a5f1d36f1
HH[4] = 0x510e527fade682d1
HH[5] = 0x9b05688c2b3e6c1f
HH[6] = 0x1f83d9abfb41bd6b
HH[7] = 0x5be0cd19137e2179
nb = (n + 17 + 127) / 128
make PADB nb * 128
walk i from 0 to n { PADB[i] = M[i] }
PADB[n] = 128
walk j from 0 to 8 { PADB[nb * 128 - 1 - j] = (n * 8) >> (8 * j) }
walk bi from 0 to nb {
  o = 128 * bi
  walk wi from 0 to 16 {
    q = o + 8 * wi
    WW[wi] = (PADB[q] << 56) | (PADB[q + 1] << 48) | (PADB[q + 2] << 40) | (PADB[q + 3] << 32) | (PADB[q + 4] << 24) | (PADB[q + 5] << 16) | (PADB[q + 6] << 8) | PADB[q + 7]
  }
  walk wi from 16 to 80 {
    x = WW[wi - 15]
    y = WW[wi - 2]
    WW[wi] = WW[wi - 16] + (((x >> 1) | (x << 63)) ^ ((x >> 8) | (x << 56)) ^ (x >> 7)) + WW[wi - 7] + (((y >> 19) | (y << 45)) ^ ((y >> 61) | (y << 3)) ^ (y >> 6))
  }
  a = HH[0]  b = HH[1]  c = HH[2]  d = HH[3]  e = HH[4]  f = HH[5]  g = HH[6]  h = HH[7]
  walk wi from 0 to 80 {
    t1 = h + (((e >> 14) | (e << 50)) ^ ((e >> 18) | (e << 46)) ^ ((e >> 41) | (e << 23))) + ((e & f) ^ (~e & g)) + K5[wi] + WW[wi]
    t2 = (((a >> 28) | (a << 36)) ^ ((a >> 34) | (a << 30)) ^ ((a >> 39) | (a << 25))) + ((a & b) ^ (a & c) ^ (b & c))
    h = g  g = f  f = e  e = d + t1  d = c  c = b  b = a  a = t1 + t2
  }
  HH[0] += a  HH[1] += b  HH[2] += c  HH[3] += d  HH[4] += e  HH[5] += f  HH[6] += g  HH[7] += h
}
walk i from 0 to 8 { say hex HH[i] 16 }
say "\n"
