class_name TouchControlsHud
extends CanvasLayer

## Prototype touch & mouse-friendly controls overlay for Phase 1.
## Forwards input intents to PlayerController and renders prompt/feedback text.

signal move_input_changed(move_vec: Vector2)
signal look_delta_emitted(delta: Vector2)
signal look_input_changed(look_vec: Vector2)
signal interact_pressed()
signal drop_pressed()
signal cancel_pressed()
signal jump_pressed()
signal camera_toggle_pressed()
signal rack_unit_scroll(direction: int)
signal rack_part_selected(part: String)
signal rack_panel_closed()
signal nearby_panel_toggled(is_open: bool)
signal nearby_object_selected(target: Node3D)
signal nearby_action_selected(action: String)
signal rack_zoom_exit_requested()
signal rack_zoom_rotate_requested()
signal rack_zoom_close_door_requested()
signal rack_zoom_tapped(position: Vector2)
signal rack_zoom_focus_changed(focus_u: float)

@onready var _move_pad: Control = $MovePad
@onready var _move_knob: Panel = $MovePad/MoveKnob
@onready var _look_zone: Control = $LookZone
@onready var _look_pad: Control = $LookPad
@onready var _look_knob: Panel = $LookPad/LookKnob
@onready var _prompt_label: Label = $PromptLabel
@onready var _held_label: Label = $HeldLabel
@onready var _feedback_label: Label = $FeedbackLabel
@onready var _action_buttons: HBoxContainer = $ActionButtons
@onready var _interact_button: Button = $ActionButtons/InteractButton
@onready var _drop_button: Button = $ActionButtons/DropButton
@onready var _cancel_button: Button = $ActionButtons/CancelButton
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
var _nearby_panel: PanelContainer
var _nearby_toggle_button: Button
var _nearby_scroll: ScrollContainer
var _nearby_list: VBoxContainer
var _nearby_empty_label: Label
var _nearby_action_row: HBoxContainer
var _nearby_details_label: Label
var _nearby_buttons: Dictionary = {}
var _nearby_panel_open: bool = false
var _rack_zoom_overlay: Control
var _rack_zoom_tap_area: Control
var _rack_zoom_title: Label
var _rack_zoom_range_label: Label
var _rack_zoom_side_button: Button
var _rack_zoom_close_button: Button
var _rack_zoom_slider: VSlider
var _rack_zoom_top_u_label: Label
var _rack_zoom_bottom_u_label: Label
var _rack_zoom_side: String = "front"
var _rack_zoom_view: String = "overview"
var _rack_zoom_bottom_u: int = 16
var _rack_zoom_rack_type: int = 0
var _rack_zoom_closing: bool = false
var _rack_zoom_touch_index: int = -1
var _rack_zoom_touch_start: Vector2 = Vector2.ZERO


func _ready() -> void:
	_move_pad.gui_input.connect(_on_move_pad_input)
	_look_zone.gui_input.connect(_on_look_zone_input)
	_look_pad.gui_input.connect(_on_look_pad_input)
	_interact_button.pressed.connect(func() -> void: interact_pressed.emit())
	_drop_button.pressed.connect(func() -> void: drop_pressed.emit())
	_cancel_button.pressed.connect(func() -> void: cancel_pressed.emit())
	_camera_button.pressed.connect(func() -> void: camera_toggle_pressed.emit())
	_jump_button.pressed.connect(func() -> void: jump_pressed.emit())
	_feedback_label.text = ""
	_center_knob()
	_build_nearby_panel()
	_build_rack_zoom_overlay()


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


func set_context_actions(interact_text: String = "", item_text: String = "", show_cancel: bool = false) -> void:
	if _rack_zoom_overlay != null and _rack_zoom_overlay.visible:
		interact_text = ""
		item_text = ""
		show_cancel = false
	_interact_button.text = interact_text
	_interact_button.visible = not interact_text.is_empty()
	_drop_button.text = item_text
	_drop_button.visible = not item_text.is_empty()
	_cancel_button.visible = show_cancel
	_action_buttons.visible = _interact_button.visible or _drop_button.visible or _cancel_button.visible


func set_rack_zoom_active(active: bool) -> void:
	if _rack_zoom_overlay == null:
		return
	_rack_zoom_overlay.visible = active
	_move_pad.visible = not active
	_look_pad.visible = not active
	_look_zone.visible = not active
	_prompt_label.visible = not active
	_held_label.visible = not active
	_feedback_label.visible = not active
	_action_buttons.visible = false if active else _interact_button.visible or _drop_button.visible or _cancel_button.visible
	_nearby_toggle_button.visible = not active
	_nearby_panel.visible = false if active else _nearby_panel_open
	if _rack_panel != null and active:
		_rack_panel.visible = false
	if active:
		_nearby_panel_open = false
		_nearby_toggle_button.text = "Di Sekitar"
		_rack_zoom_touch_index = -1
		_reset_move_stick()
		_reset_look_stick()


func set_rack_zoom_state(rack_type: int, side: String, view: String, bottom_u: int, closing: bool = false) -> void:
	_rack_zoom_rack_type = rack_type
	_rack_zoom_side = side
	_rack_zoom_view = view
	_rack_zoom_bottom_u = clampi(bottom_u, 1, 31)
	_rack_zoom_closing = closing
	if _rack_zoom_title == null:
		return
	var side_name := "Depan" if side == "front" else "Belakang"
	if view == "overview":
		_rack_zoom_title.text = "Rak Server 42U · %s" % side_name
		_rack_zoom_range_label.text = "Tampilan penuh · sentuh pintu atau gagang untuk berinteraksi"
	else:
		_rack_zoom_title.text = "Rak Server 42U · %s" % side_name
		_rack_zoom_range_label.text = "U%d–U%d · geser untuk menggulir" % [bottom_u, mini(bottom_u + 11, 42)]
	_rack_zoom_side_button.text = "Lihat belakang" if side == "front" else "Lihat depan"
	_rack_zoom_close_button.visible = rack_type == 0 and view == "detail"
	_rack_zoom_close_button.disabled = closing
	_rack_zoom_close_button.text = "Menutup…" if closing else "Tutup pintu"
	_rack_zoom_slider.visible = view == "detail"
	_rack_zoom_top_u_label.visible = view == "detail"
	_rack_zoom_bottom_u_label.visible = view == "detail"
	var focus_u := clampf(float(bottom_u) + 5.5, 1.0, 42.0)
	_rack_zoom_slider.set_value_no_signal(focus_u)


func _build_rack_zoom_overlay() -> void:
	_rack_zoom_overlay = Control.new()
	_rack_zoom_overlay.name = "RackZoomOverlay"
	_rack_zoom_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rack_zoom_overlay.visible = false
	_rack_zoom_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rack_zoom_overlay.z_index = 20
	add_child(_rack_zoom_overlay)

	_rack_zoom_tap_area = Control.new()
	_rack_zoom_tap_area.name = "RackZoomTapArea"
	_rack_zoom_tap_area.anchor_right = 1.0
	_rack_zoom_tap_area.anchor_bottom = 1.0
	_rack_zoom_tap_area.offset_left = 8.0
	_rack_zoom_tap_area.offset_top = 68.0
	_rack_zoom_tap_area.offset_right = -76.0
	_rack_zoom_tap_area.offset_bottom = -66.0
	_rack_zoom_tap_area.mouse_filter = Control.MOUSE_FILTER_STOP
	_rack_zoom_tap_area.gui_input.connect(_on_rack_zoom_area_input)
	_rack_zoom_overlay.add_child(_rack_zoom_tap_area)

	var header := HBoxContainer.new()
	header.name = "RackZoomHeader"
	header.anchor_left = 0.0
	header.anchor_top = 0.0
	header.anchor_right = 1.0
	header.anchor_bottom = 0.0
	header.offset_left = 12.0
	header.offset_top = 10.0
	header.offset_right = -12.0
	header.offset_bottom = 56.0
	header.add_theme_constant_override("separation", 6)
	_rack_zoom_overlay.add_child(header)
	_rack_zoom_title = Label.new()
	_rack_zoom_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rack_zoom_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rack_zoom_title.add_theme_color_override("font_color", Color.WHITE)
	_rack_zoom_title.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.06, 1.0))
	_rack_zoom_title.add_theme_constant_override("outline_size", 4)
	header.add_child(_rack_zoom_title)
	_rack_zoom_side_button = Button.new()
	_rack_zoom_side_button.text = "Lihat belakang"
	_rack_zoom_side_button.custom_minimum_size = Vector2(108.0, 42.0)
	_rack_zoom_side_button.focus_mode = Control.FOCUS_NONE
	_rack_zoom_side_button.pressed.connect(func() -> void: rack_zoom_rotate_requested.emit())
	header.add_child(_rack_zoom_side_button)
	_rack_zoom_close_button = Button.new()
	_rack_zoom_close_button.text = "Tutup pintu"
	_rack_zoom_close_button.custom_minimum_size = Vector2(98.0, 42.0)
	_rack_zoom_close_button.focus_mode = Control.FOCUS_NONE
	_rack_zoom_close_button.visible = false
	_rack_zoom_close_button.pressed.connect(func() -> void: rack_zoom_close_door_requested.emit())
	header.add_child(_rack_zoom_close_button)
	var back_button := Button.new()
	back_button.text = "Kembali"
	back_button.custom_minimum_size = Vector2(74.0, 42.0)
	back_button.focus_mode = Control.FOCUS_NONE
	back_button.pressed.connect(func() -> void: rack_zoom_exit_requested.emit())
	header.add_child(back_button)

	_rack_zoom_range_label = Label.new()
	_rack_zoom_range_label.anchor_left = 0.5
	_rack_zoom_range_label.anchor_right = 0.5
	_rack_zoom_range_label.anchor_top = 1.0
	_rack_zoom_range_label.anchor_bottom = 1.0
	_rack_zoom_range_label.offset_left = -235.0
	_rack_zoom_range_label.offset_right = 235.0
	_rack_zoom_range_label.offset_top = -52.0
	_rack_zoom_range_label.offset_bottom = -18.0
	_rack_zoom_range_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rack_zoom_range_label.add_theme_color_override("font_color", Color.WHITE)
	_rack_zoom_range_label.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.06, 1.0))
	_rack_zoom_range_label.add_theme_constant_override("outline_size", 4)
	_rack_zoom_overlay.add_child(_rack_zoom_range_label)

	_rack_zoom_top_u_label = Label.new()
	_rack_zoom_top_u_label.text = "U42"
	_rack_zoom_top_u_label.anchor_left = 1.0
	_rack_zoom_top_u_label.anchor_right = 1.0
	_rack_zoom_top_u_label.offset_left = -68.0
	_rack_zoom_top_u_label.offset_right = -12.0
	_rack_zoom_top_u_label.offset_top = 70.0
	_rack_zoom_top_u_label.offset_bottom = 94.0
	_rack_zoom_top_u_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rack_zoom_overlay.add_child(_rack_zoom_top_u_label)
	_rack_zoom_slider = VSlider.new()
	_rack_zoom_slider.name = "RackZoomUPosition"
	_rack_zoom_slider.min_value = 1.0
	_rack_zoom_slider.max_value = 42.0
	_rack_zoom_slider.step = 0.1
	_rack_zoom_slider.value = 21.5
	_rack_zoom_slider.anchor_left = 1.0
	_rack_zoom_slider.anchor_top = 0.0
	_rack_zoom_slider.anchor_right = 1.0
	_rack_zoom_slider.anchor_bottom = 1.0
	_rack_zoom_slider.offset_left = -60.0
	_rack_zoom_slider.offset_right = -20.0
	_rack_zoom_slider.offset_top = 92.0
	_rack_zoom_slider.offset_bottom = -94.0
	_rack_zoom_slider.focus_mode = Control.FOCUS_NONE
	_rack_zoom_slider.value_changed.connect(_on_rack_zoom_slider_changed)
	_rack_zoom_overlay.add_child(_rack_zoom_slider)
	_rack_zoom_bottom_u_label = Label.new()
	_rack_zoom_bottom_u_label.text = "U1"
	_rack_zoom_bottom_u_label.anchor_left = 1.0
	_rack_zoom_bottom_u_label.anchor_right = 1.0
	_rack_zoom_bottom_u_label.anchor_top = 1.0
	_rack_zoom_bottom_u_label.anchor_bottom = 1.0
	_rack_zoom_bottom_u_label.offset_left = -68.0
	_rack_zoom_bottom_u_label.offset_right = -12.0
	_rack_zoom_bottom_u_label.offset_top = -92.0
	_rack_zoom_bottom_u_label.offset_bottom = -68.0
	_rack_zoom_bottom_u_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rack_zoom_overlay.add_child(_rack_zoom_bottom_u_label)


func _on_rack_zoom_slider_changed(value: float) -> void:
	rack_zoom_focus_changed.emit(value)


func _on_rack_zoom_area_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _rack_zoom_touch_index == -1:
			_rack_zoom_touch_index = touch.index
			_rack_zoom_touch_start = touch.position
			_rack_zoom_tap_area.accept_event()
		elif not touch.pressed and touch.index == _rack_zoom_touch_index:
			var motion := touch.position - _rack_zoom_touch_start
			if motion.length() >= 20.0:
				var units := maxi(1, roundi(absf(motion.y) / 20.0))
				rack_zoom_focus_changed.emit(clampf(float(_rack_zoom_bottom_u + 5.5 + (units if motion.y < 0.0 else -units)), 1.0, 42.0))
			else:
				rack_zoom_tapped.emit(_rack_zoom_tap_area.get_global_transform_with_canvas() * touch.position)
			_rack_zoom_touch_index = -1
			_rack_zoom_tap_area.accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _rack_zoom_touch_index:
			_rack_zoom_tap_area.accept_event()
	elif event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP and mouse_button.pressed:
			rack_zoom_focus_changed.emit(clampf(float(_rack_zoom_bottom_u) + 6.5, 1.0, 42.0))
			_rack_zoom_tap_area.accept_event()
		elif mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN and mouse_button.pressed:
			rack_zoom_focus_changed.emit(clampf(float(_rack_zoom_bottom_u) + 4.5, 1.0, 42.0))
			_rack_zoom_tap_area.accept_event()
		elif mouse_button.button_index == MOUSE_BUTTON_LEFT:
			if mouse_button.pressed:
				_rack_zoom_touch_start = mouse_button.position
			else:
				if mouse_button.position.distance_to(_rack_zoom_touch_start) < 12.0:
					rack_zoom_tapped.emit(_rack_zoom_tap_area.get_global_transform_with_canvas() * mouse_button.position)
			_rack_zoom_tap_area.accept_event()


func is_nearby_panel_open() -> bool:
	return _nearby_panel_open


func set_nearby_objects(objects: Array[Node3D], selected: Node3D = null) -> void:
	var visible_ids: Dictionary = {}
	var child_index := 0
	for target in objects:
		if not is_instance_valid(target):
			continue
		var instance_id := target.get_instance_id()
		visible_ids[instance_id] = true
		var button := _nearby_buttons.get(instance_id) as Button
		if button == null or not is_instance_valid(button):
			button = Button.new()
			button.custom_minimum_size.y = 32.0
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.focus_mode = Control.FOCUS_NONE
			button.pressed.connect(_on_nearby_object_button_pressed.bind(target))
			_nearby_list.add_child(button)
			_nearby_buttons[instance_id] = button
		button.text = _nearby_display_name(target)
		button.modulate = Color(0.58, 1.0, 0.68, 1.0) if target == selected else Color.WHITE
		_nearby_list.move_child(button, child_index)
		child_index += 1
	for instance_id in _nearby_buttons.keys():
		if visible_ids.has(instance_id):
			continue
		var stale_button := _nearby_buttons[instance_id] as Button
		if is_instance_valid(stale_button):
			_nearby_list.remove_child(stale_button)
			stale_button.queue_free()
		_nearby_buttons.erase(instance_id)
	_nearby_empty_label.visible = objects.is_empty()


func set_nearby_actions(actions: Array[Dictionary], details: String = "") -> void:
	for child in _nearby_action_row.get_children():
		_nearby_action_row.remove_child(child)
		child.queue_free()
	_nearby_details_label.text = details
	_nearby_action_row.visible = not actions.is_empty()
	_nearby_details_label.visible = not details.is_empty()
	_nearby_scroll.custom_minimum_size.y = 32.0 if not details.is_empty() else 66.0
	for action_data in actions:
		var button := Button.new()
		button.text = str(action_data.get("label", "Aksi"))
		button.custom_minimum_size = Vector2(84.0, 36.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_on_nearby_action_button_pressed.bind(str(action_data.get("id", ""))))
		_nearby_action_row.add_child(button)


func _build_nearby_panel() -> void:
	_nearby_toggle_button = Button.new()
	_nearby_toggle_button.name = "NearbyMenuButton"
	_nearby_toggle_button.text = "Di Sekitar"
	_nearby_toggle_button.anchor_left = 0.0
	_nearby_toggle_button.anchor_right = 0.0
	_nearby_toggle_button.offset_left = 18.0
	_nearby_toggle_button.offset_right = 132.0
	_nearby_toggle_button.offset_top = 14.0
	_nearby_toggle_button.offset_bottom = 52.0
	_nearby_toggle_button.focus_mode = Control.FOCUS_NONE
	_nearby_toggle_button.pressed.connect(_toggle_nearby_panel)
	add_child(_nearby_toggle_button)

	_nearby_panel = PanelContainer.new()
	_nearby_panel.name = "NearbyObjectsPanel"
	_nearby_panel.anchor_left = 0.0
	_nearby_panel.anchor_right = 0.0
	_nearby_panel.offset_left = 18.0
	_nearby_panel.offset_right = 330.0
	_nearby_panel.offset_top = 90.0
	_nearby_panel.offset_bottom = 270.0
	_nearby_panel.visible = false
	_nearby_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_nearby_panel.z_index = 5
	add_child(_nearby_panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 4)
	_nearby_panel.add_child(layout)
	var header := HBoxContainer.new()
	layout.add_child(header)
	var title := Label.new()
	title.text = "Di Sekitar"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "Tutup"
	close_button.custom_minimum_size.x = 64.0
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(_toggle_nearby_panel)
	header.add_child(close_button)

	_nearby_scroll = ScrollContainer.new()
	_nearby_scroll.custom_minimum_size = Vector2(280.0, 66.0)
	_nearby_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(_nearby_scroll)
	_nearby_list = VBoxContainer.new()
	_nearby_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nearby_scroll.add_child(_nearby_list)
	_nearby_empty_label = Label.new()
	_nearby_empty_label.text = "Tidak ada objek dalam jangkauan."
	_nearby_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nearby_list.add_child(_nearby_empty_label)

	_nearby_details_label = Label.new()
	_nearby_details_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_nearby_details_label.visible = false
	layout.add_child(_nearby_details_label)
	_nearby_action_row = HBoxContainer.new()
	_nearby_action_row.visible = false
	_nearby_action_row.add_theme_constant_override("separation", 4)
	layout.add_child(_nearby_action_row)


func _toggle_nearby_panel() -> void:
	_nearby_panel_open = not _nearby_panel_open
	_nearby_panel.visible = _nearby_panel_open
	_nearby_toggle_button.text = "Tutup" if _nearby_panel_open else "Di Sekitar"
	nearby_panel_toggled.emit(_nearby_panel_open)


func _on_nearby_object_button_pressed(target: Node3D) -> void:
	if is_instance_valid(target):
		nearby_object_selected.emit(target)


func _on_nearby_action_button_pressed(action: String) -> void:
	nearby_action_selected.emit(action)


func _nearby_display_name(target: Node3D) -> String:
	for property: Dictionary in target.get_property_list():
		if str(property.get("name", "")) == "display_name":
			var value: Variant = target.get("display_name")
			if value is String and not (value as String).is_empty():
				return value
	return target.name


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


func _on_look_pad_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed and _look_pad_pointer_id == -1:
			_look_pad_pointer_id = st.index
			_update_look_from_local(st.position)
		elif not st.pressed and st.index == _look_pad_pointer_id:
			_reset_look_stick()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		if sd.index == _look_pad_pointer_id:
			_update_look_from_local(sd.position)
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
