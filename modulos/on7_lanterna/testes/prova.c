/* testa a biblioteca fora do mediaserver, com a mesma identidade dele: prova <biblioteca> [sem-luz] */
typedef unsigned int u32;
extern int printf(const char *, ...); extern void exit(int); extern int usleep(u32); extern int clock_gettime(int, void *);
extern void *dlopen(const char *, int); extern void *dlsym(void *, const char *); extern const char *dlerror(void);
extern int setgroups(u32, const u32 *); extern int setgid(u32); extern int setuid(u32); extern char *strstr(const char *, const char *);
extern int setvbuf(void *, char *, int, u32);
struct cb { void (*disp)(const struct cb *, int, int); void (*torch)(const struct cb *, const char *, int); };
struct info { int facing, orientation; u32 v; const void *meta; int cost; char **conf; u32 n; };
struct modulo { u32 tag, api; const char *id, *name, *author; struct { int (*open)(const void *, const char *, void **); } *methods; void *dso; u32 res[25];
    int (*num)(void); int (*info)(int, struct info *); int (*set_cb)(const struct cb *); void *vtag, *legacy; int (*torch)(const char *, _Bool); };
struct disp { u32 tag, version; const void *module; u32 res[12]; int (*close)(void *); void **ops; };
static int ms(void) { int t[2]; clock_gettime(1, t); return t[0] * 1000 + t[1] / 1000000; }
static void tocha(const struct cb *c, const char *id, int s) { static const char *n[] = { "indisponível", "apagada", "acesa" }; printf("      aviso: lanterna %s %s\n", id, n[s]); }
static const struct cb cb = { 0, tocha };
static int luz = 1;
static void camera(struct modulo *m, const char *id) {
    struct disp *d = 0; int t = ms(), r = m->methods->open(m, id, (void **)&d);
    printf("abrir câmera %s: %d em %d ms\n", id, r, ms() - t);
    if (r) return;
    const char *p = ((const char *(*)(void *))d->ops[18])(d), *f = p ? strstr(p, "flash-mode-values=") : 0, *s = p ? strstr(p, "picture-size=") : 0, *l = p ? strstr(p, "focal-length=") : 0;
    printf("      %.35s | %.22s | %.17s\n", f ? f : "sem flash", s ? s : "?", l ? l : "sem lente");
    if (id[0] == '0' && luz) printf("      lanterna com a câmera aberta: %d (esperado -16)\n", m->torch("0", 1));
    printf("      fechar: %d\n", d->close(d));
}
static int prova(int c, char **v) {
    static const u32 g[] = { 1006, 1026, 1031, 3001, 3002, 3003, 3007 };
    if (setgroups(7, g) || setgid(1013) || setuid(1013)) printf("não troquei de identidade\n");
    void *h = dlopen(v[1], 2); struct modulo *m = h ? dlsym(h, "HMI") : 0;
    if (!m) { printf("não carregou: %s\n", dlerror()); return 1; }
    printf("api %x | câmeras %d\n", m->api & 0xffff, m->num());
    for (int i = 0; i < 2; i++) { struct info n = { 0 }; int r = m->info(i, &n); printf("info %d: %d lado %d ângulo %d versão %x custo %d\n", i, r, n.facing, n.orientation, n.v, n.cost); }
    m->set_cb(&cb);
    if (c > 2) luz = 0;
    camera(m, "0"); camera(m, "1");
    if (!luz) return 0;
    int t = ms(), r = m->torch("0", 1); printf("acender: %d em %d ms\n", r, ms() - t); usleep(700000);
    printf("abrir a câmera com a lanterna acesa (deve apagar antes):\n"); camera(m, "0");
    printf("acender: %d\n", m->torch("0", 1)); usleep(500000); printf("apagar: %d\n", m->torch("0", 0));
    printf("lanterna na frontal: %d (esperado -38) | câmera inexistente: %d\n", m->torch("1", 1), m->torch("7", 1));
    struct disp *d; printf("abrir câmera 7: %d\n", m->methods->open(m, "7", (void **)&d));
    return 0;
}
typedef void (*fn)(void); static fn vazio[] = { (fn)-1, 0 };
struct est { fn *a, *b, *c; }; extern void __libc_init(void *, fn, int (*)(int, char **), const struct est *);
__attribute__((used)) static void inicia(void *p) { static const struct est e = { vazio, vazio, vazio }; __libc_init(p, 0, prova, &e); }
__asm__(".globl _start\n.type _start,%function\n.arm\n_start: mov r0, sp\n bl inicia\n");
void __aeabi_unwind_cpp_pr0(void) {}
