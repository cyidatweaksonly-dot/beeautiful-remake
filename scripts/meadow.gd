extends Node3D
## Repeat one seeded bed of leaves and flowers beneath the flight plane.

const PERIOD := 28.0
const GREENS := [Color("14685d"), Color("298665"), Color("47985c"), Color("6aa85e")]
const PETALS := [Color("ffdda0"), Color("f07971"), Color("eadff9"), Color("ffc851")]

var _rng := RandomNumberGenerator.new()
var _poses: Array[Transform3D] = []
var _colors: Array[Color] = []
var _ground := ShaderMaterial.new()
var _scroll := 0.0


func _ready() -> void:
	_ground.shader = preload("res://shaders/meadow.gdshader")
	$"../Ground".material_override = _ground
	_rng.seed = 2015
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

	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.86
	var shape := SphereMesh.new()
	shape.radial_segments = 8
	shape.rings = 3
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
	for i in [-2, -1, 0]:
		var bed := MultiMeshInstance3D.new()
		bed.multimesh = strip
		bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bed.position.z = i * PERIOD
		add_child(bed)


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
	_scroll += 1.8 * delta
	position.z = fmod(_scroll, PERIOD)
	_ground.set_shader_parameter(&"scroll", _scroll)
