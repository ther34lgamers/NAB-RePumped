package org.nabrepumped;

import android.app.Activity;
import android.os.Build;
import android.os.Bundle;
import android.system.Os;
import android.util.Log;
import android.widget.ScrollView;
import android.widget.TextView;
import java.io.*;
import java.util.*;

/** Feasibility spike: can a glibc ELF (with its own loader and libraries, all shipped as lib*.so) run inside an app's sandbox? */
public class SpikeActivity extends Activity {
    static final String TAG = "NERFSPIKE";
    final StringBuilder out = new StringBuilder();

    void log(String s) { Log.i(TAG, s); out.append(s).append('\n'); }

    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        TextView tv = new TextView(this); tv.setTextSize(11); tv.setTypeface(android.graphics.Typeface.MONOSPACE);
        ScrollView sv = new ScrollView(this); sv.addView(tv); setContentView(sv);
        new Thread(() -> { try { run(); } catch (Throwable t) { log("EXCEPTION " + t); }
            runOnUiThread(() -> tv.setText(out)); }).start();
    }

    /** Names glibc and the engine look up (libc.so.6, Core.so ...) cannot be extracted by Android (only lib*.so): link them to the extracted files. */
    void run() throws Exception {
        log("Android " + Build.VERSION.RELEASE + " (API " + Build.VERSION.SDK_INT + ") " + Build.SUPPORTED_ABIS[0] + " target=" + getApplicationInfo().targetSdkVersion);
        File nat = new File(getApplicationInfo().nativeLibraryDir);
        File dir = new File(getFilesDir(), "glibc"); dir.mkdirs();
        String[] names = nat.list(); Arrays.sort(names);
        log("native libs: " + Arrays.toString(names));
        for (String n : names) {                           // "libc_so_6.so" -> "libc.so.6"; marker names: lib<name>__so_<ver>.so
            if (!n.contains("_so") || n.equals("libhello_bin.so") || n.equals("libld_so.so")) continue;
            String real = n.substring(0, n.length() - 3).replace("_so_", ".so.").replace("_so", ".so");   // "libc_so_6.so" -> "libc.so.6"
            File link = new File(dir, real);
            if (link.exists() || java.nio.file.Files.isSymbolicLink(link.toPath())) link.delete();
            Os.symlink(new File(nat, n).getPath(), link.getPath());
        }
        String ld = new File(nat, "libld_so.so").getPath(), hello = new File(nat, "libhello_bin.so").getPath();
        List<String> cmd = new ArrayList<>(Arrays.asList(ld));
        String la = getIntent().getStringExtra("ld_args");                       // e.g. "--version" or "--list": replaces the default launch
        if (la != null) { for (String a : la.split(" ")) cmd.add(a.replace("@LIB@", dir.getPath()).replace("@HELLO@", hello)); }
        else { cmd.add("--library-path"); cmd.add(dir.getPath()); cmd.add(hello); }
        ProcessBuilder pb = new ProcessBuilder(cmd);
        android.content.Intent in = getIntent();
        String tun = in.getStringExtra("tunables"); pb.environment().put("GLIBC_TUNABLES", tun != null ? tun : "glibc.pthread.rseq=0");   // rseq() is not allowed by Android's seccomp filter
        if (in.getStringExtra("ld_debug") != null) pb.environment().put("LD_DEBUG", in.getStringExtra("ld_debug"));
        pb.redirectErrorStream(true);
        Process p = pb.start();
        try (BufferedReader r = new BufferedReader(new InputStreamReader(p.getInputStream()))) { String l; while ((l = r.readLine()) != null) log("hello> " + l); }
        log("exit code " + p.waitFor());
        try (BufferedReader r = new BufferedReader(new FileReader("/proc/self/status"))) {            // is the app seccomp filter on? (Seccomp: 2 = filter mode)
            String l; while ((l = r.readLine()) != null) if (l.startsWith("Seccomp") || l.startsWith("NoNewPrivs")) log("status " + l);
        } catch (IOException e) { log("status read failed " + e); }
        File probe = new File(nat, "libprobe_bin.so");
        if (probe.exists() && getIntent().getBooleanExtra("probe", false)) {                              // which syscalls does the app sandbox's seccomp filter allow?
            // syscalls the probe must not issue (exit, fork/clone, kill, reboot, ...): numbers differ per ABI
            boolean a64 = Build.SUPPORTED_ABIS[0].equals("arm64-v8a");
            Set<Integer> skip = new HashSet<>(a64 ? Arrays.asList(93, 94, 129, 130, 131, 142, 220, 221, 435, 117, 91, 92, 95, 260, 241, 243, 244, 278, 292, 294, 295)
                                                  : Arrays.asList(15, 34, 56, 57, 58, 59, 60, 61, 62, 101, 129, 130, 169, 200, 201, 231, 234, 246, 247, 322, 435, 220));
            List<Integer> blocked = new ArrayList<>(), ok = new ArrayList<>();
            for (int n = 0; n <= 450; n++) {
                if (skip.contains(n)) continue;
                Process q = new ProcessBuilder(probe.getPath(), "" + n).redirectErrorStream(true).start();
                int rc = 0;
                if (!q.waitFor(1, java.util.concurrent.TimeUnit.SECONDS)) { q.destroyForcibly(); q.waitFor(); }   // blocked forever = it was allowed
                else rc = q.exitValue();
                (rc == 159 ? blocked : ok).add(n);
            }
            log("probe: allowed(or errno) " + ok.size() + ", blocked " + blocked.size());
            for (int i = 0; i < blocked.size(); i += 60) log("probe BLOCKED " + blocked.subList(i, Math.min(blocked.size(), i + 60)));
            if (a64) for (int n : new int[]{99, 293, 435, 291, 436, 437, 439, 441, 224, 142}) {     // set_robust_list rseq clone3 statx close_range openat2 faccessat2 epoll_pwait2 swapon reboot(0 args: EPERM or killed)
                if (n == 142) continue;
                Process q = new ProcessBuilder(probe.getPath(), "" + n).redirectErrorStream(true).start();
                log("probe key syscall " + n + " -> exit " + q.waitFor() + " (159 = killed by seccomp, 1 = returned an errno, 0 = succeeded)");
            }
            for (int n : new int[]{435, a64 ? 293 : 334, a64 ? 220 : 56}) {            // clone3, rseq (probed above), clone: probe individually with a timeout-safe call
                if (n == 56 || n == 220 || n == 435) { Process q = new ProcessBuilder(probe.getPath(), "" + n).redirectErrorStream(true).start(); log("probe syscall " + n + " exit " + q.waitFor()); }
            }
        }
    }
}
