# Materials

"Materials" here means relief (normal maps) and reflections, drawn by the renderers on level textures and, where the port supports it, on the skins of characters, weapons and pickups. Every normal map is computed from the original's textures, so it can't ship with a release: you make them on your own computer, for your own use. **Don't commit them and don't share them**; they're derived from other people's art.

## How it works

`tools/gen_materials.py` reads the textures and sorts each one into a kind of material (fabric, metal, stone, plastic, painted, graphic and so on) from its colours and structure; the lists of textures and their kinds are in `src/materials/`. It then writes a normal map per texture, compressed as DXT5 (which both the 227 and 469 renderers read), plus the reflection values, and packs them into script packages the engine loads. `tools/material_maps.py` holds the recipes per kind, `tools/bcn.py` does the compression.

It needs python3 with NumPy, SciPy and Pillow:

```
sudo apt install python3-numpy python3-scipy python3-pil
```

## What you get

`NabNrm0.u` to `NabNrm22.u`: about 4,700 normal maps with their reflection values, for every texture on a surface in any map and for the mesh skins of players, weapons and pickups. With them comes `NabMaterials.txt`, the table the engine reads, and `NabNrmHD0.u` and up, smoothed 2x copies of the flat-colour logos (made only from the original's pictures). The texture lists are `src/materials/nab-materials.txt` and `src/materials/nab-mesh-materials.txt`.

## Making them

From a clone of this repository, after `scripts/build-release.sh` or `scripts/fetch-deps.sh` has fetched the engine's script compiler:

```
scripts/make-materials.sh --game-dir "<your Nerf Arena Blast folder>"
scripts/make-materials.sh --game-dir "<your Nerf Arena Blast folder>" --hd "<an upscaled texture set>"
```

`--game-dir` is the folder with `System`, `Maps` and `Textures` (default `NAB_GAME_DIR`, else `~/Games/Nerf Arena Blast`). The packages land in `build/out-merged/NabNrm*.u`, the table in `build/materials/System/NabMaterials.txt`; `--install "<folder>"` copies both into that folder's `System`, replacing older `NabNrm` packages. It takes a few minutes.

* **From the original's textures** (no `--hd`): each normal map comes from the texture's own pixels.
* **From an upscaled set** (`--hd`): each map is made from the set's larger picture, at twice the original's size (`--hd-up 4` for four times), so the relief follows the finer detail. Textures the set lacks keep the maps made from the original. The set can be a folder of pictures named `Package.Group.Name.png` (also `.tga`, `.bmp`, `.jpg`, `.dds`) at 2x or more, which is what any upscaler writes out; a folder of texture packages under the originals' names (`Package.utx`); `NabHD_*.u` packages with their `NabHD.txt` (as `tools/gen_hd.py` makes them); or the work folder of `tools/gen_hd.py`.

The generator only reads the set; install the set's own pictures the way the set says (for `NabHD_*.u` packages: into `System`, with `NabHD.txt`).

## Installing them

* **Windows, Linux and macOS:** copy `NabNrm*.u` and `NabMaterials.txt` into the `System` folder of your Nerf Arena Blast folder, the one the launcher asked for (`--install` on that folder does it). The engine looks there, the setup's files stay untouched, and updates keep them. Then switch them on in Options > Graphics (Materials, Bump Strength, Reflections); XOpenGL draws them.
* **Android:** the same files go into `System` inside the app's data folder (`/sdcard/NerfArenaBlast/System` by default).

To check: after a map loads, the engine log says `NabCompat: ... material entries loaded` and `materials applied to ... textures`.
