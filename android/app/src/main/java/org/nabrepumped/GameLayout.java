package org.nabrepumped;

import android.content.Context;
import android.content.SharedPreferences;
import android.system.Os;
import java.io.*;
import java.nio.file.Files;
import java.util.*;

/**
 * Builds the directory tree the UT469e engine expects, inside the app's private storage, from (a) the APK payload (our modules, glibc and
 * libraries as extracted native libraries, the rebuilt script packages and NAB's ini templates as assets), (b) OldUnreal's 469e patch,
 * which the app downloaded and unpacked into files/engine, with the Engine.so the port changes made beside it in files/patched
 * (EngineSetup), and (c) the player's own copy of NAB's data (System, Maps, Textures, Sounds, Music) in a folder they chose. Nothing of
 * OldUnreal's is inside the APK, and nothing from the game except the rebuilt packages that make 469e run NAB.
 *
 *   files/glibc            symlinks: libc.so.6 ... -> native library dir     (the loader's --library-path)
 *   files/gconv            glibc charset converters                          (GCONV_PATH)
 *   files/game/System64    the engine's working folder: our modules (symlinks into the native library dir), the changed Engine.so
 *                          (a symlink into files/patched), then 469e's engine, libraries and Fonts (symlinks, file by file, into
 *                          files/engine's folder for this CPU; a name taken once is not taken again), ini files (copies, writable)
 *   files/game/System      user's System files (symlinks) + rebuilt packages (copies) + Nerf469.ini (copy, writable)
 *   files/game/{Maps,Sounds,Textures,Music}  symlinks into the player's data folder
 *   files/game/SystemLocalized/int           469e's English text (files/engine) with NAB's merged in (Localization)
 */
public final class GameLayout {
    public static final String PREFS = "nab", KEY_DATA = "dataDir", DEFAULT_SHARED = "/sdcard/NerfArenaBlast";
    public static final String[] DATA_DIRS = {"Maps", "Sounds", "Textures", "Music"};

    public static File dataRoot(Context c) {
        SharedPreferences p = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
        return new File(p.getString(KEY_DATA, DEFAULT_SHARED));
    }
    public static void setDataRoot(Context c, String path) { c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(KEY_DATA, path).apply(); }

    static void clearDir(File d) { File[] fs = d.listFiles(); if (fs != null) for (File f : fs) f.delete(); }
    static void link(File target, File link) throws Exception {
        if (link.exists() || Files.isSymbolicLink(link.toPath())) link.delete();
        Os.symlink(target.getPath(), link.getPath());
    }
    static void copy(InputStream in, File d) throws IOException {
        if (Files.isSymbolicLink(d.toPath())) d.delete();                    // never write through a link into the downloaded engine
        try (InputStream i = in; OutputStream out = new FileOutputStream(d)) { byte[] buf = new byte[65536]; int k; while ((k = i.read(buf)) > 0) out.write(buf, 0, k); }
    }
    static String[] assetList(Context c, String dir) { try { return c.getAssets().list(dir); } catch (IOException e) { return new String[0]; } }

    public static File game(Context c) { return new File(c.getFilesDir(), "game"); }
    public static File sys64(Context c) { return new File(game(c), "System64"); }

    /** The installer extracted the x86_64 libraries (ChromeOS on Intel/AMD, the x86_64 emulator), not the arm64 ones. */
    public static boolean x86(Context c) { return c.getApplicationInfo().nativeLibraryDir.endsWith("x86_64"); }
    /** An engine executable's name for this ABI: ut-bin -> ut-bin-arm64 or ut-bin-amd64. */
    public static String exe(Context c, String base) { return base + (x86(c) ? "-amd64" : "-arm64"); }

    /** NAB's main settings files (and the launcher's own): not mod settings, never copied next to the engine. */
    static final Set<String> MAIN_INIS = new HashSet<>(Arrays.asList("nerf.ini", "user.ini", "default.ini", "defuser.ini", "detected.ini",
        "running.ini", "launch.ini", "manifest.ini", "vnerf.ini", "opengldrv.ini", "nerf469.ini"));

    /** Links every file under src into dst (folders are made as real ones); ini files are copied, so the engine can write them and the
     *  download stays as it came. key: dst's path in the view, lower case. A name in `taken` is skipped: the app's own file of that
     *  name is already there. */
    static int linkTree(File src, File dst, String key, Set<String> taken) throws Exception {
        File[] fs = src.listFiles(); if (fs == null) return 0;
        int n = 0;
        if (!dst.isDirectory() && !dst.mkdirs()) throw new IOException("cannot create " + dst);
        for (File f : fs) {
            String name = f.getName(), k = key + "/" + name.toLowerCase(Locale.ROOT);
            if (f.isDirectory()) { n += linkTree(f, new File(dst, name), k, taken); continue; }
            if (!taken.add(k)) continue;
            if (k.endsWith(".ini")) copy(new FileInputStream(f), new File(dst, name)); else link(f, new File(dst, name));
            n++;
        }
        return n;
    }

    /** Returns human-readable notes; throws only for hard errors. */
    public static List<String> prepare(Context c, File data, boolean resetIni) throws Exception {
        List<String> notes = new ArrayList<>();
        if (!EngineSetup.installed(c)) throw new IOException("the engine is not set up yet (the setup screen downloads " + EngineSetup.WHAT + ")");
        File nat = new File(c.getApplicationInfo().nativeLibraryDir), files = c.getFilesDir();
        File glibc = new File(files, "glibc"), gconv = new File(files, "gconv"), game = game(c), sys64 = sys64(c), sys = new File(game, "System"), home = new File(files, "home");
        for (File d : new File[]{glibc, gconv, sys64, sys, home}) d.mkdirs();
        clearDir(glibc); clearDir(gconv); clearDir(sys64); clearDir(sys);
        Set<String> taken = new HashSet<>();                                                    // names in System64, lower case
        try (BufferedReader r = new BufferedReader(new InputStreamReader(c.getAssets().open(x86(c) ? "nab-payload-x86_64.txt" : "nab-payload.txt")))) {      // 1. payload manifest
            String l; int n = 0;
            while ((l = r.readLine()) != null) {
                String[] p = l.trim().split("\\s+"); if (p.length != 3) continue;
                link(new File(nat, p[1]), new File(p[0].equals("lib") ? glibc : p[0].equals("mod") ? sys64 : gconv, p[2])); n++;
                if (p[0].equals("mod")) taken.add("/" + p[2].toLowerCase(Locale.ROOT));
            }
            notes.add("payload: " + n + " files linked");
        }
        copy(c.getAssets().open("gconv-modules"), new File(gconv, "gconv-modules"));
        for (String f : assetList(c, "engine")) {                                                                        // NAB's ini templates next to the modules (they win over 469e's DefUser.ini)
            File d = new File(sys64, f);
            if (f.endsWith(".ini")) { copy(c.getAssets().open("engine/" + f), d); taken.add("/" + f.toLowerCase(Locale.ROOT)); }
        }
        // OldUnreal's engine for this device: the file the port changes first (made from the downloaded one), then the rest as it came
        for (File f : EngineSetup.patched(c)) { link(f, new File(sys64, f.getName())); taken.add("/" + f.getName().toLowerCase(Locale.ROOT)); }
        notes.add("engine: " + linkTree(EngineSetup.archFolder(c), sys64, "", taken) + " files from " + EngineSetup.archFolder(c));
        Set<String> overlay = new HashSet<>(Arrays.asList(assetList(c, "packages")));                                      // 2. user's data
        for (String d : DATA_DIRS) {
            File src = new File(data, d), dst = new File(game, d);
            if (src.isDirectory()) link(src, dst); else { dst.delete(); notes.add("missing data folder: " + src); }
        }
        File userSys = new File(data, "System"); String[] us = userSys.list(); int modInis = 0;
        if (us == null) notes.add("missing data folder: " + userSys);
        else for (String n : us) {
            if (overlay.contains(n) || n.equals("Nerf469.ini")) continue;                                                // replaced by the APK's rebuilt packages / generated ini
            File s = new File(userSys, n), d = new File(sys, n);
            String ln = n.toLowerCase();
            if (ln.endsWith(".ini") && !MAIN_INIS.contains(ln) && s.isFile()) {
                // NAB's game types and mutators read their own ini (CTF.ini, KingOfTheHill.ini, arena mutators: config(<Name>)
                // classes) from the engine's folder, not from System: a copy there (rebuilt with the folder on every start)
                copy(new java.io.FileInputStream(s), new File(sys64, n)); modInis++; continue;
            }
            if (ln.endsWith(".ini") || ln.endsWith(".log")) continue;                                                     // NAB's main settings files are not used (469e has its own)
            link(s, d);
        }
        notes.add("mod settings: " + modInis + " ini files");
        for (String n : overlay) copy(c.getAssets().open("packages/" + n), new File(sys, n));                              // 3. rebuilt packages override
        copy(c.getAssets().open("engine/Nerf469.ini"), new File(sys, "Nerf469.ini"));
        File loc = new File(game, "SystemLocalized"); if (Files.isSymbolicLink(loc.toPath())) loc.delete();      // a link left by an earlier layout
        notes.add("localization: " + Localization.build(c, userSys, new File(game, "SystemLocalized")));
        notes.add("System: " + (us == null ? 0 : us.length) + " user files linked, " + overlay.size() + " rebuilt packages installed");
        return notes;
    }
}
