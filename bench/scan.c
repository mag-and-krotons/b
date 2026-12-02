#include "common.h"
int main(int argc, char **v) { uint64_t n; uint8_t *M = slurp(v[1], &n); uint64_t lines = 0, words = 0, inw = 0, h = 1469598103934665603ULL;
  for (uint64_t i = 0; i < n; i++) { uint64_t c = M[i]; h = (h ^ c) * 1099511628211ULL; if (c == 10) lines++;
    if (c == 32 || c == 10 || c == 9) inw = 0; else if (inw == 0) { words++; inw = 1; } }
  printf("%llu %llu %016llx\n", (unsigned long long)lines, (unsigned long long)words, (unsigned long long)h); return 0; }
