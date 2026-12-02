#include "common.h"
int main(int c, char **v) { uint64_t n = strtoull(v[1], 0, 10); uint64_t *K = calloc(16777216, 8), *V = calloc(16777216, 8);
  uint64_t x = 88172645463325252ULL;
  for (uint64_t i = 0; i < n; i++) { x ^= x << 13; x ^= x >> 7; x ^= x << 17; uint64_t h = (x * 0x9e3779b97f4a7c15ULL) >> 40;
    for (;;) { if (K[h] == 0) { K[h] = x; break; } if (K[h] == x) break; h = (h + 1) & 16777215; } V[h] += i; }
  x = 88172645463325252ULL; uint64_t ck = 0;
  for (uint64_t i = 0; i < n; i++) { x ^= x << 13; x ^= x >> 7; x ^= x << 17; uint64_t h = (x * 0x9e3779b97f4a7c15ULL) >> 40;
    while (K[h] != x) h = (h + 1) & 16777215; ck = ck * 31 + V[h]; }
  printf("%llu\n", (unsigned long long)ck); return 0; }
