extends Node3D
## Repeat three copies of one strip of scenery beneath the flight plane.

signal level_changed(index: int)

const PERIOD := 28.0
const FROST := Color("9aeeff")
const GREENS := [Color("14685d"), Color("298665"), Color("47985c"), Color("6aa85e")]
const PETALS := [Color("ffdda0"), Color("f07971"), Color("eadff9"), Color("ffc851")]

var _rng := RandomNumberGenerator.new()
var _poses: Array[Transform3D] = []
var _colors: Array[Color] = []
var _ground := ShaderMaterial.new()
var _scroll := 0.0
var _speed := 1.8
var current_level := -1


func _ready() -> void:
	_ground.shader = preload("res://shaders/landscape.gdshader")
	$"../Ground".material_override = _ground
	for i in [-2, -1, 0]:
		var bed := MultiMeshInstance3D.new()
		bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bed.position.z = i * PERIOD
		add_child(bed)
	show_level(BeeRun.Level.MEADOW)


func show_level(index: int) -> void:
	if current_level == index:
		return
	current_level = index
	_rng.seed = 2015 + index
	_ground.set_shader_parameter(&"zone", index)
	_speed = [1.8, 2.35, 1.65, 1.4, 2.45, 1.75, 2.7][index]
	match index:
		BeeRun.Level.MEADOW: _meadow()
		BeeRun.Level.POND: _pond()
		BeeRun.Level.HIVE: _hive()
		BeeRun.Level.GROVE: _grove()
		BeeRun.Level.CAVERN: _cavern()
		BeeRun.Level.HOLLOW: _hollow()
		BeeRun.Level.RIFT: _rift()
	_build_strip()
	level_changed.emit(index)


func _meadow() -> void:
	for side in [-1, 1]:
		for i in 76:
			var x := _rng.randf_range(9.8, 15.8) + sin(i * 0.21)
			var origin := Vector3(side * x, -1.82, PERIOD * i / 76.0)
			var angle := _rng.randf_range(0, TAU)
			for j in 3:
				var r := _rng.randf_range(0.52, 1.52)
				var leaf := origin + Vector3.BACK.rotated(Vector3.UP, angle) * r * 0.6
				_oval(leaf, Vector3(0.45, 0.18, 1) * r, angle, GREENS[_rng.randi_range(0, 3)])
				angle += 2.09
			if i % 4 == 0:
				var bloom := _rng.randf_range(0.36, 0.99)
				_flower(origin + Vector3.UP * 0.43, bloom, PETALS[_rng.randi_range(0, 3)])
	for i in 125:
		var pos := Vector3(_rng.randf_range(-11, 11), -1.97, _rng.randf_range(0, PERIOD))
		var r := _rng.randf_range(0.12, 0.46)
		_oval(pos, Vector3(0.42, 0.16, 1) * r, _rng.randf_range(-1, 1), Color("257164"))
		if i % 4 == 0:
			_oval(pos + Vector3.UP * 0.085, Vector3.ONE * 0.041, 0, Color("e1cb6c"))


func _pond() -> void:
	for side in [-1, 1]:
		for i in 19:
			var pad := Vector3(side * _rng.randf_range(9.8, 12.8), -1.87, PERIOD * i / 19)
			var r := _rng.randf_range(0.62, 1.42)
			_oval(pad, Vector3(r, 0.075, r * 0.92), 0, Color("166b62"))
			_oval(pad + Vector3.UP * 0.06, Vector3(r * 0.91, 0.06, r * 0.84), 0, Color("53b57e"))
			if i % 3 == 0:
				_flower(pad + Vector3.UP * 0.23, r * 0.74, Color("ed7cbb"))
				_flower(pad + Vector3.UP * 0.33, r * 0.48, Color("ffdfee"))
			else:
				for j in 3:
					var reed := pad + Vector3(side * 0.83, 0.12, j * 0.21)
					_oval(reed, Vector3(0.11, 0.09, 1.05), side * (j * 0.46 + 0.3), Color("2f937d"))
	for i in 86:
		var pos := Vector3(_rng.randf_range(-11, 11), -1.94, _rng.randf_range(0, PERIOD))
		_oval(pos, Vector3(_rng.randf_range(0.13, 0.63), 0.025, 0.04), 0, Color("3b99ae"))


func _hive() -> void:
	# Raised hexagons with recessed amber centers along the hive walls.
	for side in [-1, 1]:
		for i in 20:
			for j in 3:
				if j == 0 and i % 6 < 3:
					continue
				var x := 9.9 + (j + 0.5 * (i % 2)) * 1.63
				var pos := Vector3(side * x, -1.85 + j * 0.16, PERIOD * i / 20)
				var height := _rng.randf_range(0.15, 0.35)
				_oval(pos, Vector3(0.91, height, 0.91), 0, Color("de8428"))
				pos.y += height
				_oval(pos, Vector3(0.86, 0.04, 0.86), 0, Color("ffcb63"))
				_oval(pos, Vector3(0.72, 0.055, 0.72), 0, Color("6a3235"))
				if _rng.randf() < 0.68:
					_oval(pos, Vector3(0.62, 0.072, 0.62), 0, Color("fa901a"))


func _grove() -> void:
	for side in [-1, 1]:
		for i in 42:
			var root := Vector3(side * _rng.randf_range(10.1, 13.3), -1.83, PERIOD * i / 42)
			for j in 4:
				var angle: float = (0.64 + j * 0.53) * side
				var pos := root + Vector3.BACK.rotated(Vector3.UP, angle) * 0.64
				_oval(pos, Vector3(0.39, 0.18, 1.02), angle, Color("52428a"))
			if i % 3 == 0:
				var r := _rng.randf_range(0.49, 1.04)
				var cap := root + Vector3.UP * 0.8 * r
				var tint := Color("9754da") if i % 2 else Color("329bae")
				_oval(root, Vector3(0.26, 0.75, 0.26) * r, 0, Color("d3adff"))
				_oval(cap, Vector3(1.01, 0.24, 1.01) * r, 0, Color("92efff"))
				_oval(cap + Vector3.UP * 0.17 * r, Vector3(1, 0.54, 1) * r, 0, tint)
				for j in 5:
					var spot := Vector3.BACK.rotated(Vector3.UP, j * TAU / 5) * 0.58
					_oval(cap + (spot + Vector3.UP * 0.59) * r, Vector3.ONE * 0.113 * r, 0, FROST)
	for i in 100:
		var pos := Vector3(_rng.randf_range(-12, 12), -1.92, _rng.randf_range(0, PERIOD))
		_oval(pos, Vector3.ONE * _rng.randf_range(0.018, 0.052), 0, FROST)


func _cavern() -> void:
	# Fans of leaning crystals, each with a smaller, brighter tip.
	var colors := [Color("46dbf0"), Color("6a89fa"), Color("39c4b3"), Color("926cce")]
	for side in [-1, 1]:
		for i in 17:
			var root := Vector3(side * _rng.randf_range(10.5, 12.5), -2, PERIOD * i / 17)
			for j in 5:
				var axis := Vector3.BACK.rotated(Vector3.UP, j * TAU / 5)
				var tilt := _rng.randf_range(0.28, 1.05)
				var height := _rng.randf_range(0.8, 2.45)
				var w := _rng.randf_range(0.22, 0.54)
				var basis := Basis(axis, tilt).scaled_local(Vector3(w * 2, height, w * 2))
				var color: Color = colors[_rng.randi_range(0, colors.size() - 1)]
				_poses.append(Transform3D(basis, root + basis.y * 0.5))
				_colors.append(color.srgb_to_linear())
				_poses.append(Transform3D(basis.scaled_local(Vector3(0.62, 0.6, 0.62)), root + basis.y * 0.72))
				_colors.append(color.lerp(FROST, 0.48))


func _hollow() -> void:
	for side in [-1, 1]:
		for i in 72:
			var z := PERIOD * i / 72
			var turn := z * TAU * 3 / PERIOD
			var root := Vector3(side * (11.5 + sin(turn)), -1.74, z)
			_oval(root, Vector3(0.56, 0.45, 1.12), side * cos(turn) * 0.54, Color("482239"))
			if i % 3 == 0:
				for j in [-1, 1]:
					var pos := root + Vector3(j * 0.67, 0.26, 0.26)
					_oval(pos, Vector3(0.33, 0.13, 0.86), j * 0.92, Color("55804b"))
					_oval(pos + Vector3.UP * 0.09, Vector3(0.05, 0.08, 0.8), j * 0.92, Color("a3bc54"))
			if i % 8 == 0:
				_flower(root + Vector3.UP * 0.57, 0.92, Color("cc2862"))
				_flower(root + Vector3.UP * 0.68, 0.61, Color("ff8399"))
			elif i % 2 == 0:
				_oval(root + Vector3.UP * 0.45, Vector3(0.17, 0.33, 0.21), 0, Color("ecaf85"))


func _rift() -> void:
	for side in [-1, 1]:
		for i in 75:
			var pos := Vector3(side * _rng.randf_range(9.8, 13.6), -1.91, PERIOD * i / 75)
			var rock := Vector3(_rng.randf_range(0.41, 1.23), _rng.randf_range(0.36, 1.2), 1.14)
			var angle := _rng.randf_range(-1.4, 1.4)
			_oval(pos, rock, angle, Color("dc5926"))
			_oval(pos + Vector3.UP * 0.21, rock * 0.95, angle, Color("3c2743"))
	for i in 80:
		var pos := Vector3(_rng.randf_range(-12, 12), -1.91, _rng.randf_range(0, PERIOD))
		_oval(pos, Vector3(0.035, 0.04, 0.16), 0.42, Color("c47833"))


func _build_strip() -> void:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.86
	var shape: PrimitiveMesh
	if current_level in [BeeRun.Level.HIVE, BeeRun.Level.CAVERN]:
		var hex := CylinderMesh.new()
		hex.radial_segments = 6
		hex.rings = 0
		hex.height = 1
		if current_level == BeeRun.Level.CAVERN:
			hex.top_radius = 0
		shape = hex
	else:
		var sphere := SphereMesh.new()
		sphere.radial_segments = 8
		sphere.rings = 3
		shape = sphere
	shape.material = material
	var strip := MultiMesh.new()
	strip.transform_format = MultiMesh.TRANSFORM_3D
	strip.use_colors = true
	strip.mesh = shape
	strip.instance_count = _poses.size()
	for i in _poses.size():
		strip.set_instance_transform(i, _poses[i])
		strip.set_instance_color(i, _colors[i])
	_poses.clear()
	_colors.clear()
	for bed: MultiMeshInstance3D in get_children():
		bed.multimesh = strip


func _oval(pos: Vector3, radii: Vector3, angle: float, color: Color) -> void:
	var axes := Basis.IDENTITY.scaled(radii * 2).rotated(Vector3.UP, angle)
	_poses.append(Transform3D(axes, pos))
	_colors.append(color.srgb_to_linear().lerp(color, 0.28))


func _flower(pos: Vector3, size: float, color: Color) -> void:
	var tilt := _rng.randf_range(0, TAU)
	for i in 9:
		var angle := tilt + TAU * i / 9
		var petal := pos + Vector3.BACK.rotated(Vector3.UP, angle) * size * 0.57
		_oval(petal, Vector3(0.22, 0.115, 0.51) * size, angle, color)
	_oval(pos + Vector3.UP * 0.12 * size, Vector3(0.39, 0.25, 0.39) * size, 0, Color("f49a29"))


func _process(delta: float) -> void:
	_scroll += _speed * delta
	position.z = fmod(_scroll, PERIOD)
	_ground.set_shader_parameter(&"scroll", _scroll)
