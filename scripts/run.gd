class_name BeeRun
extends Node
## The clock measures active play. Both encounter deadlines run from takeoff.

enum State { TITLE, PLAYING, PAUSED, LOST, WON }
enum Stage { MEADOW, GUARD, SWARM, TWINS }

const LIVES := 5
const FIRST_BOSS := 50.0
const NEXT_WAVE := 60.0
const FINAL_BOSSES := 130.0
const VICTORY_TIME := 140.0
const WARNING_TIME := 10.0
const BURST_ROWS := 6
const ENEMY_SHOT_SPEED_SCALE := 0.85
const BOSS_THEME := "res://audio/satanbug.ogg"

@onready var player: PlayerBee = $"../Player"
@onready var swarm: Node3D = $"../Swarm"
@onready var shots: Node3D = $"../Shots"
@onready var hud = $"../HUD"
@onready var sounds = $"../Sounds"
@onready var boss_music: AudioStreamPlayer = $"../BossMusic"

var state := State.TITLE
var stage := Stage.MEADOW
var score := 0
var lives := LIVES
var streak := 0
var elapsed := 0.0
var bosses: Array[Bug] = []
var rng := RandomNumberGenerator.new()
var _next_spawn := 0.0
var _waves_without_gunner := 0
var _warned := false


func _ready() -> void:
	player.set_physics_process(false)
	player.position.z = -4.35
	player.bee.rotation_degrees = Vector3(-15, 17, -9)
	player.bee.scale = Vector3.ONE * 4.25
	player.fired.connect(sounds.play.bind(&"sting"))
	player.shield_raised.connect(sounds.play.bind(&"shield"))
	# Allow builds that omit the soundtrack to play with sound effects alone.
	if ResourceLoader.exists(BOSS_THEME):
		var theme := load(BOSS_THEME) as AudioStreamOggVorbis
		if theme:
			theme.loop = true
			boss_music.stream = theme


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.PLAYING:
		set_paused(true)


func set_paused(value: bool) -> void:
	state = State.PAUSED if value else State.PLAYING
	get_tree().paused = value


func _clear_field() -> void:
	boss_music.stop()
	for container in [swarm, shots]:
		for child in container.get_children():
			child.queue_free()
	bosses.clear()


func start() -> void:
	_clear_field()
	hud.clear()
	set_paused(false)
	stage = Stage.MEADOW
	lives = LIVES
	score = 0
	streak = 0
	elapsed = 0
	_warned = false
	_next_spawn = 1.05
	_waves_without_gunner = 0
	player.respawn(0)
	player.set_physics_process(true)
	# Put a splitting beetle in the first volley, with room to follow the pieces.
	spawn(Bug.Kind.LARGE, 0, -4.6, Vector3.BACK * 2.35)
	spawn(Bug.Kind.YELLOW, -6.7, -6.1, Vector3.BACK * 2.8)
	spawn(Bug.Kind.YELLOW, 8.1, -8.8, Vector3.BACK * 2.5)
	spawn(Bug.Kind.SMALL, 5.4, -3.6, Vector3(-0.6, 0, 3.0))
	sounds.play(&"launch")


func _finish(result: State) -> void:
	state = result
	boss_music.stop()
	get_tree().paused = true
	sounds.play(&"victory" if result == State.WON else &"loss")


func _physics_process(delta: float) -> void:
	var confirm := Input.is_action_just_pressed("fire") or Input.is_action_just_pressed("ui_accept")
	if state in [State.TITLE, State.LOST, State.WON]:
		if confirm:
			start()
		return
	if Input.is_action_just_pressed("pause"):
		set_paused(state == State.PLAYING)
		return
	if state == State.PAUSED:
		return

	elapsed += delta
	_advance_stage()
	if state != State.PLAYING:
		return
	_next_spawn -= delta
	if _next_spawn <= 0:
		_spawn_wave()
	var bugs := swarm.get_children()
	for bug: Bug in bugs:
		if bug.is_queued_for_deletion():
			continue
		bug.step(delta, player.position)
		if bug.can_fire(player.position):
			_volley(bug)
	_resolve_hits(bugs)


func time_to_boss() -> float:
	match stage:
		Stage.MEADOW: return FIRST_BOSS - elapsed
		Stage.SWARM: return FINAL_BOSSES - elapsed
		_: return INF


func _advance_stage() -> void:
	if time_to_boss() <= WARNING_TIME and not _warned:
		_warned = true
		sounds.play(&"warning")
	if stage == Stage.MEADOW and elapsed >= FIRST_BOSS:
		_clear_field()
		stage = Stage.GUARD
		spawn(Bug.Kind.BOSS, 0, -11)
		_next_spawn = 2.8
	elif stage == Stage.GUARD and bosses.is_empty() and elapsed >= NEXT_WAVE:
		_clear_field()
		stage = Stage.SWARM
		_warned = false
		_waves_without_gunner = 0
		_next_spawn = 0
		hud.announce("WAVE 02")
	elif stage == Stage.SWARM and elapsed >= FINAL_BOSSES:
		_clear_field()
		stage = Stage.TWINS
		spawn(Bug.Kind.TWIN, -6.35, -13)
		spawn(Bug.Kind.TWIN, 6.35, -13)
		_next_spawn = 4.1
	elif stage == Stage.TWINS and bosses.is_empty() and elapsed >= VICTORY_TIME:
		_finish(State.WON)


func spawn(kind: Bug.Kind, x: float, z: float, velocity := Vector3.ZERO) -> Bug:
	var bug := Bug.new(kind, Vector3(x, 0, z), velocity)
	swarm.add_child(bug)
	if bug.is_boss():
		if bosses.is_empty() and boss_music.stream:
			boss_music.play()
		bosses.append(bug)
	return bug


func _spawn_wave() -> void:
	if stage == Stage.GUARD or stage == Stage.TWINS:
		if not bosses.is_empty():
			var flank := clampf(player.position.x + rng.randf_range(-6, 6), -11, 11)
			var red := spawn(Bug.Kind.RED, flank, -9, Vector3.BACK * 5.8)
			red.escort = stage == Stage.TWINS
		_next_spawn = 2.6 if stage == Stage.GUARD else 3.25
		return

	var dense := stage == Stage.SWARM
	var x := rng.randf_range(-10.8, 10.8)
	var roll := rng.randf()
	var kind := Bug.Kind.YELLOW if roll < 0.39 else Bug.Kind.SMALL
	if roll > 0.72:
		kind = Bug.Kind.LARGE
	var speed := rng.randf_range(2.45, 3.5) + (0.65 if dense else 0.0)
	spawn(kind, x, -9, Vector3.BACK * speed)
	_waves_without_gunner = 0 if kind == Bug.Kind.YELLOW else _waves_without_gunner + 1
	if _waves_without_gunner >= (2 if dense else 3):
		spawn(Bug.Kind.YELLOW, -signf(x) * 7.0, -9, Vector3.BACK * 2.8)
		_waves_without_gunner = 0
	if rng.randf() < (0.55 if dense else 0.32):
		spawn(Bug.Kind.SMALL, x - signf(x) * 3.2, -8.9, Vector3.BACK * (speed + 0.75))
	_next_spawn = rng.randf_range(0.43, 0.68) if dense else rng.randf_range(0.65, 0.92)


func _volley(bug: Bug) -> void:
	if not bug.is_boss():
		var muzzle := bug.position + Vector3(0, 0.42, 0.68)
		var target := player.position - muzzle
		_fan(muzzle, atan2(target.x, target.z), 11, 0.20, 6.3)
		bug.cooldown = 0.92 if stage == Stage.SWARM else 1.12
		return

	# Sweep from the mouth, then fire a burst from each claw. Mirroring the
	# twins puts their inner and outer claws on corresponding beats.
	var pattern := bug.volleys % 3
	var mirror := -1 if bug.lane > 0 else 1
	var side: int = [0, -1, 1][pattern] * mirror
	var origin := bug.position + Vector3(0, 0.42, 0)
	origin.x += side * 2.25 * bug.boss_scale
	origin.z += (1.62 if pattern == 0 else 1.91) * bug.boss_scale
	if bug.burst_row == 0:
		# Commit to the player's position at the start so a sidestep works.
		var offset := player.position - origin
		bug.burst_aim = atan2(offset.x, maxf(offset.z, 0.1))
		sounds.play(&"pulse")
	var progress := float(bug.burst_row) / (BURST_ROWS - 1)
	if pattern == 0:
		var sweep := lerpf(-0.14, 0.14, progress) * mirror
		_fan(origin, 0.0, 9, 0.30, 5.6, sweep)
	else:
		_fan(origin, bug.burst_aim, 7, 0.34, 5.2, side * progress * 0.12)

	bug.burst_row = (bug.burst_row + 1) % BURST_ROWS
	bug.cooldown = 0.14
	if bug.burst_row == 0:
		bug.volleys += 1
		bug.cooldown = 0.43 if bug.kind == Bug.Kind.TWIN else 0.32


func _fan(origin: Vector3, aim: float, count: int, spacing: float, speed: float, sweep := 0.0) -> void:
	# Shift which spoke is aimed at the player near the screen edges, keeping
	# the whole fan travelling down-screen without stacking shots at one angle.
	aim = clampf(aim, -1.2, 1.2)
	var aimed_spoke := roundi((count - 1) * (0.5 + aim / 2.4))
	for i in count:
		var angle := aim + (i - aimed_spoke) * spacing + sweep
		var shot: Sting = PlayerBee.STING_SCENE.instantiate()
		shot.position = origin
		shot.hostile = true
		shot.velocity = Vector3(sin(angle), 0, cos(angle)) * (speed * ENEMY_SHOT_SPEED_SCALE)
		shots.add_child(shot)


func _resolve_hits(bugs: Array) -> void:
	var radius := PlayerBee.SHIELD_RADIUS if player.shielded else PlayerBee.HIT_RADIUS
	for shot: Sting in shots.get_children():
		if shot.is_queued_for_deletion():
			continue
		# Let new arrivals clear the HUD before the player can hit them.
		if not shot.hostile and shot.position.z < -7.15:
			continue
		for bug: Bug in bugs:
			if bug.is_queued_for_deletion() or (shot.hostile and not bug.is_beetle()):
				continue
			if bug.touches(shot.position, 0.12):
				shot.queue_free()
				hud.burst(shot.position, 0)
				if not shot.hostile:
					_damage(bug, shot.boss_damage if bug.is_boss() else 1)
				break
		if not shot.hostile or shot.is_queued_for_deletion():
			continue
		if shot.position.distance_to(player.position + player.bee.position) <= radius + 0.15:
			shot.queue_free()
			hud.burst(shot.position, 0)
			_hit_player()
			if state == State.LOST:
				return

	for bug: Bug in bugs:
		if bug.is_queued_for_deletion() or not bug.touches(player.position, radius):
			continue
		if player.shielded:
			if bug.contact_cooldown <= 0:
				_damage(bug, 9 if bug.is_boss() else 3)
				bug.contact_cooldown = 0.25
		elif player.grace <= 0:
			if not bug.is_boss():
				bug.queue_free()
			_hit_player()
			return


func _damage(bug: Bug, amount: int) -> void:
	bug.hurt(amount)
	if bug.hp > 0:
		return
	bug.queue_free()
	var points: int = Bug.POINTS[bug.kind]
	score += points
	streak += 1
	hud.burst(bug.position, points)
	sounds.play(&"pop")
	if bug.kind == Bug.Kind.LARGE:
		var pieces := rng.randi_range(2, 5)
		for i in pieces:
			var angle := lerpf(-1.05, 1.05, float(i) / (pieces - 1))
			var spread := Vector3(sin(angle), 0, cos(angle))
			spawn(Bug.Kind.SMALL, bug.position.x + spread.x * 0.5, bug.position.z,
					spread * rng.randf_range(3.2, 4.6))
	if bug.is_boss():
		bosses.erase(bug)
		if bosses.is_empty():
			_clear_field()
			hud.announce("SKIES CLEAR")
	if player.level < PlayerBee.MAX_LEVEL and streak >= player.level * PlayerBee.KILLS_PER_LEVEL:
		player.level += 1
		hud.announce("STING UP   ×%d" % player.level)
		sounds.play(&"upgrade")


func _hit_player() -> void:
	if player.shielded or player.grace > 0:
		return
	lives -= 1
	streak = 0
	hud.burst(player.position, -1)
	if lives == 0:
		player.hide()
		_finish(State.LOST)
		return
	sounds.play(&"hurt")
	player.respawn(4.0)
