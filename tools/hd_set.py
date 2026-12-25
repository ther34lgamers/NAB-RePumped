#!/usr/bin/env python3
"""An upscaled texture set for a game's materials generator: where the larger picture of each texture is.

  scan(path) -> ({texture name lower: source}, description)

path is one of
  * a folder of pictures (png, tga, bmp, jpg, dds ...) named after the texture: Package.Group.Name.png, or Package/Group.Name.png
    (any upscaler makes these);
  * a folder of texture packages: .utx (or .u) files whose textures have the original's names (Package.utx, the larger pictures
    inside), and NabHD_Package.u packages (this repository's own 4x set: block-compressed CompMips; NabHD.txt, when it is there, names
    the other textures that use a picture);
  * the work folder of tools/gen_hd.py (index.json and recipe4/).
source is a file path or a function that returns the picture (PIL, RGB). The set is only read.
"""
import os, re, struct, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import uepkg, uepkg_assets as ua

PICTURES = (".png", ".tga", ".bmp", ".jpg", ".jpeg", ".dds", ".tif", ".tiff", ".webp")
PACKAGES = (".utx", ".u")
_cache = {}


def _package(path):
    if path not in _cache:
        if len(_cache) > 3: _cache.clear()
        _cache[path] = uepkg.Package(path)
    return _cache[path]


def _props(p, ex):
    """{name: (type, value)} of a texture's properties, and the offset where they end."""
    r = uepkg.Reader(p.data, ex["offset"]); out = {}
    while True:
        name = p.names[r.ci()]
        if name == "None": return out, r.p
        info = r.u8(); typ = info & 15; code = (info >> 4) & 7; arr = bool(info & 0x80)
        if typ == 10: r.ci()
        size = {0: 1, 1: 2, 2: 4, 3: 12, 4: 16}.get(code)
        if size is None: size = r.u8() if code == 5 else r.u16() if code == 6 else r.u32()
        if arr and typ != 3:
            b = r.u8()
            if b & 0x80: r.p += 3 if b & 0x40 else 1
        raw = r.d[r.p:r.p + size]; val = None
        if typ == 3: size = 0; val = arr
        elif typ == 1: val = raw[0]
        elif typ == 2: val = struct.unpack("<i", raw)[0]
        out[name] = (typ, val); r.p += size


def _mips(p, r):
    out = []
    for _ in range(r.ci()):
        if p.version >= 63: r.i32()
        n = r.ci(); d = bytes(r.d[r.p:r.p + n]); r.p += n
        out.append((r.i32(), r.i32(), r.u8(), r.u8(), d))
    return out


def _decode(path, index):
    """The largest picture of a texture export as an RGB image: its block-compressed levels (CompMips), a DXT1 texture's levels or the
    8-bit picture with its palette."""
    from PIL import Image
    p = _package(path); ex = p.exports[index]; pr, end = _props(p, ex); r = uepkg.Reader(p.data, end); mips = _mips(p, r)
    comp = _mips(p, r) if pr.get("bHasComp", (3, False))[1] else None
    fmt = pr.get("Format", (1, 0))[1]
    if comp: use, bc = comp, pr.get("CompFormat", (1, 3))[1]
    elif fmt == 3: use, bc = mips, 3
    else: use, bc = None, 0
    if use and bc in (3, 7, 12):
        w, h, _, _, d = use[0]; W, H = max(4, w), max(4, h)
        img = Image.frombytes("RGBA", (W, H), d, "bcn", (1,) if bc == 3 else (3,)).convert("RGB")
        return img.crop((0, 0, w, h))
    t = ua.texture_image(p, ex)
    if t is None: raise ValueError(f"{os.path.basename(path)}: {ex['name']} has no picture that can be read")
    us, vs, data, pal = t
    im = Image.frombytes("P", (us, vs), bytes(data)); im.putpalette([c for rgb in pal for c in rgb]); return im.convert("RGB")


def _lazy(path, index): return lambda: _decode(path, index)


def _scan_packages(files, found):
    pk = []
    for path in files:
        stem = os.path.splitext(os.path.basename(path))[0]; m = re.match(r"(?i)nabhd_(.+?)(_\d+)?$", stem)
        package = m.group(1) if m else stem
        try: p = _package(path)
        except (uepkg.PackageError, OSError, ValueError) as e: print(f"note: {path}: {e}", file=sys.stderr); continue
        for i, ex in enumerate(p.exports):
            if ex["size"] <= 0 or p.class_name_of(ex["cls"]) != "Texture": continue
            outer = p.outer_path(ex); name = f"{package}.{outer + '.' if outer else ''}{ex['name']}".lower()
            found.setdefault(name, _lazy(path, i)); pk.append((stem, name))
    return pk


def _table(folder, found, packages):
    """NabHD.txt: <texture>=<NabHD_package.Group.Name>;<masked> or <texture>;<...>: every other name that uses a picture of the set."""
    for dp, _, fs in os.walk(folder):
        for f in fs:
            if f.lower() != "nabhd.txt": continue
            for l in open(os.path.join(dp, f), encoding="latin-1"):
                if l.startswith("#") or not l.strip(): continue
                name, sep, rest = l.strip().partition("=") if "=" in l else l.strip().partition(";")
                hd = rest.split(";")[0].strip().lower(); mine = name.strip().lower()
                m = re.match(r"(?i)nabhd_(.+?)(_\d+)?\.(.*)$", hd)
                if m and mine not in found and f"{m.group(1)}.{m.group(3)}".lower() in found: found[mine] = found[f"{m.group(1)}.{m.group(3)}".lower()]


def scan(path):
    from PIL import Image
    path = os.path.abspath(path)
    if not os.path.isdir(path): raise SystemExit(f"no such folder: {path}")
    found = {}; kinds = []
    if os.path.exists(os.path.join(path, "index.json")):
        import json
        for r in json.load(open(os.path.join(path, "index.json"))):
            p = os.path.join(path, "recipe4", f"{r['id']:05d}.png")
            if os.path.exists(p):
                for n in r.get("names", [r["name"]]): found[n.lower()] = p
        kinds.append("a work folder of gen_hd.py")
    pics = []; pkgs = []
    for dp, _, fs in os.walk(path):
        for f in sorted(fs):
            low = f.lower()
            if low.endswith(PICTURES): pics.append(os.path.join(dp, f))
            elif low.endswith(PACKAGES) and not re.match(r"(?i)nabnrm", low): pkgs.append(os.path.join(dp, f))
    if "recipe4" in {os.path.basename(os.path.dirname(x)) for x in pics}: pics = [x for x in pics if "recipe4" not in x.split(os.sep) and "recipe" not in x.split(os.sep)]
    for f in pics:
        rel = os.path.splitext(os.path.relpath(f, path))[0].replace(os.sep, ".").lower()
        if rel not in found and rel.count(".") >= 1: found[rel] = f
    if pics: kinds.append(f"{len(pics)} pictures")
    if pkgs:
        n0 = len(found); _scan_packages(sorted(pkgs), found); _table(path, found, pkgs); kinds.append(f"{len(pkgs)} texture packages")
    return found, ", ".join(kinds) or "nothing readable"


def picture(source):
    """The set's picture as a PIL image."""
    from PIL import Image
    im = source() if callable(source) else Image.open(source)
    return im.convert("RGB")
