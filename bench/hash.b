; hash: N keys (xorshift) into a table of 2^24 slots by open addressing, then each looked up again
use "common.b"
whole K u64
whole V u64
an = 1  do argnum  n = av
make K 16777216
make V 16777216
x = 88172645463325252
walk i from 0 to n {
  x = x ^ (x << 13)  x = x ^ (x >> 7)  x = x ^ (x << 17)
  h = (x * 0x9e3779b97f4a7c15) >> 40
  walk {
    when K[h] == 0 { K[h] = x  close }
    close when K[h] == x
    h = (h + 1) & 16777215
  }
  V[h] += i
}
x = 88172645463325252
ck = 0
walk i from 0 to n {
  x = x ^ (x << 13)  x = x ^ (x >> 7)  x = x ^ (x << 17)
  h = (x * 0x9e3779b97f4a7c15) >> 40
  walk { close when K[h] == x  h = (h + 1) & 16777215 }
  ck = ck * 31 + V[h]
}
say ck, "\n"
