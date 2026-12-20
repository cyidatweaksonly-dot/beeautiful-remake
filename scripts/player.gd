class_name PlayerBee
extends Node3D
## Physical motion and hits stay on XZ. Only the artwork banks on turns.

signal fired
signal shield_raised

const STING_SCENE := preload("res://sting.tscn")
const START := Vector3(0, 0, 5.7)
const MAX_CHARGE := 4.0
const MAX_LEVEL := 5
const KILLS_PER_LEVEL := 20
const HIT_RADIUS := 0.31
const SHIELD_RADIUS := 0.91

@export var speed := 9.0
@export var sting_interval := 0.12
@export var bee: Node3D

var level := 1
var charge := MAX_CHARGE
var shielded := false
var recovering := false
var grace := 0.0
var _sting_timer := 0.0


func _ready() -> void:
	var animation: AnimationPlayer = bee.get_node("AnimationPlayer")
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	animation.play(&"Idle")


func respawn(protection: float) -> void:
	level = 1
	prepare_level(protection)


func prepare_level(protection := 0.0) -> void:
	position = START
	visible = true
	bee.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.42, 0))
	charge = MAX_CHARGE
	grace = protection
	shielded = false
	recovering = false
	$Shield.visible = protection > 0
	_sting_timer = 0.0
	# Spawn immediately instead of interpolating across the arena or from the title pose.
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	position += Vector3(dir.x, 0, dir.y) * speed * delta
	position.x = clampf(position.x, -11.45, 11.45)
	position.z = clampf(position.z, -5.75, 7.85)
	bee.rotation.z = move_toward(bee.rotation.z, dir.x * 0.39, delta * 3.1)
	_update_shield(delta)

	_sting_timer = maxf(-delta, _sting_timer - delta)
	if Input.is_action_pressed("fire") and _sting_timer <= 0.0:
		_fire()
		_sting_timer += sting_interval


func _update_shield(delta: float) -> void:
	grace = maxf(0, grace - delta)
	var was_shielded := shielded
	shielded = Input.is_action_pressed("shield") and not recovering
	if shielded:
		if not was_shielded:
			shield_raised.emit()
		if grace <= 0:
			charge = maxf(0, charge - delta)
			if charge == 0:
				recovering = true
				shielded = false
	else:
		charge = minf(MAX_CHARGE, charge + delta * 0.25)
		if charge >= MAX_CHARGE:
			recovering = false
	$Shield.visible = shielded or grace > 0.8 or fmod(grace, 0.2) > 0.08


func _fire() -> void:
	for i in level:
		var offset := i - (level - 1) * 0.5
		var sting: Sting = STING_SCENE.instantiate()
		# The middle sting (or middle pair) carries two bonus points against
		# bosses. A well-aimed volley still matters after a respawn.
		if offset == 0:
			sting.boss_damage += 2
		elif absf(offset) == 0.5:
			sting.boss_damage += 1
		sting.position = position + bee.position + Vector3(offset * 0.22, 0, -0.66)
		sting.velocity = Vector3(offset * (1.9 if level >= 3 else 0.0), 0, -18.0 - level)
		$"../Shots".add_child(sting)
	fired.emit()
