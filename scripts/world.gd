extends Node3D
## Scene setup: the "faux 3D" camera and the light.
##
## Orthographic projection gives depth without perspective distortion — a flat
## 2D look that still has real 3D geometry underneath.

func _ready() -> void:
	var cam := $Camera3D as Camera3D
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 14.0
	cam.position = Vector3(0.0, 12.0, 9.0)
	cam.look_at(Vector3.ZERO, Vector3.UP)

	var sun := $Sun as DirectionalLight3D
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
