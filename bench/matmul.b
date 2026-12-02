; matmul: N x N matrices of 32-bit numbers (xorshift), multiplied (i, k, j); the sum of the product
use "common.b"
whole MA u32
whole MB u32
whole MC u32
an = 1  do argnum  n = av
make MA n * n
make MB n * n
make MC n * n
x = 88172645463325252
walk i from 0 to n * n { x = x ^ (x << 13)  x = x ^ (x >> 7)  x = x ^ (x << 17)  MA[i] = x  MB[i] = x >> 32 }
walk i from 0 to n {
  walk k from 0 to n {
    a = MA[i * n + k]
    walk j from 0 to n { MC[i * n + j] += a * MB[k * n + j] }
  }
}
ck = 0
walk i from 0 to n * n { ck += MC[i] }
say ck, "\n"
