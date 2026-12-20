extends Node2D
## All screen artwork uses the same 1280 × 720 frame as the playfield.

const INK := Color("142235")
const HONEY := Color("ffce42")
const CREAM := Color("fff6d9")
const MINT := Color("63eff1")
const RED := Color("ff5268")
const BUTTON := Rect2(463, 482, 354, 64)
const GRAPHICS_BACK := Rect2(675, 620, 200, 42)
const GRAPHICS_RESET := Rect2(405, 620, 245, 42)
const MENU_GAP := 16.0
const CREDITS := "Game by Christopher McFee     •     Creative Director: Michał Pando     •     2015 sprites: Daniel Mallon"

@onready var game: BeeRun = $"../Run"
@onready var camera: Camera3D = $"../Camera3D"
@onready var graphics = $"../Graphics"

var graphics_open := false
var _selection := 0
var _font := FontVariation.new()
var _display := FontVariation.new()
var _effects: Array[Dictionary] = []
var _banner := ""
var _banner_time := 0.0
var _one_up := false
var _pad := false


func _ready() -> void:
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 0.55
	_font.spacing_glyph = 1
	_display.base_font = ThemeDB.fallback_font
	_display.variation_embolden = 1.5
	_display.variation_transform = Transform2D(Vector2(1, 0.13), Vector2.DOWN, Vector2.ZERO)
	_pad = not Input.get_connected_joypads().is_empty()
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.x <= 0 or view.y <= 0:
		return
	scale = Vector2.ONE * minf(view.x / 1280.0, view.y / 720.0)
	position = view * 0.5 - Vector2(640, 360) * scale


func _menu_buttons() -> Dictionary[StringName, Rect2]:
	# Center the same row for drawing and hit testing, including in the embedded editor.
	var buttons: Dictionary[StringName, Rect2] = {}
	if game.state == BeeRun.State.PAUSED:
		buttons[&"restart"] = Rect2(0, 567, 174, 40)
	buttons[&"graphics"] = Rect2(0, 567, 205, 40)
	if get_window().fullscreen_shortcut_enabled:
		buttons[&"fullscreen"] = Rect2(0, 567, 270, 40)
	buttons[&"quit"] = Rect2(0, 567, 174, 40)
	var width := MENU_GAP * (buttons.size() - 1)
	for rect: Rect2 in buttons.values():
		width += rect.size.x
	var x := (1280.0 - width) * 0.5
	for action in buttons:
		buttons[action].position.x = x
		x += buttons[action].size.x + MENU_GAP
	return buttons


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		_pad = true
	elif event is InputEventKey:
		_pad = false
	if game.state == BeeRun.State.PLAYING:
		return

	if event.is_action_pressed("graphics"):
		_set_graphics_open(not graphics_open)
		return
	if graphics_open:
		get_viewport().set_input_as_handled()
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_click_graphics(to_local(event.position))
		return

	var clicked := &""
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point := to_local(event.position)
		if BUTTON.has_point(point):
			if game.state == BeeRun.State.PAUSED:
				game.set_paused(false)
			else:
				game.start()
			return
		var buttons := _menu_buttons()
		for action in buttons:
			if buttons[action].has_point(point):
				clicked = action
				break
	if clicked == &"graphics":
		_set_graphics_open(true)
	elif clicked == &"fullscreen":
		InputSetup.toggle_fullscreen()
	elif clicked == &"quit" or event.is_action_pressed("quit"):
		game.quit_game()
	elif game.state != BeeRun.State.TITLE and (clicked == &"restart" or event.is_action_pressed("restart")):
		game.start()


func _set_graphics_open(value: bool) -> void:
	graphics_open = value
	_selection = 0


func _graphics_row(index: int) -> Rect2:
	return Rect2(320, 320 + 58 * index, 640, 49)


func _click_graphics(point: Vector2) -> void:
	if GRAPHICS_BACK.has_point(point):
		_set_graphics_open(false)
	elif GRAPHICS_RESET.has_point(point):
		graphics.reset()
	else:
		for i in graphics.OPTIONS.size():
			if _graphics_row(i).has_point(point):
				_selection = i
				graphics.toggle(graphics.OPTIONS.keys()[i])
				return


func graphics_input() -> void:
	var options: Array = graphics.OPTIONS.keys()
	if Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("ui_cancel"):
		_set_graphics_open(false)
	elif Input.is_action_just_pressed("restart"):
		graphics.reset()
	elif Input.is_action_just_pressed("move_up"):
		_selection = wrapi(_selection - 1, 0, options.size())
	elif Input.is_action_just_pressed("move_down"):
		_selection = wrapi(_selection + 1, 0, options.size())
	elif Input.is_action_just_pressed("fire") or Input.is_action_just_pressed("ui_accept", true):
		graphics.toggle(options[_selection])


func clear() -> void:
	_one_up = false
	_banner_time = 0
	_effects.clear()


func show_one_up() -> void:
	_one_up = true


func announce(message: String) -> void:
	_banner = message
	_banner_time = 1.45


func defeat(world: Vector3, points: int, bug: Bug) -> void:
	var boss := bug.is_boss()
	if graphics.enabled.explosions:
		var tint := HONEY
		match bug.kind:
			Bug.Kind.SMALL, Bug.Kind.LARGE: tint = Color("5acaff")
			Bug.Kind.LUNA, Bug.Kind.SKIMMER, Bug.Kind.PRISMWING: tint = MINT
			Bug.Kind.SPINNER, Bug.Kind.WEAVER: tint = Color("ff79b5")
			Bug.Kind.RED, Bug.Kind.BOSS, Bug.Kind.TWIN: tint = Color("ff6833")
		var radius := 75.0 if bug.kind == Bug.Kind.LARGE else 51.0
		if boss:
			radius = 205.0 if bug.kind == Bug.Kind.TWIN else 153.0
		# Every kill gets a blast, even when nearby score labels merge.
		_effects.append({ "pos": to_local(camera.unproject_position(world)), "age": 0.0,
				"duration": BeeRun.DEFEAT_TIME if boss else 0.46, "tint": tint, "radius": radius,
				"boss": boss, "points": 0 })
	burst(world, points, boss)


func burst(world: Vector3, points: int, boss := false) -> void:
	var center := to_local(camera.unproject_position(world))
	if points > 0 and not boss:
		for effect in _effects:
			if effect.points > 0 and not effect.boss and effect.age < 0.24 and center.distance_to(effect.pos) < 64:
				effect.points += points
				effect.age = 0.0
				return
	var duration := BeeRun.DEFEAT_TIME if boss else (0.18 if points == 0 else 0.58)
	_effects.append({ "pos": center, "points": points, "age": 0.0, "duration": duration, "boss": boss })


func _process(delta: float) -> void:
	if game.state == BeeRun.State.PLAYING:
		_banner_time -= delta
		for i in range(_effects.size() - 1, -1, -1):
			_effects[i].age += delta
			if _effects[i].age >= _effects[i].duration:
				_effects.remove_at(i)
	queue_redraw()


func _text(value: String, x: float, y: float, size: int, color: Color, outline := 0) -> void:
	var point := Vector2(x - 620, y)
	if outline > 0:
		draw_string_outline(_font, point, value, HORIZONTAL_ALIGNMENT_CENTER, 1240, size, outline, INK)
	draw_string(_font, point, value, HORIZONTAL_ALIGNMENT_CENTER, 1240, size, color)


func _title(value: String, y: float, size: int, tint := HONEY) -> void:
	var point := Vector2(0, y)
	var shadow := Color("c96523") if tint == HONEY else tint.darkened(0.48)
	for layer in [12, 6, 0]:
		var pos := point + Vector2(0, layer)
		draw_string_outline(_display, pos, value, HORIZONTAL_ALIGNMENT_CENTER, 1280, size, 16, INK)
		draw_string(_display, pos, value, HORIZONTAL_ALIGNMENT_CENTER, 1280, size, tint if layer == 0 else shadow)


func _panel(rect: Rect2, color: Color, bevel: float) -> void:
	var p := rect.position
	var d := rect.size
	draw_colored_polygon(PackedVector2Array([
		p + Vector2(bevel, 0), p + Vector2(d.x - bevel, 0), p + Vector2(d.x, d.y * 0.5),
		p + Vector2(d.x - bevel, d.y), p + Vector2(bevel, d.y), p + Vector2(0, d.y * 0.5)
	]), color)


func _menu_button(rect: Rect2, label: String, shortcut: String, border := MINT) -> void:
	var hover := rect.has_point(get_local_mouse_position())
	_panel(rect.grow(2), HONEY if hover else border, 16)
	_panel(rect, Color("29435b") if hover else INK, 15)
	var center := rect.get_center()
	var inset := 49.0 if shortcut.length() > 1 else 36.0
	_text(label, center.x - inset * 0.65, center.y + 6, 16, CREAM)
	_text(shortcut, rect.end.x - inset, center.y + 6, 16, HONEY)


func _prompt(value: String) -> void:
	if game.debug_lives:
		var status := "NEXT RUN: %d LIVES" % BeeRun.DEBUG_LIVES
		if game.state == BeeRun.State.PAUSED:
			status = "LIVES ×%d" % game.lives
		_text("DEBUG   •   " + status, 640, 453, 18, MINT, 5)
	_panel(BUTTON.grow(6), INK, 26)
	_panel(BUTTON, Color("ffe283") if BUTTON.has_point(get_local_mouse_position()) else HONEY, 23)
	_text(value, 640, 523, 23, INK)
	var buttons := _menu_buttons()
	if buttons.has(&"restart"):
		_menu_button(buttons.restart, "RESTART", "X" if _pad else "R")
	_menu_button(buttons.graphics, "GRAPHICS", "RB" if _pad else "G")
	if buttons.has(&"fullscreen"):
		var fullscreen := get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
		_menu_button(buttons.fullscreen, "EXIT FULLSCREEN" if fullscreen else "FULLSCREEN", "BACK" if _pad else "F11")
	_menu_button(buttons.quit, "QUIT", "Y" if _pad else "Q", RED)
	var hints := "WASD / ARROWS   Move      SPACE   Fire      SHIFT   Shield      ESC   Pause"
	if _pad:
		hints = "STICK / D-PAD   Move      A   Fire      B   Shield      START   Pause"
	_text(hints, 640, 649, 18, CREAM, 5)
	if game.state in [BeeRun.State.TITLE, BeeRun.State.WON]:
		_text(CREDITS, 640, 694, 15, CREAM, 4)


func _draw_graphics() -> void:
	if game.state != BeeRun.State.TITLE:
		draw_rect(Rect2(0, 0, 1280, 720), Color("08132670"))
	_title("GRAPHICS", 293, 36)
	var i := 0
	for option in graphics.OPTIONS:
		var row := _graphics_row(i)
		var active: bool = graphics.enabled[option]
		var selected := i == _selection
		var hover := row.has_point(get_local_mouse_position())
		_panel(row.grow(3), HONEY if selected else (MINT if hover else Color("375779")), 23)
		_panel(row, Color("24405a") if selected or hover else INK, 21)
		var text: Array = graphics.OPTIONS[option]
		draw_string(_font, row.position + Vector2(39, 21), text[0].to_upper(),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 18, CREAM)
		draw_string(_font, row.position + Vector2(39, 40), text[1],
				HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("bdd5e7"))
		var chip := Rect2(row.position + Vector2(506, 8), Vector2(100, 33))
		_panel(chip, MINT if active else Color("415774"), 12)
		var center := chip.get_center()
		var ink := INK if active else CREAM
		draw_circle(center + Vector2(28 if active else -28, 0), 8, ink, true, -1, true)
		_text("ON" if active else "OFF", center.x + (-11 if active else 11), center.y + 6, 16, ink)
		i += 1
	_menu_button(GRAPHICS_RESET, "RESET TO OFF", "X" if _pad else "R")
	_menu_button(GRAPHICS_BACK, "BACK", "B" if _pad else "ESC")
	var hint := "D-PAD   Select      A   Toggle" if _pad else "UP / DOWN   Select      SPACE   Toggle"
	if graphics.save_error:
		_text("Could not save settings. Changes apply for this session only.", 640, 696, 17, HONEY, 5)
	else:
		_text(hint + "      •      Changes save automatically", 640, 696, 17, CREAM, 5)


func _draw() -> void:
	# Mask the area outside the playfield at non-widescreen aspect ratios.
	var pad := position / scale
	if pad.x > 0.01:
		draw_rect(Rect2(-pad.x, 0, pad.x, 720), INK)
		draw_rect(Rect2(1280, 0, pad.x, 720), INK)
	if pad.y > 0.01:
		draw_rect(Rect2(0, -pad.y, 1280, pad.y), INK)
		draw_rect(Rect2(0, 720, 1280, pad.y), INK)
	if graphics_open:
		_draw_graphics()
		return
	if game.state == BeeRun.State.TITLE:
		_title("BEEAUTIFUL", 395, 108)
		_prompt("PRESS A TO FLY" if _pad else "PRESS SPACE TO FLY")
		return
	_draw_effects()
	_draw_status()
	if game.state == BeeRun.State.PLAYING:
		if game.phase == BeeRun.Phase.INTRO:
			_draw_intro()
	else:
		draw_rect(Rect2(-1280, -720, 3840, 2160), Color(0.03, 0.065, 0.13, 0.72))
		var button := "A" if _pad else "SPACE"
		if game.state == BeeRun.State.PAUSED:
			_title("PAUSED", 301, 90)
			_prompt("START TO RESUME" if _pad else "ESC TO RESUME")
		else:
			var win := game.state == BeeRun.State.WON
			_title("VICTORY!" if win else "GAME OVER", 283, 87)
			if win:
				_draw_one_up(151)
				_text("KRAMER HUGS YOU DEARLY!", 640, 361, 26, CREAM)
			else:
				_text("LEVEL %02d   /   %s" % [game.level_index + 1, game.level.name], 640, 361, 24, CREAM)
			_text("SCORE   %06d" % game.score, 640, 417, 32, HONEY)
			_prompt("%s TO RESTART" % button)


func _draw_intro() -> void:
	var tint: Color = game.level.color
	var index := game.level_index
	var count := BeeRun.LEVELS.size()
	var offset := 40.0 * (1.0 - minf(game.phase_time / 0.25, 1.0)) ** 2
	var y := 195.0 - offset
	draw_rect(Rect2(0, 58, 1280, 662), Color("101e2f40"))
	_draw_one_up(108)
	# Link the locations like cells in a honeycomb.
	var x := 640.0 - 32.0 * (count - 1)
	draw_line(Vector2(x, y), Vector2(1280 - x, y), INK, 6)
	for i in count:
		var cell := Rect2(x + i * 64 - 17, y - 15, 34, 30)
		_panel(cell.grow(5 if i == index else 2), CREAM if i == index else INK, 10)
		_panel(cell, BeeRun.LEVELS[i].color if i <= index else INK, 8)
		_text(str(i + 1), cell.get_center().x, y + 6, 16, INK if i <= index else CREAM)
	var label := "LEVEL %02d" % (index + 1) if index < count - 1 else "FINAL LEVEL"
	_text(label, 640, 270 - offset, 23, CREAM, 7)
	_title(game.level.name, 367 - offset, 78, tint)
	_panel(Rect2(328, 419 - offset, 624, 49), INK, 22)
	_text(game.level.hint, 640, 451 - offset, 20, CREAM)


func _draw_one_up(y: float) -> void:
	if not _one_up:
		return
	var badge := Rect2(505, y - 24, 270, 48)
	_panel(badge.grow(3), HONEY, 20)
	_panel(badge, INK, 18)
	_heart(549, true, y)
	_text("1UP", 601, y + 9, 26, HONEY)
	_text("%d LIVES" % game.lives, 699, y + 7, 20, CREAM)


func _heart(x: float, full: bool, y := 28.0) -> void:
	var center := Vector2(x, y)
	var color := RED if full else Color("3c4b60")
	draw_circle(center + Vector2(-5, -4), 6.5, color, true, -1, true)
	draw_circle(center + Vector2(5, -4), 6.5, color, true, -1, true)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-11, -1), center + Vector2(11, -1), center + Vector2(0, 11)
	]), color)


func _draw_status() -> void:
	draw_rect(Rect2(0, 0, 1280, 56), Color("101e2ff2"))
	draw_rect(Rect2(0, 56, 1280, 2), Color("ffffff38"))
	_text("SCORE", 58, 34, 15, HONEY)
	_text("%06d" % game.score, 166, 38, 26, CREAM)
	if game.debug_lives or game.lives > BeeRun.LIVES:
		_heart(296, game.lives > 0)
		_text("×%d" % game.lives, 350, 38, 26, CREAM)
	else:
		for i in BeeRun.LIVES:
			_heart(268 + 31 * i, i < game.lives)
	if game.time_to_boss() <= BeeRun.WARNING_TIME:
		_panel(Rect2(453, 8, 374, 39), Color("9d2039"), 16)
		_text("%s  IN  %02d" % [game.level.boss, ceili(game.time_to_boss())], 640, 35, 19, CREAM)
	else:
		var label := "%02d   /   %s" % [game.level_index + 1, game.level.name]
		if game.phase == BeeRun.Phase.BOSS:
			label = game.level.boss
		elif game.phase == BeeRun.Phase.INTRO and game.level_index > 0:
			var previous: String = BeeRun.LEVELS[game.level_index - 1].boss
			label = "LEVEL %02d CLEAR" % game.level_index if previous.is_empty() else previous + " DEFEATED"
		_text(label, 583, 35, 18, game.level.color)
		_text("%02d:%02d" % [floori(game.elapsed / 60.0), int(game.elapsed) % 60], 775, 35, 19, CREAM)
	if game.phase == BeeRun.Phase.WAVE:
		draw_rect(Rect2(0, 55, 1280 * game.phase_time / game.level.duration, 3), game.level.color)
	var player := game.player
	_text("STING  ×%d" % player.level, 924, 28, 17, HONEY)
	var kills := game.streak % PlayerBee.KILLS_PER_LEVEL
	var progress := 1.0 if player.level == PlayerBee.MAX_LEVEL else float(kills) / PlayerBee.KILLS_PER_LEVEL
	draw_rect(Rect2(868, 37, 112, 5), Color("485167"))
	draw_rect(Rect2(868, 37, 112 * progress, 5), HONEY)
	var charge := player.charge / PlayerBee.MAX_CHARGE
	_text("RECHARGE" if player.recovering else "SHIELD", 1056, 34, 15, MINT)
	for i in 10:
		var rect := Rect2(1116 + i * 14, 19, 11, 18)
		draw_rect(rect, Color("354961"))
		rect.size.x *= clampf(charge * 10 - i, 0, 1)
		draw_rect(rect, Color("44869b") if player.recovering else MINT)
	for boss in game.bosses:
		var center := 640.0 + boss.lane * 326.0
		var max_hp: int = Bug.HEALTH[boss.kind]
		var tint := MINT if boss.kind in [Bug.Kind.LUNA, Bug.Kind.PRISMWING] else RED
		draw_rect(Rect2(center - 211, 53, 422, 26), INK)
		draw_rect(Rect2(center - 208, 56, 416.0 * boss.hp / max_hp, 20), tint)
		_text("%d / %d HP" % [boss.hp, max_hp], center, 72, 15, CREAM, 4)
	if _banner_time > 0:
		_text(_banner, 640, 134, 28, HONEY, 8)


func _draw_effects() -> void:
	for effect in _effects:
		var t: float = effect.age / effect.duration
		var p: Vector2 = effect.pos
		if effect.has("tint"):
			if graphics.enabled.explosions:
				_draw_explosion(p, t, effect.tint, effect.radius, effect.boss)
			continue
		if effect.boss:
			_draw_boss_burst(p, t, effect.points)
			continue
		var tint := HONEY if effect.points > 0 else (RED if effect.points < 0 else CREAM)
		var radius := 16.0 if effect.points == 0 else 57.0
		tint.a = 1.0 - t
		for i in 8:
			var dir := Vector2.RIGHT.rotated(i * TAU / 8 + 0.24)
			draw_line(p + dir * radius * t, p + dir * radius * (t + 0.26), tint, 3, true)
		if effect.points > 0:
			_text("+%d" % effect.points, p.x, p.y - t * 48, 19, HONEY, 5)


func _draw_explosion(p: Vector2, t: float, tint: Color, radius: float, boss: bool) -> void:
	# Stagger the outer blasts while the boss spins, then detonate at the center.
	if boss:
		for i in 6:
			var age := (t - i * 0.076) * 3.2
			if age >= 0 and age < 1:
				var offset := Vector2.RIGHT.rotated(i * 2.4) * radius * 0.65
				_draw_blast(p + offset, age, tint, radius * 0.36)
		t = (t - 0.44) / 0.56
		if t < 0:
			return
	_draw_blast(p, t, tint, radius)
	# Tumbling diamonds stay visually distinct from the round red projectiles.
	var length := (1.0 - t) * (16 if boss else 8)
	if length < 0.8:
		return # Subpixel shards can collapse into a degenerate polygon.
	for i in (18 if boss else 8):
		var dir := Vector2.RIGHT.rotated(i * 2.4)
		var reach := radius * (0.72 + 0.095 * (i % 5)) * (1.0 - (1.0 - t) ** 3)
		var center := p + dir * reach + Vector2.DOWN * radius * t * t * 0.48
		var tip := dir.rotated(t * (i % 3 + 1) * 3.0) * length
		var side := tip.orthogonal() * 0.45
		draw_colored_polygon(PackedVector2Array([center + tip, center + side, center - tip, center - side]),
				tint if i % 3 else CREAM)


func _draw_blast(p: Vector2, t: float, tint: Color, radius: float) -> void:
	var fade := 1.0 - t
	var r := radius * (1.0 - fade * fade)
	draw_arc(p, r, 0, TAU, 40, Color(tint, fade), 1.0 + 5.0 * fade, true)
	for i in 6:
		var center := p + Vector2.RIGHT.rotated(i * TAU / 6) * r * 0.45
		draw_circle(center, radius * 0.26 * fade, Color(tint, fade * 0.72))
	if t < 0.52:
		draw_circle(p, radius * 0.34 * (1.0 - t / 0.52), CREAM)


func _draw_boss_burst(p: Vector2, t: float, points: int) -> void:
	# Sparks fly off as the model spins; the ring expands as it collapses.
	for i in 16:
		var dir := Vector2.RIGHT.rotated(i * TAU / 16 + 0.35 * t)
		var reach := 162.0 if i % 2 else 108.0
		var spark := HONEY if i % 2 else CREAM
		spark.a = 1.0 - t
		draw_line(p + dir * reach * t, p + dir * reach * (t + 0.19), spark, 5, true)
	if t >= 0.45:
		var blast := (t - 0.45) / 0.55
		draw_arc(p, 12 + 125 * blast, 0, TAU, 64, Color(HONEY, 1 - blast), 9, true)
		_text("+%d" % points, p.x, p.y + 15 - 42 * blast, 32, HONEY, 7)
