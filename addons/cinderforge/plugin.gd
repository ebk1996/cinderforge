@tool
extends EditorPlugin

const DOCK_TITLE := "Cinderforge"
const STARTER_SCENE_PATH := "res://scenes/cinderforge_world.tscn"
const STARTER_TEMPLATE_DIR := "res://addons/cinderforge/templates/starter_game"
const IMPORT_DIR := "res://assets/imported"
const MAX_IMPORTED_ASSET_BYTES := 250 * 1024 * 1024
const MAX_MANIFEST_BYTES := 1024 * 1024

var dock: VBoxContainer
var status_label: Label
var game_name_input: LineEdit
var asset_dialog: FileDialog
var pending_asset_path := ""


func _enter_tree() -> void:
	dock = VBoxContainer.new()
	dock.name = "CinderforgeWorkspace"
	dock.custom_minimum_size = Vector2(270, 300)

	var heading := Label.new()
	heading.text = "NOVA CINDERFORGE"
	heading.add_theme_font_size_override("font_size", 18)
	dock.add_child(heading)

	var description := Label.new()
	description.text = "Native game production workspace · Godot 4.8"
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dock.add_child(description)

	var game_label := Label.new()
	game_label.text = "New playable game"
	dock.add_child(game_label)

	game_name_input = LineEdit.new()
	game_name_input.placeholder_text = "My Game"
	game_name_input.text = "My Game"
	dock.add_child(game_name_input)

	var create_game_button := Button.new()
	create_game_button.text = "Create playable game project"
	create_game_button.pressed.connect(_on_create_game_pressed)
	dock.add_child(create_game_button)

	var import_button := Button.new()
	import_button.text = "Import World / Blender package"
	import_button.pressed.connect(_on_import_asset_pressed)
	dock.add_child(import_button)

	var run_button := Button.new()
	run_button.text = "▶  Run Last Drop"
	run_button.tooltip_text = "Launch the configured main game scene (F5)."
	run_button.pressed.connect(_on_run_project_pressed)
	dock.add_child(run_button)

	var build_button := Button.new()
	build_button.text = "Build Linux Game"
	build_button.tooltip_text = "Export the current Godot project as a standalone Linux game and smoke-test it."
	build_button.pressed.connect(_on_build_game_pressed)
	dock.add_child(build_button)

	var separator := HSeparator.new()
	dock.add_child(separator)

	var create_button := Button.new()
	create_button.text = "Create / open starter world"
	create_button.pressed.connect(_on_create_world_pressed)
	dock.add_child(create_button)

	status_label = Label.new()
	status_label.text = "Engine integration loaded."
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dock.add_child(status_label)

	asset_dialog = FileDialog.new()
	asset_dialog.title = "Import a Cinderforge or Blender game asset"
	asset_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	asset_dialog.access = FileDialog.ACCESS_FILESYSTEM
	asset_dialog.filters = PackedStringArray(["*.zip ; Cinderforge World Studio package or Blender asset package", "*.glb ; glTF Binary"])
	asset_dialog.file_selected.connect(_on_asset_file_selected)
	dock.add_child(asset_dialog)

	add_control_to_dock(DOCK_SLOT_RIGHT_UL, dock)


func _exit_tree() -> void:
	if is_instance_valid(dock):
		remove_control_from_docks(dock)
		dock.queue_free()


func _on_create_game_pressed() -> void:
	var slug := game_name_input.text.strip_edges().validate_filename().to_lower()
	if slug.is_empty():
		slug = "my_game"
	slug = slug.replace(" ", "_")
	var target_dir := "res://games/" + slug
	var absolute_dir := ProjectSettings.globalize_path(target_dir)
	var directory_error := DirAccess.make_dir_recursive_absolute(absolute_dir)
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		_set_status("Could not create game folder (error %d)." % directory_error)
		return

	for filename in ["player_controller.gd", "training_dummy.gd"]:
		var source: String = STARTER_TEMPLATE_DIR + "/" + filename
		var destination: String = target_dir + "/" + filename
		var copy_error := DirAccess.copy_absolute(ProjectSettings.globalize_path(source), ProjectSettings.globalize_path(destination))
		if copy_error != OK:
			_set_status("Could not copy %s (error %d)." % [filename, copy_error])
			return

	var template_scene := FileAccess.get_file_as_string(STARTER_TEMPLATE_DIR + "/main.tscn")
	template_scene = template_scene.replace(STARTER_TEMPLATE_DIR, target_dir)
	var scene_path := target_dir + "/main.tscn"
	var scene_file := FileAccess.open(scene_path, FileAccess.WRITE)
	if scene_file == null:
		_set_status("Could not write starter game scene.")
		return
	scene_file.store_string(template_scene)
	scene_file.close()

	ProjectSettings.set_setting("application/run/main_scene", scene_path)
	var settings_error := ProjectSettings.save()
	if settings_error != OK:
		_set_status("Game created, but project settings could not be saved (error %d)." % settings_error)
		return

	get_editor_interface().open_scene_from_path(scene_path)
	_set_status("Playable game created at %s. Press F6 to run the scene or F5 to run the project." % scene_path)


func _on_run_project_pressed() -> void:
	var main_scene := str(ProjectSettings.get_setting("application/run/main_scene", ""))
	if main_scene.is_empty() or not ResourceLoader.exists(main_scene):
		_set_status("The configured main scene is missing. Set application/run/main_scene in Project Settings.")
		return
	get_editor_interface().play_main_scene()
	_set_status("Launching %s…" % main_scene)


func _on_build_game_pressed() -> void:
	var project_dir := ProjectSettings.globalize_path("res://")
	var output_dir := ProjectSettings.globalize_path("res://build/linux")
	var output_path := output_dir.path_join("CinderforgeGame.x86_64")
	var directory_error := DirAccess.make_dir_recursive_absolute(output_dir)
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		_set_status("Could not create build/linux (error %d)." % directory_error)
		return

	var edited_root := get_editor_interface().get_edited_scene_root()
	if edited_root == null or edited_root.scene_file_path.is_empty():
		_set_status("Save the current scene as a project file before building.")
		return
	get_editor_interface().save_all_scenes()
	var save_error := get_editor_interface().save_scene()
	if save_error != OK:
		_set_status("Could not save the current scene (error %d). Build cancelled." % save_error)
		return

	_set_status("Building standalone Linux game… This can take a few minutes.")
	await get_tree().process_frame

	var build_output: Array = []
	var godot_executable := OS.get_executable_path()
	var build_exit := OS.execute(godot_executable, PackedStringArray([
		"--headless",
		"--path", project_dir,
		"--export-release", "Linux/X11",
		output_path
	]), build_output, true)
	if build_exit != 0 or not FileAccess.file_exists(output_path):
		_set_status("Game export failed (exit %d). Check the Godot Output panel for details." % build_exit)
		for line in build_output:
			push_error(str(line))
		return

	var game_output: Array = []
	var smoke_exit := OS.execute(output_path, PackedStringArray([
		"--headless", "--quit-after", "2"
	]), game_output, true)
	if smoke_exit != 0:
		_set_status("Export succeeded, but the game smoke test failed (exit %d). Check the Output panel." % smoke_exit)
		for line in game_output:
			push_error(str(line))
		return

	_set_status("Game built and smoke-tested: res://build/linux/CinderforgeGame.x86_64")


func _on_import_asset_pressed() -> void:
	asset_dialog.popup_centered_ratio(0.72)


func _on_asset_file_selected(source_path: String) -> void:
	var extension := source_path.get_extension().to_lower()
	if extension == "zip":
		_import_cinderforge_package(source_path)
		return
	if extension != "glb":
		_set_status("Choose a Cinderforge .zip package or a self-contained Blender GLB.")
		return

	var directory_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(IMPORT_DIR))
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		_set_status("Could not create imported-assets folder (error %d)." % directory_error)
		return

	var source_bytes := FileAccess.get_file_as_bytes(source_path)
	if source_bytes.size() > MAX_IMPORTED_ASSET_BYTES or not _is_valid_glb(source_bytes):
		_set_status("The Blender GLB is invalid or exceeds the 250 MiB import limit.")
		return

	var filename := source_path.get_file().validate_filename()
	var destination := IMPORT_DIR + "/" + filename
	var output := FileAccess.open(destination, FileAccess.WRITE)
	if output == null:
		_set_status("Could not write imported GLB into the project.")
		return
	output.store_buffer(source_bytes)
	output.close()

	var manifest_source := source_path.get_basename() + ".cforge.json"
	if FileAccess.file_exists(manifest_source):
		var manifest_destination := destination.get_basename() + ".cforge.json"
		DirAccess.copy_absolute(manifest_source, ProjectSettings.globalize_path(manifest_destination))

	_queue_asset_import(destination, filename)


func _import_cinderforge_package(source_path: String) -> void:
	var directory_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(IMPORT_DIR))
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		_set_status("Could not create imported-assets folder (error %d)." % directory_error)
		return

	var archive := ZIPReader.new()
	var open_error := archive.open(source_path)
	if open_error != OK:
		_set_status("Could not open Cinderforge package (error %d)." % open_error)
		return

	var glb_entries: Array[String] = []
	var archive_entries := archive.get_files()
	for entry in archive_entries:
		if entry.ends_with("/") or entry.begins_with("/") or entry.contains("..") or entry.contains("\\"):
			continue
		if entry.get_extension().to_lower() == "glb":
			glb_entries.append(entry)

	if glb_entries.size() != 1:
		archive.close()
		_set_status("Package must contain exactly one GLB scene asset.")
		return

	var glb_entry := glb_entries[0]
	var glb_bytes := archive.read_file(glb_entry)
	if glb_bytes.size() > MAX_IMPORTED_ASSET_BYTES or not _is_valid_glb(glb_bytes):
		archive.close()
		_set_status("The packaged GLB is invalid or exceeds the 250 MiB import limit.")
		return

	var manifest_entry := glb_entry.get_basename() + ".cforge.json"
	if not archive_entries.has(manifest_entry):
		archive.close()
		_set_status("Cinderforge package is missing its .cforge.json manifest.")
		return
	var manifest_bytes := archive.read_file(manifest_entry)
	if manifest_bytes.is_empty() or manifest_bytes.size() > MAX_MANIFEST_BYTES:
		archive.close()
		_set_status("The Cinderforge manifest is empty or exceeds the 1 MiB limit.")
		return
	var manifest_value = JSON.parse_string(manifest_bytes.get_string_from_utf8())
	if not manifest_value is Dictionary or manifest_value.get("schema", "") != "cinderforge.asset/v1" or manifest_value.get("format", "") != "glb" or manifest_value.get("asset_file", "") != glb_entry.get_file():
		archive.close()
		_set_status("The Cinderforge manifest does not match the packaged GLB.")
		return
	archive.close()

	var filename := glb_entry.get_file().validate_filename()
	var destination := IMPORT_DIR + "/" + filename
	var manifest_destination := destination.get_basename() + ".cforge.json"
	var output := FileAccess.open(destination, FileAccess.WRITE)
	if output == null:
		_set_status("Could not write imported GLB into the project.")
		return
	var manifest_output := FileAccess.open(manifest_destination, FileAccess.WRITE)
	if manifest_output == null:
		output.close()
		_set_status("Could not write the Cinderforge manifest into the project.")
		return
	manifest_output.store_buffer(manifest_bytes)
	manifest_output.close()
	output.store_buffer(glb_bytes)
	output.close()

	_queue_asset_import(destination, filename)


func _is_valid_glb(bytes: PackedByteArray) -> bool:
	return bytes.size() >= 20 and bytes.slice(0, 4).get_string_from_ascii() == "glTF" and bytes.decode_u32(4) == 2 and bytes.decode_u32(8) == bytes.size()


func _queue_asset_import(destination: String, filename: String) -> void:
	pending_asset_path = destination
	var filesystem := get_editor_interface().get_resource_filesystem()
	if not filesystem.filesystem_changed.is_connected(_on_import_filesystem_changed):
		filesystem.filesystem_changed.connect(_on_import_filesystem_changed, CONNECT_ONE_SHOT)
	filesystem.scan()
	_set_status("Importing %s: meshes, materials, textures and animation data…" % filename)

func _on_import_filesystem_changed() -> void:
	if pending_asset_path.is_empty():
		return
	var imported_path := pending_asset_path
	pending_asset_path = ""
	var imported_resource := ResourceLoader.load(imported_path)
	if imported_resource is PackedScene:
		var root := get_editor_interface().get_edited_scene_root()
		if root:
			var instance: Node = imported_resource.instantiate()
			root.add_child(instance)
			instance.owner = root
			get_editor_interface().mark_scene_as_unsaved()
			_set_status("Imported and added %s to the open scene." % imported_path.get_file())
			return
	_set_status("Imported %s into assets/imported. Drag it from the FileSystem dock into a scene." % imported_path.get_file())


func _on_create_world_pressed() -> void:
	var directory_error := DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path("res://scenes")
	)
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		_set_status("Could not create scenes directory (error %d)." % directory_error)
		return

	var root := Node3D.new()
	root.name = "CinderforgeWorld"

	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.025, 0.035, 0.055)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.12, 0.16, 0.22)
	environment.ambient_light_energy = 0.7
	world_environment.environment = environment
	root.add_child(world_environment)
	world_environment.owner = root

	var directional_light := DirectionalLight3D.new()
	directional_light.name = "KeyLight"
	directional_light.rotation_degrees = Vector3(-45.0, -30.0, 0.0)
	root.add_child(directional_light)
	directional_light.owner = root

	var ground := StaticBody3D.new()
	ground.name = "Ground"
	ground.position.y = -0.25
	root.add_child(ground)
	ground.owner = root

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Mesh"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(24.0, 0.5, 24.0)
	mesh_instance.mesh = mesh
	ground.add_child(mesh_instance)
	mesh_instance.owner = root

	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	collision.shape = shape
	ground.add_child(collision)
	collision.owner = root

	var packed_scene := PackedScene.new()
	var pack_error := packed_scene.pack(root)
	if pack_error != OK:
		root.free()
		_set_status("Could not pack starter world (error %d)." % pack_error)
		return

	var save_error := ResourceSaver.save(packed_scene, STARTER_SCENE_PATH)
	root.free()
	if save_error != OK:
		_set_status("Could not save starter world (error %d)." % save_error)
		return

	get_editor_interface().open_scene_from_path(STARTER_SCENE_PATH)
	_set_status("Starter world created and opened.")


func _set_status(message: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = message
