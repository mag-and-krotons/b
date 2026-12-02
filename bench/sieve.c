#include "common.h"
int main(int c, char **v) { uint64_t n = strtoull(v[1], 0, 10), count = 0, sum = 0; uint8_t *S = calloc(n + 1, 1);
  for (uint64_t i = 2; i < n + 1; i++) if (S[i] == 0) { count++; sum += i; for (uint64_t j = i * i; j <= n; j += i) S[j] = 1; }
  printf("%llu %llu\n", (unsigned long long)count, (unsigned long long)sum); return 0; }
