class_name PlayerController
extends CharacterBody3D

## Hybrid FPS/TPS CharacterBody3D controller with unified keyboard/mouse + touch input path.
## Emits interaction requests; does not hold or compute domain rules.

enum CameraMode { FPS, TPS }

signal camera_mode_changed(mode: CameraMode)
signal focused_target_changed(target: Node)
signal interact_requested(target: Node)
signal drop_requested()

@export var move_speed: float = 4.2
@export var jump_velocity: float = 4.5
@export var mouse_look_sensitivity: float = 0.005
@export var touch_look_sensitivity: float = 0.006
@export var interact_distance: float = 3.2
@export var tps_arm_length: float = 3.2
@export var initial_camera_mode: CameraMode = CameraMode.FPS

@onready var _camera_pivot: Node3D = $CameraPivot
@onready var _spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var _camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var _interact_ray: RayCast3D = $CameraPivot/SpringArm3D/Camera3D/InteractRay
@onready var _body_visual: Node3D = $Model
@onready var _idle_animation: AnimationPlayer = _body_visual.find_child("AnimationPlayer", true, false) as AnimationPlayer
@onready var _hold_anchor: Node3D = $CameraPivot/HoldAnchor

var _camera_mode: CameraMode = CameraMode.FPS
var _pitch: float = -0.1
var _virtual_move: Vector2 = Vector2.ZERO
var _touch_jump_queued: bool = false
var _focused_target: Node = null
var _focused_collider: Node = null
var _rmb_looking: bool = false
var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))


func _ready() -> void:
	_spring_arm.add_excluded_object(get_rid())
	_interact_ray.add_exception(self)
	_interact_ray.collide_with_areas = true
	if _idle_animation != null and _idle_animation.has_animation("idle"):
		_idle_animation.play("idle")
	else:
		push_warning("Player model tidak memiliki AnimationPlayer/animasi idle.")
	_camera_pivot.rotation.x = _pitch
	set_camera_mode(initial_camera_mode)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_rmb_looking = mb.pressed
	elif event is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or _rmb_looking):
		var mm: InputEventMouseMotion = event
		add_look_delta(mm.relative, mouse_look_sensitivity)
	elif event is InputEventKey and event.pressed and not event.echo:
		var ke: InputEventKey = event
		if ke.keycode == KEY_ESCAPE and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_V:
			toggle_camera_mode()
		elif ke.keycode == KEY_E:
			request_interact()
		elif ke.keycode == KEY_G:
			request_drop()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta

	var jump_pressed: bool = _touch_jump_queued or Input.is_physical_key_pressed(KEY_SPACE)
	_touch_jump_queued = false
	if jump_pressed and is_on_floor():
		velocity.y = jump_velocity

	var input_vec: Vector2 = _get_combined_move_input()
	var direction: Vector3 = (transform.basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()
	if direction.length_squared() > 0.001:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * 10.0 * delta)

	move_and_slide()
	_update_focus_target()


func set_move_input(move_vec: Vector2) -> void:
	_virtual_move = move_vec.limit_length(1.0)


func add_look_delta(relative: Vector2, sensitivity: float = -1.0) -> void:
	var sens: float = touch_look_sensitivity if sensitivity < 0.0 else sensitivity
	rotate_y(-relative.x * sens)
	_pitch = clampf(_pitch - relative.y * sens, deg_to_rad(-75.0), deg_to_rad(75.0))
	_camera_pivot.rotation.x = _pitch


func request_jump() -> void:
	_touch_jump_queued = true


func request_interact() -> void:
	_update_focus_target()
	interact_requested.emit(_focused_target)


func request_drop() -> void:
	drop_requested.emit()


func toggle_camera_mode() -> void:
	if _camera_mode == CameraMode.FPS:
		set_camera_mode(CameraMode.TPS)
	else:
		set_camera_mode(CameraMode.FPS)


func set_camera_mode(mode: CameraMode) -> void:
	_camera_mode = mode
	if mode == CameraMode.FPS:
		_spring_arm.spring_length = 0.0
		_body_visual.visible = false
		_interact_ray.target_position = Vector3(0.0, 0.0, -interact_distance)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		_spring_arm.spring_length = tps_arm_length
		_body_visual.visible = true
		_interact_ray.target_position = Vector3(0.0, 0.0, -(tps_arm_length + interact_distance))
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_camera.current = true
	camera_mode_changed.emit(_camera_mode)


func get_camera_mode() -> CameraMode:
	return _camera_mode


func get_focused_target() -> Node:
	return _focused_target


func get_focused_collider() -> Node:
	return _focused_collider


func get_hold_anchor() -> Node3D:
	return _hold_anchor


func get_drop_world_position() -> Vector3:
	var forward: Vector3 = -global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	return global_position + forward * 1.15 + Vector3(0.0, 0.2, 0.0)


func _get_combined_move_input() -> Vector2:
	var kb := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		kb.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		kb.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		kb.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		kb.y += 1.0

	var combined: Vector2 = kb + _virtual_move
	if combined.length() > 1.0:
		combined = combined.normalized()
	return combined


func _update_focus_target() -> void:
	_interact_ray.force_raycast_update()
	var new_target: Node = null
	_focused_collider = null
	if _interact_ray.is_colliding():
		var collider: Object = _interact_ray.get_collider()
		if collider is Node:
			var node: Node = collider
			_focused_collider = node
			if node.has_meta("interactable_owner"):
				var owner_obj: Variant = node.get_meta("interactable_owner")
				if owner_obj is Node:
					new_target = owner_obj
			elif node.is_in_group("interactable"):
				new_target = node

	var assisted_handle := _get_aim_assisted_handle()
	if assisted_handle != null:
		_focused_collider = assisted_handle
		var owner_obj: Variant = assisted_handle.get_meta("interactable_owner", null)
		new_target = owner_obj as Node if owner_obj is Node else null

	if new_target != _focused_target:
		_focused_target = new_target
		focused_target_changed.emit(_focused_target)


func _get_aim_assisted_handle() -> Area3D:
	var screen_center := get_viewport().get_visible_rect().size * 0.5
	var nearest: Area3D = null
	var nearest_distance := 88.0
	for candidate in get_tree().get_nodes_in_group("interaction_aim_assist"):
		if not candidate is Area3D or not candidate.is_inside_tree():
			continue
		var area := candidate as Area3D
		var world_position := area.global_position
		if _camera.is_position_behind(world_position) or _camera.global_position.distance_to(world_position) > interact_distance:
			continue
		var screen_position := _camera.unproject_position(world_position)
		var distance_to_center := screen_position.distance_to(screen_center)
		if distance_to_center < nearest_distance:
			nearest_distance = distance_to_center
			nearest = area
	return nearest
