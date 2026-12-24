/* solta da memória as páginas em cache de cada arquivo recebido, sem alterar o arquivo (para medir abertura a frio) */
#define _GNU_SOURCE
#include <fcntl.h>
#include <stdio.h>
#include <unistd.h>
int main(int c, char **v) {
    int n = 0;
    for (int i = 1; i < c; i++) {
        int fd = open(v[i], O_RDONLY | O_NOFOLLOW);
        if (fd < 0) continue;
        if (!posix_fadvise(fd, 0, 0, POSIX_FADV_DONTNEED)) n++;
        close(fd);
    }
    printf("%d arquivos\n", n);
    return 0;
}
