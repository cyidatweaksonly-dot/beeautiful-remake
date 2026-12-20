extends Node
## Optional effects are local to the arena. Only an explicit saved true enables one.

const OPTIONS := {
	&"ray_tracing": ["Ray-traced shadows", "Soft shadows beneath flying insects"],
	&"lighting": ["Stage lighting", "Colored light from the scenery and shield"],
	&"occlusion": ["Ambient occlusion", "Shading along the edges of bugs and scenery"],
	&"bloom": ["Bloom", "A soft glow around bright colors"],
	&"explosions": ["Enemy explosions", "Tumbling bugs, flying shards and boss shockwaves"],
}
const LIGHT_COLORS := [
	Color("ffe37d"), Color("6cdfff"), Color("ff9a34"), Color("a687ff"),
	Color("42ffe5"), Color("ff72aa"), Color("ff502b")
]

@onready var _environment: Environment = $"../Camera3D".environment
@onready var _landscape = $"../Landscape"
@onready var _swarm: Node3D = $"../Swarm"

var config_path := "user://graphics.cfg"
var enabled: Dictionary[StringName, bool] = {}
var save_error := false
var _shadow_mesh: QuadMesh
var _lights: Array[OmniLight3D] = []


func _ready() -> void:
	var config := ConfigFile.new()
	var loaded := config.load(config_path) == OK
	for option in OPTIONS:
		var value: Variant = config.get_value("graphics", option, false) if loaded else false
		enabled[option] = false
		if value is bool and value:
			_set_effect(option, true)


func toggle(option: StringName) -> void:
	_set_effect(option, not enabled[option])
	_save()


func reset() -> void:
	for option in OPTIONS:
		if enabled[option]:
			_set_effect(option, false)
	_save()


func _save() -> void:
	var config := ConfigFile.new()
	for option in OPTIONS:
		config.set_value("graphics", option, enabled[option])
	save_error = config.save(config_path) != OK


func _set_effect(option: StringName, active: bool) -> void:
	enabled[option] = active
	match option:
		&"ray_tracing": _set_shadows(active)
		&"lighting": _set_lighting(active)
		&"occlusion": _environment.ssao_enabled = active
		&"bloom": _environment.glow_enabled = active


func _set_lighting(active: bool) -> void:
	if not active:
		_landscape.level_changed.disconnect(_tint_lights)
		for light in _lights:
			light.free()
		_lights.clear()
		return
	for side in [-1, 1]:
		var light := OmniLight3D.new()
		light.position = Vector3(side * 8.5, 2.5, -1.5)
		light.omni_range = 10.0
		light.light_energy = 2.1
		add_child(light)
		_lights.append(light)
	_landscape.level_changed.connect(_tint_lights)
	_tint_lights(_landscape.current_level)
	# Inherit visibility and motion, including the respawn flicker.
	var shield := OmniLight3D.new()
	shield.position.y = -0.6
	shield.light_color = Color("52eaff")
	shield.light_energy = 1.0
	shield.omni_range = 4.5
	$"../Player/Shield".add_child(shield)
	_lights.append(shield)


func _tint_lights(level: int) -> void:
	for i in 2:
		_lights[i].light_color = LIGHT_COLORS[level]


func _set_shadows(active: bool) -> void:
	if not active:
		_swarm.child_entered_tree.disconnect(_add_shadows)
		for shadow in get_tree().get_nodes_in_group(&"ray_shadows"):
			if shadow.mesh == _shadow_mesh:
				shadow.free()
		_shadow_mesh = null
		return
	var material := ShaderMaterial.new()
	material.render_priority = -1
	material.shader = load("res://shaders/ray_shadows.gdshader")
	material.set_shader_parameter(&"ground_y", $"../Ground".global_position.y)
	_shadow_mesh = QuadMesh.new()
	_shadow_mesh.material = material
	# Attach to the animated parts so banking, defeat tweens and interpolation
	# all use the same pose as the visible model, even between physics ticks.
	_add_shadows($"../Player")
	_add_shadows($"../Defeated")
	_add_shadows(_swarm)
	_swarm.child_entered_tree.connect(_add_shadows)


func _add_shadows(actor: Node) -> void:
	for part: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
		var name_lower := part.name.to_lower()
		if name_lower != "body" and "wing" not in name_lower \
				and not name_lower.begins_with("claw") and not name_lower.begins_with("leg"):
			continue
		var bounds := part.get_aabb()
		var shadow := MeshInstance3D.new()
		shadow.mesh = _shadow_mesh
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shadow.position = bounds.get_center()
		shadow.scale = bounds.size * 0.5
		# The shader projects this quad onto the ground below the mesh.
		shadow.extra_cull_margin = 10.0
		shadow.add_to_group(&"ray_shadows")
		part.add_child(shadow)
