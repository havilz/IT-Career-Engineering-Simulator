class_name AssetOrbitPreview
extends Node3D

## Simple 360-degree turntable camera preview for inspecting standalone 3D assets.

@export var target_height: float = 1.05
@export var initial_distance: float = 3.2
@export var min_distance: float = 1.2
@export var max_distance: float = 6.5

var _yaw: float = 0.55
var _pitch: float = -0.22
var _distance: float = 3.2
var _dragging: bool = false

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	_distance = initial_distance
	_update_camera()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_distance = clampf(_distance - 0.25, min_distance, max_distance)
			_update_camera()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_distance = clampf(_distance + 0.25, min_distance, max_distance)
			_update_camera()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_yaw -= mm.relative.x * 0.008
		_pitch = clampf(_pitch - mm.relative.y * 0.008, -1.1, 0.35)
		_update_camera()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_yaw -= sd.relative.x * 0.008
		_pitch = clampf(_pitch - sd.relative.y * 0.008, -1.1, 0.35)
		_update_camera()


func _update_camera() -> void:
	if _camera == null:
		return
	var target := Vector3(0.0, target_height, 0.0)
	var rot := Basis.from_euler(Vector3(_pitch, _yaw, 0.0))
	var offset: Vector3 = rot * Vector3(0.0, 0.0, _distance)
	_camera.global_position = target + offset
	_camera.look_at(target, Vector3.UP)
