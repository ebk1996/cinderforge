@tool
extends EditorPlugin

const DOCK_TITLE := "Cinderforge"
const STARTER_SCENE_PATH := "res://scenes/cinderforge_world.tscn"

var dock: VBoxContainer
var status_label: Label


func _enter_tree() -> void:
	dock = VBoxContainer.new()
	dock.name = "CinderforgeWorkspace"
	dock.custom_minimum_size = Vector2(250, 180)

	var heading := Label.new()
	heading.text = "NOVA CINDERFORGE"
	heading.add_theme_font_size_override("font_size", 18)
	dock.add_child(heading)

	var description := Label.new()
	description.text = "Native project workspace"
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dock.add_child(description)

	var create_button := Button.new()
	create_button.text = "Create / open starter world"
	create_button.pressed.connect(_on_create_world_pressed)
	dock.add_child(create_button)

	status_label = Label.new()
	status_label.text = "Engine integration loaded."
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dock.add_child(status_label)

	add_control_to_dock(DOCK_SLOT_RIGHT_UL, dock)


func _exit_tree() -> void:
	if is_instance_valid(dock):
		remove_control_from_docks(dock)
		dock.queue_free()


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
