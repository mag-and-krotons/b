#include "common.h"
static uint64_t fib(uint64_t k) { return k < 2 ? k : fib(k - 1) + fib(k - 2); }
int main(int c, char **v) { printf("%llu\n", (unsigned long long)fib(strtoull(v[1], 0, 10))); return 0; }
