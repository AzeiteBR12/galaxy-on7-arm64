package de.robv.android.xposed;
import java.lang.reflect.*;
/** versão que funciona no computador, por reflexão, só para o teste */
public final class XposedHelpers {
    public static XC_MethodHook.Unhook findAndHookMethod(String c, ClassLoader l, String m, Object... a) { return null; }
    static Field f(Object o, String n) throws Exception { Field f = o.getClass().getDeclaredField(n); f.setAccessible(true); return f; }
    public static Object getObjectField(Object o, String n) { try { return f(o, n).get(o); } catch (Exception e) { throw new RuntimeException(e); } }
    public static int getIntField(Object o, String n) { try { return f(o, n).getInt(o); } catch (Exception e) { throw new RuntimeException(e); } }
    public static void setIntField(Object o, String n, int v) { try { f(o, n).setInt(o, v); } catch (Exception e) { throw new RuntimeException(e); } }
    public static Object callMethod(Object o, String n, Object... a) { try { for (Method m : o.getClass().getDeclaredMethods()) if (m.getName().equals(n) && m.getParameterCount() == a.length) { m.setAccessible(true); return m.invoke(o, a); } throw new NoSuchMethodException(n); } catch (Exception e) { throw new RuntimeException(e); } }
}
