package android.hardware;
public class Camera {
  public interface PictureCallback { void onPictureTaken(byte[] d, Camera c); }
  public interface ErrorCallback { void onError(int e, Camera c); }
  public interface ShutterCallback { void onShutter(); }
  public static Camera open(int id) { return null; }
  public final void release() {} public native final void startPreview(); public final void stopPreview() {}
  public final void setPreviewTexture(android.graphics.SurfaceTexture t) throws java.io.IOException {}
  public final void takePicture(ShutterCallback s, PictureCallback r, PictureCallback j) {}
  public final void setErrorCallback(ErrorCallback e) {} public final boolean enableShutterSound(boolean b) { return false; }
  public void setParameters(Parameters p) {} public Parameters getParameters() { return null; }
  public class Parameters { public void set(String k, String v) {} public String get(String k) { return null; } public void setPreviewSize(int w, int h) {} public void setPictureSize(int w, int h) {} public void setFocusMode(String m) {} public String flatten() { return null; } }
}
