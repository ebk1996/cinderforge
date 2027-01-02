extends StaticBody3D

@export var health: float = 100.0
var _initial_health: float


func _ready() -> void:
	_initial_health = health


func take_damage(amount: float) -> void:
	health = maxf(health - amount, 0.0)
	if health <= 0.0:
		queue_free()
