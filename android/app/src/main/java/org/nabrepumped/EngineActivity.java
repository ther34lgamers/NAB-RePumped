package org.nabrepumped;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;
import android.system.Os;
import android.util.Log;
import android.view.WindowManager;
import android.widget.ScrollView;
import android.widget.TextView;
import java.io.*;
import java.nio.file.Files;
import java.util.*;

/**
 * Runs the NAB dedicated server (UT469e arm64) inside the app. The engine is OldUnreal's download, unpacked in the app's storage at the
 * first start (EngineSetup); the program that is executed is the glibc loader, an extracted native library like everything else of ours
 * (tools/android_payload.py). This lays out the directory tree the engine expects (files/game/System64 with the engine modules as
 * symlinks, System/Maps/Textures/... from the game data pushed to the app's external files dir) and starts the engine through the
 * bundled glibc loader with the /proc/self/exe shim.
 *
 *   adb push <data> /sdcard/Android/data/org.nabrepumped/files/game/{System,SystemLocalized,Maps,Sounds,Textures,Music}
 *   adb shell am start -n org.nabrepumped/.EngineActivity --es map "PM-Amateur?game=NerfI.DeathMatchGame" --ei seconds 60
 * Output is logged to logcat, tag NABSRV.
 */
public class EngineActivity extends Activity {
    static final String TAG = "NABSRV";
    final StringBuilder shown = new StringBuilder();
    TextView tv;
    volatile Process engine;
    AudioBridge audio;
    boolean client;                                     // the game (GameActivity), not the dedicated server
    volatile boolean stopping;                          // the app stopped the engine (screen closed, test timer): not a crash
    volatile String critical, signal;                   // the engine's first "Critical:" error line and its crash signal line
    volatile String crashContext;                       // the engine output leading up to the first of them
    volatile int gpuWaitingSeconds;
    volatile boolean background;                        // the game screen is in the background (GameActivity): the engine keeps running

    void log(String s) { Log.i(TAG, s); synchronized (shown) { shown.append(s).append('\n'); if (shown.length() > 20000) shown.delete(0, shown.length() - 16000); } if (!(this instanceof GameActivity)) runOnUiThread(() -> { synchronized (shown) { tv.setText(shown); } }); }   // (the game screen replaces the log view: no UI-thread task per engine line there)

    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        LaunchState.installCrashHandler(this);
        client = "client".equals(getIntent().getStringExtra("mode"));
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        tv = new TextView(this); tv.setTextSize(9); tv.setTypeface(android.graphics.Typeface.MONOSPACE);
        ScrollView sv = new ScrollView(this); sv.addView(tv); setContentView(sv);
        new File(getFilesDir(), "frames").mkdirs(); new File(getFilesDir(), "input").mkdirs();   // a fresh install has neither: the GPU executor serves its stream on frames/gpu.shm.sock as soon as the screen exists
        new File(getFilesDir(), "input/rumble.log").delete(); new File(getFilesDir(), "frames/gpu.shm").delete(); new File(getFilesDir(), "input/events.log").delete();
        new File(getFilesDir(), "input/touch.log").delete(); new File(getFilesDir(), "input/menu.txt").delete(); new File(getFilesDir(), "input/text.txt").delete();
        new File(getFilesDir(), "frames/fb.shm").delete();                  // a previous session's display file must be gone before any screen can map it
        new Thread(() -> {
            try { run(); }
            catch (Throwable t) { log("EXCEPTION " + t); Log.e(TAG, "failed", t); if (client && !stopping) { LaunchState.sessionEnded(this); LaunchState.problem(this, "The game could not be started: " + t, Log.getStackTraceString(t) + "\n" + logTail(40)); toSetup(); } }
        }).start();
    }

    /** The engine is a child process of the app: stop it when the screen goes away so no session lingers. */
    @Override protected void onDestroy() {
        stopping = true; Process p = engine; if (p != null) p.destroyForcibly(); if (audio != null) audio.stop();
        if (client) LaunchState.sessionEnded(this);     // stopped on purpose: the next start goes straight into the game
        super.onDestroy();
    }

    /** Something went wrong: the launcher's setup screen shows what (LaunchState's recorded problem). */
    void toSetup() { runOnUiThread(() -> { if (isFinishing()) return; startActivity(new Intent(this, MainActivity.class)); finish(); }); }

    /** The last `n` lines of the engine output shown on this screen. */
    String logTail(int n) {
        String s; synchronized (shown) { s = shown.toString(); }
        int i = s.length(); for (int k = 0; k <= n && i > 0; k++) i = s.lastIndexOf('\n', i - 1);
        return s.substring(Math.max(0, i + 1));
    }

    /** Engine output lines that tell of trouble: fatal errors, crash signals, and the GPU renderer never reaching the screen. */
    void watch(String l) {
        if (critical == null && l.contains("Critical:") && !l.contains("appError called") && !l.contains("backtrace")) critical = l.trim();
        if (signal == null && l.contains("Signal: SIG") && !stopping) signal = l.trim();
        if (crashContext == null && (critical != null || signal != null)) crashContext = logTail(40);
        if (l.contains("NABFPS:")) {                    // once a second (NabGpuDrv): "gpu attached" or "gpu waiting" for the screen's executor
            if (l.contains("gpu waiting")) {                // in the background the screen side is stopped on purpose
                if (!background && ++gpuWaitingSeconds == 20) LaunchState.problem(this, GPU_PROBLEM + " (the GPU renderer's frames did not reach the screen for 20 s).",
                    "If the screen was off when the game started, start it again with the screen on. Otherwise try Play (software renderer).\n\n" + logTail(20));
            } else if (l.contains("gpu attached")) { if (gpuWaitingSeconds >= 20) LaunchState.clearProblemIf(this, GPU_PROBLEM); gpuWaitingSeconds = 0; }
        }
    }
    static final String GPU_PROBLEM = "The game's picture did not appear";

    static void clearDir(File d) { File[] fs = d.listFiles(); if (fs != null) for (File f : fs) f.delete(); }
    static void link(File target, File link) throws Exception {
        if (link.exists() || Files.isSymbolicLink(link.toPath())) link.delete();
        Os.symlink(target.getPath(), link.getPath());
    }

    void run() throws Exception {
        String d = getIntent().getStringExtra("data");
        File data = d != null ? new File(d) : GameLayout.dataRoot(this);
        log("data folder: " + data);
        if (DataCheck.needsAllFilesAccess(this, data)) {
            log("The app needs \"All files access\" for this folder: open the launcher and grant it.");
            if (client) { LaunchState.problem(this, "The app needs \"All files access\" to read the game data in " + data + ".", ""); toSetup(); }
            return;
        }
        if (!EngineSetup.installed(this)) {                                 // (an update from an app that carried the engine, or cleared storage)
            log("The engine is not set up yet: open the launcher, it downloads " + EngineSetup.WHAT + " once.");
            if (client) { LaunchState.problem(this, "The engine is not set up yet: the app downloads " + EngineSetup.WHAT + " once.", ""); toSetup(); }
            return;
        }
        for (String n : GameLayout.prepare(this, data, getIntent().getBooleanExtra("reset_ini", false))) log(n);
        File nat = new File(getApplicationInfo().nativeLibraryDir), files = getFilesDir();
        File glibc = new File(files, "glibc"), gconv = new File(files, "gconv"), sys64 = GameLayout.sys64(this), home = new File(files, "home");
        // 3. start the engine through the bundled loader, with the /proc/self/exe shim
        int seconds = getIntent().getIntExtra("seconds", 0);
        final boolean client = "client".equals(getIntent().getStringExtra("mode"));
        // No map given: the game starts in the Amateur Arena lobby (NAB's own LocalMap); a dedicated server needs a match map.
        String map = getIntent().getStringExtra("map"); if (map == null) map = client ? "RR-Amateur" : "PM-Amateur?game=NerfI.DeathMatchGame";
        File exe = new File(sys64, GameLayout.exe(this, client ? "ut-bin" : "ucc-bin"));
        File frames = new File(files, "frames"); frames.mkdirs();
        File sysIni = systemIni(this), userIni = userIni(this);
        String device = null;
        if (client) {                                                       // the client's ini files persist (files/config): the menu's choices stay
            boolean reset = getIntent().getBooleanExtra("reset_ini", false), fresh = reset || !sysIni.exists();
            sysIni.getParentFile().mkdirs();
            if (fresh) copy(getAssets().open("engine/Nerf469.ini"), sysIni);
            if (reset || !userIni.exists()) copy(getAssets().open("engine/DefUser.ini"), userIni);
            IniFile ini = IniFile.load(sysIni);
            String renderer = getIntent().getStringExtra("renderer");      // an explicit renderer (launcher button, adb) is saved as the new choice
            if (renderer != null || fresh) for (String k : new String[]{"GameRenderDevice", "WindowedRenderDevice", "RenderDevice"}) ini.set("Engine.Engine", k, renderDevice(renderer));
            String size = getIntent().getStringExtra("size");
            if (size == null && fresh) size = defaultSize();
            if (size != null) { String[] wh = size.split("x"); for (String k : new String[]{"Windowed", "Fullscreen"}) { ini.setAll(k + "ViewportX", wh[0]); ini.setAll(k + "ViewportY", wh[1]); } }
            ini.setAll("UseJoystick", "False");
            // NAB's ini names WinDrv.WindowsClient, which does not exist here: the engine falls back to SDLDrv, but the menu reads and
            // writes the Brightness slider through "ini:Engine.Engine.ViewportManager", which then resolves to nothing (slider at 0, no effect)
            ini.set("Engine.Engine", "ViewportManager", "SDLDrv.SDLClient");
            // the renderers the menu offers (Options > General > Renderer); choosing one sets Relaunch=True and quits, and this activity starts it again
            ini.renameSection("NabNextGen.Video", "NabRePumped.Video");    // the section's name before the project became NAB RePumped
            ini.set("NabRePumped.Video", "Platform", "Android");
            ini.set("NabRePumped.Video", "Devices", "NabGpuDrv.NabGpuRenderDevice,AXOpenGLDrv.NabGpuRenderDevice,SoftDrv.SoftwareRenderDevice,NabSoftDrv.NabSoftRenderDevice");
            ini.set("NabRePumped.Video", "DeviceNames", "GPU,GPU (pixel lighting),Software,Software (simple)");
            ini.set("NabRePumped.Video", "Relaunch", "False");
            ini.save(sysIni);
            device = ini.get("Engine.Engine", "GameRenderDevice");
            log("renderer " + device + ", " + ini.get("SDLDrv.SDLClient", "WindowedViewportX") + "x" + ini.get("SDLDrv.SDLClient", "WindowedViewportY"));
        }
        List<String> cmd = new ArrayList<>(Arrays.asList(new File(nat, "libld_so.so").getPath(), "--preload", new File(nat, "libnabexe.so").getPath(),
            "--library-path", glibc.getPath() + ":" + sys64.getPath(), exe.getPath()));
        final boolean sound = !getIntent().getBooleanExtra("nosound", false);
        // -NoForceSDLDrv: the launcher would otherwise replace SoftDrv.SoftwareRenderDevice (a "legacy" name to it) with OpenGL.
        if (client) { cmd.addAll(Arrays.asList(map, "ini=" + sysIni.getPath(), "userini=" + userIni.getPath(), "-nohomedir", "-NoForceSDLDrv", "-log")); if (!sound) cmd.add("-nosound"); }
        else cmd.addAll(Arrays.asList("server", map, "ini=../System/Nerf469.ini", "-nohomedir", "-log"));
        ProcessBuilder pb = new ProcessBuilder(cmd).directory(sys64).redirectErrorStream(true);
        Map<String, String> env = pb.environment();
        env.put("HOME", home.getPath()); env.put("NAB_EXE_PATH", exe.getPath()); env.put("GCONV_PATH", gconv.getPath());
        env.put("GLIBC_TUNABLES", "glibc.pthread.rseq=0");
        env.put("NAB_SCREEN_SIZE", screenSize());                          // the render devices offer resolutions of the screen's shape (GETRES)
        if (getIntent().getBooleanExtra("touchdebug", false)) env.put("NAB_TOUCH_DEBUG", "1");
        if (getIntent().getBooleanExtra("timedebug", false)) env.put("NAB_TIME_DEBUG", "1");
        // SoftDrv: --ei colorbits 16|15 draws 5-6-5 / 5-5-5 pixels; --ez mmx false takes the original's non-MMX (Pentium) code.
        if (getIntent().hasExtra("colorbits")) env.put("NAB_SOFT_COLORBITS", String.valueOf(getIntent().getIntExtra("colorbits", 32)));
        if (getIntent().hasExtra("mmx")) env.put("NAB_SOFT_MMX", getIntent().getBooleanExtra("mmx", true) ? "1" : "0");
        String extra = getIntent().getStringExtra("env");                  // test settings, e.g. NAB_MESH_LIGHT=classic (as DS9's and Unreal's apps)
        if (extra != null) for (String kv : extra.split(";")) { int e = kv.indexOf('='); if (e > 0) env.put(kv.substring(0, e).trim(), kv.substring(e + 1)); }
        if (client) { env.put("SDL_VIDEODRIVER", "offscreen"); env.put("SDL_AUDIODRIVER", "dummy"); if (sound) { audio = new AudioBridge(files); env.putAll(audio.prepare()); audio.start(); } env.put("NAB_SOFT_FRAME_DIR", frames.getPath()); new File(frames, "fb.shm").delete(); env.put("NAB_SOFT_SHM", new File(frames, "fb.shm").getPath()); env.put("NAB_INPUT_FILE", new File(files, "input/events.log").getPath()); env.put("NAB_GPU_SHM", new File(frames, "gpu.shm").getPath()); env.put("NAB_GAMEPAD_RUMBLE_LOG", new File(files, "input/rumble.log").getPath()); env.put("NAB_TOUCH_FILE", new File(files, "input/touch.log").getPath()); env.put("NAB_MENU_FILE", new File(files, "input/menu.txt").getPath()); env.put("NAB_TEXT_FILE", new File(files, "input/text.txt").getPath()); if (getIntent().getBooleanExtra("tiles", false)) env.put("NAB_SOFT_DEBUG_TILES", "1"); File pad = new File(files, "input/pad.txt"); if (pad.exists()) env.put("NAB_GAMEPAD_TEST_FILE", pad.getPath()); }
        log("start: " + cmd.subList(1, cmd.size()));
        if (client) LaunchState.sessionStarted(this);
        Process p = pb.start(); engine = p;
        if (seconds > 0) new Thread(() -> { try { Thread.sleep(seconds * 1000L); } catch (InterruptedException e) { } log("stopping after " + seconds + " s"); stopping = true; p.destroy(); }).start();
        try (BufferedReader r = new BufferedReader(new InputStreamReader(p.getInputStream()))) { String l; while ((l = r.readLine()) != null) { log(l); watch(l); } } catch (InterruptedIOException e) { /* stopped by the timer */ }
        int code = p.waitFor();
        log("engine exit code " + code);
        if (!client) return;
        if (engine != p) return;                                                   // a newer session replaced this one
        if (!stopping && (code != 0 || critical != null || signal != null)) {     // the engine crashed or gave up: tell the player on the setup screen
            LaunchState.sessionEnded(this);
            String what = critical != null ? critical.replaceFirst("^.*?Critical:\\s*", "") : signal != null ? signal.replaceFirst("^.*?Signal:\\s*", "") : "exit code " + code;
            LaunchState.problem(this, "The game stopped with an error: " + what, "Engine exit code " + code + ". The engine log up to the error:\n" + (crashContext != null ? crashContext + "\n[...]\n" + logTail(8) : logTail(60)));
            toSetup(); return;
        }
        // The menu chose another renderer: start the game again (a new screen: the GPU and software renderers are presented differently).
        IniFile ini = IniFile.load(sysIni);
        if ("True".equalsIgnoreCase(ini.get("NabRePumped.Video", "Relaunch"))) {
            ini.set("NabRePumped.Video", "Relaunch", "False"); ini.save(sysIni);
            log("restarting with " + ini.get("Engine.Engine", "GameRenderDevice"));
            runOnUiThread(() -> { Intent i = getIntent(); for (String k : new String[]{"renderer", "size", "reset_ini", "map"}) i.removeExtra(k); setIntent(i); recreate(); });
        } else { LaunchState.sessionEnded(this); if (!isFinishing()) runOnUiThread(this::finish); }     // the player quit: the app closes
    }

    /** The client's system ini (persistent; the engine's System folder is rebuilt at every start). */
    static File systemIni(android.content.Context c) { return new File(new File(c.getFilesDir(), "config"), "Nerf469-soft.ini"); }

    /**
     * The client's user ini: the player profiles, with the career progress and high scores. In a folder of its own, files/profile, which
     * RecompLauncher's cloud saves copy (com.recomplauncher.savedoor, AndroidManifest.xml); releases before kept it in files/config.
     */
    static File userIni(android.content.Context c) {
        File dir = new File(c.getFilesDir(), "profile"), f = new File(dir, "UserSoft.ini"), old = new File(systemIni(c).getParentFile(), "UserSoft.ini");
        dir.mkdirs();
        if (!f.exists() && old.exists() && !old.renameTo(f)) return old;
        return f;
    }

    /** The screen in landscape, "WxH". */
    String screenSize() {
        android.util.DisplayMetrics m = new android.util.DisplayMetrics(); getWindowManager().getDefaultDisplay().getRealMetrics(m);
        return Math.max(m.widthPixels, m.heightPixels) + "x" + Math.min(m.widthPixels, m.heightPixels);
    }

    /** The first start's resolution: 450 lines at the screen's aspect ratio (e.g. 800x450 on a 16:9 screen, 720x450 on 16:10). */
    String defaultSize() {
        String[] s = screenSize().split("x"); int w = Integer.parseInt(s[0]), h = Integer.parseInt(s[1]);
        return ((int) Math.round(450.0 * w / h / 2) * 2) + "x450";
    }

    /** The render device for the renderer extra: gpu (NabGpuDrv, the default), ax (AXOpenGLDrv, the GPU renderer with per-pixel lighting),
     *  soft (SoftDrv, the port of the original software renderer), nabsoft (NabSoftDrv, interim). */
    static String renderDevice(String renderer) {
        if (renderer == null || "gpu".equals(renderer)) return "NabGpuDrv.NabGpuRenderDevice";
        if ("ax".equals(renderer)) return "AXOpenGLDrv.NabGpuRenderDevice";
        if ("nabsoft".equals(renderer)) return "NabSoftDrv.NabSoftRenderDevice";
        return "SoftDrv.SoftwareRenderDevice";
    }

    static void copy(InputStream in, File d) throws IOException { try (InputStream i = in; OutputStream out = new FileOutputStream(d)) { byte[] buf = new byte[65536]; int k; while ((k = i.read(buf)) > 0) out.write(buf, 0, k); } }

    static void copy(File s, File d) throws IOException {
        try (InputStream in = new FileInputStream(s); OutputStream out = new FileOutputStream(d)) { byte[] buf = new byte[65536]; int k; while ((k = in.read(buf)) > 0) out.write(buf, 0, k); }
    }
}
