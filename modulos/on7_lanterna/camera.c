/*
 * camera.msm8916.so (32 bits, HAL1) do Galaxy On7.
 *
 * Com o driver da câmera no kernel, repassa tudo à biblioteca original, com três diferenças:
 * - a lanterna acende o LED (SM5703) direto. A original liga o sensor e o processador de
 *   imagem inteiros só para isso: demora 3 s e gasta bateria enquanto a luz fica acesa;
 * - se a câmera se recusa a abrir, reinicia o serviço dela (qcamerasvr) e tenta de novo. Ao
 *   ligar o celular, esse serviço espera no máximo 500 ms pelo arquivo de cada sensor em /dev;
 *   se o Android demora mais, o sensor fica de fora até o serviço ser reiniciado. Às vezes ela
 *   abre "cega", sem erro e sem os dados da lente e do flash: também conta como falha;
 * - oferece o ZSL ligado. Com ele desligado, que é o padrão da ROM e o que os apps em geral deixam,
 *   a foto da câmera traseira nunca chega ao app se o sensor está a 30 quadros por segundo (cena clara).
 *
 * Sem o driver, oferece só a lanterna: apps recebem a recusa normal de câmera indisponível.
 */
typedef unsigned int u32; typedef unsigned short u16;
extern int open(const char *, int, ...); extern int close(int); extern int write(int, const void *, unsigned);
extern int read(int, void *, unsigned); extern int __system_property_get(const char *, char *);
extern int access(const char *, int); extern u32 getuid(void); extern int usleep(u32);
extern int clock_gettime(int, void *); extern int __system_property_set(const char *, const char *);
extern void *dlopen(const char *, int); extern void *dlsym(void *, const char *);
extern int strcmp(const char *, const char *); extern char *strstr(const char *, const char *);
extern int __android_log_print(int, const char *, const char *, ...);
#define LOG(...) __android_log_print(4, "On7Camera", __VA_ARGS__)
#ifndef LED
#define LED "/sys/class/camera/flash/rear_flash"
#endif
#ifndef ORIGINAL
#define ORIGINAL "/vendor/lib/hw/camera.on7original.so"
#endif
enum { INDISPONIVEL, APAGADA, ACESA };              /* torch_mode_status_t */
enum { EBUSY_ = -16, ENODEV_ = -19, EINVAL_ = -22, ENOSYS_ = -38, EUSERS_ = -87, EIO_ = -5, CEGA_ = -61 };

struct cb { void (*disp)(const struct cb *, int, int); void (*torch)(const struct cb *, const char *, int); };
struct metodos { int (*open)(const void *, const char *, void **); };
struct info { int facing, orientation; u32 device_version; const void *meta; int cost; char **conf; u32 nconf; };
struct modulo {
    u32 tag; u16 api, hal; const char *id, *name, *author; struct metodos *methods; void *dso; u32 res[25];
    int (*num)(void); int (*info)(int, struct info *); int (*set_cb)(const struct cb *);
    void (*vtag)(void *); int (*legacy)(const void *, const char *, u32, void **);
    int (*torch)(const char *, _Bool); int (*init)(void); int (*phys)(int, void **); int (*comb)(int, const void *);
    void (*dev_state)(unsigned long long); void *r[2];
};
struct ops { void *f[23]; };                         /* ordem de camera_device_ops_t */
enum { LE_PARAMS = 18 };
struct disp { u32 tag, version; const void *module; u32 res[12]; int (*close)(void *); const struct ops *ops; void *priv; };
_Static_assert(__builtin_offsetof(struct modulo, num) == 128 && sizeof(struct modulo) == 176, "camera_module_t");
_Static_assert(__builtin_offsetof(struct disp, ops) == 64, "hw_device_t");

static const struct cb *aviso;
static struct modulo *orig;                          /* biblioteca original; nulo sem o driver */
static struct { void *d; int (*fecha)(void *); const struct ops *ops; } aberta[2];
static int acesa;

static void avisa(int estado) { if (aviso && aviso->torch) aviso->torch(aviso, "0", estado); }
static int led(const char *v) {
    int fd = open(LED, 1 /* O_WRONLY */);
    if (fd < 0) { LOG("não abriu o LED"); return EIO_; }
    int r = write(fd, v, 1);
    close(fd);
    if (r != 1) { LOG("o LED recusou o comando"); return EIO_; }
    acesa = v[0] == '1';
    return 0;
}

/* ---- câmera falsa: só informa que existe lanterna ---- */
static const char PARAMS[] =
    "preview-size=1280x720;preview-size-values=1280x720,640x480,320x240;preview-format=yuv420sp;"
    "preview-format-values=yuv420sp,yuv420p;preview-frame-rate=30;preview-frame-rate-values=15,30;"
    "preview-fps-range=15000,30000;preview-fps-range-values=(15000,30000);video-size=1280x720;"
    "video-size-values=1280x720,640x480;video-frame-format=yuv420sp;picture-size=1280x720;"
    "picture-size-values=1280x720,640x480;picture-format=jpeg;picture-format-values=jpeg;jpeg-quality=90;"
    "jpeg-thumbnail-width=160;jpeg-thumbnail-height=120;jpeg-thumbnail-quality=90;"
    "jpeg-thumbnail-size-values=160x120,0x0;antibanding=auto;antibanding-values=off,50hz,60hz,auto;"
    "exposure-compensation=0;max-exposure-compensation=12;min-exposure-compensation=-12;"
    "exposure-compensation-step=0.166667;focus-mode=infinity;focus-mode-values=infinity;"
    "focus-distances=0.10,1.20,Infinity;whitebalance=auto;whitebalance-values=auto;effect=none;"
    "effect-values=none;scene-mode=auto;scene-mode-values=auto;flash-mode=off;flash-mode-values=off,torch;"
    "focal-length=3.7;horizontal-view-angle=60.0;vertical-view-angle=45.0;zoom-supported=false;zoom=0;"
    "max-zoom=0;zoom-ratios=100;max-num-focus-areas=0;max-num-metering-areas=0;"
    "max-num-detected-faces-hw=0;max-num-detected-faces-sw=0;recording-hint=false";
/* ordem igual à de camera_device_ops_t, em hardware/camera.h */
static int zero() { return 0; }
static int recusa() { return ENOSYS_; }
static const char *le_params(void *d) { return PARAMS; }
static const struct ops OPS = { {
    zero, zero, zero, zero, zero,      /* window, callbacks, enable, disable, enabled */
    recusa, zero, zero, zero,          /* start_preview, stop_preview, preview_enabled, metadata */
    recusa, zero, zero, zero,          /* start_recording, stop, enabled, release_frame */
    recusa, zero, recusa, zero,        /* auto_focus, cancel, take_picture, cancel */
    zero, le_params, zero,             /* set_parameters, get_parameters, put_parameters */
    zero, zero, zero,                  /* send_command, release, dump */
} };
static struct disp dispositivo;
static int falsa(const void *m, void **d) {
    dispositivo.tag = ('H' << 24) | ('W' << 16) | ('D' << 8) | 'T';
    dispositivo.version = 0x100; dispositivo.module = m; dispositivo.close = (int (*)(void *))zero; dispositivo.ops = &OPS;
    *d = &dispositivo;
    return 0;
}
/* o serviço consulta com a identidade dele; app chega com a do app */
static int e_app(void) {
    void *(*self)(void) = 0; u32 (*uid)(void *) = 0;
    void *h = dlopen("libbinder.so", 2);
    if (h) { self = dlsym(h, "_ZN7android14IPCThreadState4selfEv"); uid = dlsym(h, "_ZNK7android14IPCThreadState13getCallingUidEv"); }
    if (!self || !uid) return 0;
    return uid(self()) != getuid();
}

/* ---- câmera de verdade ---- */
/* O app recebe "zsl=on", muda o que quiser e devolve tudo em set_parameters. Quem não quer ZSL,
   como o app da câmera ao filmar, desliga por conta própria e é respeitado. */
static char *liga_zsl(char *p) {
    char *z = p;
    if (!p || strstr(p, "recording-hint=true")) return p;
    while ((z = strstr(z, "zsl=off")) && z != p && z[-1] != ';') z++;   /* a chave inteira, não o fim de outra */
    if (!z || (z[7] && z[7] != ';')) return p;
    for (z += 5, z[0] = 'n', z++; (z[0] = z[1]); z++);                  /* "off" vira "on" no mesmo espaço */
    return p;
}
static char *le_ajustes(void *d) {
    for (int i = 0; i < 2; i++) if (aberta[i].d == d) return liga_zsl(((char *(*)(void *))aberta[i].ops->f[LE_PARAMS])(d));
    return 0;
}
static int fecha(void *d) {
    for (int i = 0; i < 2; i++) {
        if (aberta[i].d != d) continue;
        int (*f)(void *) = aberta[i].fecha;
        ((struct disp *)d)->close = f;
        ((struct disp *)d)->ops = aberta[i].ops;     /* a original libera também esta tabela */
        int r = f(d);                                /* a original libera a memória de d */
        aberta[i].d = 0;
        if (i == 0) avisa(APAGADA);
        return r;
    }
    return EINVAL_;
}
/* Se o msm_sensor_init se atrasa, a distância focal vem zerada (a certa é 3.60 na traseira e 1.92 na
   frontal) e não há flash. Se é o msm_flash, só falta o flash, que a traseira sempre oferece ao abrir. */
static int cega(struct disp *x, int n) {
    char *p = ((char *(*)(void *))x->ops->f[LE_PARAMS])(x);
    int r = p && (strstr(p, "focal-length=0.00") || (n == 0 && !strstr(p, "flash-mode-values=")));
    if (p && x->ops->f[LE_PARAMS + 1]) ((void (*)(void *, char *))x->ops->f[LE_PARAMS + 1])(x, p);   /* devolve o texto */
    return r;
}
static int tenta(const char *id, void **d) {
    *d = 0;
    int r = orig->methods->open(orig, id, d);
    struct disp *x = *d;
    if (r || !x || !cega(x, id[0] - '0')) return r;
    LOG("câmera %s abriu sem a lente ou o flash", id);
    x->close(x);
    *d = 0;
    return CEGA_;
}
/* A biblioteca original guarda os dados errados até o processo acabar: depois de reiniciar o serviço da câmera,
   reinicia também o mediaserver, onde esta biblioteca roda. No máximo duas vezes por partida do celular. */
static int religa(void) {
    static char v[92], nome[32];                     /* estáticos: já nascem zerados */
    int fd = open("/proc/self/cmdline", 0), n = fd < 0 ? 0 : read(fd, nome, sizeof nome - 1);
    if (fd >= 0) close(fd);
    __system_property_get("debug.on7.cega", v);
    if (n < 1 || !strstr(nome, "mediaserver") || v[0] >= '2') return CEGA_;
    v[0] = v[0] == '1' ? '2' : '1'; v[1] = 0;
    __system_property_set("debug.on7.cega", v);      /* para conferir depois: quantas vezes precisou */
    __system_property_set("ctl.restart", "qcamerasvr");
    usleep(3000000);
    __system_property_set("ctl.restart", "media");
    usleep(5000000);                                 /* o init encerra este processo aqui */
    return CEGA_;
}
static int conserta(const char *id, void **d, int r) {
    static int ultimo = -1000, vezes;
    int t[2] = { 0, 0 };
    clock_gettime(1 /* CLOCK_MONOTONIC */, t);
    /* ocupada não é defeito; e com outra câmera em uso, reiniciar o serviço a derrubaria */
    if (r == EBUSY_ || r == EUSERS_ || aberta[0].d || aberta[1].d || t[0] - ultimo < 20) return r;
    ultimo = t[0];
    LOG("câmera %s não abriu direito (%d): reiniciando o qcamerasvr", id, r);
    if (r == CEGA_) return religa();
    __system_property_set("ctl.restart", "qcamerasvr");
    for (int i = 0; i < 10 && r && r != CEGA_; i++) {
        usleep(i ? 400000 : 900000);
        r = tenta(id, d);
    }
    LOG(r ? "câmera %s continua sem abrir (%d)" : "câmera %s abriu depois do conserto (%d)", id, r);
    /* para conferir depois: getprop debug.on7.camera */
    vezes++;
    char v[] = "00 ok"; v[0] += vezes / 10 % 10; v[1] += vezes % 10;
    if (r) { v[3] = 'n'; v[4] = 'o'; }
    __system_property_set("debug.on7.camera", v);
    return r == CEGA_ ? religa() : r;
}
static int abre(const void *m, const char *id, void **d) {
    static int primeira = 1;
    int n = id[0] - '0', p;
    *d = 0;
    if (n < 0 || n > 1 || id[1]) return EINVAL_;
    if (!orig) {
        if (n) return EINVAL_;
        if (e_app()) { LOG("app pediu a câmera: sem driver no kernel, só a lanterna funciona"); return ENODEV_; }
        return falsa(m, d);
    }
    if (n == 0) { if (acesa) led("0"); avisa(INDISPONIVEL); }
    int r = tenta(id, d);
    if (r) r = conserta(id, d, r);
    p = primeira && n == 0;
    if (p) primeira = 0;
    if (r == CEGA_ && !p) r = orig->methods->open(orig, id, d);        /* sem conserto: entrega como está, igual à versão 3 */
    if (!r && !*d) r = ENODEV_;
    if (!r) {
        struct disp *x = *d;
        static struct ops minhas[2];
        aberta[n].fecha = x->close; aberta[n].ops = x->ops; aberta[n].d = x; x->close = fecha;
        minhas[n] = *x->ops; minhas[n].f[LE_PARAMS] = le_ajustes; x->ops = &minhas[n];
        return 0;
    }
    if (n == 0) avisa(APAGADA);
    /* a primeira abertura é a do Android perguntando se há flash, e ele guarda a resposta até
       reiniciar: não deixa uma falha da câmera desativar também a lanterna */
    if (p && !e_app()) return falsa(m, d);
    return r;
}

/* ---- tabela do módulo ---- */
static int num(void) { return orig ? orig->num() : 1; }
static int guarda_cb(const struct cb *c) { aviso = c; return 0; }
static int dados(int id, struct info *i) {
    if (orig) { int r = orig->info(id, i); if (r) return r; }
    else if (id != 0) return EINVAL_;
    else { i->facing = 0; i->orientation = 90; }
    i->device_version = 0x100;                       /* HAL1, o único que a ROM aceita */
    i->meta = 0; i->cost = 100; i->conf = 0; i->nconf = 0;
    return 0;
}
static int lanterna(const char *id, _Bool liga) {
    if (strcmp(id, "0")) return strcmp(id, "1") ? EINVAL_ : ENOSYS_;
    if (aberta[0].d) return EBUSY_;
    int r = led(liga ? "1" : "0");
    if (!r) avisa(liga ? ACESA : APAGADA);
    return r;
}
static struct metodos met = { abre };
__attribute__((visibility("default"))) struct modulo HMI = {
    .tag = ('H' << 24) | ('W' << 16) | ('M' << 8) | 'T', .api = 0x204, .hal = 0x100, .id = "camera",
    .name = "On7 câmera e lanterna", .author = "on7", .methods = &met,
    .num = num, .info = dados, .set_cb = guarda_cb, .torch = lanterna,
};
__attribute__((constructor)) static void escolhe(void) {
    if (access("/dev/media0", 0) && access("/dev/media1", 0)) return; /* sem câmera no kernel */
    void *h = dlopen(ORIGINAL, 2 /* RTLD_NOW */);
    orig = h ? dlsym(h, "HMI") : 0;
    if (!orig) LOG("não carregou a biblioteca original: só a lanterna funciona");
}
__attribute__((visibility("hidden"))) void __aeabi_unwind_cpp_pr0(void) {}
