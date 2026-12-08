"""Decimate a Poly Haven glTF scan in Blender, keeping its original maps.

    blender -b --factory-startup -P tools/blender_decimate.py -- SRC.gltf DST.gltf RATIO

Imports SRC, applies a Collapse decimation (RATIO of the triangles kept),
exports DST with geometry only, then copies SRC's materials, textures,
images and samplers into DST so it keeps referring to the same texture
files (same folder). Used for coast_rocks_03 (1.5 M triangles, see
assets/polyhaven/CATALOGUE.md). Development tool only.
"""
import json
import os
import sys

import bpy

src, dst, ratio = sys.argv[sys.argv.index("--") + 1:][:3]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(src))
for ob in bpy.context.scene.objects:
    if ob.type == "MESH":
        mod = ob.modifiers.new("decimate", "DECIMATE")
        mod.ratio = float(ratio)
        mod.use_collapse_triangulate = True
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier=mod.name)
        print("triangles:", sum(len(p.vertices) - 2 for p in ob.data.polygons))
bpy.ops.export_scene.gltf(filepath=os.path.abspath(dst), export_format="GLTF_SEPARATE",
                          export_image_format="NONE", export_yup=True)
with open(src) as f:
    s = json.load(f)
with open(dst) as f:
    d = json.load(f)
for k in ("materials", "textures", "images", "samplers"):
    if k in s:
        d[k] = s[k]
for m in d["meshes"]:
    for p in m["primitives"]:
        p["material"] = 0
with open(dst, "w") as f:
    json.dump(d, f, indent=1)
