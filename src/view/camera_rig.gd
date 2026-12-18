class_name CameraRig
extends Node3D
## Free orbit camera (rotate and tilt around a point, pan, zoom), like the 3D
## view in Google Earth. Driven by [InputRouter] intents, not raw events.

@export var min_distance := 8.0
@export var max_distance := 160.0
@export var min_pitch_deg := 15.0
@export var max_pitch_deg := 85.0

var yaw := deg_to_rad(-30.0)
var pitch := deg_to_rad(55.0)
var distance := 55.0
var camera: Camera3D


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 50.0
	camera.far = 1500.0
	camera.near = 0.5
	add_child(camera)
	_apply()


func orbit(dx: float, dy: float) -> void:
	yaw -= dx * 0.008
	pitch = clampf(pitch + dy * 0.006, deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))
	_apply()


## Pans by screen pixels.
func pan(dx: float, dy: float) -> void:
	var scale := distance * 0.0016
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	position += (-right * dx + fwd * dy) * scale
	_apply()


## Pans in world units along the view (keyboard).
func pan_world(v: Vector2) -> void:
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	position += (right * v.x + fwd * v.y) * distance * 0.02
	_apply()


func zoom(steps: float) -> void:
	distance = clampf(distance * pow(0.88, steps), min_distance, max_distance)
	_apply()


func focus(point: Vector3, dist: float = -1.0) -> void:
	position = point
	if dist > 0.0:
		distance = dist
	_apply()


func _apply() -> void:
	if camera == null:
		return
	var offset := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
	camera.position = offset
	camera.look_at(global_position, Vector3.UP)


## Point on the plane y = [param height] (a floor) under a screen position,
## or null.
func ground_point(screen_pos: Vector2, height: float = 0.0) -> Variant:
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.0001:
		return null
	var t := (height - from.y) / dir.y
	if t < 0.0:
		return null
	return from + dir * t
