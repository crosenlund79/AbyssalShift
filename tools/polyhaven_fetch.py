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
    # --- consolidated baseline (2026-12-08): remaining commissioned assets
    # exterior geology (scans; the large ones are decimated, see PROCESSED)
    "coast_rocks_02": "2k",
    "rock_face_01": "2k",
    "rock_face_02": "2k",
    "sand_rocks_small_01": "2k",
    "boulder_01": "2k",
    "rock_07": "2k",
    "rock_09": "2k",
    "moon_rock_01": "2k",
    "moon_rock_03": "2k",
    "moon_rock_05": "2k",
    "namaqualand_boulder_04": "2k",
    "stone_01": "1k",
    "lambis_shell": "1k",
    # engineering, electrical, lighting, tools
    "utility_box_01": "1k",
    "retro_multimeter": "1k",
    "bench_vice_01": "1k",
    "adjustable_wrench": "1k",
    "pipe_wrench": "1k",
    "pliers": "1k",
    "screwdrivers_02": "1k",
    "measuring_tape_01": "1k",
    "small_oil_can_01": "1k",
    "Drill_01": "1k",
    "mounted_fluorescent_lights": "1k",
    "industrial_wall_lamp": "1k",
    "industrial_caged_sconce": "1k",
    # storage, spares, research, emergency
    "industrial_pastic_container": "1k",
    "plastic_crate_03": "1k",
    "circuit_board": "1k",
    "lightbulb_led": "1k",
    "clipboard": "1k",
    "office_notepads": "1k",
    "stationery_supplies": "1k",
    "magnifying_glass_01": "1k",
    "medical_box": "1k",
    "life_jacket": "1k",
    "pastic_torch_6v": "1k",
    # living quarters and belongings
    "potted_plant_01": "1k",
    "potted_plant_02": "1k",
    "modified_thermos": "1k",
    "long_life_food": "1k",
    "alarm_clock_01": "1k",
    "round_spectacles": "1k",
    "throw_pillows_01": "1k",
    "wicker_basket_02": "1k",
    "rubber_boots": "1k",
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
    # --- consolidated baseline (2026-12-08)
    # seabed: shelf sand and ripples, volcanic caldera, abyssal ooze and walls
    "aerial_beach_01": "2k",   # rippled sand (shelf A)
    "coast_sand_01": "2k",     # pebbly coastal sand (shelf A)
    "low_tide_rocks": "2k",    # dark gritty volcaniclastic sand (B)
    "dark_rock": "2k",         # jagged black lava / basalt (B)
    "dark_rock_02": "2k",      # fractured basalt (B, trench wall)
    "dry_riverbed_rock": "2k", # jointed bedrock slabs (B fracture field)
    "rock_face_04": "2k",      # fractured dark rock face (C trench wall)
    "ground_grey": "2k",       # fine pale-grey ooze (C abyssal plain)
    "seaside_rock": "2k",      # smooth dark rock (C formations)
    # industrial surfaces
    "rusty_metal_03": "2k",    # painted (yellow) steel with wear: markings
    "metal_plate_02": "2k",    # riveted plate panels
    "blue_metal_plate": "2k",  # clean painted steel
    "garage_floor": "1k",      # sealed concrete (ballast blocks, plinths)
    "dashed_anti_skid_tiles": "2k",  # anti-skid deck (wet porch)
    "rubberized_track": "1k",  # rubber (fenders, seals)
    "fabric_leather_02": "1k", # leather upholstery (chairs, couch)
}
# Processed after download; skipped unless --force (then process again):
#   blender -b --factory-startup -P tools/blender_decimate.py -- \
#     assets/polyhaven/models/coast_rocks_03/coast_rocks_03_2k.gltf <same path> 0.1
# and delete the full-resolution coast_rocks_03.bin.
# Also decimated (ratio): coast_rocks_02 0.065 (1.26 M -> 82 k triangles),
# sand_rocks_small_01 0.08 (739 k -> 59 k), boulder_01 0.5, namaqualand_boulder_04
# 0.5, stone_01 0.4 (its glTF is stone_01_1k.gltf); then delete <id>.bin.
PROCESSED = {"coast_rocks_03", "coast_rocks_02", "sand_rocks_small_01", "boulder_01", "namaqualand_boulder_04", "stone_01"}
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
