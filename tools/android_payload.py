#!/usr/bin/env python3
"""Stage the glibc + engine payload for the Android app (arm64, and x86_64 for ChromeOS on Intel/AMD): everything executable becomes an
extracted native library.

Android only lets an app (targetSdk >= 29) execute files from its native-library directory, and only extracts files named lib*.so there.
So every ELF is copied to jniLibs/<abi>/ under an opaque name and listed in assets/nab-payload.txt (x86_64: nab-payload-x86_64.txt):

    lib <packaged> <real name>    -> files/glibc/<real name>        glibc + dependency libraries (the loader's --library-path)
    mod <packaged> <real name>    -> files/game/System64/<real name> engine modules and executables (symlinks)
    gconv <packaged> <real name>  -> files/gconv/<real name>         glibc charset converters (GCONV_PATH)

The patched glibc (loader, libc, libm: tools/patch_glibc_android.py) and the /proc/self/exe shim come from scripts/android-spike-libs.sh.
  android_payload.py [--engine DIR] [--sysroot DIR]     (defaults: build/run469e-arm64/SystemARM64, build/sysroot-arm64)
  android_payload.py --abi x86_64 ...                   (defaults: build/run469e/System64, build/sysroot-x86_64; ANDROID_ABI=x86_64
                                                         scripts/android-spike-libs.sh first). Stages only the x86_64 libraries
                                                         and their manifest: the shared assets come from the arm64 run.
"""
import argparse, os, re, shutil, subprocess, sys

GAME_FOLDER = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))   # this game's folder (the repository root in the flat release repo)
root = os.path.dirname(os.path.dirname(GAME_FOLDER)) if os.path.isfile(os.path.join(GAME_FOLDER, "..", "..", "tools", "uepkg.py")) else GAME_FOLDER   # shared tools, build, third_party
CLIENT_ONLY = {"OpenGLDrv.so", "XOpenGLDrv.so", "VulkanDrv.so", "Editor.so", "udemo.so", "ALAudio.so", "SDLDrv.so", "SoftDrv.so", "NabSoftDrv.so", "NabGpuDrv.so", "AXOpenGLDrv.so"}      # not needed by the dedicated server
OWN = {"libc.so.6", "libm.so.6", "ld-linux-aarch64.so.1", "ld-linux-x86-64.so.2"}               # supplied patched, by android-spike-libs.sh
ABIS = {  # abi: (engine, sysroot, multiarch triple, executable suffix, build/native platform, manifest)
    "arm64-v8a": ("build/run469e-arm64/SystemARM64", "build/sysroot-arm64", "aarch64-linux-gnu", "arm64", "linux-arm64", "nab-payload.txt"),
    "x86_64": ("build/run469e/System64", "build/sysroot-x86_64", "x86_64-linux-gnu", "amd64", "linux-amd64", "nab-payload-x86_64.txt")}


def needed(p):
    out = subprocess.run(["readelf", "-d", p], capture_output=True, text=True).stdout
    return re.findall(r"NEEDED.*\[(.+)\]", out)


GCONV = {"ANSI_X3.110.so", "CP1252.so", "ISO8859-1.so", "ISO8859-15.so", "UNICODE.so", "UTF-16.so", "UTF-32.so", "UTF-7.so"}   # the converters the engine can need (build/sysroot-arm64 has only these)
REBUILT = ["Core", "Engine", "Fire", "IpDrv", "UWindow", "UBrowser", "NerfMenu", "NabCompat"]      # script packages rebuilt for 469e (scripts/build-all.sh)


def stage_assets(assets, engine, built, game):
    """assets/packages (rebuilt .u), assets/engine (ini templates), assets/fonts, assets/expected-data.txt (size<TAB>path of every file in a
    complete NAB install: names and sizes only, no game content). All generated from the local build and the player's own install."""
    for d in ("packages", "engine", "fonts", "locbase"):
        shutil.rmtree(os.path.join(assets, d), ignore_errors=True); os.makedirs(os.path.join(assets, d))
    for n in REBUILT:
        f = os.path.join(built, n + ".u")
        if os.path.exists(f): shutil.copy2(f, os.path.join(assets, "packages", n + ".u"))
        else: print("MISSING rebuilt package", f, "(run scripts/build-all.sh)", file=sys.stderr)
    sysd = os.path.join(os.path.dirname(engine), "System")
    for src in (os.path.join(sysd, "Nerf469.ini"), os.path.join(engine, "DefUser.ini"), os.path.join(engine, "Default.ini")):
        if os.path.exists(src): shutil.copy2(src, os.path.join(assets, "engine", os.path.basename(src)))
    fonts = os.path.join(engine, "Fonts")
    if os.path.isdir(fonts):
        for f in os.listdir(fonts):
            if os.path.isfile(os.path.join(fonts, f)): shutil.copy2(os.path.join(fonts, f), os.path.join(assets, "fonts", f))
    base = os.path.join(root, "third_party/oldunreal-469e/patch-linux-arm64/SystemLocalized/int")        # 469e's own English .int files: the base of the on-device merge
    if os.path.isdir(base):
        for f in os.listdir(base): shutil.copy2(os.path.join(base, f), os.path.join(assets, "locbase", f))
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


def licenses(assets):
    """Our license, the GPU renderers' (it asks to come with every copy) and that of OldUnreal's SDK, which our modules are built with."""
    shutil.copyfile(os.path.join(GAME_FOLDER, "LICENSE"), os.path.join(assets, "LICENSE.txt"))
    shutil.copyfile(os.path.join(root, "src/native/NabGpuDrv/LICENSE"), os.path.join(assets, "NabGpuDrv-LICENSE.txt"))
    shutil.copyfile(os.path.join(root, "third_party/oldunreal-469e/sdk/LICENSE.md"), os.path.join(assets, "OldUnreal-LICENSE.md"))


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
    a = ap.parse_args(); eng, sysr, tri, sfx, plat, manifest_name = ABIS[a.abi]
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
    mods = sorted(f for f in os.listdir(a.engine) if f.endswith(".so") and f not in skip)
    exes = [f"ucc-bin-{sfx}"] + ([f"ut-bin-{sfx}"] if a.with_client else [])
    manifest = []; n = 0
    def put(kind, src, real, prefix):
        nonlocal n; n += 1; name = f"lib{prefix}{n}.so"
        shutil.copy2(src, os.path.join(jni, name)); os.chmod(os.path.join(jni, name), 0o755); manifest.append(f"{kind} {name} {real}")
    for f in exes + mods: put("mod", os.path.join(a.engine, f), f, "nab")
    missing = []; seen = {}; todo = [os.path.join(a.engine, f) for f in exes + mods]
    while todo:
        p = todo.pop()
        for d in needed(p):
            if d in seen or d in OWN or d in mods: continue
            src = find(d)
            if not src: missing.append(f"{d} (of {os.path.basename(p)})"); continue
            seen[d] = src; todo.append(src)
    if missing: sys.exit(f"libraries not in {a.sysroot}: {', '.join(sorted(set(missing)))} (scripts/fetch-deps.sh --ds9-android --android-x86_64)")
    for d, src in sorted(seen.items()): put("lib", src, d, "dep")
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
        print(f"{len(manifest)} files in {manifest_name}, {len(mods)} modules + {len(exes)} executables + {len(seen)} libraries; jniLibs/{a.abi} {tot / 1048576:.1f} MB")
        return
    stage_assets(assets, a.engine, os.path.join(root, "build/out-merged"), os.environ.get("NAB_GAME_DIR", os.path.expanduser("~/Games/Nerf Arena Blast")))
    subprocess.run([sys.executable, os.path.join(GAME_FOLDER, "tools/android_icon.py")], check=True)       # launcher icon from the player's nerf.exe (android/app/src/nab-res)
    src_zip = os.path.join(assets, "SoftDrv-source.zip")
    licenses(assets)
    if a.with_client: softdrv_source(src_zip)                       # the client packages SoftDrv.so
    elif os.path.exists(src_zip): os.remove(src_zip)
    tot = sum(os.path.getsize(os.path.join(jni, f)) for f in os.listdir(jni))
    print(f"{len(manifest)} files in the manifest, {len(mods)} modules + {len(exes)} executables + {len(seen)} libraries; jniLibs {tot / 1048576:.1f} MB")


if __name__ == "__main__":
    main()
