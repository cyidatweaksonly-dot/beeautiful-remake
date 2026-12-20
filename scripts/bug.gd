class_name Bug
extends Node3D
## A bug's origin is on the playfield. Its art can hover above that point.

enum Kind { SMALL, LARGE, YELLOW, RED, SKIMMER, SPINNER, BOSS, TWIN, LUNA, PRISMWING, WEAVER }

const MODELS := [
	preload("res://models/small_beetle.glb"),
	preload("res://models/large_beetle.glb"),
	preload("res://models/yellow_bee.glb"),
	preload("res://models/red_bee.glb"),
	preload("res://models/skimmer.glb"),
	preload("res://models/spinner.glb"),
	preload("res://models/satanbug.glb"),
	preload("res://models/final_satanbug.tscn"),
	preload("res://models/queen_luna.glb"),
	preload("res://models/prismwing.glb"),
	preload("res://models/thorn_weaver.glb"),
]
const HEALTH := [1, 3, 2, 1, 2, 3, 440, 450, 575, 600, 650]
const POINTS := [100, 200, 300, 300, 400, 500, 300, 300, 1000, 1200, 1500]
const RADII := [0.40, 0.68, 0.43, 0.44, 0.51, 0.63]
const WEB_Z := -2.8

var kind: Kind
var hp: int
var velocity := Vector3.ZERO
var lane := 0
var escort := false
var weave := 0.0
var cooldown := 0.0
var volleys := 0
var burst_row := 0
var burst_aim := 0.0
var contact_cooldown := 0.0
var art: Node3D
var boss_scale := 1.0
var _flash := 0.0
var _base_scale := 1.0
var _flight_time := 0.0


func _init(type: Kind, origin: Vector3, motion := Vector3.ZERO) -> void:
	kind = type
	position = origin
	velocity = motion
	hp = HEALTH[kind]
	art = MODELS[kind].instantiate()
	add_child(art)
	if kind == Kind.TWIN:
		lane = signi(roundi(position.x))
		boss_scale = art.get_node("Model").scale.x
	else:
		art.position.y = 1.45 if is_boss() else 0.42
		var animation: AnimationPlayer = art.get_node("AnimationPlayer")
		animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
		animation.play(&"Idle")
	if kind == Kind.YELLOW or kind == Kind.RED:
		_base_scale = 1.18
		art.scale = Vector3.ONE * _base_scale
	# The right twin enters with the left, then fires half a beat later.
	cooldown = 2.23 if lane > 0 else 0.5


func is_boss() -> bool:
	return kind >= Kind.BOSS


func is_beetle() -> bool:
	return kind == Kind.LARGE or kind == Kind.SMALL


func step(delta: float, target: Vector3) -> void:
	cooldown -= delta
	contact_cooldown -= delta
	if _flash > 0:
		_flash = maxf(0, _flash - delta)
		art.scale = Vector3.ONE * _base_scale * (1.0 + _flash * (0.14 if is_boss() else 1.25))

	if kind in [Kind.LUNA, Kind.PRISMWING, Kind.WEAVER]:
		if _flight_time == 0:
			position.z = move_toward(position.z, -1.85, 7.0 * delta)
			if not is_equal_approx(position.z, -1.85):
				return
		_flight_time += delta
		match kind:
			Kind.LUNA:
				position.x = 6.35 * sin(_flight_time * 0.73)
			Kind.PRISMWING:
				# A figure eight, dipping toward the player as the wings cross center.
				position.x = 6.2 * sin(_flight_time * 0.92)
				position.z = -1.85 + 1.14 * sin(_flight_time * 1.84)
			Kind.WEAVER:
				# Cling to each wall before crossing again.
				position.x = clampf(9.0 * sin(_flight_time * 0.58), -6.6, 6.6)
		return
	if is_boss():
		var goal := clampf(target.x, -8.4, 8.4)
		var rest_z := -2.45
		if kind == Kind.TWIN:
			# Each twin patrols its own half. Preserve a route between the pincers.
			goal = lane * 6.35 + target.x * 0.052
			rest_z = 0.45
		position.z = move_toward(position.z, rest_z, 8.0 * delta)
		position.x = move_toward(position.x, goal, 2.75 * delta)
		return

	if kind == Kind.SPINNER:
		# Hang on a thread for two volleys, then drop through the same lane.
		if volleys < 2:
			position.z = move_toward(position.z, WEB_Z, velocity.z * delta)
			return
		velocity.z = 6.2
	elif weave != 0:
		# In the Grove, the trailing beetle weaves in and out of its partner's lane.
		velocity.x = weave * velocity.z * 1.3 * sin((position.z + 8.9) * 0.85)
	elif escort and position.z < 3.7:
		# Fly between the twins until the red bee clears both sets of claws.
		position.x = target.x * 0.052
	elif kind == Kind.YELLOW or kind == Kind.RED:
		var steering := 1.65 if kind == Kind.YELLOW else 2.35
		var desired := clampf(target.x - position.x, -steering, steering)
		if position.z < target.z:
			velocity.x = move_toward(velocity.x, desired, 4.0 * delta)
	rotation.y = atan2(velocity.x, velocity.z) * 0.6
	position += velocity * delta
	if position.z > 10.2 or absf(position.x) > 13.8:
		queue_free()


func can_fire(target: Vector3) -> bool:
	if cooldown > 0:
		return false
	if kind in [Kind.LUNA, Kind.PRISMWING, Kind.WEAVER]:
		return _flight_time > 0
	if is_boss():
		return position.z >= (0.4 if kind == Kind.TWIN else -2.5)
	if kind == Kind.SPINNER:
		return volleys < 2 and is_equal_approx(position.z, WEB_Z)
	return kind in [Kind.YELLOW, Kind.SKIMMER] and position.z > -6.5 and position.z + 3.6 < target.z


func touches(point: Vector3, margin: float) -> bool:
	var p := Vector2(point.x - position.x, point.z - position.z)
	if not is_boss():
		return p.length_squared() <= (RADII[kind] + margin) ** 2
	if kind == Kind.WEAVER:
		var shell := (p + Vector2(0, 0.78)) / (Vector2(1.46, 2.22) + Vector2.ONE * margin)
		var legs := Vector2(absf(p.x) - 2.22, p.y + 0.62)
		legs /= Vector2(1.34, 1.79) + Vector2.ONE * margin
		return shell.length_squared() <= 1.0 or legs.length_squared() <= 1.0
	if kind == Kind.PRISMWING:
		var tail := (p + Vector2(0, 1.24)) / (Vector2(0.90, 2.26) + Vector2.ONE * margin)
		var blades := Vector2(absf(p.x) - 2.34, p.y + 1.02)
		blades /= Vector2(2.13, 1.26) + Vector2.ONE * margin
		return tail.length_squared() <= 1.0 or blades.length_squared() <= 1.0
	if kind == Kind.LUNA:
		var center := (p + Vector2(0, 0.66)) / (Vector2(0.95, 1.94) + Vector2.ONE * margin)
		var wing := Vector2(absf(p.x) - 2.28, p.y + 0.98)
		wing /= Vector2(1.92, 1.30) + Vector2.ONE * margin
		return center.length_squared() <= 1.0 or wing.length_squared() <= 1.0

	# Project the high body onto the flight plane. Separate claws leave the
	# open space under each arm safe, even on the much larger final pair.
	p /= boss_scale
	margin /= boss_scale
	var body := (p + Vector2(0, 0.77)) / (Vector2(1.57, 2.96) + Vector2.ONE * margin)
	var claw := Vector2(absf(p.x), p.y) - Vector2(2.25, 1.39)
	return body.length_squared() <= 1.0 or claw.length() <= 0.63 + margin


func hurt(amount: int) -> void:
	hp -= amount
	_flash = 0.085


func play_defeat(effects: Node3D) -> Vector3:
	# Only the model survives the killing blow. Spin the twins around their
	# raised bodies, not the origin of the wrapper at ground level.
	var model: Node3D = art.get_node("Model") if kind == Kind.TWIN else art
	model.reparent(effects)
	model.reset_physics_interpolation()
	var tween := model.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var collapse := 0.5 if is_boss() else 0.17
	tween.tween_property(model, "scale", model.scale * 1.12, 0.1 if is_boss() else 0.04)
	tween.tween_property(model, "scale", Vector3.ONE * 0.01, collapse).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(model, "rotation:y", -TAU if lane > 0 else TAU, collapse).as_relative()
	if not is_boss():
		tween.parallel().tween_property(model, "rotation:x", PI, collapse).as_relative()
		tween.parallel().tween_property(model, "position:y", 0.45, collapse).as_relative()
	tween.tween_callback(model.queue_free)
	return model.global_position
