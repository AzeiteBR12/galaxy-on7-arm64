/* Conversa com o driver do Wi-Fi (prima) pela mesma porta que o Android usa.
   Uso: radiocmd GETROAMTRIGGER            mostra o sinal em que o rádio começa a procurar outros roteadores
        radiocmd "SETROAMTRIGGER -90"      muda na hora, até o Wi-Fi ser desligado
   Compilado em 32 bits para servir tanto no kernel de 32 quanto no de 64 bits. */
#include <errno.h>
#include <net/if.h>
#include <stdio.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/socket.h>
#include <unistd.h>

#define COMANDO_PRIVADO (0x89F0 + 1)            /* SIOCDEVPRIVATE + 1 */
struct pedido { char *texto; int usado, total; }; /* android_wifi_priv_cmd, no driver */

int main(int c, char **v) {
    int s = socket(AF_INET, SOCK_DGRAM, 0), ruim = c < 2;
    if (ruim) fprintf(stderr, "uso: %s <comando>...\n", v[0]);
    for (int i = 1; i < c; i++) {
        char b[512] = { 0 };
        struct pedido p = { b, 0, sizeof b };
        struct ifreq r = { 0 };
        snprintf(b, sizeof b, "%s", v[i]);
        p.usado = strlen(b) + 1;
        strcpy(r.ifr_name, "wlan0");
        r.ifr_data = (void *)&p;
        if (ioctl(s, COMANDO_PRIVADO, &r) < 0) { printf("%s: ERRO, %s\n", v[i], strerror(errno)); ruim = 1; }
        else puts(strncmp(v[i], "GET", 3) ? "ok" : b);
    }
    close(s);
    return ruim;
}
