#!/usr/bin/env python3
"""What NAB RePumped's desktop release changes of OldUnreal's 469e files, run on the player's PC after the download is unpacked into
RePumped/ and the release's own files are laid over it (the release holds none of OldUnreal's files).

  ou_patch.py <platform> <RePumped folder> <the player's NAB folder>          platform: linux-amd64 | linux-arm64 | windows-x86

 - 469e's own settings templates (Default.ini, DefUser.ini) and the ut-bin/ucc-bin links go; NAB's settings templates are ours
 - the 469e packages NAB has too go (NAB's own, read from the player's System, win), as listed in tools/nab-has.txt
 - Engine.so / Engine.dll gets the delta that makes it tolerate NAB's extra script variables (tools/Engine.<platform>.oudelta, made at
   build time by tools/patch_engine.py from the pinned OldUnreal file: nothing of OldUnreal's is shipped)
 - 469e's localized text gets NAB's additions merged in (tools/merge_int.py, from the player's own System folder), and the game's
   name in UnrealTournament.int's [General] (set_title): the Linux and macOS engines take the window title from it (469e's executable
   is named UnrealTournament there; on Windows it is unpacked as NAB-RePumped.exe, which reads NAB-RePumped.int)
Prints "== text" lines for the setup window. Idempotent.
"""
import os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
TITLE = {"Product": "Nerf Arena Blast", "Run": "Nerf Arena Blast", "Start": "Nerf Arena Blast (Starting)", "Exit": "Nerf Arena Blast (Exiting)"}


def set_title(loc):
    """The game's name in <loc>/UnrealTournament.int's [General] (the window title); the file's encoding and line ends are kept."""
    import re
    p = os.path.join(loc, "UnrealTournament.int")
    if not os.path.isfile(p): return
    raw = open(p, "rb").read()
    enc, bom = ("utf-16", b"") if raw[:2] in (b"\xff\xfe", b"\xfe\xff") else ("utf-8", b"\xef\xbb\xbf" if raw[:3] == b"\xef\xbb\xbf" else b"")
    t = raw.decode(enc)
    if t.startswith("\ufeff"): t = t[1:]
    nl = "\r\n" if "\r\n" in t else "\n"
    m = re.search(r"(?mi)^\[General\][^\n]*\n", t)
    if not m: t = "[General]" + nl + t; m = re.search(r"(?mi)^\[General\][^\n]*\n", t)
    end = re.search(r"(?m)^\[", t[m.end():]); end = m.end() + (end.start() if end else len(t) - m.end())
    body = t[m.end():end]
    for k, v in TITLE.items():
        body, n = re.subn(rf"(?mi)^{k}=[^\r\n]*", f'{k}="{v}"', body)
        if not n: body = f'{k}="{v}"' + nl + body
    t = t[:m.end()] + body + t[end:]
    out = t.encode(enc) if enc == "utf-16" else bom + t.encode(enc)
    if out != raw: open(p, "wb").write(out)


def main():
    if len(sys.argv) != 4: sys.exit(__doc__)
    plat, rp, game = sys.argv[1:]
    win = plat.startswith("windows")
    bindir = {"linux-amd64": "System64", "linux-arm64": "SystemARM64"}.get(plat)
    sysdir = rp if win else os.path.join(rp, "System")           # packages and settings templates
    bin_ = rp if win else os.path.join(rp, bindir)               # the engine
    print("== Removing the engine files the port does not use", flush=True)
    for d in (sysdir, bin_):
        for n in ("Default.ini", "DefUser.ini"):
            try: os.remove(os.path.join(d, n))
            except OSError: pass
    for d, dirs, files in os.walk(rp):
        for n in files + dirs:
            p = os.path.join(d, n)
            if os.path.islink(p): os.remove(p)
    has = os.path.join(HERE, "nab-has.txt")
    if os.path.isfile(has):
        for n in open(has).read().split():
            try: os.remove(os.path.join(sysdir, n + ".u"))
            except OSError: pass
    print("== Making the Engine library tolerate NAB's script variables", flush=True)
    eng = os.path.join(bin_, "Engine.dll" if win else "Engine.so")
    r = subprocess.run([sys.executable, "-I", os.path.join(HERE, "ou_delta.py"), "apply", os.path.join(HERE, "Engine.%s.oudelta" % plat), eng],
                       capture_output=True, text=True)
    if r.returncode: sys.exit(r.stderr.strip() or "the Engine delta failed")
    print("== Adding NAB's text to 469e's localized text", flush=True)
    loc = os.path.join(rp, "SystemLocalized", "int")
    r = subprocess.run([sys.executable, "-I", os.path.join(HERE, "merge_int.py"), "--existing-only", os.path.join(game, "System"), loc],
                       capture_output=True, text=True)
    if r.returncode: sys.exit(r.stderr.strip() or "merge_int.py failed")
    set_title(loc)
    if not win:
        for n in os.listdir(bin_):
            if "-bin-" in n: os.chmod(os.path.join(bin_, n), 0o755)


if __name__ == "__main__":
    main()
