package br.on7.scrcpyrapido;

import android.media.MediaCodec;
import android.os.Process;
import android.system.Os;
import android.system.StructPollfd;
import android.view.MotionEvent;
import de.robv.android.xposed.IXposedHookLoadPackage;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.io.FileDescriptor;
import java.io.IOException;
import java.lang.reflect.Member;
import java.lang.reflect.Method;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.net.ServerSocket;
import java.net.Socket;

/**
 * Tira o atraso que crescia no scrcpy para Android (org.client.scrcpy 1.5.1).
 *
 * 1. O app entrega cada quadro à tela com hora zero. Para o Android isso quer dizer "mostre todos, um por vez": se dois
 *    quadros chegam juntos, forma-se uma fila que nunca mais se desfaz, porque o jogo e a tela correm os dois a 60 por
 *    segundo. Aqui cada quadro ganha uma hora marcada, a um quadro de distância do anterior, e a espera tem limite: quem
 *    passar dele toma o lugar do último da fila, que o próprio Android descarta.
 * 2. O vídeo passava por um ADB dentro do app, que só manda um pedaço por vez. Vai direto à porta do servidor no outro celular.
 * 3. O app dormia 5 ms sempre que não havia dado, e perguntava sem parar se o quadro estava pronto. Passa a acordar na hora certa.
 * 4. As linhas de execução do vídeo passam na frente das outras.
 * 5. Quando mais um dedo encostava ou saía, o app mandava a posição do primeiro. Passa a mandar a do dedo certo.
 * 6. A cada 10 s vem um quadro completo. Se ele atrasava mais que o limite do app (30 a 100 ms, contados do primeiro quadro),
 *    o app o jogava fora e congelava até vir outro em dia. Conectando com o celular parado e abrindo um jogo depois, podia
 *    nunca mais vir. O limite deixa de valer; só um atraso de verdade, medido contra os últimos segundos, faz pular adiante,
 *    e por no máximo 1 segundo.
 * 7. Ao girar a tela, a troca de decodificador podia encerrar a linha do vídeo, e a imagem congelava de vez. Não encerra mais.
 *
 * Se algum desvio falhar, o app segue pelo caminho de sempre.
 */
public class Hook implements IXposedHookLoadPackage {
    static final long QUADRO = 16666667L;            // a tela do On7 mostra 60 quadros por segundo
    static final long FOLGA = 17000000L;             // maior espera de um quadro: engole a irregularidade da conexão
    static final long ADIANTA = 15800000L;           // o Android mostra já nesta passada da tela o quadro marcado até a próxima
    static final long LONGE = 500000L, DESISTE = 1000000L, JANELA = 20000000L, SOM_VELHO = 100000L;   // microssegundos: atraso que faz pular, espera máxima, memória da conta e limite do som
    static final int SEM_LIMITE = 1 << 30;
    static final int PORTA_APP = 7008, PORTA_SERVIDOR = 7007, PORTA_CABO = 7010;      // a do cabo é criada no computador
    static final int TENTATIVAS = 25;                // o app tenta a cada 0,1 s; depois destas, volta ao caminho de sempre

    static volatile String destino = "";             // endereço escolhido no app
    static volatile FileDescriptor conexao;          // conexão do vídeo
    static volatile Thread linha;                    // linha de execução que recebe o vídeo
    static int diretas;
    static long ultimo;                              // hora marcada do último quadro
    static final ThreadLocal<Boolean> NA_FRENTE = new ThreadLocal<Boolean>();

    public void handleLoadPackage(XC_LoadPackage.LoadPackageParam p) throws Throwable {
        if (!"org.client.scrcpy".equals(p.packageName)) return;
        ClassLoader l = p.classLoader; String c = "android.media.MediaCodec", a = "org.client.scrcpy.";
        XposedHelpers.findAndHookMethod(c, l, "releaseOutputBuffer", int.class, boolean.class, new AoMostrar());
        XposedHelpers.findAndHookMethod(c, l, "dequeueOutputBuffer", c + "$BufferInfo", long.class, new AoEsperarQuadro());
        XposedHelpers.findAndHookMethod(c, l, "dequeueInputBuffer", long.class, new AoEsperarEspaco());
        XposedHelpers.findAndHookMethod(a + "MainActivity", l, "connectScrcpyServer", String.class, new AoEscolher());
        XposedHelpers.findAndHookMethod("java.net.Socket", l, "connect", "java.net.SocketAddress", int.class, new AoConectar());
        XposedHelpers.findAndHookMethod("java.lang.Thread", l, "sleep", long.class, new AoDormir());
        XposedHelpers.findAndHookMethod(a + "Scrcpy", l, "touchevent", "android.view.MotionEvent", boolean.class, int.class, int.class, new AoTocar());
        XposedHelpers.findAndHookMethod(a + "Scrcpy", l, "loop", "java.io.DataInputStream", "java.io.DataOutputStream", int.class, new AoReceberVideo());
        XposedHelpers.findAndHookMethod(a + "model.VideoPacket", l, "readHead", byte[].class, new AoLerPacote(false));
        XposedHelpers.findAndHookMethod(a + "model.AudioPacket", l, "readHead", byte[].class, new AoLerPacote(true));
        XposedHelpers.findAndHookMethod(a + "decoder.VideoDecoder", l, "decodeSample", byte[].class, int.class, int.class, long.class, int.class, new AoDecodificar());
        XposedHelpers.findAndHookMethod(a + "decoder.AudioDecoder", l, "decodeSample", byte[].class, int.class, int.class, long.class, int.class, new AoOuvir());
        // O Android pode embutir as chamadas curtas em quem as chama, e aí elas escapariam daqui.
        for (String n : new String[] { "Scrcpy", "decoder.VideoDecoder$Worker" }) semEmbutir(l.loadClass(a + n));
        XposedBridge.log("on7scrcpyrapido: ativo");
    }

    static void semEmbutir(Class<?> c) {
        try {
            Method d = XposedBridge.class.getMethod("deoptimizeMethod", Member.class);
            for (Method m : c.getDeclaredMethods()) if (m.getName().matches("loop|startConnection|run|decodeSample")) d.invoke(null, m);
        } catch (Throwable t) { XposedBridge.log("on7scrcpyrapido: " + t); }
    }

    static void passaNaFrente() {
        if (NA_FRENTE.get() != null) return;
        NA_FRENTE.set(Boolean.TRUE);
        try { Process.setThreadPriority(-8); } catch (Throwable t) { XposedBridge.log("on7scrcpyrapido: " + t); }
    }

    static final class AoMostrar extends XC_MethodHook {
        @Override protected void beforeHookedMethod(MethodHookParam m) {
            if (!((Boolean) m.args[1])) return;                              // descartado pelo app, ou áudio
            long agora = System.nanoTime(), vez = Math.max(agora, ultimo + QUADRO);
            if (vez - agora > FOLGA) vez = ultimo;                           // fila cheia: toma o lugar do último
            ultimo = vez;
            try { ((MediaCodec) m.thisObject).releaseOutputBuffer((Integer) m.args[0], vez + ADIANTA); m.setResult(null); }
            catch (IllegalStateException e) { m.setResult(null); }           // o decodificador acabou de ser trocado: o quadro era do antigo
            catch (Throwable t) { m.setThrowable(t); }
        }
    }

    /** Quando a tela do outro celular gira, o app troca de decodificador. Se a troca pegava esta espera no meio, vinha um erro que
     *  encerrava a linha do vídeo, e a imagem congelava de vez. Agora o erro vira "nada pronto ainda", e a linha segue com o novo. */
    static final class AoEsperarQuadro extends XC_MethodHook {
        @Override protected void beforeHookedMethod(MethodHookParam m) { passaNaFrente(); if (((Long) m.args[1]) == 0L) m.args[1] = 10000L; }
        @Override protected void afterHookedMethod(MethodHookParam m) throws Throwable {
            if (!(m.getThrowable() instanceof IllegalStateException)) return;
            Thread.sleep(3); m.setResult(-1);                                // -1 = INFO_TRY_AGAIN_LATER
        }
    }

    /** O app esperava para sempre por espaço no decodificador. Depois de 1 segundo, solta este quadro e pede um completo. */
    static final class AoEsperarEspaco extends XC_MethodHook {
        @Override protected void beforeHookedMethod(MethodHookParam m) { if (((Long) m.args[0]) < 0L) m.args[0] = 1000000L; }
        @Override protected void afterHookedMethod(MethodHookParam m) {
            boolean erro = m.getThrowable() instanceof IllegalStateException;
            if (erro) m.setResult(-1);
            if ((erro || !m.hasThrowable() && ((Integer) m.getResult()) < 0) && Thread.currentThread() == linha) pede();
        }
    }

    static final class AoEscolher extends XC_MethodHook {
        @Override protected void beforeHookedMethod(MethodHookParam m) { destino = m.args[0] == null ? "" : ((String) m.args[0]).trim(); diretas = 0; }
    }

    /** Pelo cabo, usa o caminho que o computador deixou pronto; pelo Wi-Fi, vai direto ao outro celular. */
    static final class AoConectar extends XC_MethodHook {
        @Override protected void beforeHookedMethod(MethodHookParam m) throws Throwable {
            InetSocketAddress e = (InetSocketAddress) m.args[0];
            if (e == null || e.getPort() != PORTA_APP || e.getAddress() == null || !e.getAddress().isLoopbackAddress() || diretas >= TENTATIVAS) return;
            String d = destino.indexOf(':') == destino.lastIndexOf(':') ? destino.replaceAll(":.*", "") : "";      // sem IPv6
            if (d.isEmpty()) return;
            InetAddress q = InetAddress.getByName(d);
            if (q.isLoopbackAddress() && livre(PORTA_CABO)) return;
            diretas++;
            m.args[0] = new InetSocketAddress(q, q.isLoopbackAddress() ? PORTA_CABO : PORTA_SERVIDOR);
        }
        @Override protected void afterHookedMethod(MethodHookParam m) {
            InetSocketAddress e = (InetSocketAddress) m.args[0];
            if (m.hasThrowable() || e == null || e.getPort() < PORTA_SERVIDOR || e.getPort() > PORTA_CABO) return;
            try {
                Socket s = (Socket) m.thisObject; s.setTcpNoDelay(true);
                conexao = (FileDescriptor) XposedHelpers.callMethod(s, "getFileDescriptor$"); linha = Thread.currentThread();
                XposedBridge.log("on7scrcpyrapido: vídeo pela porta " + e.getPort());
            } catch (Throwable t) { XposedBridge.log("on7scrcpyrapido: " + t); }
        }
    }

    static Object app;                               // o Scrcpy em uso, para pedir quadro completo
    static Conta video = new Conta(), som = new Conta();
    static long pulandoDesde;

    /** Quanto um pacote atrasou, comparado com o mais rápido dos últimos 20 a 40 segundos. */
    static final class Conta {
        long menor = Long.MAX_VALUE, menorAntes = Long.MAX_VALUE, virada, atraso;
        void anota(long criadoEm) {
            long agora = System.nanoTime() / 1000L, d = agora - criadoEm;
            if (agora - virada > JANELA) { virada = agora; menorAntes = menor; menor = Long.MAX_VALUE; }
            menor = Math.min(menor, d); atraso = d - Math.min(menor, menorAntes);
        }
    }

    /** Tira o limite do app, que congelava a imagem. Quem decide quando pular passa a ser AoDecodificar. */
    static final class AoReceberVideo extends XC_MethodHook {
        @Override protected void beforeHookedMethod(MethodHookParam m) { app = m.thisObject; video = new Conta(); som = new Conta(); pulandoDesde = 0; m.args[2] = SEM_LIMITE; }
    }

    static final class AoLerPacote extends XC_MethodHook {
        final boolean eSom;
        AoLerPacote(boolean eSom) { this.eSom = eSom; }
        @Override protected void afterHookedMethod(MethodHookParam m) {
            if (!m.hasThrowable() && m.getResult() != null) (eSom ? som : video).anota(XposedHelpers.getLongField(m.getResult(), "presentationTimeStamp"));
        }
    }

    static void pede() { try { XposedHelpers.callMethod(app, "requestNewKeyFrame"); } catch (Throwable t) { XposedBridge.log("on7scrcpyrapido: " + t); } }

    /** Depois de uma travada da conexão, joga fora o que ficou velho e pede um quadro completo, em vez de passar tudo depressa.
     *  Quadro completo sempre aparece, mesmo velho: se a tela do outro lado estiver parada, não vem outro. */
    static final class AoDecodificar extends XC_MethodHook {
        long naoAntes;
        @Override protected void beforeHookedMethod(MethodHookParam m) {
            boolean completo = ((Integer) m.args[4] & 1) != 0; long agora = System.nanoTime() / 1000L;
            if (completo) { if (video.atraso < LONGE) pulandoDesde = 0; return; }
            if (pulandoDesde != 0 && agora - pulandoDesde > DESISTE) { pulandoDesde = 0; naoAntes = agora + JANELA; }
            if (pulandoDesde == 0 && video.atraso > LONGE && agora > naoAntes) { pulandoDesde = agora; pede(); }
            if (pulandoDesde != 0) m.setResult(null);
        }
    }

    /** Som velho não serve: se fosse tocado, atrasaria todo o resto. */
    static final class AoOuvir extends XC_MethodHook {
        @Override protected void beforeHookedMethod(MethodHookParam m) { if (som.atraso > SOM_VELHO) m.setResult(null); }
    }

    /** O app só olha a posição do primeiro dedo da lista: põe em primeiro o que acabou de encostar ou sair. */
    static final class AoTocar extends XC_MethodHook {
        @Override protected void beforeHookedMethod(MethodHookParam m) {
            MotionEvent e = (MotionEvent) m.args[0];
            int a = e == null ? 0 : e.getActionMasked(), q = a == 5 || a == 6 ? e.getActionIndex() : 0;      // 5 e 6: outro dedo encostou ou saiu
            if (q == 0) return;
            int n = e.getPointerCount();
            MotionEvent.PointerProperties[] p = new MotionEvent.PointerProperties[n]; MotionEvent.PointerCoords[] c = new MotionEvent.PointerCoords[n];
            for (int i = 0; i < n; i++) {
                int de = i == 0 ? q : i == q ? 0 : i;
                e.getPointerProperties(de, p[i] = new MotionEvent.PointerProperties()); e.getPointerCoords(de, c[i] = new MotionEvent.PointerCoords());
            }
            m.args[0] = MotionEvent.obtain(e.getDownTime(), e.getEventTime(), a, n, p, c, e.getMetaState(), e.getButtonState(), e.getXPrecision(), e.getYPrecision(), e.getDeviceId(), 0, e.getSource(), 0);
        }
    }

    static boolean livre(int porta) {
        try { new ServerSocket(porta, 1, InetAddress.getByName("127.0.0.1")).close(); return true; } catch (IOException e) { return false; }
    }

    /** No lugar de dormir 5 ms, a linha do vídeo acorda assim que chega dado. */
    static final class AoDormir extends XC_MethodHook {
        final StructPollfd[] olho = { new StructPollfd() };
        int vazias;
        @Override protected void beforeHookedMethod(MethodHookParam m) {
            if (Thread.currentThread() != linha || (Long) m.args[0] != 5L) return;
            passaNaFrente();
            FileDescriptor f = conexao;
            if (f == null || !f.valid() || vazias > 3) { vazias = 0; return; }   // conexão encerrada: dorme como antes
            try {
                long t = System.nanoTime();
                olho[0].fd = f; olho[0].events = 1; olho[0].revents = 0;     // 1 = POLLIN
                Os.poll(olho, 5);
                vazias = System.nanoTime() - t < 200000L ? vazias + 1 : 0;
                m.setResult(null);
            } catch (Throwable e) { conexao = null; }
        }
    }
}
