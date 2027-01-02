extends Node3D
## Last Drop: a self-contained third-person battle-royale combat prototype.

const ARENA_HALF := 70.0
const STARTING_BOTS := 8
const MAX_HEALTH := 100.0
const MAX_SHIELD := 100.0

var player: CharacterBody3D
var camera: Camera3D
var bots: Array[CharacterBody3D] = []
var bot_cooldowns: Dictionary = {}
var hud_label: Label
var notice_label: Label
var storm_mesh: MeshInstance3D
var storm_radius := 70.0
var storm_elapsed := 0.0
var player_health := 100.0
var player_shield := 50.0
var ammo := 30
var reserve_ammo := 120
var reloading := false
var reload_timer := 0.0
var fire_timer := 0.0
var build_timer := 0.0
var outside_timer := 0.0
var eliminated := 0
var ended := false
var notice_timer := 0.0
var look_sensitivity := 0.0025

var mat_ground: StandardMaterial3D
var mat_player: StandardMaterial3D
var mat_bot: StandardMaterial3D
var mat_cover: StandardMaterial3D
var mat_storm: StandardMaterial3D
var mat_pickup_health: StandardMaterial3D
var mat_pickup_shield: StandardMaterial3D


func _ready() -> void:
	randomize()
	_create_materials()
	_setup_input()
	_build_world()
	_spawn_player()
	_spawn_bots()
	_spawn_pickups()
	_build_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_show_notice("LAST DROP — survive the bots. Storm closes in. Q builds cover.", 6.0)


func _process(delta: float) -> void:
	if ended:
		return
	storm_elapsed += delta
	notice_timer = maxf(notice_timer - delta, 0.0)
	if notice_timer == 0.0 and is_instance_valid(notice_label):
		notice_label.text = ""
	var progress := clampf(storm_elapsed / 210.0, 0.0, 1.0)
	storm_radius = lerpf(70.0, 12.0, progress)
	if is_instance_valid(storm_mesh):
		storm_mesh.scale = Vector3(storm_radius, 1.0, storm_radius)
	var distance_from_center := Vector2(player.global_position.x, player.global_position.z).length()
	if distance_from_center > storm_radius:
		outside_timer += delta
		if outside_timer >= 1.0:
			outside_timer = 0.0
			_damage_player(7.0)
	else:
		outside_timer = 0.0
	if fire_timer > 0.0:
		fire_timer -= delta
	if build_timer > 0.0:
		build_timer -= delta
	if reload_timer > 0.0:
		reload_timer -= delta
		if reload_timer <= 0.0:
			var needed := 30 - ammo
			var loaded: int = mini(needed, reserve_ammo)
			ammo += loaded
			reserve_ammo -= loaded
			reloading = false
			_show_notice("Reloaded", 1.0)
	if notice_timer > 0.0:
		notice_timer -= delta
	_update_hud()


func _physics_process(delta: float) -> void:
	if ended or not is_instance_valid(player):
		return
	var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	if not player.is_on_floor():
		player.velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		player.velocity.y = 6.5
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var forward := -camera.global_basis.z
	var right := camera.global_basis.x
	forward.y = 0.0
	right.y = 0.0
	var direction := (right.normalized() * input_vector.x + forward.normalized() * -input_vector.y).normalized()
	var speed := 10.0 if Input.is_action_pressed("sprint") else 7.0
	player.velocity.x = move_toward(player.velocity.x, direction.x * speed, 30.0 * delta)
	player.velocity.z = move_toward(player.velocity.z, direction.z * speed, 30.0 * delta)
	player.move_and_slide()

	if Input.is_action_just_pressed("fire"):
		_fire()
	if Input.is_action_just_pressed("reload"):
		_start_reload()
	if Input.is_action_just_pressed("build"):
		_build_cover()
	if Input.is_action_just_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	for bot in bots.duplicate():
		if not is_instance_valid(bot):
			bots.erase(bot)
			continue
		var offset: Vector3 = player.global_position - bot.global_position
		offset.y = 0.0
		var distance: float = offset.length()
		if distance > 1.9:
			var chase: Vector3 = offset.normalized()
			bot.velocity.x = move_toward(bot.velocity.x, chase.x * 3.2, 12.0 * delta)
			bot.velocity.z = move_toward(bot.velocity.z, chase.z * 3.2, 12.0 * delta)
			bot.velocity.y -= gravity * delta
			bot.move_and_slide()
			bot.look_at(Vector3(player.global_position.x, bot.global_position.y, player.global_position.z), Vector3.UP)
		else:
			var key: int = bot.get_instance_id()
			var cooldown: float = float(bot_cooldowns.get(key, 0.0)) - delta
			if cooldown <= 0.0:
				_damage_player(8.0)
				cooldown = 1.0
			bot_cooldowns[key] = cooldown


func _unhandled_input(event: InputEvent) -> void:
	if ended:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.rotate_y(-event.relative.x * look_sensitivity)
		var pivot := player.get_node("CameraPivot") as Node3D
		pivot.rotation.x = clampf(pivot.rotation.x - event.relative.y * look_sensitivity, -0.9, 0.55)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _setup_input() -> void:
	_add_key_action("move_forward", KEY_W)
	_add_key_action("move_back", KEY_S)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_key_action("jump", KEY_SPACE)
	_add_key_action("sprint", KEY_SHIFT)
	_add_key_action("reload", KEY_R)
	_add_key_action("build", KEY_Q)
	_add_key_action("release_mouse", KEY_ESCAPE)
	if not InputMap.has_action("fire"):
		InputMap.add_action("fire")
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("fire", mouse)


func _add_key_action(action: String, key: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)


func _create_materials() -> void:
	mat_ground = _material(Color(0.075, 0.105, 0.12), 0.05)
	mat_player = _material(Color(0.05, 0.72, 0.95), 0.25)
	mat_bot = _material(Color(0.92, 0.19, 0.13), 0.1)
	mat_cover = _material(Color(0.25, 0.42, 0.52), 0.3)
	mat_storm = _material(Color(0.12, 0.55, 1.0, 0.22), 0.0)
	mat_storm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_pickup_health = _material(Color(0.12, 0.95, 0.32), 0.0)
	mat_pickup_shield = _material(Color(0.15, 0.42, 1.0), 0.0)


func _material(color: Color, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.55
	return material


func _build_world() -> void:
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.025, 0.045, 0.075)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.42, 0.52, 0.68)
	environment.ambient_light_energy = 0.8
	environment_node.environment = environment
	add_child(environment_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	add_child(sun)

	_make_box(self, "IslandGround", Vector3(0, -0.6, 0), Vector3(140, 1.2, 140), mat_ground)
	for i in range(14):
		var angle := TAU * float(i) / 14.0
		var radius := randf_range(24.0, 58.0)
		var pos := Vector3(cos(angle) * radius, 1.0, sin(angle) * radius)
		var size := Vector3(randf_range(4.0, 9.0), randf_range(2.0, 5.0), randf_range(4.0, 9.0))
		_make_box(self, "IslandCover_%02d" % i, pos, size, mat_cover)
	for i in range(4):
		var road := _make_box(self, "Road_%d" % i, Vector3(0, 0.02, -42.0 + i * 28.0), Vector3(100, 0.08, 5), _material(Color(0.12, 0.14, 0.16), 0.0))
		road.rotation.y = 0.0

	var torus := TorusMesh.new()
	torus.inner_radius = 0.985
	torus.outer_radius = 1.0
	storm_mesh = MeshInstance3D.new()
	storm_mesh.name = "ClosingStormBoundary"
	storm_mesh.mesh = torus
	storm_mesh.material_override = mat_storm
	storm_mesh.position.y = 0.12
	storm_mesh.scale = Vector3(storm_radius, 1.0, storm_radius)
	add_child(storm_mesh)

	# Simple skyline silhouettes make the test island readable at a glance.
	for i in range(10):
		var angle := TAU * float(i) / 10.0
		var h := randf_range(8.0, 18.0)
		var building := _make_box(self, "Skyline_%02d" % i, Vector3(cos(angle) * 62.0, h * 0.5, sin(angle) * 62.0), Vector3(5.0, h, 5.0), _material(Color(0.10, 0.17, 0.23), 0.2))
		building.add_to_group("arena_props")


func _make_box(parent: Node, node_name: String, position: Vector3, size: Vector3, material: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = position
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)
	return body


func _spawn_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 1.1, 12)
	add_child(player)
	var mesh_instance := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.42
	mesh.height = 1.8
	mesh_instance.mesh = mesh
	mesh_instance.material_override = mat_player
	player.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.8
	collision.shape = shape
	player.add_child(collision)
	var pivot := Node3D.new()
	pivot.name = "CameraPivot"
	pivot.position.y = 1.35
	player.add_child(pivot)
	var arm := SpringArm3D.new()
	arm.spring_length = 5.5
	arm.margin = 0.25
	pivot.add_child(arm)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 78.0
	arm.add_child(camera)


func _spawn_bots() -> void:
	for i in range(STARTING_BOTS):
		var angle := TAU * float(i) / float(STARTING_BOTS)
		var radius := randf_range(20.0, 42.0)
		var bot := CharacterBody3D.new()
		bot.name = "Rival_%02d" % (i + 1)
		bot.position = Vector3(cos(angle) * radius, 1.0, sin(angle) * radius)
		bot.add_to_group("bots")
		add_child(bot)
		var mesh_instance := MeshInstance3D.new()
		var mesh := CapsuleMesh.new()
		mesh.radius = 0.48
		mesh.height = 1.8
		mesh_instance.mesh = mesh
		mesh_instance.material_override = mat_bot
		bot.add_child(mesh_instance)
		var collision := CollisionShape3D.new()
		var shape := CapsuleShape3D.new()
		shape.radius = 0.48
		shape.height = 1.8
		collision.shape = shape
		bot.add_child(collision)
		bots.append(bot)


func _spawn_pickups() -> void:
	for i in range(12):
		var kind := "health" if i % 2 == 0 else "shield"
		var pickup := Area3D.new()
		pickup.name = "Pickup_%02d" % i
		pickup.position = Vector3(randf_range(-48.0, 48.0), 0.8, randf_range(-48.0, 48.0))
		pickup.set_meta("pickup_type", kind)
		var mesh_instance := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.42
		mesh.height = 0.84
		mesh_instance.mesh = mesh
		mesh_instance.material_override = mat_pickup_health if kind == "health" else mat_pickup_shield
		pickup.add_child(mesh_instance)
		var collision := CollisionShape3D.new()
		var shape := SphereShape3D.new()
		shape.radius = 1.15
		collision.shape = shape
		pickup.add_child(collision)
		pickup.body_entered.connect(_on_pickup_body_entered.bind(kind, pickup))
		add_child(pickup)


func _on_pickup_body_entered(body: Node3D, kind: String, pickup: Area3D) -> void:
	if body != player:
		return
	if kind == "health":
		player_health = minf(player_health + 35.0, MAX_HEALTH)
		_show_notice("+35 health", 1.5)
	else:
		player_shield = minf(player_shield + 35.0, MAX_SHIELD)
		_show_notice("+35 shield", 1.5)
	pickup.queue_free()


func _fire() -> void:
	if reloading or fire_timer > 0.0:
		return
	if ammo <= 0:
		_start_reload()
		return
	ammo -= 1
	fire_timer = 0.13
	var origin := camera.global_position
	var endpoint := origin + (-camera.global_basis.z * 140.0)
	var query := PhysicsRayQueryParameters3D.create(origin, endpoint)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider is Node and hit.collider.is_in_group("bots"):
		var bot := hit.collider as CharacterBody3D
		var health: float = float(bot.get_meta("health", 100.0)) - 34.0
		bot.set_meta("health", health)
		if health <= 0.0:
			bot.queue_free()
			eliminated += 1
			reserve_ammo += 12
			_show_notice("RIVAL ELIMINATED  +12 ammo", 1.8)


func _start_reload() -> void:
	if reloading or ammo >= 30 or reserve_ammo <= 0:
		return
	reloading = true
	reload_timer = 1.25
	_show_notice("Reloading…", 1.0)


func _build_cover() -> void:
	if build_timer > 0.0:
		return
	build_timer = 0.8
	var forward := -player.global_basis.z
	var position := player.global_position + forward * 4.2
	position.y = 1.25
	var wall := _make_box(self, "PlayerBuild_%d" % Time.get_ticks_msec(), position, Vector3(5.0, 2.5, 0.35), mat_cover)
	wall.look_at(position + forward, Vector3.UP)
	_show_notice("Cover built", 0.8)


func _damage_player(amount: float) -> void:
	var remaining := amount
	if player_shield > 0.0:
		var absorbed := minf(player_shield, remaining)
		player_shield -= absorbed
		remaining -= absorbed
	player_health = maxf(player_health - remaining, 0.0)
	if player_health <= 0.0:
		_finish_game(false)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(390, 100)
	layer.add_child(panel)
	hud_label = Label.new()
	hud_label.add_theme_font_size_override("font_size", 17)
	panel.add_child(hud_label)
	var crosshair := Label.new()
	crosshair.text = "+"
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crosshair.add_theme_font_size_override("font_size", 28)
	layer.add_child(crosshair)
	notice_label = Label.new()
	notice_label.position = Vector2(0, 115)
	notice_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_label.add_theme_font_size_override("font_size", 22)
	layer.add_child(notice_label)
	var help := Label.new()
	help.text = "WASD move  •  SHIFT sprint  •  SPACE jump  •  LMB fire  •  R reload  •  Q build cover  •  ESC release mouse"
	help.position = Vector2(18, -42)
	help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	help.add_theme_font_size_override("font_size", 13)
	layer.add_child(help)


func _update_hud() -> void:
	if not is_instance_valid(hud_label):
		return
	var remaining_bots := 0
	for bot in bots:
		if is_instance_valid(bot):
			remaining_bots += 1
	var phase := "FINAL CIRCLE" if storm_radius < 22.0 else "STORM CLOSING"
	hud_label.text = "LAST DROP  |  %s\nHP %03d   SHIELD %03d   AMMO %02d / %03d\nRIVALS %02d   ELIMS %02d   SAFE ZONE %.0fm" % [
		phase, int(player_health), int(player_shield), ammo, reserve_ammo, remaining_bots, eliminated, storm_radius
	]
	if remaining_bots == 0 and not ended:
		_finish_game(true)


func _show_notice(message: String, duration: float) -> void:
	if is_instance_valid(notice_label):
		notice_label.text = message
	notice_timer = duration


func _finish_game(victory: bool) -> void:
	ended = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(notice_label):
		notice_label.text = "VICTORY ROYALE" if victory else "ELIMINATED  —  PRESS F5 TO DROP AGAIN"
		notice_label.add_theme_font_size_override("font_size", 30)
