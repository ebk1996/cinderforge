#!/usr/bin/env python3
"""Run the real Blender Cinderforge exporter and validate its GLB + manifest."""
import importlib.util
import json
import os
import struct
import sys

import bpy

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if len(args) != 1:
    raise SystemExit("Usage: blender --background --python scripts/test-blender-exporter.py -- OUTPUT.glb")
output_path = os.path.abspath(args[0])
os.makedirs(os.path.dirname(output_path), exist_ok=True)

# Enable Blender's glTF exporter explicitly, then exercise the NOVA add-on.
import addon_utils
try:
    addon_utils.enable("io_scene_gltf2", default_set=True, persistent=True)
except Exception as exc:
    raise RuntimeError("Blender glTF 2.0 exporter could not be enabled: " + str(exc)) from exc
if not hasattr(bpy.ops.export_scene, "gltf"):
    raise RuntimeError("Blender glTF 2.0 export operator is unavailable")

addon_path = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "tools", "blender", "cinderforge_glb_exporter.py"))
spec = importlib.util.spec_from_file_location("cinderforge_glb_exporter", addon_path)
addon = importlib.util.module_from_spec(spec)
spec.loader.exec_module(addon)
addon.register()

# Build a deterministic scene with mesh, PBR material, UVs, and animation.
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.mesh.primitive_cube_add(size=2.0, location=(0.0, 0.0, 1.0))
cube = bpy.context.object
cube.name = "Cinderforge_Integration_Cube"
material = bpy.data.materials.new(name="Cinderforge_Test_PBR")
material.use_nodes = True
bsdf = material.node_tree.nodes.get("Principled BSDF")
bsdf.inputs["Base Color"].default_value = (0.08, 0.55, 0.72, 1.0)
bsdf.inputs["Metallic"].default_value = 0.35
bsdf.inputs["Roughness"].default_value = 0.28
cube.data.materials.append(material)
cube.location.x = 0.0
cube.keyframe_insert(data_path="location", frame=1)
cube.location.x = 1.25
cube.keyframe_insert(data_path="location", frame=24)
bpy.context.scene.frame_start = 1
bpy.context.scene.frame_end = 24

result = bpy.ops.export_scene.cinderforge_glb(
    filepath=output_path,
    export_scope="SCENE",
    write_manifest=True,
)
if "FINISHED" not in result:
    raise RuntimeError("Cinderforge Blender exporter did not finish: " + repr(result))

if not os.path.isfile(output_path) or os.path.getsize(output_path) < 20:
    raise RuntimeError("Blender exporter did not produce a non-empty GLB")
with open(output_path, "rb") as handle:
    data = handle.read()
magic, version, declared_length = struct.unpack_from("<4sII", data, 0)
if magic != b"glTF" or version != 2 or declared_length != len(data):
    raise RuntimeError("Blender exporter produced an invalid GLB header")

json_length, chunk_type = struct.unpack_from("<II", data, 12)
if chunk_type != 0x4E4F534A or 20 + json_length > len(data):
    raise RuntimeError("Blender exporter produced an invalid GLB JSON chunk")
document = json.loads(data[20:20 + json_length].decode("utf-8").rstrip(" \0"))
if not document.get("meshes") or not document.get("materials") or not document.get("animations"):
    raise RuntimeError("GLB must contain mesh, PBR material, and animation data")

manifest_path = os.path.splitext(output_path)[0] + ".cforge.json"
with open(manifest_path, "r", encoding="utf-8") as handle:
    manifest = json.load(handle)
if manifest.get("schema") != "cinderforge.asset/v1" or manifest.get("asset_file") != os.path.basename(output_path):
    raise RuntimeError("Cinderforge manifest does not match the exported GLB")
if manifest.get("object_count", 0) < 1 or not manifest.get("animation_exported"):
    raise RuntimeError("Cinderforge manifest is missing expected scene metadata")

print("Cinderforge Blender integration passed: valid GLB, mesh, PBR material, animation, and manifest.")
