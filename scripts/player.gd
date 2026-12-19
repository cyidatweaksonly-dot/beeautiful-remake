extends Node3D
## Jerry the bee. Moves on the XZ plane, fires stings, raises a shield.

@export var speed := 7.0
@export var sting_interval := 0.12

const STING_SCENE := preload("res://sting.tscn")

var _sting_timer := 0.0
var _shield_time := 0.0
var _facing := Vector3(0.0, 0.0, -1.0)

func _physics_process(delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir.length() > 0.01:
		var move := Vector3(dir.x, 0.0, dir.y).normalized()
		_facing = move
		position += move * speed * delta

	_sting_timer = maxf(0.0, _sting_timer - delta)
	if Input.is_action_pressed("fire") and _sting_timer <= 0.0:
		_fire()
		_sting_timer = sting_interval

	if Input.is_action_just_pressed("shield"):
		_shield_time = 3.0
	_shield_time = maxf(0.0, _shield_time - delta)

	# Shield placeholder: the bee puffs up while invincible.
	var bee := $Bee as MeshInstance3D
	bee.scale = Vector3.ONE * (1.25 if _shield_time > 0.0 else 1.0)

func _fire() -> void:
	var sting: Node3D = STING_SCENE.instantiate()
	sting.position = position + Vector3(0.0, 0.25, 0.0) + _facing * 0.5
	sting.direction = _facing
	get_parent().add_child(sting)
