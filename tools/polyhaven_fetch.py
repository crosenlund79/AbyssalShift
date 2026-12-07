#!/usr/bin/env python3
"""Download the Poly Haven (CC0) asset library used by Abyssal Shift.

Reproduces assets/polyhaven/ from the public Poly Haven API: models as glTF
(.gltf + .bin + JPG PBR maps), tiling materials as JPG diffuse / OpenGL
normal / ARM (ambient occlusion, roughness, metalness) maps. Every file is
checked against the MD5 the API publishes, then JPG maps are re-encoded at
quality 88 (Poly Haven ships them at quality ~100; Godot VRAM-compresses
them on import, so the difference is not visible, but the repository is
about four times smaller). Needs Pillow. Run from the repository root:

    python3 tools/polyhaven_fetch.py            # fetch what is missing
    python3 tools/polyhaven_fetch.py --force    # fetch everything again

The asset list and the resolution chosen for each asset live in LIBRARY
below; assets/polyhaven/CATALOGUE.md documents them. Development tool only
(tools/ is excluded from exports). Needs network access to api.polyhaven.com
and dl.polyhaven.org.
"""
import hashlib
import io
import json
import os
import sys
import urllib.request

API = "https://api.polyhaven.com"
ROOT = os.path.join("assets", "polyhaven")
HEADERS = {"User-Agent": "abyssal-shift-asset-fetch/1.0"}

# id: resolution. Models go to models/<id>/, textures to materials/<id>/.
MODELS = {
    "modular_industrial_pipes_01": "2k",
    "modular_pipes": "2k",
    "modular_electric_cables": "2k",
    "modular_airduct_rectangular_01": "2k",
    "modular_airduct_circular_01": "2k",
    "power_box_01": "1k",
    "industrial_microscope": "1k",
    "metal_toolbox": "1k",
    "tool_cart": "2k",
    "worn_metal_rack": "2k",
    "korean_fire_extinguisher_01": "1k",
    "fire_alarm": "1k",
    "industrial_wall_sconce": "1k",
    "desk_lamp_arm_01": "1k",
    "potted_plant_04": "1k",
    "binder_notebook": "1k",
    "metal_office_desk": "2k",
    "coast_rocks_03": "2k",
}
MATERIALS = {
    "metal_plate": "2k",
    "rubber_tiles": "2k",
    "rusty_metal_sheet": "2k",
    "rusty_metal_02": "2k",
    "rusty_metal_06": "2k",
    "rusty_metal_grid": "2k",
    # rocky ground selection (geologically plausible on the sea floor)
    "coral_gravel": "2k",      # biogenic rubble, shelf site A
    "rock_ground": "2k",       # fine dark gravelly sediment, sites B and C
    "rock_face_03": "2k",      # exposed rock: outcrops, fracture and trench walls
    "gray_rocks": "2k",        # angular talus / basalt breccia
}
# Processed after download; skipped unless --force (then process again):
#   blender -b --factory-startup -P tools/blender_decimate.py -- \
#     assets/polyhaven/models/coast_rocks_03/coast_rocks_03_2k.gltf <same path> 0.1
# and delete the full-resolution coast_rocks_03.bin.
PROCESSED = {"coast_rocks_03"}
JPG_QUALITY = 88
MAPS = {"Diffuse": "diff", "nor_gl": "nor_gl", "arm": "arm"}


def _get(url):
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=120) as r:
        return r.read()


def _recompress(data):
    from PIL import Image
    im = Image.open(io.BytesIO(data))
    out = io.BytesIO()
    im.save(out, "JPEG", quality=JPG_QUALITY, subsampling=0, optimize=True)
    return out.getvalue() if out.tell() < len(data) else data


def _fetch(url, md5, dest, force):
    if not force and os.path.exists(dest):
        return False
    data = _get(url)
    if hashlib.md5(data).hexdigest() != md5:
        raise RuntimeError("MD5 mismatch for " + url)
    if dest.endswith(".jpg"):
        data = _recompress(data)
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    with open(dest, "wb") as f:
        f.write(data)
    return True


def main():
    force = "--force" in sys.argv
    manifest = {}
    for aid, res in MODELS.items():
        if aid in PROCESSED and not force:
            print(f"{aid}: processed copy kept")
            continue
        info = json.loads(_get(f"{API}/info/{aid}"))
        files = json.loads(_get(f"{API}/files/{aid}"))
        g = files["gltf"][res]["gltf"]
        d = os.path.join(ROOT, "models", aid)
        n = int(_fetch(g["url"], g["md5"], os.path.join(d, os.path.basename(g["url"])), force))
        for rel, inc in g["include"].items():
            n += int(_fetch(inc["url"], inc["md5"], os.path.join(d, rel), force))
        manifest[aid] = {"type": "model", "name": info["name"], "res": res, "authors": info["authors"]}
        print(f"{aid}: {res}, {n} file(s) downloaded")
    for aid, res in MATERIALS.items():
        info = json.loads(_get(f"{API}/info/{aid}"))
        files = json.loads(_get(f"{API}/files/{aid}"))
        d = os.path.join(ROOT, "materials", aid)
        n = 0
        for key, short in MAPS.items():
            f = files[key][res]["jpg"]
            n += int(_fetch(f["url"], f["md5"], os.path.join(d, f"{aid}_{short}_{res}.jpg"), force))
        manifest[aid] = {"type": "material", "name": info["name"], "res": res, "authors": info["authors"]}
        print(f"{aid}: {res}, {n} file(s) downloaded")
    path = os.path.join(ROOT, "sources.json")
    if os.path.exists(path):
        with open(path) as f:
            manifest = {**json.load(f), **manifest}
    with open(path, "w") as f:
        json.dump(manifest, f, indent=1, sort_keys=True)


if __name__ == "__main__":
    main()
