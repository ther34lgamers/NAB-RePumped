#!/usr/bin/env python3
"""Generate the NAB RePumped materials layer's game-derived assets (kept out of git, written under build/).

  gen_materials.py generate [--game DIR] [--list src/materials/nab-materials.txt] [--mesh-list src/materials/nab-mesh-materials.txt]
                            [--out build/materials] [--only SUBSTR]
  gen_materials.py from-all-maps [--game DIR]     print the list: every texture on a BSP surface of any map (skies, flares, neon, liquids excluded)
  gen_materials.py from-map <Map> [--game DIR]    the same for one map
  gen_materials.py classes [--list ...]           print each listed texture's material class (no output files)

The list file has one texture per line:   Package.Group.Name  [class=fabric|metal|stone|plastic|graphic|painted] [strength=..] [spec=..] [gloss=..] [metal=..]
Mesh skins have their own list (--mesh-list, classes labelled by eye; a name in both lists takes the mesh list's line): they are
taken from <game>/System/<Package>.u first (the package the engine loads under that name), the level textures from
<game>/Textures/<Package>.utx first; either falls back to the other.
For each texture the diffuse is exported from its package, its material class is decided from the colours and
texture statistics (tools/material_maps.py: fabric, metal, stone, plastic, graphic, painted), and a normal map is derived and
written as a DXT5nm DDS (tools/bcn.py: x in alpha, y in green; true 8-bit precision, which the palettised PNG import did not
have). Output: build/materials/NabNrm<K>/{Classes,Textures} (packages built by scripts/build-all.sh) and
build/materials/System/NabMaterials.txt with one row per texture:
    Package.Group.Name=NabNrm<K>.NabNormals.<map>;<spec>;<gloss>;<metal>[;NabNrmHD<K>.NabHD.<hd>]
The NabCompat native (744) assigns the normal map as the texture's BumpMap and stores spec/gloss/metal in the normal map's
Specular, Diffuse (gloss/16) and Alpha (1-metal) properties, which the patched XOpenGLDrv reads.
Logos and emblems (class graphic, up to 256x256) also get a contour-smoothed 2x copy of the diffuse in the texture's own palette
(material_maps.hd_diffuse, packages NabNrmHD<K>); the native installs it as the texture's high-resolution mip set (CompMips, format
P8), which the engine scales so the mapping is unchanged.
"""
import argparse, itertools, json, os, re, subprocess, sys, tempfile, shutil
here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
import uepkg, uepkg_assets
import numpy as np
from PIL import Image
import bcn, material_maps as mm, hd_set

CHUNK = 240          # normal maps per generated package (NabNrm0, NabNrm1, ...): keeps each UCC compile and package file moderate

# texture groups / names that are not lit surfaces (or not worth relief): skies, lights and neon tubes, flares, liquids, effects, crowds
EXCLUDE_GROUPS = {"skies", "sky", "skybox", "planets", "flares", "lensflar", "liquids", "water", "lava", "fx", "effects", "effect",
                  "lights", "light", "environments", "environment"}
EXCLUDE_NAME = re.compile(r"(?i)neon|flare|sky|crowd")         # crowd: photos of an audience (backdrops), not surfaces


def full_name(p, im):
    parts = [im["name"]]; o = im["package"]
    while o < 0:
        x = p.imports[-o - 1]; parts.append(x["name"]); o = x["package"]
    return ".".join(reversed(parts))


def poly_textures(path):
    """Textures on the brush polygons (Polys exports) of a map: exactly what its BSP surfaces use. Returns a set of full names
    (imports only; textures stored inside the map itself are skipped)."""
    return set(poly_texture_flags(path))


def poly_texture_flags(path):
    """As poly_textures, with each texture's polygon flags: {full name: [PolyFlags of each polygon it is on]} (PF_Masked 0x2: the
    surface draws palette entry 0 as a hole whether or not the texture is bMasked)."""
    p = uepkg.Package(path); used = {}
    for ex in p.exports:
        if p.class_name_of(ex["cls"]) != "Polys" or ex["size"] <= 0: continue
        r = uepkg.Reader(p.data, ex["offset"])
        try:
            if ex["flags"] & 0x02000000:                      # RF_HasStack: state frame (Node, StateNode, ProbeMask, LatentAction[, Offset])
                node = r.ci(); r.ci(); r.p += 12
                if node: r.ci()
            uepkg_assets.read_props(p, r)
            n = r.i32(); r.i32()
            for _ in range(n):                                # FPoly: NumVertices, Base, Normal, TextureU, TextureV, Vertex[n], PolyFlags, Actor, Texture, ItemName, iLink, iBrushPoly, PanU, PanV
                nv = r.ci(); r.p += 48 + 12 * nv; pf = r.u32(); r.ci(); tex = r.ci(); r.ci(); r.ci(); r.ci(); r.p += 4
                if not 0 < nv <= 16: raise ValueError("bad poly")
                if tex < 0: used.setdefault(full_name(p, p.imports[-tex - 1]), []).append(pf)
        except (ValueError, IndexError):
            print(f"note: {os.path.basename(path)}: unreadable polygon list {ex['name']}", file=sys.stderr)
    return used


def surface_texture(name):
    parts = name.split("."); g = parts[-2].lower() if len(parts) >= 3 else ""
    return not (g in EXCLUDE_GROUPS or parts[0].lower() in ("flares", "engine", "lights") or EXCLUDE_NAME.search(parts[-1]))


def map_files(game):
    d = os.path.join(game, "Maps")
    return [os.path.join(d, f) for f in sorted(os.listdir(d)) if f.lower().endswith((".nrf", ".unr"))]


def all_maps(game):
    allt = set()
    for f in map_files(game):
        try: allt |= poly_textures(f)
        except uepkg.PackageError: continue                 # Nerf.nrf: file version 63
    return sorted(t for t in allt if surface_texture(t))


def from_map(game, mapname):
    path = next((f for f in map_files(game) if os.path.splitext(os.path.basename(f))[0].lower() == mapname.lower()), None)
    if not path: sys.exit(f"map {mapname} not found in {game}/Maps")
    for t in sorted(poly_textures(path)):
        if surface_texture(t): print(t)


def parse_list(path):
    out = []
    for l in open(path, encoding="utf-8"):
        l = l.split("#")[0].strip()
        if not l: continue
        t = l.split(); opts = {}
        for x in t[1:]:
            k, _, v = x.partition("="); opts[k.lower()] = v or True
        out.append((t[0], opts))
    return out


def find_utx(game, pkg, system_first=False):
    """<game>/Textures/<pkg>.utx or <game>/System/<pkg>.u (system_first: the .u first), matched case-insensitively (map imports and
    file names disagree on case; Linux is case-sensitive)."""
    where = [("Textures", ".utx"), ("System", ".u")]
    for sub, ext in (where[::-1] if system_first else where):
        d = os.path.join(game, sub)
        for f in os.listdir(d):
            if f.lower() == pkg.lower() + ext: return os.path.join(d, f)
    return None


def material_for(img, group, opts, name=""):
    m = mm.classify(img, group, name.split(".")[-1])
    if "class" in opts:
        f = m.feats; m = mm.preset(opts["class"]); m.feats = f
    for k in ("strength", "spec", "gloss", "metal"):
        if k in opts: setattr(m, k, float(opts[k]))
    return m


def upsample_for(img, m):
    """2x for small textures and for clean art with strong design edges (logos, emblems: their contours are smoothed at 2x),
    1x otherwise (DXT5nm keeps full precision, so ordinary surfaces stay smooth at 1x). Keeps the packages near 1 GB."""
    n = img.width * img.height
    if n <= 128 * 128: return 2
    if n <= 256 * 256 and (m.kind == "graphic" or (m.feats["edge"] > 0.2 and m.feats["rough"] < 0.03)): return 2
    return 1


def safe(n):
    return "".join(c if (c.isalnum() or c == "_") else "_" for c in n)


def export_textures(game, items, tmp, system_first=False):
    """Yield (name, opts, PIL image) for every listed texture that can be exported, grouped by package."""
    bypkg = {}
    for name, opts in items: bypkg.setdefault(name.split(".")[0].lower(), []).append((name, opts))
    for pkg, its in sorted(bypkg.items()):
        utx = find_utx(game, pkg, system_first)
        if not utx: print(f"skip {pkg}: no {pkg}.utx or .u ({len(its)} textures)", file=sys.stderr); continue
        sub = os.path.join(tmp, pkg)
        r = subprocess.run([sys.executable, "-I", os.path.join(here, "uepkg_assets.py"), "export", utx, sub, "--only", ",".join(sorted({n.split(".")[-1] for n, _ in its}))],
                           stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)
        if r.returncode != 0:
            print(f"skip {pkg}: {r.stderr.strip().splitlines()[-1] if r.stderr.strip() else 'export failed'} ({len(its)} textures)", file=sys.stderr); continue
        files = os.listdir(sub)
        for name, opts in its:
            leaf = name.split(".")[-1]; group = name.split(".")[-2] if name.count(".") >= 2 else ""
            cand = [f for f in files if f.lower() == f"{group}.{leaf}.pcx".lower()] or [f for f in files if f.lower().endswith("." + leaf.lower() + ".pcx") or f.lower() == leaf.lower() + ".pcx"]
            if not cand: print(f"skip {name}: not exported", file=sys.stderr); continue
            yield name, group, opts, Image.open(os.path.join(sub, cand[0]))
        shutil.rmtree(sub, ignore_errors=True)


def lists(listfile, meshfile, only=None):
    """(level entries, mesh entries); a name in both lists is taken from the mesh list."""
    mesh = parse_list(meshfile) if meshfile and os.path.exists(meshfile) else []
    names = {n.lower() for n, _ in mesh}
    level = [e for e in parse_list(listfile) if e[0].lower() not in names]
    keep = lambda es: [e for e in es if not only or only.lower() in e[0].lower()]
    return keep(level), keep(mesh)


def hd_normal(img, m, big_path, up=2):
    """The normal field from the larger picture (tools/gen_hd.py: <work>/recipe4/<id>.png, 4x), at `up` times the
    original's size: the relief follows what is drawn there (firm edges, redrawn rough detail). The preset's strengths, blur and cap
    stay in the original's texel units; only normal_field's enlargement of the original's brightness is replaced by the larger
    picture's, reduced to `up`. Scaled to the map made from the original's mean tilt (at most doubled), then held to the preset's cap:
    the relief already judged good stays (The Fallen's method, docs/TEXTURE_UPSCALING.md section 12). None if the sizes do not fit."""
    big = np.asarray(hd_set.picture(big_path), np.float32) / 255; q = big.shape[0] // (img.height * up)
    if q < 1 or big.shape[0] != img.height * up * q or big.shape[1] != img.width * up * q: return None
    hl = big.reshape(img.height * up, q, img.width * up, q, 3).mean((1, 3)) @ mm.LUMA; keep = mm._wrap_resize
    mm._wrap_resize = lambda h, u: hl if (u == up and h.shape == (img.height, img.width)) else keep(h, u)
    try: nx, ny = mm.normal_field(img, m, up)
    finally: mm._wrap_resize = keep
    ox, oy = mm.normal_field(img, m, 1); told, tnew = float(np.hypot(ox, oy).mean()), float(np.hypot(nx, ny).mean())
    if tnew > 1e-5 and told > tnew:
        g = min(told / tnew, 2.0); nx, ny = nx * g, ny * g
        if m.tilt_cap > 0:
            t = np.sqrt(nx * nx + ny * ny) + 1e-9; f = np.where(t > m.tilt_cap, m.tilt_cap / t, 1.0); nx, ny = (nx * f).astype(np.float32), (ny * f).astype(np.float32)
    return nx, ny


def hd_pictures(path):
    """({texture name lower: the larger picture's file or loader}, what the folder holds): an upscaled set (tools/hd_set.py): pictures
    named after the textures, texture packages, or the work folder of gen_hd.py."""
    return hd_set.scan(path)


def generate(game, listfile, out, only=None, meshfile=None, hd=None, hd_up=2):
    """hd: gen_hd.py's work folder (NAB-RePumped-4x): normal maps from the larger pictures at hd_up times the original's size, and
    no smoothed 2x logos (the larger pictures replace them; the reflection values are the same as without)."""
    entries, mesh = lists(listfile, meshfile, only)
    hdp, what = hd_pictures(hd) if hd else ({}, "")
    if hd: print(f"upscaled set {hd}: {what}; larger pictures of {len(hdp)} textures: their normal maps are made from them at {hd_up}x (the others from the original's, with the 2x logos)")
    used = 0
    for d in os.listdir(out) if os.path.isdir(out) else []:
        if d.startswith("NabNrm") or d == "System": shutil.rmtree(os.path.join(out, d), ignore_errors=True)
    kinds = {}; made = []; aliases = []; seen = {}; params = {}; hds = []
    stage = os.path.join(out, "_stage"); shutil.rmtree(stage, ignore_errors=True); os.makedirs(stage)
    with tempfile.TemporaryDirectory() as tmp:
        for name, group, opts, img in itertools.chain(export_textures(game, entries, tmp), export_textures(game, mesh, tmp, True)):
            if img.width * img.height > 1024 * 1024 or min(img.width, img.height) < 2: continue
            short = "N_" + safe(name.split(".")[0]) + "_" + safe(group) + "_" + safe(name.split(".")[-1])
            if short.lower() in seen:                                           # same texture spelled with different case in different maps
                aliases.append((name, seen[short.lower()])); continue
            m = material_for(img, group, opts, name)
            up = upsample_for(img, m)
            while min(img.width, img.height) * up < 4: up *= 2                     # DXT blocks are 4x4
            f = hd_normal(img, m, hdp[name.lower()], hd_up) if name.lower() in hdp and not m.mortar else None
            used += f is not None
            nx, ny = f if f else mm.normal_field(img, m, up)
            H, W = nx.shape
            bcn.write_dds(os.path.join(stage, short + ".dds"), W, H, bcn.normal_mips(nx, ny))
            kinds[m.kind] = kinds.get(m.kind, 0) + 1
            if not f and mm.wants_hd(m, img):
                mm.hd_diffuse(img).save(os.path.join(stage, "H" + short[1:] + ".pcx")); hds.append("H" + short[1:])
            seen[short.lower()] = short; made.append((name, short)); params[short] = (m.spec, m.gloss, m.metal, m.kind)
    rows = []; where = {}
    for k in range(0, len(made), CHUNK):
        pk = f"NabNrm{k // CHUNK}"; pdir = os.path.join(out, pk); os.makedirs(os.path.join(pdir, "Textures")); os.makedirs(os.path.join(pdir, "Classes"))
        lines = [f"// GENERATED by tools/gen_materials.py from the player's game install -- do not commit.", f"class {pk} extends Object;", ""]
        for name, short in made[k:k + CHUNK]:
            shutil.move(os.path.join(stage, short + ".dds"), os.path.join(pdir, "Textures", short + ".dds"))
            lines.append(f"#exec TEXTURE IMPORT NAME={short} FILE=Textures\\{short}.dds GROUP=NabNormals")
            where[short] = pk; rows.append((name, short))
        open(os.path.join(pdir, "Classes", pk + ".uc"), "w", encoding="latin-1").write("\n".join(lines) + "\n")
    hdwhere = {}
    for k in range(0, len(hds), CHUNK):
        pk = f"NabNrmHD{k // CHUNK}"; pdir = os.path.join(out, pk); os.makedirs(os.path.join(pdir, "Textures")); os.makedirs(os.path.join(pdir, "Classes"))
        lines = [f"// GENERATED by tools/gen_materials.py from the player's game install -- do not commit.", f"class {pk} extends Object;", ""]
        for h in hds[k:k + CHUNK]:
            shutil.move(os.path.join(stage, h + ".pcx"), os.path.join(pdir, "Textures", h + ".pcx"))
            lines.append(f"#exec TEXTURE IMPORT NAME={h} FILE=Textures\\{h}.pcx GROUP=NabHD")
            hdwhere["N" + h[1:]] = f"{pk}.NabHD.{h}"
        open(os.path.join(pdir, "Classes", pk + ".uc"), "w", encoding="latin-1").write("\n".join(lines) + "\n")
    shutil.rmtree(stage, ignore_errors=True)
    rows += aliases
    os.makedirs(os.path.join(out, "System"), exist_ok=True)
    with open(os.path.join(out, "System", "NabMaterials.txt"), "w", encoding="latin-1") as f:
        f.write("# diffuse=normal map;reflection strength;gloss exponent;metal tint[;2x diffuse]   (generated by tools/gen_materials.py)\n")
        for name, sh in rows:
            s, g, mt, kind = params[sh]
            f.write(f"{name}={where[sh]}.NabNormals.{sh};{s:.3f};{g:.1f};{mt:.2f}" + (f";{hdwhere[sh]}" if sh in hdwhere else "") + "\n")
    with open(os.path.join(out, "System", "NabMaterialClasses.txt"), "w", encoding="latin-1") as f:
        for name, sh in rows: f.write(f"{params[sh][3]:8} {name}\n")
    print("material classes:", dict(sorted(kinds.items())))
    if hd: print(f"{used} of {len(made)} normal maps from the set's larger pictures, {len(made) - used} from the original's")
    print(f"generated {len(made)} normal maps in {(len(made) + CHUNK - 1) // CHUNK} packages, {len(hds)} smoothed 2x logos in {(len(hds) + CHUNK - 1) // CHUNK} -> {out}")


def classes(game, listfile, meshfile=None):
    entries, mesh = lists(listfile, meshfile)
    with tempfile.TemporaryDirectory() as tmp:
        for name, group, opts, img in itertools.chain(export_textures(game, entries, tmp), export_textures(game, mesh, tmp, True)):
            m = material_for(img, group, opts, name); print(f"{m.kind:8} {name}")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    g = sub.add_parser("generate"); m = sub.add_parser("from-map"); m.add_argument("map"); al = sub.add_parser("from-all-maps"); c = sub.add_parser("classes")
    root = os.path.dirname(here)
    for s in (g, m, al, c): s.add_argument("--game", default=os.environ.get("NAB_GAME_DIR", os.path.expanduser("~/Games/Nerf Arena Blast")))
    for s in (g, c): s.add_argument("--list", default=os.path.join(root, "src/materials/nab-materials.txt"))
    for s in (g, c): s.add_argument("--mesh-list", default=os.path.join(root, "src/materials/nab-mesh-materials.txt"))
    g.add_argument("--out", default=os.path.join(root, "build/materials")); g.add_argument("--only")
    g.add_argument("--hd", help="an upscaled texture set (tools/hd_set.py): a folder of pictures named Package.Group.Name.png, of texture packages (NabHD_*.u or the originals' names) or the work folder of gen_hd.py: normal maps from its larger pictures")
    g.add_argument("--hd-up", type=int, default=2, help="with --hd: the normal maps' size, times the original's (default 2)")
    a = ap.parse_args()
    if a.cmd == "generate": generate(a.game, a.list, a.out, a.only, a.mesh_list, a.hd, a.hd_up)
    elif a.cmd == "from-all-maps": print("\n".join(all_maps(a.game)))
    elif a.cmd == "classes": classes(a.game, a.list, a.mesh_list)
    else: from_map(a.game, a.map)


if __name__ == "__main__":
    main()
