#!/usr/bin/env bash
# check-no-private-paths.sh <folder or file>...: stops (exit 1) when a file names a folder of the machine it was built on: a home folder
# (/home/<name>/, /Users/<name>/, C:\Users\<name>\), this repository's folder or $HOME. Compilers write such paths into binaries for
# __FILE__ (the SDK's asserts); the build scripts map them away with -ffile-prefix-map. Text is searched as 8-bit and as UTF-16, and
# zip archives (.zip, .apk, .jar) are opened. Disk images and AppImages are compressed: check the folder they are made from.
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
[[ $# -gt 0 ]] || { sed -n '2,/^set -/p' "$0" | sed '$d; s/^# \{0,1\}//' >&2; exit 2; }
python3 -I - "$repo" "${HOME:-}" "$@" <<'PY'
import io, os, re, sys, zipfile
repo, home, args = sys.argv[1], sys.argv[2].rstrip("/"), sys.argv[3:]
name = rb"[A-Za-z0-9_][A-Za-z0-9._-]*"
alts = [rb"/home/" + name + rb"/", rb"/Users/" + name + rb"/", rb"[A-Za-z]:[\\/]+Users[\\/]+" + name + rb"[\\/]"]
alts += [re.escape(os.fsencode(p)) + rb"/" for p in (repo, home) if p.count("/") >= 2]     # (not "/" or "/root")
pat = re.compile(b"|".join(alts))
files = bad = 0
def check(label, data, depth=0):
    global files, bad
    files += 1
    found = set()
    for d in (data, data[::2], data[1::2]) if b"\0" in data else (data,):      # every second byte: UTF-16 text at either alignment
        for m in pat.finditer(d):
            found.add(re.match(rb"[ -~]*", d[m.start():m.start() + 200]).group().decode("ascii"))
    if found:
        bad += 1
        print(f"check-no-private-paths: {label}", file=sys.stderr)
        for s in sorted(found)[:5]: print(f"    {s}", file=sys.stderr)
        if len(found) > 5: print(f"    ... and {len(found) - 5} more", file=sys.stderr)
    if data[:4] == b"PK\3\4" and depth < 4:
        with zipfile.ZipFile(io.BytesIO(data)) as z:
            for i in z.infolist():
                if not i.is_dir(): check(f"{label}!{i.filename}", z.read(i), depth + 1)
def check_file(p):
    if os.path.islink(p): check(p + " (link)", os.fsencode(os.readlink(p)))
    else:
        with open(p, "rb") as f: check(p, f.read())
for a in args:
    if os.path.isdir(a):
        for root, dirs, names in os.walk(a):
            for n in sorted(names) + [d for d in dirs if os.path.islink(os.path.join(root, d))]: check_file(os.path.join(root, n))
    elif os.path.isfile(a): check_file(a)
    else: sys.exit(f"check-no-private-paths: no {a}")
if not files: sys.exit("check-no-private-paths: no files to check")
if bad: sys.exit(f"check-no-private-paths: {bad} of {files} files name a folder of the build machine (a compile step without -ffile-prefix-map?)")
print(f"check-no-private-paths: {files} files, none names a folder of the build machine")
PY
