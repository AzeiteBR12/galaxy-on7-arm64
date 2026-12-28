package de.robv.android.xposed;
public abstract class XC_MethodHook {
    public static class MethodHookParam { public Object thisObject; public Object[] args; private Object r; public boolean cortado; public void setResult(Object o) { r = o; cortado = true; } public Object getResult() { return r; } }
    public static class Unhook {}
    protected void beforeHookedMethod(MethodHookParam m) throws Throwable {}
    protected void afterHookedMethod(MethodHookParam m) throws Throwable {}
    public void chama(MethodHookParam m) { try { beforeHookedMethod(m); } catch (Throwable e) { throw new RuntimeException(e); } }
}
