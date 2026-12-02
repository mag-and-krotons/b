; quick: N numbers (xorshift) sorted by quicksort (Hoare), recursive; a checksum of the sorted order
use "common.b"
whole A u64
act qs {
  shares qhi qlo
  local lo hi p i j t
  lo = qlo
  hi = qhi
  when lo < hi {
    p = A[lo + (hi - lo) / 2]
    i = lo - 1
    j = hi + 1
    walk {
      walk { i += 1  close when A[i] >= p }
      walk { j -= 1  close when A[j] <= p }
      close when i >= j
      t = A[i]  A[i] = A[j]  A[j] = t
    }
    qlo = lo  qhi = j  do qs
    qlo = j + 1  qhi = hi  do qs
  }
}
an = 1  do argnum  n = av
make A n
x = 88172645463325252
walk i from 0 to n { x = x ^ (x << 13)  x = x ^ (x >> 7)  x = x ^ (x << 17)  A[i] = x }
qlo = 0  qhi = n - 1  do qs
ck = 0
bad = 0
walk i from 0 to n {
  ck = ck * 31 + A[i]
  when i > 0 and A[i - 1] > A[i] { bad += 1 }
}
say ck, " ", bad, "\n"
