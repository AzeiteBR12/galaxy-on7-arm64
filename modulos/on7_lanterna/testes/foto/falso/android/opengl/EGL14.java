package android.opengl; public class EGL14 { public static EGLContext EGL_NO_CONTEXT;
 public static EGLDisplay eglGetDisplay(int d) { return null; } public static boolean eglInitialize(EGLDisplay d, int[] a, int i, int[] b, int j) { return false; }
 public static boolean eglChooseConfig(EGLDisplay d, int[] a, int o, EGLConfig[] c, int co, int n, int[] nn, int no) { return false; }
 public static EGLContext eglCreateContext(EGLDisplay d, EGLConfig c, EGLContext s, int[] a, int o) { return null; }
 public static EGLSurface eglCreatePbufferSurface(EGLDisplay d, EGLConfig c, int[] a, int o) { return null; }
 public static boolean eglMakeCurrent(EGLDisplay d, EGLSurface a, EGLSurface b, EGLContext c) { return false; } }
