#include "common.h"
static uint64_t *A;
static void qs(uint64_t lo, uint64_t hi) {
  if (lo < hi) { uint64_t p = A[lo + (hi - lo) / 2], i = lo - 1, j = hi + 1, t;
    for (;;) { do i++; while (A[i] < p); do j--; while (A[j] > p); if (i >= j) break; t = A[i]; A[i] = A[j]; A[j] = t; }
    qs(lo, j); qs(j + 1, hi); } }
int main(int c, char **v) { uint64_t n = strtoull(v[1], 0, 10), x = 88172645463325252ULL; A = malloc(n * 8);
  for (uint64_t i = 0; i < n; i++) { x ^= x << 13; x ^= x >> 7; x ^= x << 17; A[i] = x; }
  qs(0, n - 1); uint64_t ck = 0, bad = 0; for (uint64_t i = 0; i < n; i++) { ck = ck * 31 + A[i]; if (i > 0 && A[i - 1] > A[i]) bad++; }
  printf("%llu %llu\n", (unsigned long long)ck, (unsigned long long)bad); return 0; }
