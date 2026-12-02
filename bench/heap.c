#include "common.h"
int main(int c0, char **v) { uint64_t n = strtoull(v[1], 0, 10), *A = malloc(n * 8), x = 88172645463325252ULL, t;
  for (uint64_t i = 0; i < n; i++) { x ^= x << 13; x ^= x >> 7; x ^= x << 17; A[i] = x; }
  for (uint64_t ii = 0; ii < n / 2; ii++) { uint64_t r = n / 2 - 1 - ii;
    for (;;) { uint64_t c = 2 * r + 1; if (c >= n) break; if (c + 1 < n && A[c + 1] > A[c]) c++; if (A[r] >= A[c]) break; t = A[r]; A[r] = A[c]; A[c] = t; r = c; } }
  for (uint64_t ii = 0; ii < n - 1; ii++) { uint64_t m = n - 1 - ii; t = A[0]; A[0] = A[m]; A[m] = t; uint64_t r = 0;
    for (;;) { uint64_t c = 2 * r + 1; if (c >= m) break; if (c + 1 < m && A[c + 1] > A[c]) c++; if (A[r] >= A[c]) break; t = A[r]; A[r] = A[c]; A[c] = t; r = c; } }
  uint64_t ck = 0, bad = 0; for (uint64_t i = 0; i < n; i++) { ck = ck * 31 + A[i]; if (i > 0 && A[i - 1] > A[i]) bad++; }
  printf("%llu %llu\n", (unsigned long long)ck, (unsigned long long)bad); return 0; }
