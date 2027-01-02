extends CharacterBody3D

signal attack_hit(target: Node, damage: float)

@export var move_speed: float = 7.0
@export var acceleration: float = 28.0
@export var jump_velocity: float = 5.5
@export var attack_range: float = 12.0
@export var attack_damage: float = 25.0
@export var attack_cooldown: float = 0.28

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var attack_timer: float = 0.0


func _physics_process(delta: float) -> void:
	attack_timer = maxf(attack_timer - delta, 0.0)

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_key_pressed(KEY_SPACE):
		velocity.y = jump_velocity

	var input_vector := Vector2.ZERO
	input_vector.x = float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
	input_vector.y = float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	input_vector = input_vector.normalized()

	var camera := get_viewport().get_camera_3d()
	var direction := Vector3.ZERO
	if camera:
		var forward := -camera.global_basis.z
		var right := camera.global_basis.x
		forward.y = 0.0
		right.y = 0.0
		direction = (right.normalized() * input_vector.x + forward.normalized() * -input_vector.y).normalized()
	else:
		direction = Vector3(input_vector.x, 0.0, input_vector.y).normalized()

	if direction.length() > 0.01:
		velocity.x = move_toward(velocity.x, direction.x * move_speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, direction.z * move_speed, acceleration * delta)
		var facing := Vector3(direction.x, 0.0, direction.z)
		look_at(global_position + facing, Vector3.UP)
	else:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)

	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_attack()


func _attack() -> void:
	if attack_timer > 0.0:
		return
	attack_timer = attack_cooldown

	var forward := -global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var origin := global_position + Vector3.UP * 0.7
	var target := origin + forward * attack_range
	var query := PhysicsRayQueryParameters3D.create(origin, target)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider.has_method("take_damage"):
		hit.collider.take_damage(attack_damage)
		attack_hit.emit(hit.collider, attack_damage)
