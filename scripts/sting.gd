class_name Sting
extends Node3D

var velocity := Vector3.FORWARD * 19.0
var hostile := false
var boss_damage := 1


func _ready() -> void:
	$Bolt.visible = not hostile
	$Venom.visible = hostile
	rotation.y = atan2(velocity.x, velocity.z)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	position += velocity * delta
	if absf(position.x) > 13.0 or absf(position.z) > 10.0:
		queue_free()
