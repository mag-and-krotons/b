/* doubles: IEEE-754 arithmetic, conversions, constants and %f as cb builds them, checked against what they must print
   (cb/tests/doubles.expected): 200,000 x 4 operations hashed, and 300 lines of formats */
#include <stdio.h>
#include <string.h>
#include <stdint.h>
static uint64_t st = 88172645463325252ull;
static uint64_t rnd(void) { st ^= st << 13; st ^= st >> 7; st ^= st << 17; return st; }
static uint64_t bits(double d) { uint64_t u; memcpy(&u, &d, 8); return u; }
static double from(uint64_t u) { double d; memcpy(&d, &u, 8); return d; }
static double pick(void) {
    uint64_t r = rnd(), k = r % 8;
    if (k == 0) return (double)(int64_t)(rnd() % 2000001) - 1000000.0;          /* whole numbers */
    if (k == 1) return from(rnd() & 0x000fffffffffffffull);                  /* subnormals */
    if (k == 2) return from((rnd() & 0x800fffffffffffffull) | (uint64_t)(rnd() % 40 + 1004) << 52);   /* near 1 */
    if (k == 3) return (double)(rnd() % 1000) / 8.0;                          /* ties in %f */
    return from(rnd() & 0xffefffffffffffffull);                              /* anything finite */
}
int main(void) {
    uint64_t h = 1469598103934665603ull;
    for (int i = 0; i < 200000; i++) {
        double a = pick(), b = pick();
        double r[4] = { a + b, a - b, a * b, a / b };
        int c = (a < b) + 2 * (a == b) + 4 * (a > b) + 8 * (a <= b);
        for (int j = 0; j < 4; j++) h = (h ^ bits(r[j])) * 1099511628211ull;
        h = (h ^ (uint64_t)c) * 1099511628211ull;
        if (i < 40) printf("%016llx %016llx: %016llx %016llx %016llx %016llx %d\n", (unsigned long long)bits(a), (unsigned long long)bits(b),
                           (unsigned long long)bits(r[0]), (unsigned long long)bits(r[1]), (unsigned long long)bits(r[2]), (unsigned long long)bits(r[3]), c);
    }
    printf("hash of 200000 x 4 results and comparisons: %016llx\n", (unsigned long long)h);
    for (int i = 0; i < 300; i++) {
        double a = pick(); if (a > 1e15 || a < -1e15) a = a / 1e300;
        printf("%.2f %.3f %5.1f %.0f %f|", a, a, a, a, a);
        int64_t n = (int64_t)rnd(); uint64_t u = rnd() >> (rnd() % 64);
        printf("%016llx %016llx %lld %llu\n", (unsigned long long)bits((double)n), (unsigned long long)bits((double)u),
               (long long)(a / 1e3), (unsigned long long)(a < 0 ? -a : a));
    }
    double k[] = { 0.0, 100.0, 1e6, 1e-9, 8.0, 9.0, 0.1, 2.5e-308, 1.7976931348623157e308, 4.9e-324, 123456.789e-3 };
    for (int i = 0; i < 11; i++) printf("%016llx ", (unsigned long long)bits(k[i]));
    printf("\n%.3f %.2f %5.1f %.2f\n", 100.0 * 3.0 / 7.0, 8.0 * 1234.0 / 5678.0, 9.0 / 4.0, -0.004);
    return 0;
}
