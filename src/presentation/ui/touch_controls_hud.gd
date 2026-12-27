class_name TouchControlsHud
extends CanvasLayer

## Prototype touch & mouse-friendly controls overlay for Phase 1.
## Forwards input intents to PlayerController and renders prompt/feedback text.

signal move_input_changed(move_vec: Vector2)
signal look_delta_emitted(delta: Vector2)
signal interact_pressed()
signal drop_pressed()
signal jump_pressed()
signal camera_toggle_pressed()
signal rack_unit_scroll(direction: int)

@onready var _move_pad: Control = $MovePad
@onready var _move_knob: ColorRect = $MovePad/MoveKnob
@onready var _look_zone: Control = $LookZone
@onready var _prompt_label: Label = $PromptLabel
@onready var _held_label: Label = $HeldLabel
@onready var _feedback_label: Label = $FeedbackLabel
@onready var _interact_button: Button = $ActionButtons/InteractButton
@onready var _drop_button: Button = $ActionButtons/DropButton
@onready var _camera_button: Button = $ActionButtons/CameraButton
@onready var _jump_button: Button = $ActionButtons/JumpButton

var _move_pointer_id: int = -1
var _look_pointer_id: int = -1
var _feedback_timer: float = 0.0
var _move_vec: Vector2 = Vector2.ZERO
var _rack_install_mode: bool = false


func _ready() -> void:
	_move_pad.gui_input.connect(_on_move_pad_input)
	_look_zone.gui_input.connect(_on_look_zone_input)
	_interact_button.pressed.connect(func() -> void: interact_pressed.emit())
	_drop_button.pressed.connect(func() -> void: drop_pressed.emit())
	_camera_button.pressed.connect(func() -> void: camera_toggle_pressed.emit())
	_jump_button.pressed.connect(func() -> void: jump_pressed.emit())
	_feedback_label.text = ""
	_center_knob()


func _process(delta: float) -> void:
	if _feedback_timer > 0.0:
		_feedback_timer -= delta
		if _feedback_timer <= 0.0:
			_feedback_label.text = ""


func set_prompt_text(text: String) -> void:
	_prompt_label.text = text


func set_held_text(text: String) -> void:
	_held_label.text = text


func set_camera_mode_label(mode_name: String) -> void:
	_camera_button.text = "Kamera: %s (V)" % mode_name


func set_rack_install_mode(enabled: bool) -> void:
	_rack_install_mode = enabled


func show_feedback(text: String, is_error: bool = false, duration_sec: float = 2.6) -> void:
	_feedback_label.text = text
	_feedback_label.modulate = Color(1.0, 0.45, 0.42) if is_error else Color(0.55, 0.95, 0.62)
	_feedback_timer = duration_sec


func _on_move_pad_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed and _move_pointer_id == -1:
			_move_pointer_id = st.index
			_update_move_from_local(st.position)
		elif not st.pressed and st.index == _move_pointer_id:
			_reset_move_stick()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		if sd.index == _move_pointer_id:
			_update_move_from_local(sd.position)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_move_pointer_id = 99
				_update_move_from_local(mb.position)
			elif _move_pointer_id == 99:
				_reset_move_stick()
	elif event is InputEventMouseMotion and _move_pointer_id == 99:
		var mm: InputEventMouseMotion = event
		_update_move_from_local(mm.position)


func _on_look_zone_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed and _look_pointer_id == -1:
			_look_pointer_id = st.index
		elif not st.pressed and st.index == _look_pointer_id:
			_look_pointer_id = -1
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		if sd.index == _look_pointer_id:
			if _rack_install_mode and absf(sd.relative.y) >= 10.0:
				rack_unit_scroll.emit(-1 if sd.relative.y > 0.0 else 1)
			else:
				look_delta_emitted.emit(sd.relative)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed and _rack_install_mode:
			rack_unit_scroll.emit(1)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed and _rack_install_mode:
			rack_unit_scroll.emit(-1)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			_look_pointer_id = 99 if mb.pressed else -1
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_look_pointer_id = 100 if mb.pressed else -1
	elif event is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or _look_pointer_id == 99 or _look_pointer_id == 100):
		var mm: InputEventMouseMotion = event
		look_delta_emitted.emit(mm.relative)


func _update_move_from_local(local_pos: Vector2) -> void:
	var center: Vector2 = _move_pad.size * 0.5
	var max_radius: float = maxf(minf(center.x, center.y) - 18.0, 16.0)
	var offset: Vector2 = (local_pos - center).limit_length(max_radius)
	_move_vec = offset / max_radius
	_move_knob.position = center + offset - (_move_knob.size * 0.5)
	move_input_changed.emit(_move_vec)


func _reset_move_stick() -> void:
	_move_pointer_id = -1
	_move_vec = Vector2.ZERO
	_center_knob()
	move_input_changed.emit(_move_vec)


func _center_knob() -> void:
	if _move_pad != null and _move_knob != null:
		_move_knob.position = (_move_pad.size - _move_knob.size) * 0.5
