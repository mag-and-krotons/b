/* basics: C as cb builds it, checked against what it must print (cb/tests/basics.expected) */
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
typedef struct { int peak; int k; } cond;
typedef struct { long a, b, c; char d; } big;
static int sq(int x) { return x * x; }
static int f(int x, cond c, long y, big g, cond d) { return x + c.peak * 10 + c.k * 100 + (int)y + (int)(g.a + g.b + g.c + g.d) + d.peak * 1000 + d.k * 10000; }
static int cmpi(const void *a, const void *b) { int x = *(const int *)a, y = *(const int *)b; return x < y ? -1 : x > y; }
int main(void) {
    printf("hello from C, built by B\n");
    int a = 7, b = -3; unsigned u = 4000000000u; long l = -5; unsigned long ul = 18446744073709551615ul;
    printf("%d %d %d %d %d\n", a + b, a * b, a / b, a % b, -a / 2);
    printf("%u %u %lu %ld %lu\n", u, u + 300000000u, ul, l * 3, ul / 7);
    printf("%x %X %08x %-5d| %5s| %.3s|%c\n", 255, 3054, 0xbeef, 42, "ab", "abcdef", 'Z');
    printf("%d %d %d\n", sq(9), 1 << 10, (-16) >> 2);
    char buf[32]; sprintf(buf, "%02x%02x", 10, 171); printf("%s %d\n", buf, (int)strlen(buf));
    int *p = malloc(10 * sizeof(int)); for (int i = 0; i < 10; i++) p[i] = i * i; long s = 0; for (int i = 0; i < 10; i++) s += p[i];
    printf("sum %ld, cmp %d %d\n", s, strcmp("abc", "abd") < 0, memcmp("xy", "xy", 2));
    unsigned char c = 250; c += 10; signed char sc = 127; sc++; short sh = -1; unsigned short us = sh;
    printf("%d %d %d %u\n", c, sc, sh, us);
    cond c1 = { 3, 4 }, d1 = { 5, 6 }; big g = { 1, 2, 3, 4 };
    printf("%d\n", f(1, c1, 7, g, d1));
    char ip[16] = "127.0.0.1"; char e[8] = ""; char full[4] = "abc";
    printf("%s|%s|%s|%d %d %d\n", ip, e, full, ip[9], ip[15], e[7]);
    int v[12] = { 5, -2, 9, 0, 7, -8, 3, 3, 12, -1, 6, 4 }; qsort(v, 12, sizeof v[0], cmpi);
    for (int i = 0; i < 12; i++) printf("%d%s", v[i], i < 11 ? " " : "\n");
    unsigned x = 0; sscanf("ff 42 word", "%x %u %s", &x, &u, buf); printf("%u %u %s\n", x, u, buf);
    return 3;
}
