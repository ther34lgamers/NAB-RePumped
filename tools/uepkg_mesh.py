#!/usr/bin/env python3
"""Decode LodMesh objects from Unreal Engine 1 packages (v68/69), and plain Mesh objects from early Unreal 1
packages (v61, decode_mesh61), and write them back out as the
Unreal `.3d` import pair (`<name>_d.3d` triangles, `<name>_a.3d` animation frames) that UCC's
`#exec MESH IMPORT` consumes. Lets NAB's own meshes (which exist only inside its compiled packages)
be rebuilt by the 469e toolchain without the artists' original files.

  uepkg_mesh.py list    <pkg>
  uepkg_mesh.py info    <pkg> <MeshName>
  uepkg_mesh.py export  <pkg> <outdir> [--only Name,Name]     -> <outdir>/<Name>_d.3d, <Name>_a.3d

Serialization (UMesh + ULodMesh, package version 68):
  UPrimitive: FBox(6 float + valid byte), FSphere(4 float)
  UMesh: Verts(lazy, 4-byte packed 11/11/10), Tris(lazy, 16), AnimSeqs, Connects(lazy, 8),
         FBox, FSphere, VertLinks(lazy, 4), Textures(refs), BoundingBoxes[], BoundingSpheres[],
         FrameVerts, AnimFrames, AndFlags, OrFlags, Scale, Origin, RotOrigin, CurPoly, CurVertex,
         TextureLOD[]
  ULodMesh: CollapsePointThus[w], FaceLevel[w], Faces[4w], CollapseWedgeThus[w], Wedges[4],
         Materials[8], SpecialFaces[4w], ModelVerts, SpecialVerts, MeshScaleMax, LODHysteresis,
         LODStrength, LODMinVerts, LODMorph, LODZDisplace, RemapAnimVerts[w], OldFrameVerts
The decoder must consume the export to its last byte, otherwise it refuses.
"""
import os, struct, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import uepkg

# PolyFlags <-> .3d triangle type (only the combinations that are known to round-trip)
PF = {0: 0, 0x100: 1, 0x4: 2, 0x2: 3, 0x40: 4, 0x1: 8}
# Unreal 1 (v61) triangles keep PF_TwoSided beside translucent/masked/placeholder (Klingon Honor Guard: all 156 meshes)
PF61 = {**PF, 0x104: 2, 0x102: 3, 0x101: 8}


class Mesh:
    pass


def decode(p, ex):
    d, base = p.data, ex["offset"]; r = uepkg.Reader(d, base); m = Mesh()
    m.name = ex["name"]
    if r.ci() != 0: raise ValueError("mesh has tagged properties; unsupported")        # None terminator
    def box():
        v = struct.unpack("<6fB", d[r.p:r.p + 25]); r.p += 25; return v
    def sphere():
        v = struct.unpack("<4f", d[r.p:r.p + 16]); r.p += 16; return v
    def lazy(size):
        end = r.i32(); n = r.ci(); s = r.p
        if end != s + n * size: raise ValueError(f"lazy array size mismatch ({end - base} vs {s - base + n * size})")
        raw = d[s:s + n * size]; r.p = s + n * size; return n, raw
    def words():
        n = r.ci(); v = list(struct.unpack("<%dH" % n, d[r.p:r.p + 2 * n])); r.p += 2 * n; return v
    def fl():
        v = struct.unpack("<f", d[r.p:r.p + 4])[0]; r.p += 4; return v
    m.box, m.sphere = box(), sphere()
    m.nverts, m.verts_raw = lazy(4)
    m.ntris, _ = lazy(16)
    m.seqs = []
    for _ in range(r.ci()):
        name, group = r.ci(), r.ci(); start, frames = r.i32(), r.i32()
        notifies = r.ci()
        if notifies: raise ValueError("animation notifies unsupported")
        m.seqs.append((p.names[name], p.names[group] if group else None, start, frames, fl()))
    lazy(8)                                                  # Connects
    box(); sphere()
    lazy(4)                                                  # VertLinks
    m.textures = [r.ci() for _ in range(r.ci())]
    for _ in range(r.ci()): box()
    for _ in range(r.ci()): sphere()
    m.frame_verts, m.anim_frames = r.i32(), r.i32()
    m.and_flags, m.or_flags = r.u32(), r.u32()
    m.scale = [fl() for _ in range(3)]; m.origin = [fl() for _ in range(3)]; m.rot = [r.i32() for _ in range(3)]
    m.cur_poly, m.cur_vert = r.i32(), r.i32()
    m.texture_lod = [fl() for _ in range(r.ci())]
    m.collapse_points = words(); m.face_level = words()
    nf = r.ci(); m.faces = [struct.unpack("<4H", d[r.p + 8 * i:r.p + 8 * i + 8]) for i in range(nf)]; r.p += 8 * nf
    m.collapse_wedges = words()
    nw = r.ci(); m.wedges = [struct.unpack("<HBB", d[r.p + 4 * i:r.p + 4 * i + 4]) for i in range(nw)]; r.p += 4 * nw
    nm = r.ci(); m.materials = [struct.unpack("<Ii", d[r.p + 8 * i:r.p + 8 * i + 8]) for i in range(nm)]; r.p += 8 * nm
    nsf = r.ci(); r.p += 8 * nsf; m.special_faces = nsf
    m.model_verts, m.special_verts = r.i32(), r.i32()
    m.mesh_scale_max = fl(); m.lod_hysteresis = fl(); m.lod_strength = fl(); m.lod_min_verts = r.i32()
    m.lod_morph = fl(); m.lod_zdisplace = fl()
    m.remap = words(); m.old_frame_verts = r.i32()
    if r.p - base != ex["size"]:
        raise ValueError(f"decoder consumed {r.p - base} of {ex['size']} bytes")
    if m.nverts != m.frame_verts * m.anim_frames:
        raise ValueError("vertex count != FrameVerts * AnimFrames")
    return m


def decode_mesh61(p, ex):
    """A plain Mesh from an early Unreal 1 package (v61: Klingon Honor Guard). Differs from the UMesh part above in
    three places: lazy arrays are a bare count and elements (no skip offset), every FSphere is three floats (no W),
    and a triangle (FMeshTri) is 20 bytes: three vertex words, three UV byte pairs, PolyFlags u32, TextureIndex i32.
    Animation notifies (Time float, Function name) are kept so the #exec MESH SEQUENCE/NOTIFY lines can be written."""
    d, base = p.data, ex["offset"]; end = base + ex["size"]; r = uepkg.Reader(d, base); m = Mesh()
    m.name = ex["name"]; m.v61 = True; m.special_faces = m.special_verts = 0
    if r.ci() != 0: raise ValueError("mesh has tagged properties; unsupported")
    def count(limit=1 << 24):
        n = r.ci()
        if not 0 <= n <= limit or r.p > end: raise ValueError(f"implausible count {n} at {r.p - base}")
        return n
    def fl(n=1):
        v = struct.unpack("<%df" % n, d[r.p:r.p + 4 * n]); r.p += 4 * n; return v[0] if n == 1 else list(v)
    def box():
        v = struct.unpack("<6fB", d[r.p:r.p + 25]); r.p += 25; return v
    m.box = box(); m.sphere = fl(3)
    m.nverts = count(); m.verts_raw = d[r.p:r.p + 4 * m.nverts]; r.p += 4 * m.nverts
    n = count(); m.tris = [struct.unpack("<3H6BIi", d[r.p + 20 * i:r.p + 20 * i + 20]) for i in range(n)]; r.p += 20 * n
    m.seqs = []
    for _ in range(count(4096)):
        name, group = r.ci(), r.ci(); start, frames = r.i32(), r.i32()
        notifies = []
        for _ in range(count(4096)):
            t = fl(); notifies.append((t, p.names[r.ci()]))
        m.seqs.append((p.names[name], p.names[group] if group else None, start, frames, fl(), notifies))
    n = count(); r.p += 8 * n                                # Connects
    box(); fl(3)
    n = count(); r.p += 4 * n                                # VertLinks
    m.textures = [r.ci() for _ in range(count(256))]
    n = count(); r.p += 25 * n                               # BoundingBoxes
    n = count(); r.p += 12 * n                               # BoundingSpheres
    m.frame_verts, m.anim_frames = r.i32(), r.i32()
    m.and_flags, m.or_flags = r.u32(), r.u32()
    m.scale = fl(3); m.origin = fl(3); m.rot = [r.i32() for _ in range(3)]
    m.cur_poly, m.cur_vert = r.i32(), r.i32()
    if r.p != end: raise ValueError(f"decoder consumed {r.p - base} of {ex['size']} bytes")
    if m.nverts != m.frame_verts * m.anim_frames: raise ValueError("vertex count != FrameVerts * AnimFrames")
    return m


def to_3d(m):
    """-> (data_file_bytes, anim_file_bytes)"""
    if getattr(m, "v61", False):                             # plain v61 Mesh: triangles carry UVs and flags directly
        tris = bytearray()
        for v0, v1, v2, u0, t0, u1, t1, u2, t2, pf, tex in m.tris:
            if pf not in PF61: raise ValueError(f"PolyFlags {pf:#x} has no known .3d type")
            tris += struct.pack("<3HBB6BBB", v0, v1, v2, PF61[pf], 0, u0, t0, u1, t1, u2, t2, tex, 0)
        head = struct.pack("<4H4I3I12s", len(m.tris), m.frame_verts, 0, 0, 0, 0, 0, 0, 0, 0, 0, b"\0" * 12)
        return head + bytes(tris), struct.pack("<2H", m.anim_frames, m.frame_verts * 4) + m.verts_raw
    if m.special_faces or m.special_verts: raise ValueError("special faces/vertices unsupported")
    tris = bytearray()
    for w0, w1, w2, mat in m.faces:
        pf, tex = m.materials[mat]
        if pf not in PF: raise ValueError(f"PolyFlags {pf:#x} has no known .3d type")
        wedges = [m.wedges[w] for w in (w0, w1, w2)]
        tris += struct.pack("<3HBB6BBB", *[w[0] for w in wedges], PF[pf], 0,
                            *[x for w in wedges for x in (w[1], w[2])], tex, 0)
    head = struct.pack("<4H4I3I12s", len(m.faces), m.frame_verts, 0, 0, 0, 0, 0, 0, 0, 0, 0, b"\0" * 12)
    anim = struct.pack("<2H", m.anim_frames, m.frame_verts * 4) + m.verts_raw
    return head + bytes(tris), anim


def meshes(path):
    p = uepkg.Package(path)
    for ex in p.exports:
        if ex["size"] > 0 and (p.class_name_of(ex["cls"]) == "LodMesh"
                               or (p.version < 62 and p.class_name_of(ex["cls"]) == "Mesh")):
            yield p, ex


def decode_any(p, ex):
    return decode_mesh61(p, ex) if p.class_name_of(ex["cls"]) == "Mesh" else decode(p, ex)


def main(a):
    if len(a) >= 3 and a[1] == "list":
        for p, ex in meshes(a[2]): print(f"{p.outer_path(ex) + '.' if p.outer_path(ex) else ''}{ex['name']}  ({ex['size']} bytes)")
    elif len(a) >= 4 and a[1] == "info":
        for p, ex in meshes(a[2]):
            if ex["name"].lower() == a[3].lower():
                m = decode_any(p, ex)
                if getattr(m, "v61", False):
                    print(f"{m.name}: {m.frame_verts} verts x {m.anim_frames} frames, {len(m.tris)} tris, "
                          f"polyflags {sorted({hex(t[9]) for t in m.tris})}, textures {len(m.textures)}, scale "
                          f"{[round(x, 4) for x in m.scale]}, origin {[round(x, 2) for x in m.origin]}, rot {m.rot}")
                    for s in m.seqs: print(f"  seq {s[0]} group={s[1]} start={s[2]} frames={s[3]} rate={s[4]:g} notifies={s[5]}")
                    continue
                print(f"{m.name}: {m.frame_verts} verts x {m.anim_frames} frames, {len(m.faces)} faces, {len(m.wedges)} wedges, "
                      f"materials {[(hex(f), t) for f, t in m.materials]}, seqs {m.seqs}, scale {[round(x, 4) for x in m.scale]}")
    elif len(a) >= 4 and a[1] == "export":
        only = {x.lower() for x in a[a.index("--only") + 1].split(",")} if "--only" in a else None
        os.makedirs(a[3], exist_ok=True); n = bad = 0
        for p, ex in meshes(a[2]):
            if only and ex["name"].lower() not in only: continue
            try:
                data, anim = to_3d(decode_any(p, ex))
            except Exception as e:
                bad += 1; print("skip", ex["name"], "-", e); continue
            open(os.path.join(a[3], ex["name"] + "_d.3d"), "wb").write(data)
            open(os.path.join(a[3], ex["name"] + "_a.3d"), "wb").write(anim); n += 1
        print(f"exported {n} mesh(es), skipped {bad}")
    else:
        print(__doc__); return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
