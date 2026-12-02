#include "common.h"
int main(int c, char **v) { uint64_t n = strtoull(v[1], 0, 10), x = 88172645463325252ULL;
  uint32_t *MA = calloc(n * n, 4), *MB = calloc(n * n, 4), *MC = calloc(n * n, 4);
  for (uint64_t i = 0; i < n * n; i++) { x ^= x << 13; x ^= x >> 7; x ^= x << 17; MA[i] = (uint32_t)x; MB[i] = (uint32_t)(x >> 32); }
  for (uint64_t i = 0; i < n; i++) for (uint64_t k = 0; k < n; k++) { uint32_t a = MA[i * n + k]; for (uint64_t j = 0; j < n; j++) MC[i * n + j] += a * MB[k * n + j]; }
  uint64_t ck = 0; for (uint64_t i = 0; i < n * n; i++) ck += MC[i];
  printf("%llu\n", (unsigned long long)ck); return 0; }
