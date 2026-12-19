extends Node3D
## Scene setup: the "faux 3D" camera and the light.
##
## Orthographic projection gives depth without perspective distortion — a flat
## 2D look that still has real 3D geometry underneath.

const VIEW_HEIGHT := 14.0
const VIEW_WIDTH := VIEW_HEIGHT * 16.0 / 9.0

func _ready() -> void:
	var cam := $Camera3D as Camera3D
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(0.0, 12.0, 9.0)
	cam.look_at(Vector3.ZERO, Vector3.UP)
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()

	var sun := $Sun as DirectionalLight3D
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)

func _fit_camera() -> void:
	# Keep both sides of the arena visible in narrower windows.
	var size := get_viewport().get_visible_rect().size
	if size.x > 0 and size.y > 0:
		$Camera3D.size = maxf(VIEW_HEIGHT, VIEW_WIDTH * size.y / size.x)
