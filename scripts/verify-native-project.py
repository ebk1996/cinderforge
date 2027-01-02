#!/usr/bin/env python3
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
plugin = (ROOT / "addons/cinderforge/plugin.gd").read_text()
for required in (
    "extends EditorPlugin",
    "add_control_to_dock",
    "_on_create_world_pressed",
    "PackedScene.new()",
    "ResourceSaver.save",
    "open_scene_from_path",
):
    assert required in plugin, f"Missing editor workflow: {required}"
assert "res://addons/cinderforge/plugin.cfg" in (ROOT / "project.godot").read_text()
print("Cinderforge native project contract passed.")
