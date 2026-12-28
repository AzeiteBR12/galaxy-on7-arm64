package br.on7.gravamenos;

import de.robv.android.xposed.IXposedHookLoadPackage;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;

/**
 * Faz um app gravar cada arquivo de preferências no máximo uma vez a cada 5 s.
 * A cópia em memória continua sempre atual; só a gravação no chip é adiada,
 * e a última mudança de cada período é gravada no fim dele.
 *
 * MODELO: troque com.exemplo.musica pelo pacote do app, aqui e no AndroidManifest.xml.
 *
 * Limites: commit() também é adiado, e responde "gravado" antes de gravar. Se o app for morto
 * de repente, perdem-se os últimos segundos. Não use em apps que guardam ali algo importante.
 */
public class Hook implements IXposedHookLoadPackage {
    static final String APP = "com.exemplo.musica";
    private static final long INTERVALO_MS = 5000;
    private static final Object TRAVA = new Object();
    private static final Map<Object, Long> ULTIMA = new HashMap<Object, Long>();
    private static final Set<Object> PENDENTES = new HashSet<Object>();
    /** Quem já tem uma gravação marcada. Só pode haver uma por arquivo: as que sobravam a cada saída da tela se somavam. */
    private static final Set<Object> MARCADOS = new HashSet<Object>();
    private static final ThreadLocal<Boolean> DESCARREGANDO = new ThreadLocal<Boolean>();
    private static ScheduledExecutorService agenda;

    public void handleLoadPackage(XC_LoadPackage.LoadPackageParam p) throws Throwable {
        if (!APP.equals(p.packageName)) return;
        agenda = Executors.newSingleThreadScheduledExecutor();
        XposedHelpers.findAndHookMethod("android.app.SharedPreferencesImpl", p.classLoader, "enqueueDiskWrite",
                "android.app.SharedPreferencesImpl$MemoryCommitResult", Runnable.class, new AoGravar());
        // Ao sair da tela ou encerrar um serviço, grava o que estiver esperando.
        XposedHelpers.findAndHookMethod("android.app.Activity", p.classLoader, "onStop", new AoSair());
        XposedHelpers.findAndHookMethod("android.app.Service", p.classLoader, "onDestroy", new AoSair());
        XposedBridge.log("on7gravamenos: ativo em " + APP + ", grava a cada " + INTERVALO_MS / 1000 + " s");
    }

    private static void adiar(XC_MethodHook.MethodHookParam m) {
        Object prefs = m.thisObject;
        synchronized (TRAVA) {
            long agora = System.nanoTime() / 1000000L;
            Long ultima = ULTIMA.get(prefs);
            if (Boolean.TRUE.equals(DESCARREGANDO.get()) || ultima == null || agora - ultima >= INTERVALO_MS) {
                ULTIMA.put(prefs, agora);
                PENDENTES.remove(prefs);
                return; // grava normalmente
            }
            PENDENTES.add(prefs);
            marcar(prefs, INTERVALO_MS - (agora - ultima));
        }
        // Conclui o apply()/commit() sem gravar no chip.
        try {
            XposedHelpers.callMethod(m.args[0], "setDiskWriteResult", false, true);
            m.setResult(null);
            synchronized (XposedHelpers.getObjectField(prefs, "mLock")) {
                XposedHelpers.setIntField(prefs, "mDiskWritesInFlight",
                        XposedHelpers.getIntField(prefs, "mDiskWritesInFlight") - 1);
            }
            if (m.args[1] != null) ((Runnable) m.args[1]).run();
        } catch (Throwable e) {
            XposedBridge.log(e);
        }
    }

    /** Chamar só com a TRAVA. */
    private static void marcar(Object prefs, long espera) {
        if (MARCADOS.add(prefs)) agenda.schedule(new Tarefa(prefs, true), espera, TimeUnit.MILLISECONDS);
    }

    /** Chegou a hora marcada: grava, ou espera o que falta se houve outra gravação nesse meio tempo. */
    private static void naHora(Object prefs) {
        synchronized (TRAVA) {
            MARCADOS.remove(prefs);
            if (!PENDENTES.contains(prefs)) return;
            long falta = INTERVALO_MS - (System.nanoTime() / 1000000L - ULTIMA.get(prefs));
            if (falta > 0) {
                marcar(prefs, falta);
                return;
            }
        }
        descarregar(prefs);
    }

    private static void descarregar(Object prefs) {
        synchronized (TRAVA) {
            if (!PENDENTES.remove(prefs)) return;
        }
        DESCARREGANDO.set(Boolean.TRUE);
        try {
            // commit() sem mudanças grava o mapa atual inteiro, pois a memória está à frente do chip.
            XposedHelpers.callMethod(XposedHelpers.callMethod(prefs, "edit"), "commit");
        } catch (Throwable e) {
            XposedBridge.log(e);
        } finally {
            DESCARREGANDO.remove();
        }
    }

    private static void descarregarTudo() {
        synchronized (TRAVA) {
            for (Object prefs : new ArrayList<Object>(PENDENTES)) {
                agenda.execute(new Tarefa(prefs, false));
            }
        }
    }

    // Classes nomeadas (e não anônimas): o d8 disponível não aceita o que o javac novo gera para anônimas.
    static final class AoGravar extends XC_MethodHook {
        protected void beforeHookedMethod(MethodHookParam m) throws Throwable {
            adiar(m);
        }
    }

    static final class AoSair extends XC_MethodHook {
        protected void beforeHookedMethod(MethodHookParam m) throws Throwable {
            descarregarTudo();
        }
    }

    static final class Tarefa implements Runnable {
        private final Object prefs;
        private final boolean marcada;

        Tarefa(Object alvo, boolean naHoraMarcada) {
            prefs = alvo;
            marcada = naHoraMarcada;
        }

        public void run() {
            if (marcada) naHora(prefs);
            else descarregar(prefs);
        }
    }
}
