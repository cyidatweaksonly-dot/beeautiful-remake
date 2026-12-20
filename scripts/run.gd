class_name BeeRun
extends Node
## Each level gets its own wave clock. Bosses advance the run on defeat.

enum State { TITLE, PLAYING, PAUSED, LOST, WON }
enum Phase { INTRO, WAVE, BOSS, CLEAR }
enum Level { MEADOW, POND, HIVE, GROVE, CAVERN, HOLLOW, RIFT }

const LEVELS := [
	{ "name": "CLOVER MEADOW", "duration": 60.0, "boss": "", "color": Color("91f7ac"),
	  "hint": "Split the big beetles to build your sting." },
	{ "name": "LILY POND", "duration": 64.0, "boss": "", "color": Color("74eaff"),
	  "hint": "Use the crossing beetles as cover." },
	{ "name": "AMBER HIVE", "duration": 72.0, "boss": "SATANBUG", "color": Color("ffce42"),
	  "hint": "Find the gap in each row. Watch for red divers." },
	{ "name": "MOONLIT GROVE", "duration": 64.0, "boss": "QUEEN LUNA", "color": Color("dbacff"),
	  "hint": "Watch the weaving beetles and Luna’s rings." },
	{ "name": "CRYSTAL CAVERN", "duration": 60.0, "boss": "PRISMWING", "color": Color("7fffea"),
	  "hint": "Dodge the skimmers as they cross the cavern." },
	{ "name": "BRIAR HOLLOW", "duration": 64.0, "boss": "THORN WEAVER", "color": Color("ff95bb"),
	  "hint": "Spinners fire twice before they drop." },
	{ "name": "CINDER RIFT", "duration": 0.0, "boss": "SATANBUG REPRISE", "color": Color("ff9370"),
	  "hint": "Satanbug returns. This time there are two." },
]

const LIVES := 5
const DEBUG_LIVES := 99
const DEBUG_CODE := [KEY_B, KEY_U, KEY_Z, KEY_Z]
const INTRO_TIME := 3.0
const DEFEAT_TIME := 1.1
const WARNING_TIME := 10.0
const BURST_ROWS := 6
const ENEMY_SHOT_SPEED_SCALE := 0.85
const WAVE_THEMES := {
	Level.MEADOW: "res://audio/clover_meadow.ogg",
	Level.POND: "res://audio/lily_pond.ogg",
	Level.HIVE: "res://audio/amber_hive.ogg",
	Level.GROVE: "res://audio/moonlit_grove.ogg",
	Level.CAVERN: "res://audio/crystal_cavern.ogg",
	Level.HOLLOW: "res://audio/briar_hollow.ogg",
}
const BOSS_THEMES := {
	Level.HIVE: "res://audio/satanbug.ogg",
	Level.GROVE: "res://audio/queen_luna.ogg",
	Level.CAVERN: "res://audio/prismwing.ogg",
	Level.HOLLOW: "res://audio/thorn_weaver.ogg",
	Level.RIFT: "res://audio/satanbug.ogg",
}

@onready var player: PlayerBee = $"../Player"
@onready var swarm: Node3D = $"../Swarm"
@onready var defeated: Node3D = $"../Defeated"
@onready var shots: Node3D = $"../Shots"
@onready var hud = $"../HUD"
@onready var landscape = $"../Landscape"
@onready var sounds = $"../Sounds"
@onready var music: AudioStreamPlayer = $"../Music"

var state := State.TITLE
var phase := Phase.INTRO
var phase_time := 0.0
var level_index := 0
var level: Dictionary:
	get:
		return LEVELS[level_index]
var score := 0
var lives := LIVES
var debug_lives := false
var streak := 0
var elapsed := 0.0
var bosses: Array[Bug] = []
var rng := RandomNumberGenerator.new()
var _themes: Dictionary[String, AudioStreamOggVorbis] = {}
var _debug_step := 0
var _next_spawn := 0.0
var _waves_without_gunner := 0
var _formation := 0
var _warned := false


func _ready() -> void:
	get_tree().auto_accept_quit = false
	player.set_physics_process(false)
	player.position.z = -4.35
	player.bee.rotation_degrees = Vector3(-15, 17, -9)
	player.bee.scale = Vector3.ONE * 4.25
	player.fired.connect(sounds.play.bind(&"sting"))
	player.shield_raised.connect(sounds.play.bind(&"shield"))
	# Load before combat. The effects-only export omits all of these files.
	for path: String in WAVE_THEMES.values() + BOSS_THEMES.values():
		if _themes.has(path) or not ResourceLoader.exists(path):
			continue
		var theme := load(path) as AudioStreamOggVorbis
		if theme:
			# Wave scores fit their clocks; only untimed fights need to repeat.
			theme.loop = path in BOSS_THEMES.values()
			_themes[path] = theme


func _play_theme(path: String) -> void:
	music.stream = _themes.get(path)
	if music.stream:
		music.play()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_debug_step = 0
		if state == State.PLAYING:
			set_paused(true)


func quit_game(exit_code := 0) -> void:
	if music.has_stream_playback():
		# stop() schedules a final mix. Give the audio thread time to release
		# the stream, even when quitting from pause or running at fixed FPS.
		set_physics_process(false)
		var playback: WeakRef = weakref(music.get_stream_playback())
		music.stop()
		var deadline := Time.get_ticks_msec() + 250
		while playback.get_ref() and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
	get_tree().quit(exit_code)


func _unhandled_key_input(event: InputEvent) -> void:
	# Count releases: a quick second tap can be flagged as key repeat on X11.
	if not OS.is_debug_build() or state == State.PLAYING or event.is_pressed():
		return
	var key := event as InputEventKey
	if key.keycode == KEY_SHIFT or key.get_modifiers_mask() != KEY_MASK_SHIFT:
		_debug_step = 0
		return
	if key.keycode != DEBUG_CODE[_debug_step]:
		_debug_step = 1 if key.keycode == DEBUG_CODE[0] else 0
		return
	_debug_step += 1
	if _debug_step == DEBUG_CODE.size():
		_debug_step = 0
		debug_lives = not debug_lives
		# Leave completed runs intact. A paused run can use the extra lives immediately.
		if state in [State.TITLE, State.PAUSED]:
			lives = DEBUG_LIVES if debug_lives else mini(lives, LIVES)


func set_paused(value: bool) -> void:
	_debug_step = 0
	state = State.PAUSED if value else State.PLAYING
	get_tree().paused = value


func _clear_field() -> void:
	music.stop()
	for container in [swarm, shots]:
		for child in container.get_children():
			child.queue_free()
	bosses.clear()


func start() -> void:
	set_paused(false)
	lives = DEBUG_LIVES if debug_lives else LIVES
	score = 0
	streak = 0
	elapsed = 0
	player.level = 1
	_open_level(Level.MEADOW)


func _open_level(index: int) -> void:
	_clear_field()
	for model in defeated.get_children():
		model.queue_free()
	hud.clear()
	level_index = index
	phase = Phase.INTRO
	phase_time = 0
	_warned = false
	_formation = 0
	_waves_without_gunner = 0
	player.prepare_level(0.0 if index == Level.MEADOW else player.grace)
	player.set_physics_process(false)
	landscape.show_level(index)
	match index:
		Level.MEADOW: sounds.play(&"launch")
		Level.RIFT: sounds.play(&"warning")
		_: sounds.play(&"clear")


func _launch() -> void:
	hud.clear()
	player.set_physics_process(true)
	if level.duration == 0:
		_start_boss()
		return
	phase = Phase.WAVE
	phase_time = 0
	_play_theme(WAVE_THEMES[level_index])
	if level_index != Level.MEADOW:
		_spawn_wave()
		return
	# Put a splitting beetle in the first volley, with room to follow the pieces.
	_next_spawn = 1.05
	spawn(Bug.Kind.LARGE, 0, -4.6, Vector3.BACK * 2.35)
	spawn(Bug.Kind.YELLOW, -6.7, -6.1, Vector3.BACK * 2.8)
	spawn(Bug.Kind.YELLOW, 8.1, -8.8, Vector3.BACK * 2.5)
	spawn(Bug.Kind.SMALL, 5.4, -3.6, Vector3(-0.6, 0, 3.0))


func _start_boss() -> void:
	_clear_field()
	hud.clear()
	phase = Phase.BOSS
	phase_time = 0
	_play_theme(BOSS_THEMES[level_index])
	_next_spawn = INF
	match level_index:
		Level.HIVE:
			spawn(Bug.Kind.BOSS, 0, -11)
			_next_spawn = 2.8
		Level.GROVE:
			spawn(Bug.Kind.LUNA, 0, -11)
			sounds.play(&"luna")
		Level.CAVERN:
			spawn(Bug.Kind.PRISMWING, 0, -11)
			sounds.play(&"wing")
		Level.HOLLOW:
			spawn(Bug.Kind.WEAVER, 0, -11)
			sounds.play(&"pulse")
		Level.RIFT:
			spawn(Bug.Kind.TWIN, -6.35, -13)
			spawn(Bug.Kind.TWIN, 6.35, -13)
			_next_spawn = 4.1


func _complete_level() -> void:
	# Award once, after a timed wave or the last boss's defeat animation.
	if state != State.PLAYING or not bosses.is_empty():
		return
	if phase != Phase.CLEAR and not (phase == Phase.WAVE and level.boss.is_empty()):
		return
	lives += 1
	if level_index + 1 == LEVELS.size():
		_clear_field()
		hud.clear()
		_finish(State.WON)
	else:
		_open_level(level_index + 1)
	hud.show_one_up()


func _finish(result: State) -> void:
	state = result
	music.stop()
	get_tree().paused = true
	sounds.play(&"victory" if result == State.WON else &"loss")


func _physics_process(delta: float) -> void:
	if hud.graphics_open:
		hud.graphics_input()
		return
	if state in [State.TITLE, State.LOST, State.WON]:
		# Require plain Enter so Alt+Enter can toggle fullscreen without starting a run.
		if Input.is_action_just_pressed("fire") or Input.is_action_just_pressed("ui_accept", true):
			start()
		return
	if Input.is_action_just_pressed("pause"):
		set_paused(state == State.PLAYING)
		return
	if state == State.PAUSED:
		return

	phase_time += delta
	if phase == Phase.INTRO:
		if phase_time >= INTRO_TIME:
			_launch()
		return
	if phase == Phase.CLEAR:
		if phase_time >= DEFEAT_TIME:
			_complete_level()
		return
	elapsed += delta
	if phase == Phase.WAVE:
		if phase_time >= level.duration:
			if level.boss.is_empty():
				_complete_level()
			else:
				_start_boss()
			return
		if time_to_boss() <= WARNING_TIME and not _warned:
			_warned = true
			sounds.play(&"warning")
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
	if phase == Phase.WAVE and not level.boss.is_empty():
		return level.duration - phase_time
	return INF


func spawn(kind: Bug.Kind, x: float, z: float, velocity := Vector3.ZERO) -> Bug:
	var bug := Bug.new(kind, Vector3(x, 0, z), velocity)
	swarm.add_child(bug)
	bug.reset_physics_interpolation()
	if bug.is_boss():
		bosses.append(bug)
	return bug


func _spawn_wave() -> void:
	if phase == Phase.BOSS:
		var flank := clampf(player.position.x + rng.randf_range(-6, 6), -11, 11)
		var red := spawn(Bug.Kind.RED, flank, -9, Vector3.BACK * 5.8)
		red.escort = level_index == Level.RIFT
		_next_spawn = 3.25 if red.escort else 2.6
		return

	match level_index:
		Level.POND: _crossing()
		Level.HIVE: _hive_row()
		Level.CAVERN: _skimmers()
		Level.HOLLOW: _spinners()
		_: _swarm(level_index == Level.GROVE)
	_formation += 1


func _crossing() -> void:
	# A moving screen of beetles between the player and the opposite bank.
	var side := 1 if _formation % 2 == 0 else -1
	var current := Vector3(-side * 3.45, 0, 3.05)
	for i in 3:
		var kind := Bug.Kind.LARGE if i == 1 else Bug.Kind.SMALL
		spawn(kind, side * (6.3 + i * 1.65), -8.6 - i * 0.65, current)
	spawn(Bug.Kind.YELLOW, -side * rng.randf_range(3.0, 8.5), -9, Vector3.BACK * 2.65)
	_next_spawn = 1.55


func _hive_row() -> void:
	# The missing column travels across the comb and back.
	var gap := absi(_formation % 8 - 4)
	for lane in 5:
		if lane == gap:
			continue
		var x := (lane - 2) * 4.4
		match (lane - gap + 5) % 5:
			1: spawn(Bug.Kind.LARGE, x, -8.7, Vector3.BACK * 3.5)
			2: spawn(Bug.Kind.YELLOW, x, -9, Vector3.BACK * 2.85)
			3: spawn(Bug.Kind.RED, x, -10.1, Vector3.BACK * 5.5)
			4: spawn(Bug.Kind.SMALL, x, -8.7, Vector3.BACK * 3.5)
	_next_spawn = 1.24


func _skimmers() -> void:
	# Each pair cuts across the previous pair's wake. Stagger their crossing.
	var side := 1 if _formation % 2 == 0 else -1
	for i in 2:
		spawn(Bug.Kind.SKIMMER, side * (8.4 + i * 2.3), -8.7 - i * 1.5, Vector3(-side * 4.8, 0, 4.0))
	var kind := Bug.Kind.LARGE if _formation % 3 == 0 else Bug.Kind.YELLOW
	spawn(kind, -side * rng.randf_range(3.0, 8.5), -9, Vector3.BACK * 3.1)
	_next_spawn = 1.48


func _spinners() -> void:
	var side := 1 if _formation % 2 == 0 else -1
	var x: float = side * [8.3, 2.8, 5.6, 5.6, 2.8, 8.3][_formation % 6]
	spawn(Bug.Kind.SPINNER, x, -8.8, Vector3.BACK * 4.4)
	spawn(Bug.Kind.SKIMMER, -side * 9.8, -9.6, Vector3(side * 4.1, 0, 3.8))
	spawn(Bug.Kind.LARGE, -side * 4.8, -8.7, Vector3.BACK * 3.4)
	_next_spawn = 1.32


func _swarm(dense: bool) -> void:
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
		var wingman := spawn(Bug.Kind.SMALL, x - signf(x) * 3.2, -8.9, Vector3.BACK * (speed + 0.75))
		if dense:
			wingman.weave = signf(x)
	_next_spawn = rng.randf_range(0.43, 0.68) if dense else rng.randf_range(0.65, 0.92)


func _volley(bug: Bug) -> void:
	if not bug.is_boss():
		var muzzle := bug.position + Vector3(0, 0.42, 0.68)
		var target := player.position - muzzle
		match bug.kind:
			Bug.Kind.SKIMMER:
				# Fire across the lane at a fixed angle, independent of the player.
				_fan(muzzle, 0, 5, 0.19, 6.1, signf(bug.velocity.x) * 0.44)
				bug.cooldown = 0.58
			Bug.Kind.SPINNER:
				_ring(muzzle, bug.volleys * PI / 16)
				bug.cooldown = 0.78
			_:
				_fan(muzzle, atan2(target.x, target.z), 11, 0.20, 6.3)
				bug.cooldown = 0.92 if level_index == Level.GROVE else 1.12
		bug.volleys += 1
		return
	match bug.kind:
		Bug.Kind.LUNA:
			_luna_volley(bug)
			return
		Bug.Kind.PRISMWING:
			_prism_volley(bug)
			return
		Bug.Kind.WEAVER:
			_web_volley(bug)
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
		if bug.kind == Bug.Kind.TWIN and bosses.size() == 1 and pattern == 0:
			_ring(origin, bug.volleys * 0.12)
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


func _luna_volley(bug: Bug) -> void:
	# Two counter-rotating rings, one from each wing. At half health,
	# Luna adds an aimed burst on every other beat.
	for side in [-1, 1]:
		var eye := bug.position + Vector3(side * 2.42, 0.42, -0.5)
		_ring(eye, side * bug.volleys * 0.16)
	if bug.hp * 2 <= Bug.HEALTH[bug.kind] and bug.volleys % 2 == 0:
		var muzzle := bug.position + Vector3(0, 0.42, 1.35)
		var aim := player.position - muzzle
		_fan(muzzle, atan2(aim.x, aim.z), 7, 0.28, 5.6)
	bug.volleys += 1
	bug.cooldown = 0.68
	sounds.play(&"wing")


func _prism_volley(bug: Bug) -> void:
	# Sweep both fans inward, then apart, leaving a moving seam between them.
	var sweep := lerpf(-0.56, 0.24, absf(bug.volleys % 10 - 5) / 5.0)
	for side in [-1, 1]:
		var wing := bug.position + Vector3(side * 3.35, 0.42, -0.52)
		_fan(wing, 0, 9, 0.177, 5.7, side * sweep)
	if bug.hp * 2 <= Bug.HEALTH[bug.kind] and bug.volleys % 3 == 0:
		var nose := bug.position + Vector3(0, 0.42, 1.02)
		var aim := player.position - nose
		_fan(nose, atan2(aim.x, aim.z), 5, 0.25, 6.3)
	bug.volleys += 1
	bug.cooldown = 0.36
	if bug.volleys % 2 == 1:
		sounds.play(&"wing")


func _web_volley(bug: Bug) -> void:
	# Weave two diagonal rows across each other. The missing pair of threads
	# travels left and right, giving the player a wider opening to follow.
	var gap := absi(bug.volleys % 12 - 6) + 1
	for i in 10:
		if i == gap or i == gap + 1:
			continue
		var foot := bug.position + Vector3((i - 4.5) * 0.72, 0.42, 0.78)
		_shoot(foot, -0.48, 5.25)
		_shoot(foot, 0.48, 5.25)
	if bug.volleys % 2 == 0 or bug.hp * 2 <= Bug.HEALTH[bug.kind]:
		_ring(bug.position + Vector3(0, 0.42, 1.26), bug.volleys * PI / 16)
		sounds.play(&"pulse")
	bug.volleys += 1
	bug.cooldown = 0.48


func _ring(origin: Vector3, rotation: float) -> void:
	for i in 16:
		_shoot(origin, rotation + TAU * i / 16, 5.2)


func _fan(origin: Vector3, aim: float, count: int, spacing: float, speed: float, sweep := 0.0) -> void:
	# Shift which spoke is aimed at the player near the screen edges, keeping
	# the whole fan travelling down-screen without stacking shots at one angle.
	aim = clampf(aim, -1.2, 1.2)
	var aimed_spoke := roundi((count - 1) * (0.5 + aim / 2.4))
	for i in count:
		_shoot(origin, aim + (i - aimed_spoke) * spacing + sweep, speed)


func _shoot(origin: Vector3, angle: float, speed: float) -> void:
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
	if bug.is_queued_for_deletion():
		return
	bug.hurt(amount)
	if bug.hp > 0:
		return
	bug.queue_free()
	var points: int = Bug.POINTS[bug.kind]
	score += points
	streak += 1
	if bug.kind == Bug.Kind.LARGE:
		var pieces := rng.randi_range(2, 5)
		for i in pieces:
			var angle := lerpf(-1.05, 1.05, float(i) / (pieces - 1))
			var spread := Vector3(sin(angle), 0, cos(angle))
			spawn(Bug.Kind.SMALL, bug.position.x + spread.x * 0.5, bug.position.z,
					spread * rng.randf_range(3.2, 4.6))
	if player.level < PlayerBee.MAX_LEVEL and streak >= player.level * PlayerBee.KILLS_PER_LEVEL:
		player.level += 1
		hud.announce("STING UP   ×%d" % player.level)
		sounds.play(&"upgrade")
	var center := bug.position
	if bug.is_boss() or hud.graphics.enabled.explosions:
		center = bug.play_defeat(defeated)
	hud.defeat(center, points, bug)
	if bug.is_boss():
		_defeat_boss(bug)
	else:
		sounds.play(&"pop")


func _defeat_boss(bug: Bug) -> void:
	bosses.erase(bug)
	sounds.play(&"defeat")
	if not bosses.is_empty():
		hud.announce("SATANBUG DEFEATED   •   ONE LEFT")
		return

	# Let the killing blow play out on this battlefield, free of hazards.
	phase = Phase.CLEAR
	phase_time = 0
	player.set_physics_process(false)
	_clear_field()
	hud.announce("BOTH SATANBUGS DEFEATED" if bug.kind == Bug.Kind.TWIN else level.boss + " DEFEATED")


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
