#!/usr/bin/env python3
"""Stage the Android app's own native files (arm64, and x86_64 for ChromeOS on Intel/AMD): every ELF of ours becomes an extracted
native library.

Android only extracts files named lib*.so into an app's native-library directory. So every ELF is copied to jniLibs/<abi>/ under an
opaque name and listed in assets/nab-payload.txt (x86_64: nab-payload-x86_64.txt; GameLayout.java links the real names):

    lib <packaged> <real name>    -> files/glibc/<real name>        glibc + dependency libraries (the loader's --library-path)
    mod <packaged> <real name>    -> files/game/System64/<real name> our modules: NabCompat and the render devices (symlinks)
    gconv <packaged> <real name>  -> files/gconv/<real name>         glibc charset converters (GCONV_PATH)

The APK carries none of OldUnreal's files: the app downloads OldUnreal's 469e patch for Linux at its first start (EngineSetup.java;
assets/oldunreal.txt holds its pinned lines of packaging/setup/oldunreal.manifest, one per CPU). The engine folder of the runtime
(scripts/setup-runtime.sh) is compared with the pinned patch (third_party/oldunreal-469e, scripts/fetch-deps.sh), file by file:
  * a file the patch does not have is ours and is packaged;
  * a file that is the patch's, byte for byte, is only read, to find the libraries it needs: those that are not in the engine's own
    folder come from the sysroot and are packaged;
  * a file of the patch's that the port changed (Engine.so: tools/patch_engine.py) is packaged as a byte delta
    (assets/oudelta-<abi>/<file>.oudelta: packaging/setup/ou_delta.py's, as text for OuDelta.java), which the app applies to the
    downloaded file.
The patched glibc (loader, libc, libm: tools/patch_glibc_android.py) and the /proc/self/exe shim come from scripts/android-spike-libs.sh.
  android_payload.py [--engine DIR] [--sysroot DIR]     (defaults: build/run469e-arm64/SystemARM64, build/sysroot-arm64)
  android_payload.py --abi x86_64 ...                   (defaults: build/run469e/System64, build/sysroot-x86_64; ANDROID_ABI=x86_64
                                                         scripts/android-spike-libs.sh first). Stages only the x86_64 libraries,
                                                         their manifest and delta: the shared assets come from the arm64 run.
"""
import argparse, os, re, shutil, subprocess, sys

GAME_FOLDER = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))   # this game's folder (the repository root in the flat release repo)
root = os.path.dirname(os.path.dirname(GAME_FOLDER)) if os.path.isfile(os.path.join(GAME_FOLDER, "..", "..", "tools", "uepkg.py")) else GAME_FOLDER   # shared tools, build, third_party
CLIENT_ONLY = {"OpenGLDrv.so", "XOpenGLDrv.so", "VulkanDrv.so", "Editor.so", "udemo.so", "ALAudio.so", "SDLDrv.so", "SoftDrv.so", "NabSoftDrv.so", "NabGpuDrv.so", "AXOpenGLDrv.so"}      # not needed by the dedicated server
OWN = {"libc.so.6", "libm.so.6", "ld-linux-aarch64.so.1", "ld-linux-x86-64.so.2"}               # supplied patched, by android-spike-libs.sh
ABIS = {  # abi: (engine, sysroot, multiarch triple, executable suffix, build/native platform, manifest, the pinned patch's engine folder)
    "arm64-v8a": ("build/run469e-arm64/SystemARM64", "build/sysroot-arm64", "aarch64-linux-gnu", "arm64", "linux-arm64", "nab-payload.txt", "third_party/oldunreal-469e/patch-linux-arm64/SystemARM64"),
    "x86_64": ("build/run469e/System64", "build/sysroot-x86_64", "x86_64-linux-gnu", "amd64", "linux-amd64", "nab-payload-x86_64.txt", "third_party/oldunreal-469e/patch-linux-amd64/System64")}
NOT_UNPACKED = {"Editor.so", "udemo.so", "OpenGLDrv.so", "XOpenGLDrv.so", "VulkanDrv.so"}     # the device does not unpack them (EngineSetup.java names the same): the app draws through NabGpuDrv, AXOpenGLDrv or SoftDrv


def needed(p):
    out = subprocess.run(["readelf", "-d", p], capture_output=True, text=True).stdout
    return re.findall(r"NEEDED.*\[(.+)\]", out)


GCONV = {"ANSI_X3.110.so", "CP1252.so", "ISO8859-1.so", "ISO8859-15.so", "UNICODE.so", "UTF-16.so", "UTF-32.so", "UTF-7.so"}   # the converters the engine can need (build/sysroot-arm64 has only these)
REBUILT = ["Core", "Engine", "Fire", "IpDrv", "UWindow", "UBrowser", "NerfMenu", "NabCompat"]      # script packages rebuilt for 469e (scripts/build-all.sh)


def stage_assets(assets, engine, built, game):
    """assets/packages (rebuilt .u), assets/engine (NAB's ini templates), assets/expected-data.txt (size<TAB>path of every file in a
    complete NAB install: names and sizes only, no game content). All generated from the local build and the player's own install.
    469e's Default.ini, fonts and English text are OldUnreal's: the device takes them from the download."""
    for d in ("fonts", "locbase"): shutil.rmtree(os.path.join(assets, d), ignore_errors=True)      # (an earlier payload carried 469e's)
    for d in ("packages", "engine"):
        shutil.rmtree(os.path.join(assets, d), ignore_errors=True); os.makedirs(os.path.join(assets, d))
    for n in REBUILT:
        f = os.path.join(built, n + ".u")
        if os.path.exists(f): shutil.copy2(f, os.path.join(assets, "packages", n + ".u"))
        else: print("MISSING rebuilt package", f, "(run scripts/build-all.sh)", file=sys.stderr)
    sysd = os.path.join(os.path.dirname(engine), "System")
    src = os.path.join(sysd, "Nerf469.ini")                      # made from NAB's Nerf.ini by scripts/setup-runtime.sh
    if not os.path.exists(src): sys.exit(f"no {src} (scripts/setup-runtime.sh)")
    shutil.copy2(src, os.path.join(assets, "engine", "Nerf469.ini"))
    user = os.path.join(game, "System/DefUser.ini")      # NAB's, as in the desktop packages: 469e's has no player cards, and the menu then loses every player at quit
    if not os.path.exists(user): sys.exit(f"no {user} (set NAB_GAME_DIR)")
    shutil.copyfile(user, os.path.join(assets, "engine", "DefUser.ini"))
    skip = {n + ".u" for n in REBUILT} | {"Nerf469.ini"}; lines = []
    for d in ("System", "Maps", "Sounds", "Textures", "Music"):
        base = os.path.join(game, d)
        for dp, _, fs in os.walk(base):
            for f in fs:
                if d == "System" and (f in skip or f.lower().endswith((".ini", ".log"))): continue
                if d == "System" and f.startswith(("NabNrm", "NabMaterial")): continue   # the optional Nerf-Materials pack: never required
                full = os.path.join(dp, f); lines.append(f"{os.path.getsize(full)}\t{os.path.relpath(full, game)}")
    open(os.path.join(assets, "expected-data.txt"), "w").write("\n".join(sorted(lines, key=lambda l: l.split("\t", 1)[1])) + "\n")
    print(f"assets: {len(os.listdir(os.path.join(assets, 'packages')))} rebuilt packages, {len(lines)} expected data files")


def stage_deltas(out, engine, changed):
    """The port's changes to OldUnreal's files as byte deltas (packaging/setup/ou_delta.py), written as text for OuDelta.java."""
    sys.path.insert(0, os.path.join(root, "packaging/setup")); import ou_delta
    shutil.rmtree(out, ignore_errors=True); os.makedirs(out)
    for f, orig in sorted(changed.items()):
        d = ou_delta.make(open(orig, "rb").read(), open(os.path.join(engine, f), "rb").read())
        lines = [f"old {d['old_sha256']} {d['old_size']}", f"new {d['new_sha256']} {d['new_size']}"] + [f"h {o} {a} {b}" for o, a, b in d["hunks"]]
        if d["append"]: lines.append("a " + d["append"])
        ours = sum(len(b) // 2 for _, _, b in d["hunks"]) + len(d["append"]) // 2
        if ours > 65536: sys.exit(f"the delta of {f} holds {ours} bytes: that is another build of the file, not a change to OldUnreal's")
        open(os.path.join(out, f + ".oudelta"), "w").write("\n".join(lines) + "\n")
        print(f"delta: {f}, {len(d['hunks'])} runs, {ours} bytes")


def notices(sysroot, manifest):
    """[(source package, version, copyright text)] of the libraries the manifest takes from the sysroot (Ubuntu packages). Stops when a
    library's package or copyright file is not found: none may ship without its notice."""
    import gzip
    doc = os.path.join(sysroot, "usr/share/doc"); out = {}
    own = {"libc6": ("libc.so", "libm.so", "libdl.so", "libpthread.so", "librt.so"), "libpulse0": ("libpulsecommon",),
           "gcc": ("libgcc_s", "libstdc++", "libatomic")}
    for l in open(manifest):
        kind, _, name = l.split()
        if kind == "mod": continue
        base, ver = (name.split(".so.") + [""])[:2]; base = base.lower()
        pkg = "libc6" if kind == "gconv" else next((k for k, v in own.items() if name.startswith(v)), base + ("-" if base[-1].isdigit() else "") + ver)
        if not pkg: continue
        if pkg == "gcc":
            out["gcc-16"] = ("", open(os.path.join(root, "packaging/licenses/gcc-16.copyright"), encoding="utf-8", errors="replace").read()); continue
        d = next((os.path.join(doc, n) for n in (pkg, pkg + "t64") if os.path.isfile(os.path.join(doc, n, "copyright"))), None)
        if d is None: sys.exit(f"no copyright file for {name} (package {pkg}) in {doc}")
        src, ver = "mesa", ""                                          # (libgbm1's changelog is in another package)
        if os.path.exists(os.path.join(d, "changelog.Debian.gz")):
            src, ver = re.match(r"(\S+) \((.*?)\)", gzip.open(os.path.join(d, "changelog.Debian.gz"), "rt", encoding="utf-8", errors="replace").readline()).groups()
        out[src] = (ver, open(os.path.join(d, "copyright"), encoding="utf-8", errors="replace").read())
    return sorted((s, v, c) for s, (v, c) in out.items())


def licenses(assets, sysroot, manifest):
    """assets/licenses: our license, those of the parts we did not write and the license texts they name (the setup screen's Licenses
    button shows them)."""
    d = os.path.join(assets, "licenses"); shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
    put = lambda name, text: open(os.path.join(d, name), "w", encoding="utf-8").write(text)
    read = lambda p: open(os.path.join(root, p), encoding="utf-8", errors="replace").read()
    put("1 NAB RePumped.txt", open(os.path.join(GAME_FOLDER, "LICENSE"), encoding="utf-8").read())
    put("2 NabGpuDrv and AXOpenGLDrv.txt", read("src/native/NabGpuDrv/LICENSE"))       # (it asks to come with every copy)
    put("3 SoftDrv.txt", read("src/native/SoftDrv/LICENSE"))
    put("4 OldUnreal SDK.txt", read("third_party/oldunreal-469e/sdk/LICENSE.md"))
    door = open(os.path.join(GAME_FOLDER, "android/app/src/main/java/com/recomplauncher/savedoor/RecompSaveDoor.java"), encoding="utf-8").read()
    put("5 RecompLauncher save door.txt", "\n".join(re.sub("^// ?", "", l) for l in door.split("\n\n")[0].split("\n") if l.startswith("//")) + "\n")
    libs = notices(sysroot, manifest); line = "=" * 78
    where = lambda s, v: f"https://launchpad.net/ubuntu/+source/{s}" + (f"/{v}" if v else "")
    put("6 Libraries.txt", f"""The engine runs on the GNU C Library and other free libraries, taken as Ubuntu 26.04 "resolute" builds them (arm64 and amd64). They are
separate files in the app. The complete source of each package is at the address beside it (where no version is given, the one listed there
for resolute). Only the GNU C Library is changed (libc and the loader): system calls Android does not allow are answered inside it. The
program that makes the change is in "7 Changes to the GNU C Library". This software is distributed WITHOUT ANY WARRANTY. The license texts
the notices name are the other files here.

The engine itself and the libraries it brings (FMOD, mpg123, libsndfile, libxmp) are not in the app: it downloads OldUnreal's patch from
OldUnreal at the first start. Their notices come with it ("OldUnreal patch" in this list).

""" + "".join(f"  {s} {v}\n      {where(s, v)}\n" for s, v, _ in libs) + "".join(f"\n{line}\n{s} {v}\n{line}\n\n{c.strip()}\n" for s, v, c in libs))
    put("7 Changes to the GNU C Library.txt", read("tools/patch_glibc_android.py"))
    texts = os.path.join(root, "packaging/licenses")
    for n in sorted(os.listdir(texts)):
        if n.endswith(".txt"): shutil.copyfile(os.path.join(texts, n), os.path.join(d, n))
    for old in ("LICENSE.txt", "NabGpuDrv-LICENSE.txt", "OldUnreal-LICENSE.md"):       # (where a build before this put them)
        if os.path.exists(os.path.join(assets, old)): os.remove(os.path.join(assets, old))
    print(f"assets: licenses of {len(libs)} library packages")


def softdrv_source(out):
    """The SoftDrv port's complete source and license as a zip (its license requires them with every copy of SoftDrv.so): the same tree
    as the Unreal-SoftDrv repository and the Linux install zips' RePumped/SoftDrv-source.zip (scripts/softdrv-source.sh)."""
    import tempfile, zipfile
    with tempfile.TemporaryDirectory() as tmp:
        tree = os.path.join(tmp, "Unreal-SoftDrv")
        subprocess.run([os.path.join(root, "scripts/softdrv-source.sh"), tree], check=True)
        with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
            for d, _, files in sorted(os.walk(tree)):
                for f in sorted(files):
                    full = os.path.join(d, f); z.write(full, os.path.relpath(full, tmp))
    print(f"assets: SoftDrv-source.zip ({os.path.getsize(out) // 1024} KB, the software renderer's source and license)")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--abi", default="arm64-v8a", choices=sorted(ABIS))
    ap.add_argument("--engine"); ap.add_argument("--sysroot")
    ap.add_argument("--with-client", action="store_true", help="also package the client modules (SDLDrv, renderers, ALAudio) and ut-bin")
    a = ap.parse_args(); eng, sysr, tri, sfx, plat, manifest_name, pinned = ABIS[a.abi]
    a.engine = a.engine or os.path.join(root, eng); a.sysroot = a.sysroot or os.path.join(root, sysr)
    jni = os.path.join(GAME_FOLDER, "android/app/src/main/jniLibs", a.abi); assets = os.path.join(GAME_FOLDER, "android/app/src/main/assets")
    os.makedirs(jni, exist_ok=True); os.makedirs(assets, exist_ok=True)
    for f in os.listdir(jni):                                              # keep the glibc/shim files, replace earlier engine payload
        if re.match(r"lib(nab\d+|dep\d+|gconv\d+)\.so$", f): os.remove(os.path.join(jni, f))
    sr = a.sysroot; dirs = [a.engine, f"{sr}/lib/{tri}", f"{sr}/usr/lib/{tri}", f"{sr}/usr/lib/{tri}/pulseaudio"]
    find = lambda n: next((os.path.realpath(os.path.join(d, n)) for d in dirs if os.path.exists(os.path.join(d, n))), None)
    skip = set(CLIENT_ONLY) if not a.with_client else {"Editor.so", "udemo.so", "OpenGLDrv.so", "XOpenGLDrv.so", "VulkanDrv.so"}   # the client uses the software device (no GL/Vulkan); sound is ALAudio/OpenAL Soft -> pipe -> app
    for dev in ("SoftDrv", "NabSoftDrv", "NabGpuDrv"):                                              # the render devices are built by scripts/build-softdrv.sh outside the runtime folder:
        fresh = os.path.join(root, f"build/native/{plat}/{dev}.so"); stale = os.path.join(a.engine, f"{dev}.so")   # never package an older copy of them
        if a.with_client and os.path.exists(fresh) and (not os.path.exists(stale) or os.path.getmtime(fresh) > os.path.getmtime(stale)):
            shutil.copy2(fresh, stale); print(f"{dev}.so: updated from the latest {plat} build")
    if a.with_client:                                                   # the GPU renderer with per-pixel lighting (docs/RENDERERS.md; scripts/build-axopengl.sh 469 <platform>)
        ax = os.path.join(root, f"build/axopengl/469/{plat}/AXOpenGLDrv.so")
        if not os.path.exists(ax): sys.exit(f"no {ax} (scripts/build-axopengl.sh 469 {plat})")
        shutil.copy2(ax, os.path.join(a.engine, "AXOpenGLDrv.so"))
        lack = [d for d in ("SoftDrv", "NabSoftDrv", "NabGpuDrv") if not os.path.exists(os.path.join(a.engine, f"{d}.so"))]   # the app offers all of them
        if lack: sys.exit(f"no {', '.join(lack)} for {plat} (PKG=<name> PLATFORM={plat} scripts/build-softdrv.sh)")
    # OldUnreal's files in the engine folder are told from ours by the pinned patch: the same name and bytes there
    pinned = os.path.join(root, pinned)
    if not os.path.isfile(os.path.join(pinned, "Engine.so")): sys.exit(f"no {pinned} (scripts/fetch-deps.sh --skip-windows --skip-227k)")
    same = lambda f: open(os.path.join(pinned, f), "rb").read() == open(os.path.join(a.engine, f), "rb").read()
    names = sorted(f for f in os.listdir(a.engine) if os.path.isfile(os.path.join(a.engine, f)) and not os.path.islink(os.path.join(a.engine, f)))
    inpatch = {f for f in names if os.path.isfile(os.path.join(pinned, f))}
    changed = {f: os.path.join(pinned, f) for f in inpatch if f not in NOT_UNPACKED and not f.lower().endswith(".ini") and not same(f)}
    if "Engine.so" not in changed: sys.exit(f"{a.engine}/Engine.so is OldUnreal's unchanged one: scripts/setup-runtime.sh applies tools/patch_engine.py")
    stage_deltas(os.path.join(assets, "oudelta-" + a.abi), a.engine, changed)
    mods = sorted(f for f in names if f.endswith(".so") and f not in skip and f not in inpatch)                     # ours: packaged
    theirs = sorted(f for f in inpatch if f.endswith(".so") and f not in NOT_UNPACKED) + [f"ucc-bin-{sfx}", f"ut-bin-{sfx}"]   # only read
    manifest = []; n = 0; eng = os.path.realpath(a.engine) + os.sep
    def put(kind, src, real, prefix):
        nonlocal n; n += 1; name = f"lib{prefix}{n}.so"
        shutil.copy2(src, os.path.join(jni, name)); os.chmod(os.path.join(jni, name), 0o755); manifest.append(f"{kind} {name} {real}")
    for f in mods: put("mod", os.path.join(a.engine, f), f, "nab")
    missing = []; seen = {}; todo = [os.path.join(a.engine, f) for f in theirs + mods]
    while todo:
        p = todo.pop()
        for d in needed(p):
            if d in seen or d in OWN or d in mods or d in theirs: continue
            src = find(d)
            if not src: missing.append(f"{d} (of {os.path.basename(p)})"); continue
            seen[d] = src; todo.append(src)
    if missing: sys.exit(f"libraries not in {a.sysroot}: {', '.join(sorted(set(missing)))} (scripts/fetch-deps.sh --ds9-android --android-x86_64)")
    ours = {d: src for d, src in seen.items() if not src.startswith(eng)}     # (the ones in the engine's folder arrive with the download)
    for d, src in sorted(ours.items()): put("lib", src, d, "dep")
    gdir = f"{sr}/usr/lib/{tri}/gconv"
    for f in sorted(os.listdir(gdir)):
        if f in GCONV: put("gconv", os.path.join(gdir, f), f, "gconv")
    if a.abi == "arm64-v8a": shutil.copy2(os.path.join(gdir, "gconv-modules"), os.path.join(assets, "gconv-modules"))   # the same text for both ABIs
    # the patched glibc and shim (built by scripts/android-spike-libs.sh) keep their fixed names; list them too
    for packaged, real in (("libc_so_6.so", "libc.so.6"), ("libm_so_6.so", "libm.so.6")):
        if os.path.exists(os.path.join(jni, packaged)): manifest.append(f"lib {packaged} {real}")
    open(os.path.join(assets, manifest_name), "w").write("\n".join(manifest) + "\n")
    tot = sum(os.path.getsize(os.path.join(jni, f)) for f in os.listdir(jni))
    if a.abi != "arm64-v8a":                                        # the shared assets are the arm64 run's
        print(f"{len(manifest)} files in {manifest_name}, {len(mods)} modules + {len(ours)} libraries; jniLibs/{a.abi} {tot / 1048576:.1f} MB")
        return
    # the downloads the app makes at its first start: the manifest's lines for both CPUs, pinned in the APK
    pin = [l for l in open(os.path.join(root, "packaging/setup/oldunreal.manifest")) if l.split()[:1] in (["469e-linux-arm64"], ["469e-linux-amd64"])]
    if len(pin) != 2: sys.exit("packaging/setup/oldunreal.manifest: no 469e-linux-arm64 and 469e-linux-amd64 lines")
    open(os.path.join(assets, "oldunreal.txt"), "w").write("".join(pin))
    stage_assets(assets, a.engine, os.path.join(root, "build/out-merged"), os.environ.get("NAB_GAME_DIR", os.path.expanduser("~/Games/Nerf Arena Blast")))
    subprocess.run([sys.executable, os.path.join(GAME_FOLDER, "tools/android_icon.py")], check=True)       # launcher icon from the player's nerf.exe (android/app/src/nab-res)
    src_zip = os.path.join(assets, "SoftDrv-source.zip")
    licenses(assets, sysr, os.path.join(assets, manifest_name))
    if a.with_client: softdrv_source(src_zip)                       # the client packages SoftDrv.so
    elif os.path.exists(src_zip): os.remove(src_zip)
    tot = sum(os.path.getsize(os.path.join(jni, f)) for f in os.listdir(jni))
    print(f"{len(manifest)} files in the manifest, {len(mods)} modules + {len(ours)} libraries; jniLibs {tot / 1048576:.1f} MB")


if __name__ == "__main__":
    main()
