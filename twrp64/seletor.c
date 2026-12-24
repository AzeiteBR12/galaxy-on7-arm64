/* Primeiro programa do ramdisk: Volume+ preso = TWRP (/t), senao Android (/a).
 * Qualquer erro cai no Android. */
#include <dirent.h>
#include <fcntl.h>
#include <linux/input.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mount.h>
#include <sys/stat.h>
#include <sys/sysmacros.h>
#include <unistd.h>

static void diz(const char *fmt, int v) {
    char b[128]; int n = snprintf(b, sizeof b, fmt, v);
    int fd = open("/kmsg", O_WRONLY);
    if (fd >= 0) { if (write(fd, b, n) < 0) {} close(fd); }
    if (write(1, b, n) < 0) {}
}

static int volume_mais(void) {
    int achou = 0, lidos = 0;
    mkdir("/sys", 0755);
    if (mount("sysfs", "/sys", "sysfs", 0, NULL)) return 0;
    for (int i = 0; i < 16; i++) {
        char p[64], d[32] = {0}; int ma, mi;
        snprintf(p, sizeof p, "/sys/class/input/event%d/dev", i);
        int fd = open(p, O_RDONLY);
        if (fd < 0) continue;
        int n = read(fd, d, sizeof d - 1); close(fd);
        if (n <= 0 || sscanf(d, "%d:%d", &ma, &mi) != 2) continue;
        unlink("/ev");
        if (mknod("/ev", S_IFCHR | 0600, makedev(ma, mi))) continue;
        fd = open("/ev", O_RDONLY | O_NONBLOCK);
        unlink("/ev");
        if (fd < 0) continue;
        unsigned char k[KEY_MAX / 8 + 1] = {0};
        usleep(50000);
        if (ioctl(fd, EVIOCGKEY(sizeof k), k) >= 0) {
            lidos++;
            if (k[KEY_VOLUMEUP / 8] & (1 << (KEY_VOLUMEUP % 8))) achou = 1;
        }
        close(fd);
    }
    umount("/sys");
    diz("on7-seletor: %d entradas lidas\n", lidos);
    return achou;
}

static void apaga(const char *p) {
    struct stat s;
    if (lstat(p, &s)) return;
    if (S_ISDIR(s.st_mode)) {
        DIR *d = opendir(p); struct dirent *e;
        while (d && (e = readdir(d))) {
            char q[1024];
            if (!strcmp(e->d_name, ".") || !strcmp(e->d_name, "..")) continue;
            snprintf(q, sizeof q, "%s/%s", p, e->d_name);
            apaga(q);
        }
        if (d) closedir(d);
        rmdir(p);
    } else unlink(p);
}

static int sobe(const char *dir) {
    static char nomes[256][256]; int n = 0;
    DIR *d = opendir(dir); struct dirent *e;
    if (!d) return -1;
    while ((e = readdir(d)) && n < 256) {
        if (!strcmp(e->d_name, ".") || !strcmp(e->d_name, "..")) continue;
        strcpy(nomes[n++], e->d_name);
    }
    closedir(d);
    for (int i = 0; i < n; i++) {
        char de[600], para[600];
        snprintf(de, sizeof de, "%s/%s", dir, nomes[i]);
        snprintf(para, sizeof para, "/%s", nomes[i]);
        apaga(para);
        if (rename(de, para)) diz("on7-seletor: falha movendo (%d)\n", i);
    }
    return rmdir(dir);
}

int main(int argc, char **argv) {
    (void)argc;
    mknod("/kmsg", S_IFCHR | 0600, makedev(1, 11));
    int twrp = volume_mais();
    diz("on7-seletor: twrp=%d\n", twrp);
    unlink("/kmsg");
    unlink("/init");
    apaga(twrp ? "/a" : "/t");
    sobe(twrp ? "/t" : "/a");
    argv[0] = "/init";
    execv("/init", argv);
    return 1;
}
