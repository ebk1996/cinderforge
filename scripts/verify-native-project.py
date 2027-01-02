#!/usr/bin/env python3
"""Static contract checks for the Cinderforge native game-production pipeline."""
import ast
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
lock = json.loads((ROOT / "engine/native/godot.lock.json").read_text())
assert lock["version"] == "4.8-stable"
assert lock["commit"] == "6b1d9928daae3867beddb1110a99468b4b09cf34"
assert lock["license"] == "MIT"
assert (ROOT / "project.godot").is_file()
assert (ROOT / "scenes/cinderforge_world.tscn").is_file()
assert (ROOT / "addons/cinderforge/plugin.cfg").is_file()
assert (ROOT / "scripts/test-cforge-package.gd").is_file()
assert (ROOT / "scripts/test-blender-exporter.py").is_file()
assert (ROOT / "tools/build-game.sh").is_file()
project = (ROOT / "project.godot").read_text()
assert 'run/main_scene="res://games/last_drop/main.tscn"' in project

plugin = (ROOT / "addons/cinderforge/plugin.gd").read_text()
for required in (
    "extends EditorPlugin", "add_control_to_dock", "_on_run_project_pressed", "play_main_scene()", "_on_create_world_pressed",
    "_on_create_game_pressed", "application/run/main_scene", "save_all_scenes",
    "save_scene()", "FileDialog", "_on_asset_file_selected",
    "DirAccess.copy_absolute", "filesystem.scan()", "get_editor_interface",
    "manifest_source", ".cforge.json", "ZIPReader.new()", "MAX_IMPORTED_ASSET_BYTES",
    "MAX_MANIFEST_BYTES", "archive.read_file(glb_entry)", "manifest_entry",
    'manifest_value.get("asset_file", "")', "func _is_valid_glb",
):
    assert required in plugin, f"Missing editor workflow: {required}"

template = ROOT / "addons/cinderforge/templates/starter_game"
scene = (template / "main.tscn").read_text()
for required in (
    'type="CharacterBody3D"', 'type="Camera3D"', 'type="SpringArm3D"',
    'type="StaticBody3D"', "CameraPivot", "GroundCollision", "TrainingDummy",
    "Material_player", "Material_dummy",
):
    assert required in scene, f"Starter game missing: {required}"
player = (template / "player_controller.gd").read_text()
for required in ("move_and_slide()", "KEY_W", "KEY_SPACE", "_attack()",
                 "intersect_ray", "attack_cooldown", "attack_timer", "look_at("):
    assert required in player, f"Starter player missing: {required}"

last_drop_scene = (ROOT / "games/last_drop/main.tscn").read_text()
assert 'path="res://games/last_drop/last_drop.gd"' in last_drop_scene
last_drop = (ROOT / "games/last_drop/last_drop.gd").read_text()
for required in (
    "STARTING_BOTS := 8", "move_and_slide()", "Input.get_vector",
    "func _fire()", "intersect_ray", "func _build_cover()",
    "func _damage_player(", "func _spawn_pickups()", "ClosingStormBoundary",
    "storm_radius", "VICTORY ROYALE", "ELIMINATED",
):
    assert required in last_drop, f"Last Drop gameplay missing: {required}"

package_test = (ROOT / "scripts/test-cforge-package.gd").read_text()
for required in ("ZIPReader.new()", "sample.glb", "sample.cforge.json",
                 "cinderforge.asset/v1", "GLTFDocument.new()", "append_from_buffer",
                 "generate_scene", "asset_file"):
    assert required in package_test, f"Native package smoke test missing: {required}"

dummy = (template / "training_dummy.gd").read_text()
assert "take_damage" in dummy and "queue_free()" in dummy

blender_test = (ROOT / "scripts/test-blender-exporter.py").read_text()
ast.parse(blender_test, filename="scripts/test-blender-exporter.py")
for required in ("addon.register()", "bpy.ops.export_scene.cinderforge_glb",
                 "animations", "cinderforge.asset/v1"):
    assert required in blender_test, f"Blender integration test missing: {required}"

blender_addon = ROOT / "tools/blender/cinderforge_glb_exporter.py"
addon_source = blender_addon.read_text()
ast.parse(addon_source, filename=str(blender_addon))
for required in ('export_format="GLB"', "export_animations=True",
                 'export_materials="EXPORT"', '"FINISHED" not in export_result',
                 "os.path.isfile(filepath)", "cinderforge.asset/v1"):
    assert required in addon_source, f"Blender exporter missing: {required}"

workflow = (ROOT / ".github/workflows/build-native-engine.yml").read_text()
for required in ("blender python3-numpy", "scripts/test-blender-exporter.py",
                 "Build the Cinderforge editor from pinned Godot source",
                 "target=editor", "last-drop-project-smoke.log",
                 "cinderforge-blender-test/sample.glb",
                 "scripts/test-cforge-package.gd", '"games/**"'):
    assert required in workflow, f"Native CI integration step missing: {required}"

build_script = (ROOT / "tools/build-game.sh").read_text()
for required in ("--export-release", "Linux/X11", "--quit-after 2", "GODOT_BIN"):
    assert required in build_script, f"Game build script missing: {required}"

presets = (ROOT / "export_presets.cfg").read_text()
assert 'name="Linux/X11"' in presets
assert "binary_format/embed_pck=true" in presets

print("Cinderforge native project, Last Drop gameplay, Blender export, Godot GLB import, and Linux export contracts passed.")
