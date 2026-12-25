import android.app.ActivityThread; import android.graphics.SurfaceTexture; import android.hardware.Camera; import android.opengl.*; import android.os.*;
import java.util.concurrent.*;
/** Pede uma foto como outro app pediria e joga a imagem fora: FotoTeste <câmera> <LxA da foto> <LxA do preview> <zsl: on|off|-> [ms de preview] [repete] [parâmetro=valor]... */
public class FotoTeste {
    static final long T0 = SystemClock.uptimeMillis(); static volatile int quadros;
    static void diz(String s) { System.out.printf("%6d ms  %s%n", SystemClock.uptimeMillis() - T0, s); }
    static int[] tam(String s) { String[] p = s.split("x"); return new int[] { Integer.parseInt(p[0]), Integer.parseInt(p[1]) }; }
    /** pede uma foto, espera até 5 s e confere se o JPEG veio inteiro, sem guardar nada */
    static boolean foto(Camera c) throws Exception {
        final CountDownLatch veio = new CountDownLatch(1); final boolean[] ok = new boolean[1]; diz("botão da foto");
        c.takePicture(null, null, new Camera.PictureCallback() { public void onPictureTaken(byte[] b, Camera k) {
            ok[0] = b != null && b.length > 1000 && (b[0] & 255) == 0xff && (b[1] & 255) == 0xd8 && (b[b.length - 1] & 255) == 0xd9; String s = "";
            for (int i = 2; b != null && i + 9 < b.length && (b[i] & 255) == 0xff; i += 2 + ((b[i + 2] & 255) << 8 | b[i + 3] & 255)) { int m = b[i + 1] & 255; if (m >= 0xc0 && m <= 0xc2) { s = ((b[i + 7] & 255) << 8 | b[i + 8] & 255) + "x" + ((b[i + 5] & 255) << 8 | b[i + 6] & 255); break; } }
            diz("foto recebida: " + (b == null ? 0 : b.length) + " bytes, " + s + (ok[0] ? ", inteira" : ", INCOMPLETA")); veio.countDown(); } });
        if (!veio.await(5, TimeUnit.SECONDS)) diz("A FOTO NÃO CHEGOU em 5 s");
        return ok[0];
    }
    public static void main(final String[] a) throws Exception {
        Looper.prepareMainLooper(); ActivityThread.systemMain();
        final Camera[] c = new Camera[1]; final SurfaceTexture[] st = new SurfaceTexture[1];
        final CountDownLatch pronta = new CountDownLatch(1); final int[] f = tam(a[1]), v = tam(a[2]); final Throwable[] erro = new Throwable[1];
        Thread t = new Thread("camera") { public void run() { try {        // quem abre a câmera precisa de uma fila de avisos própria
            Looper.prepare();
            EGLDisplay d = EGL14.eglGetDisplay(0); EGL14.eglInitialize(d, new int[2], 0, new int[2], 1); EGLConfig[] g = new EGLConfig[1];
            EGL14.eglChooseConfig(d, new int[] { 0x3040, 4, 0x3033, 1, 0x3038 }, 0, g, 0, 1, new int[1], 0);
            EGLContext x = EGL14.eglCreateContext(d, g[0], EGL14.EGL_NO_CONTEXT, new int[] { 0x3098, 2, 0x3038 }, 0);
            EGLSurface e = EGL14.eglCreatePbufferSurface(d, g[0], new int[] { 0x3057, 16, 0x3056, 16, 0x3038 }, 0); EGL14.eglMakeCurrent(d, e, e, x);
            int[] n = new int[1]; GLES20.glGenTextures(1, n, 0); GLES20.glBindTexture(0x8D65, n[0]); st[0] = new SurfaceTexture(n[0]);
            st[0].setOnFrameAvailableListener(new SurfaceTexture.OnFrameAvailableListener() { public void onFrameAvailable(SurfaceTexture s) { s.updateTexImage(); quadros++; } });
            c[0] = Camera.open(Integer.parseInt(a[0])); diz("câmera aberta");
            c[0].setErrorCallback(new Camera.ErrorCallback() { public void onError(int q, Camera k) { diz("AVISO DE ERRO da câmera: " + q); } });
            Camera.Parameters p = c[0].getParameters(); p.setPreviewSize(v[0], v[1]); p.setPictureSize(f[0], f[1]); if (!a[3].equals("-")) p.set("zsl", a[3]);
            for (String s : a) if (s.indexOf('=') > 0) p.set(s.substring(0, s.indexOf('=')), s.substring(s.indexOf('=') + 1));
            try { p.setFocusMode("continuous-picture"); c[0].setParameters(p); } catch (RuntimeException r) { p.setFocusMode("fixed"); c[0].setParameters(p); }
            c[0].enableShutterSound(false); c[0].setPreviewTexture(st[0]); c[0].startPreview(); { Camera.Parameters r = c[0].getParameters(); diz("preview ligado, zsl=" + r.get("zsl") + ", fps " + r.get("preview-fps-range") + " de " + r.get("preview-fps-range-values")); }
        } catch (Throwable r) { erro[0] = r; } pronta.countDown(); if (erro[0] == null) Looper.loop(); } };
        t.setDaemon(true); t.start(); pronta.await(12, TimeUnit.SECONDS);
        if (erro[0] != null) { diz("FALHOU ao abrir: " + erro[0]); System.exit(2); }
        int espera = 1500; boolean repete = false; for (int i = 4; i < a.length; i++) { if (a[i].matches("[0-9]+")) espera = Integer.parseInt(a[i]); if (a[i].equals("repete")) repete = true; }
        Thread.sleep(500); int q = quadros; Thread.sleep(espera - 500); q = quadros - q; diz("preview a " + q * 1000 / (espera - 500) + " quadros por segundo");
        boolean ok = foto(c[0]);
        if (!ok && repete) {                                        // vê se a câmera se recupera sem ser fechada
            c[0].stopPreview(); c[0].startPreview(); Thread.sleep(1000); diz("de novo, sem fechar a câmera"); System.out.println(foto(c[0]) ? "SEGUNDA TENTATIVA: funcionou" : "SEGUNDA TENTATIVA: falhou"); }
        if (ok) { q = quadros; c[0].startPreview(); Thread.sleep(700); diz("preview de volta: " + (quadros - q) + " quadros"); }
        c[0].release(); diz("câmera fechada"); System.out.println(ok ? "RESULTADO: funcionou" : "RESULTADO: falhou"); System.out.flush(); Runtime.getRuntime().halt(ok ? 0 : 1);
    }
}
