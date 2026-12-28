import br.on7.gravamenos.Hook; import de.robv.android.xposed.*; import java.lang.reflect.*; import java.util.*; import java.util.concurrent.*;
/** imita o SharedPreferencesImpl do Android 10 e um app que chama apply() sem parar; tudo 100 vezes mais rápido */
public class Teste {
    static XC_MethodHook gancho; static final long T0 = System.nanoTime();
    static class Prefs {
        final Object mLock = new Object(); int mDiskWritesInFlight = 0; long memoria, chip; final List<Long> gravou = Collections.synchronizedList(new ArrayList<Long>()); int concluidos;
        class Resultado { final long valor; Resultado(long v) { valor = v; } void setDiskWriteResult(boolean a, boolean b) {} }
        class Editor { public boolean commit() { grava(null); return true; } }
        public Editor edit() { return new Editor(); }
        void apply() { synchronized (mLock) { memoria++; } grava(() -> { synchronized (mLock) { concluidos++; } }); }
        void grava(Runnable depois) {
            Resultado r; synchronized (mLock) { mDiskWritesInFlight++; r = new Resultado(memoria); }
            XC_MethodHook.MethodHookParam m = new XC_MethodHook.MethodHookParam(); m.thisObject = this; m.args = new Object[] { r, depois }; gancho.chama(m); if (m.cortado) return;
            synchronized (mLock) { if (chip < r.valor) { chip = r.valor; gravou.add((System.nanoTime() - T0) / 1000000L); } mDiskWritesInFlight--; } if (depois != null) depois.run();
        }
    }
    public static void main(String[] a) throws Throwable {
        Class<?> lp = Class.forName("de.robv.android.xposed.callbacks.XC_LoadPackage$LoadPackageParam"); Constructor<?> k = lp.getDeclaredConstructors()[0]; k.setAccessible(true); Object p = k.newInstance(new Object[k.getParameterCount()]);
        lp.getField("packageName").set(p, "com.exemplo.musica"); lp.getField("classLoader").set(p, Teste.class.getClassLoader()); Hook.class.getMethod("handleLoadPackage", lp).invoke(new Hook(), p);
        Class<?> g = Class.forName("br.on7.gravamenos.Hook$AoGravar"); Constructor<?> c = g.getDeclaredConstructors()[0]; c.setAccessible(true); gancho = (XC_MethodHook) c.newInstance();
        Prefs f = new Prefs(); int voltas = Integer.parseInt(a[0]); Random acaso = new Random(Long.parseLong(a[1]));
        Class<?> gs = Class.forName("br.on7.gravamenos.Hook$AoSair"); Constructor<?> cs = gs.getDeclaredConstructors()[0]; cs.setAccessible(true); XC_MethodHook sair = (XC_MethodHook) cs.newInstance();
        Set<Integer> saidas = new HashSet<Integer>(); for (int x = 2; x < a.length; x++) saidas.add(Integer.parseInt(a[x]) * 60);     // minutos em que a pessoa sai da tela do app
        for (int x = 0; x < voltas; x++) { if (saidas.contains(x)) { XC_MethodHook.MethodHookParam m = new XC_MethodHook.MethodHookParam(); m.args = new Object[0]; sair.chama(m); } f.apply(); java.util.concurrent.locks.LockSupport.parkNanos(9000000L + acaso.nextInt(2000000)); }   // 1 s do app, com até 10% de variação
        long t1 = (System.nanoTime() - T0) / 1000000L; Thread.sleep(150);
        long i = f.gravou.get(0); int[] q = new int[(int) ((t1 - i) / 3000) + 1]; for (long t : f.gravou) if (t <= t1) q[(int) ((t - i) / 3000)]++;
        StringBuilder s = new StringBuilder(); for (int x = 0; x < q.length - 1; x++) s.append(String.format(" %.1f", q[x] / 60.0));
        System.out.println("saídas da tela aos min " + saidas.stream().map(y -> y / 60).sorted().collect(java.util.stream.Collectors.toList()) + " | gravações a cada 5 s do app, em blocos de 5 min:" + s); System.out.println("último valor no chip: " + (f.chip == f.memoria ? "ok" : "PERDIDO " + f.chip + " de " + f.memoria) + " | em andamento: " + f.mDiskWritesInFlight + " | apply concluídos: " + f.concluidos + " de " + voltas); System.exit(0);
    }
}
