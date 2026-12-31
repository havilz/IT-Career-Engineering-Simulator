class_name CharacterController
extends PlayerController
## Character-specific controller for the supplied male character model.
## Extends the game's player controls so camera, touch, and interaction signals stay connected.

@export var walk_speed := 1.5
@export var run_speed := 4.0
@export var gravity := 12.0
@export var mundur_duduk := 0.5
@export var isometric_camera_distance := 8.0
@export var isometric_camera_size := 10.0
@export var isometric_camera_pitch_degrees := 35.0
@export var isometric_camera_yaw_degrees := 45.0

var duduk := ""
var jeda := 0.0

@onready var model: Node3D = $Model
@onready var anim: AnimationPlayer = model.find_child("AnimationPlayer", true, false) as AnimationPlayer


func _ready() -> void:
	initial_camera_mode = CameraMode.TPS
	rotation.y = deg_to_rad(isometric_camera_yaw_degrees)
	super._ready()
	_gravity = gravity
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_camera_pivot.rotation = Vector3(deg_to_rad(-isometric_camera_pitch_degrees), 0.0, 0.0)
	_spring_arm.spring_length = isometric_camera_distance
	_spring_arm.collision_mask = 0
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = isometric_camera_size
	_body_visual.visible = true
	if anim == null:
		push_error("Model karakter tidak memiliki AnimationPlayer.")
		return
	for animation_name in ["idle", "walk", "run", "sit_floor", "sit_chair"]:
		if anim.has_animation(animation_name):
			anim.get_animation(animation_name).loop_mode = Animation.LOOP_LINEAR
		_play_animation("idle")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		super._unhandled_input(event)
		return
	var key := event as InputEventKey
	if duduk != "":
		if key.physical_keycode in [KEY_C, KEY_E, KEY_W, KEY_A, KEY_S, KEY_D, KEY_SPACE]:
			_berdiri()
			get_viewport().set_input_as_handled()
		return
	if is_on_floor() and jeda <= 0.0:
		if key.physical_keycode == KEY_C:
			_duduk("sit_floor", 0.0)
			get_viewport().set_input_as_handled()
			return
		if key.physical_keycode == KEY_E:
			_update_focus_target()
			if get_focused_target() == null:
				_duduk("sit_chair", mundur_duduk)
				get_viewport().set_input_as_handled()
				return
	super._unhandled_input(event)


func _physics_process(delta: float) -> void:
	if duduk != "":
		velocity = Vector3.ZERO
		jeda = maxf(0.0, jeda - delta)
		_update_focus_target()
		return
	if jeda > 0.0:
		jeda = maxf(0.0, jeda - delta)
		_update_focus_target()
		return
	var input_vec := _get_combined_move_input()
	var moving := input_vec.length_squared() > 0.001
	var running := Input.is_physical_key_pressed(KEY_SHIFT)
	move_speed = run_speed if running else walk_speed
	super._physics_process(delta)
	if anim == null:
		return
	if moving:
		var world_direction := _get_world_move_direction(input_vec)
		var local_direction := global_basis.inverse() * world_direction
		model.rotation.y = lerp_angle(model.rotation.y, atan2(local_direction.x, local_direction.z), 10.0 * delta)
	if not is_on_floor():
		anim.speed_scale = 0.3
		return
	anim.speed_scale = 1.0
	var state := "idle"
	if moving:
		state = "run" if running else "walk"
	_play_animation(state)


func _get_world_move_direction(input_vec: Vector2) -> Vector3:
	var screen_right := _camera.global_basis.x
	screen_right.y = 0.0
	screen_right = screen_right.normalized()
	var screen_up := -_camera.global_basis.z
	screen_up.y = 0.0
	screen_up = screen_up.normalized()
	return (screen_right * input_vec.x + screen_up * -input_vec.y).normalized()

func request_interact() -> void:
	if duduk != "":
		_berdiri()
		return
	super.request_interact()


func request_jump() -> void:
	if duduk != "":
		_berdiri()
		return
	super.request_jump()


func add_look_delta(_relative: Vector2, _sensitivity := -1.0) -> void:
	# Fixed isometric camera: look input no longer rotates the player or camera.
	pass


func toggle_camera_mode() -> void:
	# Isometric view replaces the old FPP/TPP toggle.
	pass


func _duduk(animation_name: String, mundur: float) -> void:
	duduk = animation_name
	velocity = Vector3.ZERO
	if anim != null and anim.has_animation(animation_name):
		anim.speed_scale = 1.0
		anim.play(animation_name, 0.6)
	var offset := Vector3(0.0, 0.0, -mundur).rotated(Vector3.UP, model.rotation.y)
	create_tween().tween_property(model, "position", offset, 0.5)


func _berdiri() -> void:
	duduk = ""
	jeda = 0.6
	_play_animation("idle", 0.6)
	create_tween().tween_property(model, "position", Vector3.ZERO, 0.5)


func _play_animation(animation_name: String, blend := 0.2) -> void:
	if anim == null or not anim.has_animation(animation_name):
		return
	if anim.current_animation != animation_name:
		anim.play(animation_name, blend)
	anim.speed_scale = 1.0
