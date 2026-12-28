/* Lê blocos de 4 KB com deslocamento de 64 bits, só leitura, direto do chip (O_DIRECT).
   leblocos <dispositivo> <bloco:quantos>...   manda os blocos para a saída; bloco ilegível sai como 0xEE e é avisado
   leblocos <dispositivo> varre <MB>           lê tudo em pedaços de 64 MB e mostra a velocidade de cada um */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
static char *b; static int fd; static long ruins;
static double agora(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec / 1e9; }
static void pega(long long s, int k) {                          /* k blocos a partir de s */
    if (pread(fd, b, k * 4096L, s * 4096LL) == k * 4096L) return;
    for (int i = 0; i < k; i++) if (pread(fd, b + i * 4096L, 4096, (s + i) * 4096LL) != 4096) {
        fprintf(stderr, "ILEGIVEL bloco %lld: %s\n", s + i, strerror(errno)); memset(b + i * 4096L, 0xEE, 4096); ruins++; }
}
int main(int c, char **v) {
    if (c < 3 || (fd = open(v[1], O_RDONLY | O_DIRECT)) < 0 || posix_memalign((void **)&b, 4096, 1 << 20)) { perror("leblocos"); return 2; }
    if (!strcmp(v[2], "varre")) {
        long mb = atol(v[3]); double t0 = agora();
        for (long p = 0; p < mb; p += 64) { double t = agora(); long n = mb - p < 64 ? mb - p : 64; for (long i = 0; i < n; i++) pega((p + i) * 256LL, 256); printf("%ld %.0f\n", p, n / (agora() - t)); fflush(stdout); }
        printf("total %ld MB em %.0f s, ilegiveis %ld\n", mb, agora() - t0, ruins); return 0;
    }
    for (int i = 2; i < c; i++) {
        long long s = 0, n = 0; if (sscanf(v[i], "%lld:%lld", &s, &n) != 2) return 2;
        while (n > 0) { int k = n > 256 ? 256 : n; pega(s, k); for (long o = 0, r; o < k * 4096L; o += r) if ((r = write(1, b + o, k * 4096L - o)) <= 0) return 3; s += k; n -= k; }
    }
    fprintf(stderr, "ilegiveis: %ld\n", ruins); return 0;
}
