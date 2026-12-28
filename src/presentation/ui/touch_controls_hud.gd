class_name TouchControlsHud
extends CanvasLayer

## Prototype touch & mouse-friendly controls overlay for Phase 1.
## Forwards input intents to PlayerController and renders prompt/feedback text.

signal move_input_changed(move_vec: Vector2)
signal look_delta_emitted(delta: Vector2)
signal look_input_changed(look_vec: Vector2)
signal interact_pressed()
signal drop_pressed()
signal jump_pressed()
signal camera_toggle_pressed()
signal rack_unit_scroll(direction: int)
signal rack_part_selected(part: String)
signal rack_panel_closed()

@onready var _move_pad: Control = $MovePad
@onready var _move_knob: Panel = $MovePad/MoveKnob
@onready var _look_zone: Control = $LookZone
@onready var _look_pad: Control = $LookPad
@onready var _look_knob: Panel = $LookPad/LookKnob
@onready var _prompt_label: Label = $PromptLabel
@onready var _held_label: Label = $HeldLabel
@onready var _feedback_label: Label = $FeedbackLabel
@onready var _interact_button: Button = $ActionButtons/InteractButton
@onready var _drop_button: Button = $ActionButtons/DropButton
@onready var _camera_button: Button = $ActionButtons/CameraButton
@onready var _jump_button: Button = $ActionButtons/JumpButton

var _move_pointer_id: int = -1
var _look_pointer_id: int = -1
var _look_pad_pointer_id: int = -1
var _feedback_timer: float = 0.0
var _move_vec: Vector2 = Vector2.ZERO
var _look_vec: Vector2 = Vector2.ZERO
var _rack_install_mode: bool = false
var _rack_panel: PanelContainer
var _rack_selection_label: Label
var _rack_side_option: OptionButton
var _rack_unit_spin: SpinBox


func _ready() -> void:
	_move_pad.gui_input.connect(_on_move_pad_input)
	_look_zone.gui_input.connect(_on_look_zone_input)
	_look_pad.gui_input.connect(_on_look_pad_input)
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


func show_rack_panel(selected_part: String = "") -> void:
	if _rack_panel == null:
		return
	_rack_panel.visible = true
	_sync_rack_slot_controls(selected_part)


func hide_rack_panel() -> void:
	if _rack_panel != null:
		_rack_panel.visible = false


func set_rack_selection_text(text: String) -> void:
	if _rack_selection_label != null:
		_rack_selection_label.text = text


func show_feedback(text: String, is_error: bool = false, duration_sec: float = 2.6) -> void:
	_feedback_label.text = text
	_feedback_label.modulate = Color(1.0, 0.45, 0.42) if is_error else Color(0.55, 0.95, 0.62)
	_feedback_timer = duration_sec


func _build_rack_panel() -> void:
	_rack_panel = PanelContainer.new()
	_rack_panel.name = "RackSelectionPanel"
	_rack_panel.anchor_left = 1.0
	_rack_panel.anchor_right = 1.0
	_rack_panel.offset_left = -300.0
	_rack_panel.offset_right = -16.0
	_rack_panel.offset_top = 112.0
	_rack_panel.offset_bottom = 402.0
	_rack_panel.visible = false
	_rack_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_rack_panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 5)
	_rack_panel.add_child(layout)
	var title := Label.new()
	title.text = "Pilih bagian rack"
	layout.add_child(title)

	var door_row := HBoxContainer.new()
	layout.add_child(door_row)
	_add_rack_choice_button(door_row, "Pintu depan", "front_door")
	_add_rack_choice_button(door_row, "Pintu belakang", "rear_door")

	var panel_row := HBoxContainer.new()
	layout.add_child(panel_row)
	_add_rack_choice_button(panel_row, "Panel kiri", "panel_left")
	_add_rack_choice_button(panel_row, "Panel kanan", "panel_right")

	var slot_title := Label.new()
	slot_title.text = "Slot perangkat"
	layout.add_child(slot_title)
	var slot_row := HBoxContainer.new()
	layout.add_child(slot_row)
	_rack_side_option = OptionButton.new()
	_rack_side_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rack_side_option.add_item("Depan", 0)
	_rack_side_option.add_item("Belakang", 1)
	slot_row.add_child(_rack_side_option)
	_rack_unit_spin = SpinBox.new()
	_rack_unit_spin.min_value = 1
	_rack_unit_spin.max_value = 42
	_rack_unit_spin.step = 1
	_rack_unit_spin.value = 42
	_rack_unit_spin.custom_minimum_size.x = 76.0
	slot_row.add_child(_rack_unit_spin)
	var choose_slot := Button.new()
	choose_slot.text = "Pilih slot U"
	choose_slot.pressed.connect(_select_rack_slot_from_panel)
	layout.add_child(choose_slot)

	_rack_selection_label = Label.new()
	_rack_selection_label.text = ""
	_rack_selection_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(_rack_selection_label)
	var close_button := Button.new()
	close_button.text = "Tutup panel"
	close_button.pressed.connect(func() -> void:
		_rack_panel.visible = false
		rack_panel_closed.emit()
	)
	layout.add_child(close_button)


func _add_rack_choice_button(parent: Control, label_text: String, part: String) -> void:
	var button := Button.new()
	button.text = label_text
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(_select_rack_part.bind(part))
	parent.add_child(button)


func _select_rack_part(part: String) -> void:
	rack_part_selected.emit(part)


func _select_rack_slot_from_panel() -> void:
	var side := "rear" if _rack_side_option.selected == 1 else "front"
	var unit := int(_rack_unit_spin.value)
	rack_part_selected.emit("slot_%s_%d" % [side, unit])


func _sync_rack_slot_controls(part: String) -> void:
	if _rack_side_option == null or _rack_unit_spin == null:
		return
	if not part.begins_with("slot_"):
		return
	var pieces := part.split("_")
	if pieces.size() < 3:
		return
	_rack_side_option.select(1 if pieces[1] == "rear" else 0)
	_rack_unit_spin.value = int(pieces[2])


func _on_move_pad_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed and _move_pointer_id == -1:
			_move_pointer_id = st.index
			_update_move_from_local(_viewport_to_pad_local(_move_pad, st.position))
		elif not st.pressed and st.index == _move_pointer_id:
			_reset_move_stick()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		if sd.index == _move_pointer_id:
			_update_move_from_local(_viewport_to_pad_local(_move_pad, sd.position))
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


func _on_look_pad_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed and _look_pad_pointer_id == -1:
			_look_pad_pointer_id = st.index
			_update_look_from_local(_viewport_to_pad_local(_look_pad, st.position))
		elif not st.pressed and st.index == _look_pad_pointer_id:
			_reset_look_stick()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		if sd.index == _look_pad_pointer_id:
			_update_look_from_local(_viewport_to_pad_local(_look_pad, sd.position))
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_look_pad_pointer_id = 100
				_update_look_from_local(mb.position)
			elif _look_pad_pointer_id == 100:
				_reset_look_stick()
	elif event is InputEventMouseMotion and _look_pad_pointer_id == 100:
		var mm: InputEventMouseMotion = event
		_update_look_from_local(mm.position)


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
	var max_radius: float = maxf(minf(center.x, center.y) - _move_knob.size.x * 0.5 - 4.0, 16.0)
	var offset: Vector2 = (local_pos - center).limit_length(max_radius)
	_move_vec = offset / max_radius
	_move_knob.position = center + offset - (_move_knob.size * 0.5)
	move_input_changed.emit(_move_vec)


func _viewport_to_pad_local(pad: Control, viewport_position: Vector2) -> Vector2:
	return pad.get_global_transform_with_canvas().affine_inverse() * viewport_position


func _reset_move_stick() -> void:
	_move_pointer_id = -1
	_move_vec = Vector2.ZERO
	_center_move_knob()
	move_input_changed.emit(_move_vec)


func _update_look_from_local(local_pos: Vector2) -> void:
	var center: Vector2 = _look_pad.size * 0.5
	var max_radius: float = maxf(minf(center.x, center.y) - _look_knob.size.x * 0.5 - 4.0, 16.0)
	var offset: Vector2 = (local_pos - center).limit_length(max_radius)
	_look_vec = offset / max_radius
	if _look_vec.length() < 0.12:
		_look_vec = Vector2.ZERO
		offset = Vector2.ZERO
	_look_knob.position = center + offset - (_look_knob.size * 0.5)
	look_input_changed.emit(_look_vec)


func _reset_look_stick() -> void:
	_look_pad_pointer_id = -1
	_look_vec = Vector2.ZERO
	_center_look_knob()
	look_input_changed.emit(_look_vec)


func _center_knob() -> void:
	_center_move_knob()
	_center_look_knob()


func _center_move_knob() -> void:
	if _move_pad != null and _move_knob != null:
		_move_knob.position = (_move_pad.size - _move_knob.size) * 0.5


func _center_look_knob() -> void:
	if _look_pad != null and _look_knob != null:
		_look_knob.position = (_look_pad.size - _look_knob.size) * 0.5
