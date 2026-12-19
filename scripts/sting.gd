extends Node3D
## A single venomous sting: flies in `direction`, frees itself after a lifetime.

@export var speed := 18.0
@export var lifetime := 1.4

var direction := Vector3(0.0, 0.0, -1.0)
var _age := 0.0

func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	_age += delta
	if _age >= lifetime:
		queue_free()
