/*
 * camera.msm8916.so (32 bits, HAL1) do Galaxy On7.
 * - Com o driver da camera no kernel: entrega tudo a biblioteca original.
 * - Sem ele: oferece so a lanterna (LED do SM5703), para o botao padrao do Android.
 *   So o proprio servico de camera consegue abrir esta "camera"; apps recebem a
 *   recusa normal de camera indisponivel.
 */
typedef unsigned int u32; typedef unsigned short u16;
extern int open(const char *, int, ...); extern int close(int); extern int write(int, const void *, unsigned);
extern int access(const char *, int); extern u32 getuid(void);
extern void *dlopen(const char *, int); extern void *dlsym(void *, const char *);
extern void *memcpy(void *, const void *, unsigned); extern int strcmp(const char *, const char *);
extern int __android_log_print(int, const char *, const char *, ...);
#define LOG(...) __android_log_print(4, "On7Lanterna", __VA_ARGS__)
#define LED "/sys/class/camera/flash/rear_flash"
#define ORIGINAL "/vendor/lib/hw/camera.on7original.so"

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
struct ops { void *f[23]; };
struct disp { u32 tag, version; const void *module; u32 res[12]; int (*close)(void *); const struct ops *ops; void *priv; };
_Static_assert(__builtin_offsetof(struct modulo, num) == 128 && sizeof(struct modulo) == 176, "camera_module_t");
_Static_assert(__builtin_offsetof(struct disp, ops) == 64, "hw_device_t");

static const struct cb *aviso;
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

/* ordem igual a camera_device_ops_t de hardware/camera.h */
static int zero() { return 0; }
static int recusa() { return -38; /* ENOSYS */ }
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

/* o servico consulta com a identidade dele; app chega com a do app */
static int e_app(void) {
    void *(*self)(void) = 0; u32 (*uid)(void *) = 0;
    void *h = dlopen("libbinder.so", 2);
    if (h) { self = dlsym(h, "_ZN7android14IPCThreadState4selfEv"); uid = dlsym(h, "_ZNK7android14IPCThreadState13getCallingUidEv"); }
    if (!self || !uid) return 0;
    return uid(self()) != getuid();
}

static int num(void) { return 1; }
static int abre(const void *m, const char *id, void **d) {
    *d = 0;
    if (strcmp(id, "0")) return -22;
    if (e_app()) { LOG("app pediu a camera: sem driver no kernel, so a lanterna funciona"); return -19; }
    dispositivo.tag = ('H' << 24) | ('W' << 16) | ('D' << 8) | 'T';
    dispositivo.version = 0x100; dispositivo.module = m; dispositivo.close = (int (*)(void *))zero; dispositivo.ops = &OPS;
    *d = &dispositivo;
    return 0;
}
static int guarda_cb(const struct cb *c) { aviso = c; return 0; }
static int dados(int id, struct info *i) {
    if (id != 0) return -22;
    i->facing = 0; i->orientation = 90; i->device_version = 0x100; /* HAL1, o unico que a ROM aceita */
    i->meta = 0; i->cost = 100; i->conf = 0; i->nconf = 0;
    return 0;
}
static int lanterna(const char *id, _Bool liga) {
    if (strcmp(id, "0")) return -22;
    int fd = open(LED, 1 /* O_WRONLY */);
    if (fd < 0) { LOG("nao abriu o LED"); return -5; }
    int r = write(fd, liga ? "1" : "0", 1);
    close(fd);
    if (r != 1) { LOG("o LED recusou o comando"); return -5; }
    if (aviso && aviso->torch) aviso->torch(aviso, "0", liga ? 2 : 1);
    return 0;
}
static struct metodos met = { abre };
__attribute__((visibility("default"))) struct modulo HMI = {
    .tag = ('H' << 24) | ('W' << 16) | ('M' << 8) | 'T', .api = 0x204, .hal = 0x100, .id = "camera",
    .name = "On7 lanterna", .author = "on7", .methods = &met,
    .num = num, .info = dados, .set_cb = guarda_cb, .torch = lanterna,
};
__attribute__((constructor)) static void escolhe(void) {
    if (access("/dev/media0", 0) && access("/dev/media1", 0)) return; /* sem camera no kernel */
    void *h = dlopen(ORIGINAL, 2 /* RTLD_NOW */);
    struct modulo *o = h ? dlsym(h, "HMI") : 0;
    if (!o) { LOG("nao carregou a biblioteca original"); return; }
    memcpy(&HMI, o, sizeof HMI);
    LOG("driver da camera presente: usando a biblioteca original");
}
__attribute__((visibility("hidden"))) void __aeabi_unwind_cpp_pr0(void) {}
