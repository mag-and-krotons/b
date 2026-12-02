; heap: N numbers (xorshift) sorted by heapsort; a checksum of the sorted order
use "common.b"
whole A u64
an = 1  do argnum  n = av
make A n
x = 88172645463325252
walk i from 0 to n { x = x ^ (x << 13)  x = x ^ (x >> 7)  x = x ^ (x << 17)  A[i] = x }
walk ii from 0 to n / 2 {
  r = n / 2 - 1 - ii
  walk {
    c = 2 * r + 1
    close when c >= n
    when c + 1 < n and A[c + 1] > A[c] { c += 1 }
    close when A[r] >= A[c]
    t = A[r]  A[r] = A[c]  A[c] = t
    r = c
  }
}
walk ii from 0 to n - 1 {
  m = n - 1 - ii
  t = A[0]  A[0] = A[m]  A[m] = t
  r = 0
  walk {
    c = 2 * r + 1
    close when c >= m
    when c + 1 < m and A[c + 1] > A[c] { c += 1 }
    close when A[r] >= A[c]
    t = A[r]  A[r] = A[c]  A[c] = t
    r = c
  }
}
ck = 0
bad = 0
walk i from 0 to n {
  ck = ck * 31 + A[i]
  when i > 0 and A[i - 1] > A[i] { bad += 1 }
}
say ck, " ", bad, "\n"
