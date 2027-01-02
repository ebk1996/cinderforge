extends SceneTree

const PACKAGE_PATH := "res://tests/fixtures/cinderforge-test-package.zip"


func _initialize() -> void:
	var archive := ZIPReader.new()
	var open_error := archive.open(PACKAGE_PATH)
	if open_error != OK:
		push_error("Could not open generated Cinderforge package fixture: %d" % open_error)
		quit(1)
		return

	var entries := archive.get_files()
	if not entries.has("sample.glb") or not entries.has("sample.cforge.json"):
		archive.close()
		push_error("Package fixture is missing the GLB or its sidecar manifest.")
		quit(1)
		return

	var glb_bytes := archive.read_file("sample.glb")
	var manifest_bytes := archive.read_file("sample.cforge.json")
	archive.close()

	if glb_bytes.size() < 20 or glb_bytes.slice(0, 4).get_string_from_ascii() != "glTF":
		push_error("Package fixture GLB signature is invalid.")
		quit(1)
		return
	if glb_bytes.decode_u32(4) != 2 or glb_bytes.decode_u32(8) != glb_bytes.size():
		push_error("Package fixture GLB header or declared length is invalid.")
		quit(1)
		return

	var manifest = JSON.parse_string(manifest_bytes.get_string_from_utf8())
	if not manifest is Dictionary or manifest.get("schema", "") != "cinderforge.asset/v1":
		push_error("Package fixture manifest schema is invalid.")
		quit(1)
		return
	if manifest.get("asset_file", "") != "sample.glb":
		push_error("Package manifest asset_file does not match the packaged GLB.")
		quit(1)
		return

	# Parse and instantiate the actual Blender-produced GLB, not a dummy header.
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var import_error := document.append_from_buffer(glb_bytes, "", state)
	if import_error != OK:
		push_error("Godot could not parse the Blender-produced GLB: %d" % import_error)
		quit(1)
		return
	var imported_scene := document.generate_scene(state)
	if imported_scene == null or imported_scene.get_child_count() == 0:
		push_error("Godot parsed the GLB but did not generate an importable scene.")
		quit(1)
		return
	imported_scene.free()

	print("Cinderforge ZIPReader + real Blender GLB + Godot scene import integration passed.")
	quit(0)
