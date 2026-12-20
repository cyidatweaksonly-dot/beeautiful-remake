extends Node3D
## Inspect the imported models without changing the game's main scene.

@onready var camera: Camera3D = $Camera3D
@onready var models := $Models.get_children()

var lineup: Array[Transform3D] = []
var shadows: Array[MeshInstance3D] = []
var selected := -1


func _ready() -> void:
	for model: Node3D in models:
		lineup.append(model.transform)
		model.get_node("AnimationPlayer").play(&"Idle")
		var shadow: MeshInstance3D = $Camera3D/Shadow.duplicate()
		camera.add_child(shadow)
		shadows.append(shadow)
	get_viewport().size_changed.connect(_fit_camera)
	_select(-1)


func _fit_camera() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	if viewport_size.x <= 0 or viewport_size.y <= 0:
		return
	var aspect := viewport_size.x / viewport_size.y
	var width := 10.0 * 16.0 / 9.0 if selected == -1 else 10.0
	camera.size = maxf(10.0, width / aspect)
	$Camera3D/Backdrop.scale = Vector3(camera.size * aspect, camera.size, 1.0)


func _body_size(model: Node3D) -> float:
	# Account for animated wings and legs that reach far past the body.
	match model.name:
		"Queen Luna": return 8.7
		"Skimmer": return 2.16
		"Spinner": return 2.32
		"Prismwing": return 9.6
		"Thorn Weaver": return 7.5
	var body: MeshInstance3D = model.get_node("Body")
	return body.get_aabb().size.length()


func _select(index: int) -> void:
	selected = index
	for i in models.size():
		var model: Node3D = models[i]
		var diagonal := _body_size(model)
		model.visible = index == -1 or i == index
		model.transform = lineup[i]
		if i == index:
			model.position = Vector3.ZERO
			model.rotation = Vector3.ZERO
			model.scale = Vector3.ONE * 9.8 / diagonal
		var size := diagonal * model.scale.x
		var center := camera.to_local(model.global_position)
		var wide := model.name in ["Queen Luna", "Skimmer", "Spinner", "Prismwing", "Thorn Weaver"]
		var drop := size * (0.26 if wide else 0.4)
		shadows[i].visible = model.visible
		shadows[i].position = Vector3(center.x, center.y - drop, -23)
		shadows[i].scale = Vector3.ONE * size * 0.7
	_fit_camera()
	if index == -1:
		$Hint.text = "Click a model to inspect it     •     Left / Right to browse"
	else:
		$Hint.text = "%s     •     Drag to rotate     •     Left / Right to browse     •     Esc for lineup" % models[index].name


func _pick(point: Vector2) -> void:
	var pixels_per_unit := get_viewport().get_visible_rect().size.y / camera.size
	var nearest := 1.0
	var index := -1
	for i in models.size():
		var model: Node3D = models[i]
		var center := camera.unproject_position(model.global_position)
		var radius := _body_size(model) * model.scale.x * 0.48 * pixels_per_unit
		var distance := point.distance_to(center) / radius
		if distance < nearest:
			nearest = distance
			index = i
	if index != -1:
		_select(index)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_select(-1)
	elif event.is_action_pressed("ui_right"):
		_select((selected + 1) % models.size())
	elif event.is_action_pressed("ui_left"):
		_select(models.size() - 1 if selected <= 0 else selected - 1)
	elif selected >= 0 and event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			var model: Node3D = models[selected]
			model.rotate_object_local(Vector3.UP, event.relative.x * 0.012)
			model.rotate(Vector3.RIGHT, event.relative.y * 0.012)
	elif selected == -1 and event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_pick(event.position)
