package android.view;
public class MotionEvent {
    public static class PointerProperties {}
    public static class PointerCoords {}
    public static MotionEvent obtain(long d, long e, int a, int n, PointerProperties[] p, PointerCoords[] c, int m, int b, float x, float y, int id, int bordas, int fonte, int f) { return null; }
    public int getActionMasked() { return 0; } public int getActionIndex() { return 0; } public int getPointerCount() { return 0; }
    public void getPointerProperties(int i, PointerProperties p) {} public void getPointerCoords(int i, PointerCoords c) {}
    public long getDownTime() { return 0; } public long getEventTime() { return 0; } public int getMetaState() { return 0; } public int getButtonState() { return 0; }
    public float getXPrecision() { return 0; } public float getYPrecision() { return 0; } public int getDeviceId() { return 0; } public int getSource() { return 0; }
}
