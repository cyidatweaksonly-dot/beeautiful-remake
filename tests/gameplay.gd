extends SceneTree
## After importing: godot --headless --fixed-fps 60 --script res://tests/gameplay.gd

var game: BeeRun
var errors := 0
var enemy_shots := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors += 1
		push_error(message)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _button(button: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = down
	Input.parse_input_event(event)


func _count_shot(shot: Sting) -> void:
	if shot.hostile:
		enemy_shots += 1


func _check_barrage(stage: BeeRun.Stage, previous_count: int) -> void:
	# Reproduce the 20-second samples from ad984fd: same seed, no return
	# fire, stationary target protected from damage so the run can't end.
	game.rng.seed = 2015
	game.start()
	game.player.grace = 21
	match stage:
		BeeRun.Stage.GUARD:
			game.elapsed = BeeRun.FIRST_BOSS
		BeeRun.Stage.SWARM:
			game.stage = BeeRun.Stage.GUARD
			game.elapsed = BeeRun.NEXT_WAVE
		BeeRun.Stage.TWINS:
			game.stage = BeeRun.Stage.SWARM
			game.elapsed = BeeRun.FINAL_BOSSES
	enemy_shots = 0
	await _frames(1200)
	var label: String = BeeRun.Stage.keys()[stage]
	print("%s: %d enemy shots in 20s (was %d)" % [label, enemy_shots, previous_count])
	_check(game.stage == stage and enemy_shots >= previous_count * 10, label + ": tenfold enemy fire")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	game = scene.get_node("Run")
	game.rng.seed = 2015
	var player := game.player
	var music := game.boss_music
	var has_theme := ResourceLoader.exists(BeeRun.BOSS_THEME)
	if has_theme:
		_check(music.stream is AudioStreamOggVorbis and music.stream.loop, "looping boss theme")
	await _frames(4)
	_check(game.state == BeeRun.State.TITLE and game.elapsed == 0, "title starts safely")
	_check(not music.has_stream_playback(), "no boss music on the title screen")
	_button(JOY_BUTTON_A, true)
	await _frames(57)
	_button(JOY_BUTTON_A, false)
	_check(game.state == BeeRun.State.PLAYING, "gamepad starts play")
	_check(game.score >= 200, "opening volley hits the large beetle")
	var small := 0
	for bug: Bug in game.swarm.get_children():
		if bug.kind == Bug.Kind.SMALL:
			small += 1
	_check(small >= 3 and small <= 6, "two to five fragments plus the starting beetle")

	_button(JOY_BUTTON_START, true)
	await _frames(2)
	_button(JOY_BUTTON_START, false)
	var stopped := game.elapsed
	var pos: Vector3 = game.swarm.get_child(0).position
	await _frames(8)
	_check(paused and game.elapsed == stopped and game.swarm.get_child(0).position == pos, "pause")
	Input.action_press("pause")
	await _frames(4)
	Input.action_release("pause")
	_check(not paused and game.elapsed > stopped, "resume")

	game._clear_field()
	game._next_spawn = 100.0
	_button(JOY_BUTTON_DPAD_RIGHT, true)
	Input.action_press("move_down")
	Input.action_press("fire")
	await _frames(150)
	_check(is_equal_approx(player.position.x, 11.45) and is_equal_approx(player.position.z, 7.85),
			"D-pad and keyboard movement stay in bounds")
	for shot: Sting in game.shots.get_children():
		_check(shot.velocity.x == 0 and shot.velocity.z < 0, "shoot up while retreating")
	_button(JOY_BUTTON_DPAD_RIGHT, false)
	Input.action_release("move_down")
	Input.action_release("fire")
	await _frames(73)
	_check(game.shots.get_child_count() == 0, "offscreen stings expire")

	var axis := InputEventJoypadMotion.new()
	axis.axis = JOY_AXIS_LEFT_X
	axis.axis_value = -0.1
	Input.parse_input_event(axis)
	await _frames(5)
	_check(is_equal_approx(player.position.x, 11.45), "ignore stick drift")
	axis.axis_value = -0.6
	Input.parse_input_event(axis)
	await _frames(12)
	_check(player.position.x > 10 and player.position.x < 11, "partial stick tilt moves at partial speed")
	axis.axis_value = 0
	Input.parse_input_event(axis)
	await _frames(2)

	player.respawn(0)
	var beetle := game.spawn(Bug.Kind.SMALL, 0, 2)
	var shot: Sting = PlayerBee.STING_SCENE.instantiate()
	shot.hostile = true
	shot.velocity = Vector3.BACK * 6
	shot.position = Vector3(0, 0.42, 1)
	game.shots.add_child(shot)
	await _frames(20)
	_check(beetle.hp == 1 and game.shots.get_child_count() == 0, "beetle blocks enemy fire")
	game.streak = 19
	_button(JOY_BUTTON_B, true)
	await _frames(3)
	_check(player.shielded, "gamepad raises shield")
	var venom: Sting = PlayerBee.STING_SCENE.instantiate()
	venom.position = player.position + player.bee.position
	venom.hostile = true
	venom.velocity = Vector3.BACK * 6
	game.shots.add_child(venom)
	await _frames(2)
	_check(game.shots.get_child_count() == 0 and game.lives == 5, "shield absorbs a shot")
	beetle.position = player.position
	await _frames(3)
	_check(game.lives == 5 and player.shielded and player.level == 2, "shield ram and upgrade")
	await _frames(242)
	_check(not player.shielded and player.recovering, "shield depletes even if held")
	_button(JOY_BUTTON_B, false)
	await _frames(965)
	_check(not player.recovering and player.charge == PlayerBee.MAX_CHARGE, "shield recharges")

	for i in range(60):
		game._damage(game.spawn(Bug.Kind.SMALL, 0, 0), 1)
	player._fire()
	_check(player.level == 5 and game.shots.get_child_count() == 5, "five stings at full power")
	var damage := 0
	for sting: Sting in game.shots.get_children():
		damage += sting.boss_damage
	_check(damage == 7, "full volley includes two points of focused boss damage")
	var score := game.score
	game.spawn(Bug.Kind.RED, 0, PlayerBee.START.z)
	game.spawn(Bug.Kind.YELLOW, 0, PlayerBee.START.z)
	await _frames(3)
	_check(game.lives == 4 and player.grace > 0 and game.score == score, "one protected respawn")
	_check(player.level == 1 and game.streak == 0, "weapon and streak reset")
	for i in 4:
		player.grace = 0
		game._hit_player()
	_check(game.state == BeeRun.State.LOST and game.lives == 0, "fifth death ends the run")
	Input.action_press("fire")
	await _frames(2)
	Input.action_release("fire")
	_check(game.lives == 5 and game.score == 0 and player.visible and not paused, "retry")

	game.elapsed = 40
	await _frames(2)
	_check(game._warned and game.bosses.is_empty(), "ten-second warning")
	_check(not music.has_stream_playback(), "warning precedes the music")
	game.elapsed = 50
	await _frames(90)
	_check(game.stage == BeeRun.Stage.GUARD and game.bosses.size() == 1, "first boss")
	_check(game.shots.get_child_count() >= 27, "boss fires several rows")
	_check(music.playing == has_theme, "first boss starts local music when installed")
	if music.playing:
		var playback := music.get_stream_playback()
		game.set_paused(true)
		await _frames(2)
		_check(music.stream_paused, "pause also freezes the soundtrack")
		game.set_paused(false)
		await _frames(2)
		_check(music.playing and music.get_stream_playback() == playback, "resume the same track")
	game._damage(game.bosses[0], 999)
	await _frames(2)
	_check(game.stage == BeeRun.Stage.GUARD, "hold for the 60-second mark")
	_check(not music.has_stream_playback(), "defeating the boss stops music immediately")
	game.elapsed = 60
	await _frames(2)
	_check(game.stage == BeeRun.Stage.SWARM, "second wave")
	game.elapsed = 130
	await _frames(152)
	_check(game.bosses.size() == 2, "twin Satanbugs")
	_check(music.playing == has_theme, "twins start the theme again")
	var twin_track := music.get_stream_playback() if music.playing else null
	for boss in game.bosses:
		_check(not boss.touches(Vector3(0, 0, 2.9), PlayerBee.SHIELD_RADIUS), "gap between claws")
		_check(boss.touches(boss.position, 0.1), "boss body takes hits")
	game._damage(game.bosses[0], 999)
	game.elapsed = 141
	await _frames(2)
	_check(game.state == BeeRun.State.PLAYING, "last boss must be defeated")
	if has_theme:
		_check(music.playing and music.get_stream_playback() == twin_track, "one theme across both twins")
	game._damage(game.bosses[0], 999)
	await _frames(2)
	_check(game.state == BeeRun.State.WON, "victory")
	_check(not music.has_stream_playback(), "victory stops the theme")

	game.shots.child_entered_tree.connect(_count_shot)
	await _check_barrage(BeeRun.Stage.GUARD, 66)
	await _check_barrage(BeeRun.Stage.TWINS, 104)
	game.lives = 1
	player.grace = 0
	game._hit_player()
	_check(game.state == BeeRun.State.LOST and not music.has_stream_playback(), "loss stops the theme")
	await _check_barrage(BeeRun.Stage.MEADOW, 20)
	await _check_barrage(BeeRun.Stage.SWARM, 22)
	_check(not music.has_stream_playback(), "retry and normal waves have no theme")
	print("Gameplay checks: %d errors" % errors)
	paused = false
	scene.queue_free()
	await _frames(3)
	quit(errors)
