package org.nabrepumped;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.provider.Settings;
import android.util.Log;
import android.view.View;
import android.widget.*;
import java.io.File;

/**
 * The launcher. Normally it starts the game at once. The setup screen (the folder holding the player's copy of NAB's data, "All files
 * access", the data check, the download of OldUnreal's 469e patch, Play with a chosen renderer, the dedicated server) comes up instead,
 * like the stock games' first-run and post-crash screens, when:
 *   - this is the first start (setup never completed with Play),
 *   - the engine is not set up: the app carries none of OldUnreal's files and downloads the patch once (EngineSetup), also after an
 *     update from a version that carried the engine,
 *   - the last session crashed, or the app recorded a device problem (LaunchState),
 *   - the app cannot read the data folder (missing folder, "All files access" not granted),
 *   - files are missing from the data folder and the player has not started the game with this data state before,
 *   - or it was asked for: the "Setup" shortcut (long-press on the icon), or adb extras: --ez setup true, --es data <path>, --ez check true,
 *     --ez start true (the dedicated server), --ez play true (Play at once), --ez download true (downloads the patch without the
 *     question: the extra is the yes; with start or play, that follows when the engine is set up).
 */
public class MainActivity extends Activity {
    static final String TAG = "NABDATA";
    EditText path; TextView status;

    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        LaunchState.installCrashHandler(this);
        Intent in = getIntent();
        final boolean asked = in.getBooleanExtra("setup", false) || "true".equals(in.getStringExtra("setup")) || in.hasExtra("data") || in.hasExtra("check") || in.hasExtra("start") || in.hasExtra("play") || in.hasExtra("download");
        if (asked) { showSetup(null, null); return; }
        new Thread(() -> {                                                        // the data check reads ~2000 file sizes: off the UI thread
            final String[] why = reasonForSetup();
            runOnUiThread(() -> { if (isFinishing() || isDestroyed()) return; if (why == null) play(null, false); else showSetup(why[0], why[1]); });
        }, "nab-launch-check").start();
    }

    /** Null when the game can start at once, else {reason, details} for the setup screen. */
    String[] reasonForSetup() {
        String problem = LaunchState.pendingProblem(this);
        if (problem != null) { int nl = problem.indexOf("\n\n"); return new String[] { nl < 0 ? problem.trim() : problem.substring(0, nl), nl < 0 ? "" : problem.substring(nl + 2) }; }
        if (!LaunchState.setupDone(this)) return new String[] { "Welcome! Set the folder that holds your copy of Nerf Arena Blast, then press Play. The first Play downloads " + EngineSetup.WHAT + " (about " + EngineSetup.megabytes(this) + " MB, once).", null };
        if (!EngineSetup.installed(this)) return new String[] { "The engine is not set up yet: this version downloads " + EngineSetup.WHAT + " (about " + EngineSetup.megabytes(this) + " MB, once). Press Play.", null };
        File root = GameLayout.dataRoot(this);
        DataCheck r = DataCheck.run(this, root);
        if (!r.dataRootExists) return new String[] { "The game data folder " + root + " was not found.", null };
        if (!r.accessOk) return new String[] { "The app no longer has \"All files access\", which it needs to read " + root + ".", null };
        if (!r.missing.isEmpty() && !dataState(root, r).equals(LaunchState.acceptedData(this))) return new String[] { "Some game files are missing from " + root + ".", null };
        Log.i(TAG, "starting the game: " + r.summary());
        return null;
    }

    /** What the player accepted by pressing Play: the folder and which files were missing then. */
    static String dataState(File root, DataCheck r) { return root.getAbsolutePath() + "|" + r.missing.size() + "|" + r.missing.hashCode(); }

    /** Starts the game (renderer null: the one chosen in the game's menu) and leaves the launcher: quitting the game closes the app. */
    void play(String renderer, boolean fromSetup) {
        if (!EngineSetup.installed(this)) {                                      // the engine first; then this Play again
            if (status == null) { showSetup("The engine is not set up yet.", null); return; }
            final String r = renderer; askEngine(() -> play(r, true)); return;
        }
        if (fromSetup) {
            File root = new File(path.getText().toString().trim()); GameLayout.setDataRoot(this, root.getPath());
            DataCheck r = DataCheck.run(this, root); LaunchState.accepted(this, dataState(root, r));
        }
        Intent i = new Intent(this, GameActivity.class);
        if (renderer != null) i.putExtra("renderer", renderer);
        if (getIntent().getStringExtra("map") != null) i.putExtra("map", getIntent().getStringExtra("map"));
        startActivity(i); overridePendingTransition(0, 0); finish();
    }

    void showSetup(String reason, String details) {
        LinearLayout root = new LinearLayout(this); root.setOrientation(LinearLayout.VERTICAL); root.setPadding(24, 24, 24, 24);
        TextView title = new TextView(this); title.setText(getString(R.string.app_name)); title.setTextSize(22); root.addView(title);
        if (reason != null) {
            TextView r = new TextView(this); r.setText(reason); r.setTextSize(16); r.setTextColor(0xFFFFD83A); r.setPadding(0, 12, 0, 12); root.addView(r);
        }
        TextView help = new TextView(this); help.setText("Copy your own NAB folder (System, Maps, Textures, Sounds, Music) to the device and set its location. The engine is " + EngineSetup.WHAT
            + ": only OldUnreal distributes it, so the app downloads it from OldUnreal's GitHub page once (about " + EngineSetup.megabytes(this) + " MB) and checks it."); root.addView(help);
        path = new EditText(this); path.setSingleLine(true); path.setText(GameLayout.dataRoot(this).getPath()); root.addView(path);
        root.addView(button("Choose folder...", v -> browse())); // the folders of the device's storage
        root.addView(button("Grant \"All files access\"", v -> grantAccess()));
        root.addView(button("Save location and check data", v -> check()));
        engineButton = button("", v -> { if (EngineSetup.running) EngineSetup.cancel = true; else askEngine(null); }); root.addView(engineButton);
        engineBar = new ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal); engineBar.setMax(100); root.addView(engineBar);
        engineText = new TextView(this); root.addView(engineText);
        Button playButton = button("Play", v -> play(null, true)); root.addView(playButton);   // the renderer and resolution chosen in the game's menu
        root.addView(button("Play (GPU renderer)", v -> play("gpu", true)));
        root.addView(button("Play (software renderer)", v -> play("soft", true)));
        root.addView(button("Start server", v -> startServer()));
        root.addView(button("Licenses", v -> licenses()));
        status = new TextView(this); status.setTextSize(12); status.setTypeface(android.graphics.Typeface.MONOSPACE); status.setTextIsSelectable(true); root.addView(status);
        ScrollView sv = new ScrollView(this); sv.addView(root); setContentView(sv);   // one scrolling page: the details stay reachable on small screens
        if (details != null && !details.trim().isEmpty()) status.setText(details.trim() + "\n\n");
        Intent in = getIntent();                                                  // headless driving over adb: --es data <path> --ez check true --ez start true
        if (in.getStringExtra("data") != null) { path.setText(in.getStringExtra("data")); GameLayout.setDataRoot(this, in.getStringExtra("data")); }
        playButton.requestFocus();                                                // a remote or a pad starts on Play (touch: no effect)
        updateEngine();
        if (EngineSetup.running) watchEngine();                                   // (the screen was rebuilt while the download runs)
        final Runnable go = in.getBooleanExtra("start", false) ? this::startServer : in.getBooleanExtra("play", false) ? () -> play(null, true) : null;
        if (in.getBooleanExtra("download", false) && !EngineSetup.installed(this)) { afterEngine = go; EngineSetup.start(this); watchEngine(); check(); }
        else if (go != null) go.run();
        else check();                                                             // show the data folder's state right away
    }

    // ---- the engine: OldUnreal's patch, downloaded and unpacked on the device (EngineSetup) ----

    Button engineButton; ProgressBar engineBar; TextView engineText;
    Runnable afterEngine;                                                         // what to do once it is set up (the Play that asked)
    final android.os.Handler ui = new android.os.Handler(android.os.Looper.getMainLooper());

    /** Says what is downloaded, from where and under whose terms; "Accept and download" starts it. then: run when it is set up (or null). */
    void askEngine(Runnable then) {
        if (EngineSetup.running) { afterEngine = then; return; }
        if (EngineSetup.installed(this)) { if (then != null) then.run(); return; }
        TextView t = new TextView(this); t.setPadding(48, 24, 48, 0); t.setAutoLinkMask(android.text.util.Linkify.WEB_URLS);
        t.setText("The game runs on " + EngineSetup.WHAT + ". Only OldUnreal distributes it, so the app has none of it and sets it up now:\n\n"
            + "  - downloads it from github.com/OldUnreal (about " + EngineSetup.megabytes(this) + " MB; checked against its published checksum)\n"
            + "  - unpacks the engine for this device into the app's storage (about " + EngineSetup.UNPACKED_MB + " MB)\n"
            + "  - deletes the download\n\nYour game folder is only read. The patch is OldUnreal's, under OldUnreal's license:\n" + EngineSetup.LICENSE_URL);
        android.app.AlertDialog dlg = new android.app.AlertDialog.Builder(this).setTitle("Download " + EngineSetup.WHAT + "?").setView(t)
            .setPositiveButton("Accept and download", (d, w) -> { afterEngine = then; EngineSetup.start(this); watchEngine(); })
            .setNegativeButton("Cancel", null).show();
        // a remote or a pad (Android TV): the focus would start on the text's links, three presses away from the buttons
        dlg.getButton(android.app.AlertDialog.BUTTON_POSITIVE).requestFocus();
    }

    void updateEngine() {
        if (engineButton == null) return;
        boolean run = EngineSetup.running, have = !run && EngineSetup.installed(this);
        engineButton.setText(run ? "Cancel the download" : have ? "Engine: " + EngineSetup.WHAT + " is set up" : "Download " + EngineSetup.WHAT + " (about " + EngineSetup.megabytes(this) + " MB)");
        engineButton.setEnabled(run || !have);
        engineBar.setVisibility(run ? View.VISIBLE : View.GONE); engineBar.setProgress(EngineSetup.percent);
        String e = EngineSetup.error;
        engineText.setText(run ? EngineSetup.step + (EngineSetup.detail.isEmpty() ? "" : " (" + EngineSetup.detail + ")") : e != null && !have ? e : "");
        engineText.setVisibility(engineText.getText().length() > 0 ? View.VISIBLE : View.GONE);
    }

    /** Follows a running setup on the screen (kept on meanwhile); when it is done, the Play that asked for it goes on. */
    void watchEngine() {
        getWindow().addFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        ui.removeCallbacksAndMessages(null);
        ui.post(new Runnable() { @Override public void run() {
            if (isFinishing() || isDestroyed()) return;
            updateEngine();
            if (EngineSetup.running) { ui.postDelayed(this, 250); return; }
            getWindow().clearFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
            Runnable then = afterEngine; afterEngine = null;
            if (EngineSetup.installed(MainActivity.this)) { say("engine: " + EngineSetup.WHAT + " is set up."); if (then != null) then.run(); else check(); }
            else say("engine: " + EngineSetup.error);
        } });
    }

    @Override protected void onDestroy() { ui.removeCallbacksAndMessages(null); super.onDestroy(); }

    /** The licenses of the app and of the libraries in it (assets/licenses, tools/android_payload.py), and OldUnreal's license and
     *  notices for the patch, which arrive with the download (EngineSetup.license): a list, then the text chosen. */
    void licenses() {
        final String[] assets = GameLayout.assetList(this, "licenses"); java.util.Arrays.sort(assets);
        final File patch = EngineSetup.license(this); final boolean have = patch.isFile();
        final String[] names = java.util.Arrays.copyOf(assets, assets.length + 1), shown = new String[names.length];
        names[assets.length] = "OldUnreal patch" + (have ? "" : " (with the download: not set up yet)");
        for (int i = 0; i < names.length; i++) shown[i] = names[i].replaceFirst("\\.txt$", "");
        new android.app.AlertDialog.Builder(this).setTitle("Licenses").setNegativeButton("Close", null).setItems(shown, (d, i) -> {
            java.util.List<String> lines = new java.util.ArrayList<>();
            try (java.io.BufferedReader r = new java.io.BufferedReader(new java.io.InputStreamReader(i < assets.length ? getAssets().open("licenses/" + names[i])
                    : have ? new java.io.FileInputStream(patch) : new java.io.ByteArrayInputStream(("The patch's license and notices come with the download. Until then:\n" + EngineSetup.LICENSE_URL).getBytes("UTF-8")), "UTF-8"))) { String l; while ((l = r.readLine()) != null) lines.add(l); }
            catch (java.io.IOException e) { lines.add(e.toString()); }
            ListView text = new ListView(this); text.setDivider(null);         // a line per row: these are up to 5000 lines long
            text.setAdapter(new ArrayAdapter<String>(this, 0, lines) {
                @Override public View getView(int at, View old, android.view.ViewGroup parent) {
                    TextView t = old != null ? (TextView) old : new TextView(MainActivity.this);
                    t.setTextSize(12); t.setPadding(32, 0, 32, 0); t.setText(getItem(at)); return t;
                }
            });
            new android.app.AlertDialog.Builder(this).setTitle(shown[i]).setView(text).setNegativeButton("Back", (x, y) -> licenses()).show();
        }).show();
    }

    // ---- the data folder: a folder browser (FolderBrowser) over the device's storage ----

    boolean browseWhenBack;
    boolean hasAccess() {
        return Build.VERSION.SDK_INT >= 30 ? android.os.Environment.isExternalStorageManager()
            : checkSelfPermission(android.Manifest.permission.READ_EXTERNAL_STORAGE) == android.content.pm.PackageManager.PERMISSION_GRANTED;
    }
    static boolean hasDir(File f, String name) { File[] l = f.listFiles(); if (l != null) for (File x : l) if (x.isDirectory() && x.getName().equalsIgnoreCase(name)) return true; return false; }

    void browse() {
        if (!hasAccess()) { browseWhenBack = true; say("Browsing needs \"All files access\": grant it, then the folders come up."); grantAccess(); return; }
        new FolderBrowser(this, "holding System, Maps, Textures and Sounds (your Nerf Arena Blast).", f -> hasDir(f, "System") && hasDir(f, "Maps"), folder -> {
            File up = folder.getParentFile();                                 // a System folder chosen: use the folder holding it
            if (folder.getName().equalsIgnoreCase("System") && up != null && !hasDir(folder, "System")) folder = up;
            path.setText(folder.getAbsolutePath());
            check();                                                          // saves the location and shows what is in it
        }).show(new File(path.getText().toString().trim()));
    }

    Button button(String t, View.OnClickListener l) { Button b = new Button(this); b.setText(t); b.setOnClickListener(l); showFocus(b); return b; }

    /** Shows where the focus is when the app is used with a remote or a pad: Android TV's theme draws a focused button like the
     *  others. The focused one gets the setup screen's yellow and dark text. Touch leaves no focus on a button, so nothing changes there. */
    static void showFocus(final Button b) {
        final android.content.res.ColorStateList text = b.getTextColors();
        b.setOnFocusChangeListener((v, has) -> {
            android.graphics.drawable.Drawable bg = b.getBackground(); if (bg == null) return;
            bg = bg.mutate();                                                     // (a color filter: taking a tint away again left the button white)
            if (has) bg.setColorFilter(0xFFFFD83A, android.graphics.PorterDuff.Mode.SRC_ATOP); else bg.clearColorFilter();
            b.setTextColor(has ? android.content.res.ColorStateList.valueOf(0xFF000000) : text);
        });
    }
    void say(String s) { Log.i(TAG, s); runOnUiThread(() -> status.append(s + "\n")); }

    @Override protected void onResume() { super.onResume(); if (status != null && accessAsked) { accessAsked = false; check(); if (browseWhenBack && hasAccess()) { browseWhenBack = false; browse(); } } }   // back from the permission screen
    boolean accessAsked;

    void grantAccess() {
        accessAsked = true;
        if (Build.VERSION.SDK_INT >= 30) {
            Intent i = new Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION, Uri.parse("package:" + getPackageName()));
            try { startActivity(i); } catch (Exception e) { startActivity(new Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION)); }
        } else requestPermissions(new String[]{android.Manifest.permission.READ_EXTERNAL_STORAGE, android.Manifest.permission.WRITE_EXTERNAL_STORAGE}, 1);
    }

    void check() {
        String p = path.getText().toString().trim(); GameLayout.setDataRoot(this, p);
        say("data folder: " + p);
        new Thread(() -> {
            File root = new File(p); DataCheck r = DataCheck.run(this, root);
            say(r.summary());
            for (int i = 0; i < Math.min(15, r.missing.size()); i++) say("  missing: " + r.missing.get(i));
            for (int i = 0; i < Math.min(5, r.sizeDiffers.size()); i++) say("  size differs: " + r.sizeDiffers.get(i));
            say(r.required() ? "READY: all expected files are present." : "NOT READY.");
            say(EngineSetup.installed(this) ? "engine: " + EngineSetup.WHAT + " is set up." : EngineSetup.running ? "engine: being set up." : "engine: not set up yet; Play downloads " + EngineSetup.WHAT + ".");
        }).start();
    }

    void startServer() {
        if (!EngineSetup.installed(this)) { askEngine(this::startServer); return; }   // the engine first; then the server
        startActivity(new Intent(this, EngineActivity.class).putExtra("seconds", getIntent().getIntExtra("seconds", 0)).putExtra("map", getIntent().getStringExtra("map")));
    }
}
