extends SceneTree
## After importing: godot --headless --fixed-fps 60 --script res://tests/gameplay.gd

const BUZZ := [KEY_B, KEY_U, KEY_Z, KEY_Z]

var game: BeeRun
var errors := 0
var enemy_shots := 0
var expect_music := not OS.get_cmdline_user_args().has("--no-music")
var graphics_path := "user://graphics-test-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]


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


func _type_keys(keys: Array, shift := true, echo_last := false) -> void:
	for i in keys.size():
		for down in [true, false]:
			var event := InputEventKey.new()
			event.keycode = keys[i]
			event.physical_keycode = keys[i]
			event.shift_pressed = shift
			event.pressed = down
			event.echo = down and echo_last and i == keys.size() - 1
			Input.parse_input_event(event)
	await _frames(2)


func _check_debug_lives() -> void:
	game._launch()
	await _type_keys(BUZZ)
	_check(not game.debug_lives and game.lives == 5, "ignore debug code in flight")
	game.set_paused(true)
	game.lives = 2
	game.score = 3450
	# X11 can flag the second Z as a repeat even after a release.
	await _type_keys(BUZZ, true, true)
	if not OS.is_debug_build():
		_check(not game.debug_lives and game.lives == 2, "no debug lives in a release build")
		game.start()
		return
	_check(paused and game.lives == 99 and game.score == 3450, "grant lives without restarting")
	game.set_paused(false)
	game._hit_player()
	_check(game.lives == 98, "lose one debug life")
	game._complete_level()
	_check(game.lives == 99 and game.player.grace > 0, "level clear restores one debug life")
	game.set_paused(true)
	await _click_button(game.hud._menu_buttons().restart)
	_check(game.lives == 99 and game.score == 0, "restart with debug lives")
	game._launch()
	game.lives = 1
	game._hit_player()
	await _type_keys(BUZZ)
	_check(not game.debug_lives and game.state == BeeRun.State.LOST and game.lives == 0,
			"disable debug lives on results without reviving the player")
	game.start()
	_check(game.lives == 5, "retry with normal lives")


func _click_button(rect: Rect2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = game.hud.to_global(rect.get_center())
		event.global_position = event.position
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)


func _check_graphics() -> void:
	var hud = game.hud
	var graphics = hud.graphics
	var sky: Environment = hud.camera.environment
	_check(not graphics.enabled.values().has(true) and not FileAccess.file_exists(graphics_path),
			"all graphics upgrades start off without writing preferences")
	_check(not sky.glow_enabled and not sky.ssao_enabled and graphics._lights.is_empty()
			and not has_group(&"ray_shadows"), "default renderer has no optional effects")
	for key in [KEY_G, KEY_SPACE, KEY_DOWN, KEY_ENTER]:
		await _type_keys([key], false)
	_check(hud.graphics_open and game.state == BeeRun.State.TITLE and has_group(&"ray_shadows")
			and graphics._lights.size() == 3, "keyboard toggles shadows and lights without starting")
	for button in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A]:
		_button(button, true)
		await _frames(2)
		_button(button, false)
		await _frames(2)
	_check(sky.ssao_enabled and not sky.glow_enabled, "gamepad selects and toggles one setting")
	await _click_button(hud._graphics_row(3))
	_check(sky.glow_enabled and not graphics.save_error, "click toggles bloom and saves")
	await _click_button(hud._graphics_row(4))
	_check(graphics.enabled.explosions, "click toggles enemy explosions")
	_button(JOY_BUTTON_B, true)
	await _frames(2)
	_button(JOY_BUTTON_B, false)
	_check(not hud.graphics_open and game.state == BeeRun.State.TITLE, "gamepad returns to title")

	# Reload the saved choices in a new arena. Non-boolean entries must stay off.
	var config := ConfigFile.new()
	_check(config.load(graphics_path) == OK and config.get_value("graphics", "bloom", false),
			"graphics preferences persisted")
	config.set_value("graphics", "bloom", "true")
	config.save(graphics_path)
	current_scene.free()
	await _load_game()
	hud = game.hud
	graphics = hud.graphics
	sky = hud.camera.environment
	_check(sky.ssao_enabled and not sky.glow_enabled and graphics.enabled.ray_tracing
			and graphics.enabled.lighting and graphics.enabled.explosions, "reload honors only explicit boolean opt-ins")
	game.start()
	await _check_explosions()
	game._open_level(BeeRun.Level.GROVE)
	var luna := game.spawn(Bug.Kind.LUNA, 0, -1)
	await _type_keys([KEY_G], false)
	_check(not hud.graphics_open and get_nodes_in_group(&"ray_shadows").any(luna.is_ancestor_of),
			"new enemies cast shadows and graphics stays closed in flight")
	game.set_paused(true)
	var stopped := game.phase_time
	_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	await _frames(2)
	_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	await _type_keys([KEY_R], false)
	_check(hud.graphics_open and not sky.ssao_enabled and not has_group(&"ray_shadows")
			and graphics._lights.is_empty(), "reset removes effects without restarting")
	await _type_keys([KEY_ESCAPE], false)
	_check(not hud.graphics_open and paused and game.phase_time == stopped, "back stays paused")
	await _click_button(hud._menu_buttons().graphics)
	_check(hud.graphics_open, "pause menu opens graphics by mouse")
	await _click_button(hud.GRAPHICS_BACK)
	_check(not hud.graphics_open and paused, "mouse returns to pause menu")
	game.set_paused(false)
	current_scene.free()
	await _load_game()
	_check(not game.hud.graphics.enabled.values().has(true), "reset persists across launches")
	DirAccess.remove_absolute(graphics_path)


func _check_explosions() -> void:
	game._launch()
	game._clear_field()
	var bugs := [game.spawn(Bug.Kind.SKIMMER, 0, 0), game.spawn(Bug.Kind.SPINNER, 0.7, 0)]
	for bug: Bug in bugs:
		game._damage(bug, 9)
		game._damage(bug, 9)
	await _frames(6)
	var effects: Array = game.hud._effects
	_check(game.swarm.get_child_count() == 0 and game.defeated.get_child_count() == 2,
			"only the detached models remain during the explosion")
	_check(effects.filter(func(fx): return fx.has("tint")).size() == 2
			and effects.any(func(fx): return fx.points == 900) and game.score == 900,
			"nearby kills merge scores but keep separate explosions and award points once")
	var model: Node3D = game.defeated.get_child(0)
	var pose := model.transform
	var age: float = effects[0].age
	game.set_paused(true)
	await _frames(6)
	_check(model.transform == pose and effects[0].age == age, "pause freezes shards and tumbling models")
	game.set_paused(false)
	await _frames(34)
	_check(game.defeated.get_child_count() == 0 and effects.is_empty(), "explosions expire")
	game._open_level(BeeRun.Level.HOLLOW)
	game._start_boss()
	game._damage(game.bosses[0], 999)
	_check(effects.any(func(fx): return fx.has("tint") and fx.boss), "boss has an extra shockwave")


func _check_restart() -> void:
	await _click_button(game.hud.BUTTON)
	_check(not paused and game.state == BeeRun.State.PLAYING and game.level_index == BeeRun.Level.MEADOW,
			"victory button starts a fresh run")
	game._open_level(BeeRun.Level.RIFT)
	game._launch()
	game.lives = 2
	game.score = 12000
	game.streak = 60
	game.player.level = 4
	game.player.charge = 1.0
	await _frames(100)
	_button(JOY_BUTTON_X, true)
	await _frames(2)
	_button(JOY_BUTTON_X, false)
	_check(game.bosses.size() == 2 and game.shots.get_child_count() > 0, "restart disabled in combat")
	game._damage(game.bosses[0], 999)
	await _frames(2)
	game.set_paused(true)
	var buttons: Dictionary = game.hud._menu_buttons()
	_check(buttons.has(&"quit") and buttons.has(&"restart"), "pause offers restart and quit")
	await _click_button(buttons.restart)
	_check(not paused and game.state == BeeRun.State.PLAYING and game.phase == BeeRun.Phase.INTRO
			and game.level_index == BeeRun.Level.MEADOW and game.elapsed == 0, "restart from a paused boss")
	_check(game.lives == BeeRun.LIVES and game.score == 0 and game.streak == 0
			and game.player.level == 1 and game.player.charge == PlayerBee.MAX_CHARGE, "reset player and score")
	_check(game.bosses.is_empty() and game.swarm.get_child_count() == 0 and game.shots.get_child_count() == 0
			and game.defeated.get_child_count() == 0 and not game.music.has_stream_playback(),
			"restart clears the field, defeat animation and music")
	game.set_paused(true)
	_button(JOY_BUTTON_X, true)
	await _frames(2)
	_button(JOY_BUTTON_X, false)
	_check(not paused and game.phase_time < 0.05, "controller restart during a paused intro")


func _check_fullscreen_shortcuts() -> void:
	# Headless runs can verify the inputs and menu state, but have no desktop to resize.
	_check(root.fullscreen_shortcut_enabled, "fullscreen shortcut enabled")
	for key in [KEY_ENTER, KEY_KP_ENTER, KEY_F11]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = true
		if key != KEY_F11:
			_check(not event.is_action_pressed("ui_toggle_fullscreen"), "plain Enter stays separate")
			event.alt_pressed = true
		Input.parse_input_event(event)
		await _frames(2)
		_check(Input.is_action_pressed("ui_toggle_fullscreen"), "keyboard fullscreen shortcut")
		event.pressed = false
		Input.parse_input_event(event)
		await _frames(2)
	_button(JOY_BUTTON_BACK, true)
	await _frames(2)
	_check(Input.is_action_pressed("ui_toggle_fullscreen"), "gamepad fullscreen shortcut")
	_button(JOY_BUTTON_BACK, false)
	await _frames(2)
	_check(game.state == BeeRun.State.TITLE, "toggling fullscreen does not start a run")


func _count_shot(shot: Sting) -> void:
	if shot.hostile:
		enemy_shots += 1


func _check_interpolation() -> void:
	var player := game.player
	var bug := game.spawn(Bug.Kind.SMALL, -5, -2, Vector3.BACK * 3)
	game._shoot(Vector3(5, 0.42, -4), 0.0, 6.3)
	var shot: Sting = game.shots.get_child(-1)
	Input.action_press("move_right")
	await _frames(3)
	# At 480 FPS, eight render frames span one physics tick.
	for i in 8:
		await process_frame
		var lag := (1.0 - Engine.get_physics_interpolation_fraction()) / Engine.physics_ticks_per_second
		_check(player.get_global_transform_interpolated().origin.is_equal_approx(
				player.global_position - Vector3.RIGHT * player.speed * lag), "smooth player movement")
		_check(bug.get_global_transform_interpolated().origin.is_equal_approx(
				bug.global_position - bug.velocity * lag), "smooth enemy movement")
		_check(shot.get_global_transform_interpolated().origin.is_equal_approx(
				shot.global_position - shot.velocity * lag), "smooth projectile movement")
	Input.action_release("move_right")
	await physics_frame
	player.respawn(0)
	await process_frame
	_check(player.get_global_transform_interpolated().origin.is_equal_approx(PlayerBee.START),
			"respawn snaps to the start without crossing the field")
	game._clear_field()


func _check_barrage(index: BeeRun.Level, boss: bool, minimum: int) -> void:
	# Sample 20 seconds with a stationary target, no return fire and no deaths.
	game.rng.seed = 2015
	game.start()
	if index != BeeRun.Level.MEADOW:
		game._open_level(index)
	game._launch()
	if boss and game.phase != BeeRun.Phase.BOSS:
		game._start_boss()
	game.player.grace = 21
	enemy_shots = 0
	await _frames(1200)
	var label: String = game.level.boss if boss else game.level.name
	print("%s: %d enemy shots in 20s" % [label, enemy_shots])
	_check(game.level_index == index and enemy_shots >= minimum, label + ": sustained enemy fire")
	for shot: Sting in game.shots.get_children():
		_check(shot.velocity.length() <= 6.3 * 0.85 + 0.001, label + ": reduced bullet speed")


func _check_theme(name: String, wave_duration := 0.0) -> void:
	var path := "res://audio/%s.ogg" % name
	var track := game.music.stream as AudioStreamOggVorbis
	if not expect_music:
		_check(not ResourceLoader.exists(path) and not game.music.has_stream_playback(),
				"effects-only build excludes " + name)
		return
	_check(game.music.playing and track != null and track.resource_path == path, "playing " + name)
	if track:
		if wave_duration > 0.0:
			_check(not track.loop and absf(track.get_length() - wave_duration) < 0.05,
					name + " fits its wave clock")
		else:
			_check(track.loop and track.get_length() > 0, name + " loops throughout the fight")


func _check_music_pause() -> void:
	var music := game.music
	if not music.playing:
		return
	var playback := music.get_stream_playback()
	game.set_paused(true)
	await _frames(2)
	_check(music.stream_paused, "pause also freezes the soundtrack")
	game.set_paused(false)
	await _frames(2)
	_check(music.playing and music.get_stream_playback() == playback, "resume the same track")


func _check_intro(index: BeeRun.Level) -> void:
	_check(game.level_index == index and game.phase == BeeRun.Phase.INTRO, "next level intro")
	_check(game.hud._one_up == (index != BeeRun.Level.MEADOW), "show 1UP only after a clear")
	_check(not game.music.has_stream_playback(), "leave the intro clear for the level cue")
	_check(game.landscape.current_level == index, "scenery follows level")
	_check(game.shots.get_child_count() == 0 and game.swarm.get_child_count() == 0, "clear the field")
	_check(not game.player.recovering and game.player.charge == PlayerBee.MAX_CHARGE, "fresh shield")
	var clock := game.elapsed
	await _frames(int(BeeRun.INTRO_TIME * 60) + 2)
	_check(game.phase != BeeRun.Phase.INTRO and game.phase_time < 0.1, "new clock after intro")
	_check(not game.hud._one_up, "1UP disappears before combat")
	_check(game.elapsed - clock < 0.1, "intro excluded from run time")
	if index != BeeRun.Level.RIFT:
		_check(game.phase == BeeRun.Phase.WAVE and game.level.duration >= 60.0,
				"each wave lasts at least a minute")
		_check_theme(["clover_meadow", "lily_pond", "amber_hive", "moonlit_grove",
				"crystal_cavern", "briar_hollow"][index], game.level.duration)


func _check_defeat() -> void:
	var lives := game.lives
	_check(game.phase == BeeRun.Phase.CLEAR and game.defeated.get_child_count() > 0,
			"the defeated boss animates before leaving the battlefield")
	var clock := game.elapsed
	Input.action_press("fire")
	await _frames(18)
	_check(game.shots.get_child_count() == 0 and game.swarm.get_child_count() == 0
			and game.elapsed == clock, "no combat or clock advance during the defeat")
	Input.action_release("fire")
	for i in int(BeeRun.DEFEAT_TIME * 60):
		await physics_frame
		if game.phase != BeeRun.Phase.CLEAR or game.state == BeeRun.State.WON:
			break
	_check(game.defeated.get_child_count() == 0, "the animation cleans up the boss model")
	_check(game.lives == lives + 1 and game.hud._one_up, "one life after the boss animation")
	game._complete_level()
	_check(game.lives == lives + 1, "a completed level cannot grant another life")


func _check_guardian(index: BeeRun.Level, kind: Bug.Kind, theme: String) -> void:
	await _check_intro(index)
	var first: Bug = game.swarm.get_child(0)
	if index == BeeRun.Level.CAVERN:
		_check(first.kind == Bug.Kind.SKIMMER and first.velocity.x < 0, "skimmers enter on the right")
		await _frames(94)
		_check(first.volleys == 2 and game.swarm.get_child(3).velocity.x > 0,
				"skimmers fire across the field and switch sides")
	else:
		_check(first.kind == Bug.Kind.SPINNER, "spinners enter the hollow")
		await _frames(100)
		_check(first.volleys == 1 and is_equal_approx(first.position.z, Bug.WEB_Z), "spinner hangs in place")
		await _frames(44)
		_check(first.volleys == 2 and first.position.z > Bug.WEB_Z, "spinner drops after two rings")
	var lives := game.lives
	game.phase_time = game.level.duration - BeeRun.WARNING_TIME
	await _frames(2)
	_check(game._warned and game.bosses.is_empty(), "guardian warning")
	game.phase_time = game.level.duration
	await _frames(86)
	_check(game.lives == lives and game.bosses.size() == 1 and game.bosses[0].kind == kind,
			"enter the boss fight without an early 1UP")
	_check_theme(theme)
	var guardian := game.bosses[0]
	var start := guardian.position
	_check(guardian.touches(start, 0) and guardian.touches(start + Vector3(2.9, 0, -0.9), 0)
			and not guardian.touches(start + Vector3(4.8, 0, 1.3), 0), "guardian hit areas")
	_check(guardian.volleys == 1 and game.shots.get_child_count() == (18 if kind == Bug.Kind.PRISMWING else 32),
			"opening guardian barrage")
	await _frames(42)
	_check(guardian.position.x > start.x + 1 and guardian.volleys >= 2, "guardian patrol and volleys")
	game._damage(guardian, guardian.hp / 2)
	guardian.volleys = 3
	var before := game.shots.get_child_count()
	game._volley(guardian)
	_check(game.shots.get_child_count() == before + (23 if kind == Bug.Kind.PRISMWING else 32),
			"guardian intensifies at half health")
	game._damage(guardian, guardian.hp)
	await _frames(2)
	await _check_defeat()


func _check_campaign() -> void:
	var music := game.music
	var player := game.player
	await _check_intro(BeeRun.Level.MEADOW)
	await _check_music_pause()
	game.score = 4500
	game.lives = 3
	game.streak = 21
	player.level = 2
	player.charge = 0
	player.recovering = true
	player.grace = 2.25
	game.phase_time = game.level.duration
	await _frames(2)
	await _check_intro(BeeRun.Level.POND)
	_check(game.lives == 4 and game.score == 4500 and player.level == 2 and game.streak == 21,
			"level transitions give a life and preserve score, streak and upgrades")
	_check(player.grace > 2.1, "level transitions preserve remaining respawn protection")
	# Keep this stationary player alive so we can count all seven rewards at victory.
	player.grace = 60.0
	_check(game.time_to_boss() == INF, "no boss warning in the pond")
	var first: Bug = game.swarm.get_child(0)
	_check(first.is_beetle() and first.velocity.x < 0, "beetles cross the pond")
	await _frames(96)
	var next: Bug = game.swarm.get_child(4)
	_check(next.is_beetle() and next.velocity.x > 0, "alternate banks")
	game.phase_time = game.level.duration
	await _frames(2)
	await _check_intro(BeeRun.Level.HIVE)
	_check(game.lives == 5, "the second timed wave grants another life")
	_check(game.swarm.get_child_count() == 4, "one open lane in the hive")
	await _frames(77)
	_check(game.swarm.get_child(7).position.x > 8, "next row fills the previous gap")
	game.phase_time = game.level.duration - BeeRun.WARNING_TIME
	await _frames(2)
	_check(game._warned and game.bosses.is_empty(), "ten-second warning")
	_check_theme("amber_hive", game.level.duration)
	game.phase_time = game.level.duration
	await _frames(90)
	_check(game.phase == BeeRun.Phase.BOSS and game.bosses.size() == 1
			and game.bosses[0].kind == Bug.Kind.BOSS, "first Satanbug")
	_check(game.shots.get_child_count() >= 27, "boss fires several rows")
	_check_theme("satanbug")
	await _check_music_pause()
	var satan := game.bosses[0]
	game._damage(satan, satan.hp - 1)
	var volleys := satan.volleys
	game.elapsed = 300
	game.phase_time = 200
	await _frames(120)
	_check(game.level_index == BeeRun.Level.HIVE and game.phase == BeeRun.Phase.BOSS
			and game.bosses == [satan] and is_instance_valid(satan) and satan.hp == 1
			and satan.art.is_visible_in_tree() and satan.volleys > volleys,
			"Satanbug stays on screen and attacks at 1 HP in a long fight")
	var score := game.score
	player._fire()
	for i in 30:
		await physics_frame
		if game.phase != BeeRun.Phase.BOSS:
			break
	await _frames(2)
	_check(game.score == score + Bug.POINTS[Bug.Kind.BOSS] and game.bosses.is_empty(),
			"the killing sting awards Satanbug's points once")
	_check(game.hud._banner == "SATANBUG DEFEATED" and game.hud._banner_time > 0
			and game.hud._effects.any(func(fx): return fx.boss and fx.points == Bug.POINTS[Bug.Kind.BOSS]),
			"show Satanbug's defeat and score burst")
	_check(not music.has_stream_playback(), "defeating Satanbug stops music immediately")
	var model: Node3D = game.defeated.get_child(0)
	await _frames(12)
	var pose := model.transform
	_check(not is_zero_approx(model.rotation.y), "the defeated model spins")
	game.set_paused(true)
	await _frames(8)
	_check(model.transform == pose, "pause freezes the defeat animation")
	game.set_paused(false)
	await _check_defeat()
	await _check_intro(BeeRun.Level.GROVE)
	_check(not game._warned and game.time_to_boss() > game.level.duration - 0.1,
			"full grove wave after a long fight")
	var weaving := false
	await _frames(185)
	for bug: Bug in game.swarm.get_children():
		if bug.kind == Bug.Kind.SMALL and bug.weave != 0 and absf(bug.velocity.x) > 0.1:
			weaving = true
	_check(weaving, "weaving escorts in the grove")
	game.phase_time = game.level.duration - BeeRun.WARNING_TIME
	await _frames(2)
	_check(game._warned and game.bosses.is_empty(), "Luna warning")
	_check_theme("moonlit_grove", game.level.duration)
	game.phase_time = game.level.duration
	await _frames(84)
	_check(game.bosses.size() == 1 and game.bosses[0].kind == Bug.Kind.LUNA, "Luna follows Satanbug")
	_check_theme("queen_luna")
	var luna := game.bosses[0]
	_check(luna.art.get_node("AnimationPlayer").is_playing(), "Luna's wings are animated")
	_check(luna.touches(luna.position, 0) and luna.touches(luna.position + Vector3(2.4, 0, -1), 0)
			and not luna.touches(luna.position + Vector3(4, 0, 1), 0), "Luna body and wing hit areas")
	_check(game.shots.get_child_count() == 32, "one 16-shot ring per wing")
	_check(is_equal_approx(game.shots.get_child(0).velocity.length(), 5.2 * 0.85), "ring speed")
	var start_x := luna.position.x
	await _frames(42)
	_check(luna.position.x > start_x + 1.0 and luna.volleys == 2, "Luna moves across the sky")
	game._damage(luna, 300)
	var before := game.shots.get_child_count()
	await _frames(40)
	_check(game.shots.get_child_count() == before + 39, "Luna adds a seven-shot fan at half health")
	game._damage(luna, 999)
	await _frames(2)
	await _check_defeat()
	await _check_guardian(BeeRun.Level.CAVERN, Bug.Kind.PRISMWING, "prismwing")
	await _check_guardian(BeeRun.Level.HOLLOW, Bug.Kind.WEAVER, "thorn_weaver")
	await _check_intro(BeeRun.Level.RIFT)
	var lives := game.lives
	await _frames(150)
	_check(game.phase == BeeRun.Phase.BOSS and game.bosses.size() == 2, "immediate twin reprise")
	_check_theme("satanbug")
	var twin_track := music.get_stream_playback() if music.playing else null
	for boss in game.bosses:
		_check(boss.kind == Bug.Kind.TWIN and is_equal_approx(boss.boss_scale, 1.75), "giant twins")
		_check(not boss.touches(Vector3(0, 0, 2.9), PlayerBee.SHIELD_RADIUS), "gap between claws")
		_check(boss.touches(boss.position, 0.1), "boss body takes hits")
	game._damage(game.bosses[0], 999)
	await _frames(2)
	_check(game.lives == lives and not game.hud._one_up, "no 1UP from the first twin")
	_check(game.state == BeeRun.State.PLAYING and game.phase == BeeRun.Phase.BOSS
			and game.defeated.get_child_count() == 1 and game.player.is_physics_processing(),
			"the surviving twin fights through the first twin's defeat")
	if expect_music:
		_check(music.playing and music.get_stream_playback() == twin_track, "one theme across both twins")
	else:
		_check(not music.has_stream_playback(), "last twin stays silent without the theme")
	var last := game.bosses[0]
	game.phase_time = 300
	game._complete_level()
	_check(game.state == BeeRun.State.PLAYING and game.bosses == [last]
			and not last.is_queued_for_deletion(), "a level clear cannot remove a living twin")
	last.volleys = 3
	last.burst_row = 0
	before = game.shots.get_child_count()
	game._volley(last)
	_check(game.shots.get_child_count() == before + 25, "remaining twin adds Luna's ring to its sweep")
	game._damage(last, 999)
	await _frames(2)
	_check(game.defeated.get_child_count() == 2, "both twins can fall in quick succession")
	await _check_defeat()
	_check(game.state == BeeRun.State.WON and game.bosses.is_empty() and game.hud._one_up
			and game.lives == 3 + BeeRun.LEVELS.size(), "victory includes the seventh 1UP")
	_check(not music.has_stream_playback(), "victory stops the theme")


func _load_game() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	# Never read or change the player's own graphics preferences.
	scene.get_node("Graphics").config_path = graphics_path
	root.add_child(scene)
	current_scene = scene
	game = scene.get_node("Run")
	game.rng.seed = 2015
	await _frames(4)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	await _load_game()
	await _check_graphics()
	var player := game.player
	var music := game.music
	_check(game.state == BeeRun.State.TITLE and game.elapsed == 0, "title starts safely")
	_check(not music.has_stream_playback(), "no music on the title screen")
	await _check_fullscreen_shortcuts()
	await _type_keys(BUZZ, false)
	_check(not game.debug_lives and game.lives == 5, "debug code needs Shift")
	await _type_keys([KEY_B, KEY_U, KEY_V, KEY_Z, KEY_Z])
	_check(not game.debug_lives, "wrong key cancels debug code")
	await _type_keys([KEY_B, KEY_U, KEY_SHIFT, KEY_Z, KEY_Z])
	_check(not game.debug_lives, "releasing Shift cancels debug code")
	await _type_keys(BUZZ)
	_check(game.debug_lives == OS.is_debug_build() and game.lives == (99 if OS.is_debug_build() else 5)
			and game.state == BeeRun.State.TITLE, "title debug code limited to development builds")
	await _type_keys(BUZZ)
	_check(not game.debug_lives and game.lives == 5, "repeat code to turn off debug lives")
	_button(JOY_BUTTON_A, true)
	await _frames(12)
	_check(game.phase == BeeRun.Phase.INTRO and game.shots.get_child_count() == 0,
			"intro protects the arena even with fire held")
	game.set_paused(true)
	var intro_time := game.phase_time
	await _frames(5)
	_check(game.phase_time == intro_time, "pause freezes the level intro")
	game.set_paused(false)
	await _frames(int(BeeRun.INTRO_TIME * 60) + 45)
	_button(JOY_BUTTON_A, false)
	_check(game.state == BeeRun.State.PLAYING, "gamepad starts play")
	_check(game.score >= 200, "opening volley hits the large beetle")
	_check(game.defeated.get_child_count() == 0 and not game.hud._effects.any(func(fx): return fx.has("tint")),
			"ordinary kills have no extra effects by default")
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
	await _check_interpolation()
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
	_check(not music.has_stream_playback(), "game over stops the wave music")
	Input.action_press("fire")
	await _frames(2)
	Input.action_release("fire")
	_check(game.lives == 5 and game.score == 0 and player.visible and not paused, "retry")

	await _check_campaign()
	await _check_restart()
	await _check_debug_lives()

	game.shots.child_entered_tree.connect(_count_shot)
	# Keep the four returning encounters above 10x their ad984fd shot counts.
	await _check_barrage(BeeRun.Level.HIVE, true, 660)
	await _check_barrage(BeeRun.Level.GROVE, true, 800)
	await _check_barrage(BeeRun.Level.CAVERN, true, 800)
	await _check_barrage(BeeRun.Level.HOLLOW, true, 800)
	await _check_barrage(BeeRun.Level.RIFT, true, 1040)
	game.lives = 1
	player.grace = 0
	game._hit_player()
	_check(game.state == BeeRun.State.LOST and not music.has_stream_playback(), "loss stops the theme")
	await _check_barrage(BeeRun.Level.MEADOW, false, 200)
	await _check_barrage(BeeRun.Level.POND, false, 300)
	await _check_barrage(BeeRun.Level.HIVE, false, 340)
	await _check_barrage(BeeRun.Level.CAVERN, false, 480)
	await _check_barrage(BeeRun.Level.HOLLOW, false, 480)
	await _check_barrage(BeeRun.Level.GROVE, false, 220)
	_check_theme("moonlit_grove", game.level.duration)
	game.set_paused(true)
	print("Gameplay checks: %d errors" % errors)
	game.quit_game(errors)
