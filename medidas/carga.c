/* imita outro app abrindo: toca páginas espalhadas de um arquivo grande, sempre a frio, até ser encerrado ou dar o tempo.
   carga <arquivo> <segundos> ; mostra quantas "aberturas" de 150 páginas completou e o tempo médio de cada uma */
#define _GNU_SOURCE
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>
static double agora(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec / 1e9; }
int main(int c, char **v) {
    if (c < 3) return 1;
    int fd = open(v[1], O_RDONLY); struct stat s; if (fd < 0 || fstat(fd, &s)) return 1;
    long n = s.st_size / 4096, un = 0; double fim = agora() + atof(v[2]), soma = 0; volatile unsigned char x = 0; unsigned sem = 7;
    while (agora() < fim) {
        unsigned char *p = mmap(0, s.st_size, PROT_READ, MAP_SHARED, fd, 0); if (p == MAP_FAILED) return 1;
        double t = agora();
        /* 15 regiões ao acaso, 10 páginas próximas em cada uma: parecido com código de app */
        for (int r = 0; r < 15; r++) { long b = rand_r(&sem) % (n - 64); for (int i = 0; i < 10; i++) x += p[(b + rand_r(&sem) % 64) * 4096]; }
        soma += agora() - t; un++;
        munmap(p, s.st_size); posix_fadvise(fd, 0, 0, POSIX_FADV_DONTNEED);
    }
    printf("carga: %ld rodadas, %.0f ms cada\n", un, un ? soma / un * 1000 : 0);
    return 0;
}
