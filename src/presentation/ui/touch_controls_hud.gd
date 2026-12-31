class_name TouchControlsHud
extends CanvasLayer

## Prototype touch & mouse-friendly controls overlay for Phase 1.
## Forwards input intents to PlayerController and renders prompt/feedback text.

signal move_input_changed(move_vec: Vector2)
signal world_touch_started(position: Vector2)
signal world_touch_moved(position: Vector2)
signal world_touch_ended(position: Vector2)
signal interact_pressed()
signal drop_pressed()
signal cancel_pressed()
signal jump_pressed()
signal camera_toggle_pressed()
signal rack_device_drag_started(target: Node3D, screen_position: Vector2)
signal rack_device_drag_moved(screen_position: Vector2)
signal rack_device_drag_ended(screen_position: Vector2)
signal rack_install_confirm_requested()
signal rack_install_cancel_requested()
signal rack_installed_device_remove_requested()
signal nearby_object_selected(target: Node3D)
signal nearby_action_selected(action: String)
signal nearby_object_zoom_exit_requested()
signal rack_zoom_exit_requested()
signal rack_zoom_rotate_requested()
signal rack_zoom_close_door_requested()
signal rack_zoom_tapped(position: Vector2)
signal rack_zoom_focus_changed(focus_u: float)

@onready var _move_pad: Control = $MovePad
@onready var _move_knob: Panel = $MovePad/MoveKnob
@onready var _world_touch_area: Control = $WorldTouchArea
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
var _world_touch_pointer_id: int = -1
var _feedback_timer: float = 0.0
var _move_vec: Vector2 = Vector2.ZERO
var _nearby_panel: PanelContainer
var _nearby_scroll: ScrollContainer
var _nearby_list: HBoxContainer
var _nearby_empty_label: Label
var _nearby_action_row: HBoxContainer
var _nearby_details_label: Label
var _nearby_actions_scroll: ScrollContainer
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
var _rack_device_panel: PanelContainer
var _rack_device_list: VBoxContainer
var _rack_device_empty_label: Label
var _rack_device_card_targets: Dictionary = {}
var _rack_device_pointer_id: int = -1
var _rack_device_pointer_target: Node3D
var _rack_device_pointer_start: Vector2 = Vector2.ZERO
var _rack_placement_panel: PanelContainer
var _rack_placement_label: Label
var _rack_install_button: Button
var _rack_placement_cancel_button: Button
var _rack_selected_panel: PanelContainer
var _rack_selected_label: Label
var _rack_remove_button: Button
var _nearby_object_zoom_overlay: Control
var _nearby_object_zoom_title: Label


func _ready() -> void:
	_move_pad.gui_input.connect(_on_move_pad_input)
	_world_touch_area.gui_input.connect(_on_world_touch_area_input)
	_interact_button.pressed.connect(func() -> void: interact_pressed.emit())
	_drop_button.pressed.connect(func() -> void: drop_pressed.emit())
	_cancel_button.pressed.connect(func() -> void: cancel_pressed.emit())
	_camera_button.pressed.connect(func() -> void: camera_toggle_pressed.emit())
	_jump_button.pressed.connect(func() -> void: jump_pressed.emit())
	_feedback_label.text = ""
	_center_knob()
	_build_nearby_panel()
	_build_rack_zoom_overlay()
	_build_rack_stage3_panels()
	_build_nearby_object_zoom_overlay()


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
	_world_touch_area.visible = not active
	_prompt_label.visible = not active
	_held_label.visible = not active
	_feedback_label.visible = not active
	_action_buttons.visible = false if active else _interact_button.visible or _drop_button.visible or _cancel_button.visible
	_nearby_panel.visible = false if active else _nearby_panel_open
	if active:
		_set_rack_stage3_panels_visible(false)
	if active:
		_rack_zoom_touch_index = -1
		_reset_move_stick()


func set_nearby_object_zoom_active(active: bool, display_name: String = "") -> void:
	if _nearby_object_zoom_overlay == null:
		return
	_nearby_object_zoom_overlay.visible = active
	_nearby_object_zoom_title.text = display_name
	_move_pad.visible = not active and not (_rack_zoom_overlay != null and _rack_zoom_overlay.visible)
	_world_touch_area.visible = not active and not (_rack_zoom_overlay != null and _rack_zoom_overlay.visible)
	_prompt_label.visible = not active
	_held_label.visible = not active
	_feedback_label.visible = not active
	_action_buttons.visible = false if active else _interact_button.visible or _drop_button.visible or _cancel_button.visible
	_nearby_panel.visible = _nearby_panel_open and not active and not (_rack_zoom_overlay != null and _rack_zoom_overlay.visible)
	if active:
		_reset_move_stick()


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
	_set_rack_stage3_panels_visible(view == "detail")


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
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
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
			button.custom_minimum_size = Vector2(128.0, 40.0)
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
	_nearby_panel_open = not objects.is_empty()
	_nearby_panel.visible = _nearby_panel_open and not (_rack_zoom_overlay.visible or _nearby_object_zoom_overlay.visible)


func set_nearby_actions(actions: Array[Dictionary], details: String = "") -> void:
	for child in _nearby_action_row.get_children():
		_nearby_action_row.remove_child(child)
		child.queue_free()
	_nearby_details_label.text = details
	_nearby_action_row.visible = not actions.is_empty()
	_nearby_actions_scroll.visible = not actions.is_empty()
	_nearby_details_label.visible = not details.is_empty()
	_nearby_panel.offset_bottom = 236.0 if not actions.is_empty() or not details.is_empty() else 176.0
	for action_data in actions:
		var button := Button.new()
		button.text = str(action_data.get("label", "Aksi"))
		button.custom_minimum_size = Vector2(116.0, 40.0)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_on_nearby_action_button_pressed.bind(str(action_data.get("id", ""))))
		_nearby_action_row.add_child(button)


func _build_nearby_panel() -> void:
	_nearby_panel = PanelContainer.new()
	_nearby_panel.name = "NearbyObjectsPanel"
	_nearby_panel.anchor_left = 0.0
	_nearby_panel.anchor_right = 1.0
	_nearby_panel.offset_left = 12.0
	_nearby_panel.offset_right = -12.0
	_nearby_panel.offset_top = 90.0
	_nearby_panel.offset_bottom = 236.0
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
	title.text = "Objek di Sekitar"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_nearby_scroll = ScrollContainer.new()
	_nearby_scroll.custom_minimum_size = Vector2(0.0, 46.0)
	_nearby_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nearby_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_nearby_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(_nearby_scroll)
	_nearby_list = HBoxContainer.new()
	_nearby_list.add_theme_constant_override("separation", 6)
	_nearby_scroll.add_child(_nearby_list)
	_nearby_empty_label = Label.new()
	_nearby_empty_label.text = ""
	_nearby_list.add_child(_nearby_empty_label)

	_nearby_details_label = Label.new()
	_nearby_details_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_nearby_details_label.visible = false
	layout.add_child(_nearby_details_label)
	_nearby_actions_scroll = ScrollContainer.new()
	_nearby_actions_scroll.custom_minimum_size = Vector2(0.0, 44.0)
	_nearby_actions_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nearby_actions_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_nearby_actions_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_nearby_actions_scroll.visible = false
	layout.add_child(_nearby_actions_scroll)
	_nearby_action_row = HBoxContainer.new()
	_nearby_action_row.add_theme_constant_override("separation", 4)
	_nearby_actions_scroll.add_child(_nearby_action_row)


func _on_nearby_object_button_pressed(target: Node3D) -> void:
	if is_instance_valid(target):
		nearby_object_selected.emit(target)


func _on_nearby_action_button_pressed(action: String) -> void:
	nearby_action_selected.emit(action)


func _build_nearby_object_zoom_overlay() -> void:
	_nearby_object_zoom_overlay = Control.new()
	_nearby_object_zoom_overlay.name = "NearbyObjectZoomOverlay"
	_nearby_object_zoom_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_nearby_object_zoom_overlay.visible = false
	_nearby_object_zoom_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nearby_object_zoom_overlay.z_index = 21
	add_child(_nearby_object_zoom_overlay)

	var header := PanelContainer.new()
	header.anchor_left = 0.0
	header.anchor_right = 1.0
	header.offset_left = 12.0
	header.offset_right = -12.0
	header.offset_top = 14.0
	header.offset_bottom = 62.0
	header.mouse_filter = Control.MOUSE_FILTER_STOP
	_nearby_object_zoom_overlay.add_child(header)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	header.add_child(row)
	_nearby_object_zoom_title = Label.new()
	_nearby_object_zoom_title.text = ""
	_nearby_object_zoom_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nearby_object_zoom_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nearby_object_zoom_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(_nearby_object_zoom_title)
	var back_button := Button.new()
	back_button.text = "Kembali"
	back_button.custom_minimum_size = Vector2(104.0, 38.0)
	back_button.focus_mode = Control.FOCUS_NONE
	back_button.pressed.connect(func() -> void: nearby_object_zoom_exit_requested.emit())
	row.add_child(back_button)


func _nearby_display_name(target: Node3D) -> String:
	for property: Dictionary in target.get_property_list():
		if str(property.get("name", "")) == "display_name":
			var value: Variant = target.get("display_name")
			if value is String and not (value as String).is_empty():
				return value
	return target.name


func set_rack_device_items(held_item: Node3D, nearby_devices: Array[Node3D]) -> void:
	if _rack_device_list == null:
		return
	for child in _rack_device_list.get_children():
		_rack_device_list.remove_child(child)
		child.queue_free()
	_rack_device_card_targets.clear()
	var added := 0
	if is_instance_valid(held_item):
		_add_rack_device_card(held_item, "Di tangan")
		added += 1
	for target in nearby_devices:
		if not is_instance_valid(target) or target == held_item:
			continue
		_add_rack_device_card(target, "Di sekitar")
		added += 1
	_rack_device_empty_label.visible = added == 0
	_rack_device_panel.visible = added > 0 and _rack_zoom_active_in_detail()


func set_rack_placement_state(active: bool, label_text: String = "", is_valid: bool = false, can_confirm: bool = false) -> void:
	if _rack_placement_panel == null:
		return
	_rack_placement_panel.visible = active and _rack_zoom_active_in_detail()
	_rack_placement_label.text = label_text
	_rack_placement_label.add_theme_color_override("font_color", Color(0.3, 1.0, 0.38) if is_valid else Color(1.0, 0.34, 0.28))
	_rack_install_button.disabled = not can_confirm
	if active:
		_rack_selected_panel.visible = false


func set_rack_selected_device(display_name: String = "", can_remove: bool = false) -> void:
	if _rack_selected_panel == null:
		return
	_rack_selected_panel.visible = not display_name.is_empty() and _rack_zoom_active_in_detail()
	_rack_selected_label.text = display_name
	_rack_remove_button.disabled = not can_remove
	if _rack_selected_panel.visible:
		_rack_placement_panel.visible = false


func _rack_zoom_active_in_detail() -> bool:
	return _rack_zoom_overlay != null and _rack_zoom_overlay.visible and _rack_zoom_view == "detail"


func _set_rack_stage3_panels_visible(detail_visible: bool) -> void:
	if _rack_device_panel != null:
		_rack_device_panel.visible = detail_visible and not _rack_device_card_targets.is_empty()
	if _rack_placement_panel != null:
		_rack_placement_panel.visible = detail_visible and _rack_placement_panel.visible
	if _rack_selected_panel != null:
		_rack_selected_panel.visible = detail_visible and _rack_selected_panel.visible


func _add_rack_device_card(target: Node3D, location_text: String) -> void:
	var card := Button.new()
	card.custom_minimum_size = Vector2(0.0, 48.0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.focus_mode = Control.FOCUS_NONE
	card.text = "%s\n%s" % [_nearby_display_name(target), location_text]
	card.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	card.gui_input.connect(_on_rack_device_card_input.bind(target, card))
	_rack_device_list.add_child(card)
	_rack_device_card_targets[target.get_instance_id()] = target


func _build_rack_stage3_panels() -> void:
	_rack_device_panel = PanelContainer.new()
	_rack_device_panel.name = "RackDevicePanel"
	_rack_device_panel.anchor_left = 0.0
	_rack_device_panel.anchor_top = 0.0
	_rack_device_panel.anchor_right = 0.0
	_rack_device_panel.anchor_bottom = 0.0
	_rack_device_panel.offset_left = 10.0
	_rack_device_panel.offset_top = 72.0
	_rack_device_panel.offset_right = 204.0
	_rack_device_panel.offset_bottom = 270.0
	_rack_device_panel.visible = false
	_rack_device_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_rack_device_panel.z_index = 24
	_rack_zoom_overlay.add_child(_rack_device_panel)
	var device_layout := VBoxContainer.new()
	device_layout.add_theme_constant_override("separation", 5)
	_rack_device_panel.add_child(device_layout)
	var device_title := Label.new()
	device_title.text = "Perangkat dekat rak"
	device_layout.add_child(device_title)
	var device_scroll := ScrollContainer.new()
	device_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	device_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	device_layout.add_child(device_scroll)
	_rack_device_list = VBoxContainer.new()
	_rack_device_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rack_device_list.add_theme_constant_override("separation", 4)
	device_scroll.add_child(_rack_device_list)
	_rack_device_empty_label = Label.new()
	_rack_device_empty_label.text = "Tidak ada perangkat"
	_rack_device_empty_label.visible = true
	device_layout.add_child(_rack_device_empty_label)

	_rack_placement_panel = PanelContainer.new()
	_rack_placement_panel.name = "RackPlacementPanel"
	_rack_placement_panel.anchor_left = 0.5
	_rack_placement_panel.anchor_right = 0.5
	_rack_placement_panel.anchor_top = 1.0
	_rack_placement_panel.anchor_bottom = 1.0
	_rack_placement_panel.offset_left = -182.0
	_rack_placement_panel.offset_right = 182.0
	_rack_placement_panel.offset_top = -78.0
	_rack_placement_panel.offset_bottom = -10.0
	_rack_placement_panel.visible = false
	_rack_placement_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_rack_placement_panel.z_index = 25
	_rack_zoom_overlay.add_child(_rack_placement_panel)
	var placement_row := HBoxContainer.new()
	placement_row.add_theme_constant_override("separation", 6)
	_rack_placement_panel.add_child(placement_row)
	_rack_placement_label = Label.new()
	_rack_placement_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rack_placement_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rack_placement_label.text = "Seret perangkat ke rail"
	placement_row.add_child(_rack_placement_label)
	_rack_install_button = Button.new()
	_rack_install_button.text = "Pasang"
	_rack_install_button.custom_minimum_size = Vector2(74.0, 42.0)
	_rack_install_button.focus_mode = Control.FOCUS_NONE
	_rack_install_button.pressed.connect(func() -> void: rack_install_confirm_requested.emit())
	placement_row.add_child(_rack_install_button)
	_rack_placement_cancel_button = Button.new()
	_rack_placement_cancel_button.text = "Batal"
	_rack_placement_cancel_button.custom_minimum_size = Vector2(68.0, 42.0)
	_rack_placement_cancel_button.focus_mode = Control.FOCUS_NONE
	_rack_placement_cancel_button.pressed.connect(func() -> void: rack_install_cancel_requested.emit())
	placement_row.add_child(_rack_placement_cancel_button)

	_rack_selected_panel = PanelContainer.new()
	_rack_selected_panel.name = "RackSelectedDevicePanel"
	_rack_selected_panel.anchor_left = 0.5
	_rack_selected_panel.anchor_right = 0.5
	_rack_selected_panel.anchor_top = 1.0
	_rack_selected_panel.anchor_bottom = 1.0
	_rack_selected_panel.offset_left = -150.0
	_rack_selected_panel.offset_right = 150.0
	_rack_selected_panel.offset_top = -70.0
	_rack_selected_panel.offset_bottom = -10.0
	_rack_selected_panel.visible = false
	_rack_selected_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_rack_selected_panel.z_index = 25
	_rack_zoom_overlay.add_child(_rack_selected_panel)
	var selected_row := HBoxContainer.new()
	selected_row.add_theme_constant_override("separation", 6)
	_rack_selected_panel.add_child(selected_row)
	_rack_selected_label = Label.new()
	_rack_selected_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rack_selected_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	selected_row.add_child(_rack_selected_label)
	_rack_remove_button = Button.new()
	_rack_remove_button.text = "Lepas"
	_rack_remove_button.custom_minimum_size = Vector2(82.0, 42.0)
	_rack_remove_button.focus_mode = Control.FOCUS_NONE
	_rack_remove_button.pressed.connect(func() -> void: rack_installed_device_remove_requested.emit())
	selected_row.add_child(_rack_remove_button)


func _on_rack_device_card_input(event: InputEvent, target: Node3D, card: Control) -> void:
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _rack_device_pointer_id == -1:
			_rack_device_pointer_id = touch.index
			_rack_device_pointer_target = target
			_rack_device_pointer_start = touch.position
			rack_device_drag_started.emit(target, card.get_global_transform_with_canvas() * touch.position)
			card.accept_event()
		elif not touch.pressed and touch.index == _rack_device_pointer_id:
			rack_device_drag_ended.emit(card.get_global_transform_with_canvas() * touch.position)
			_rack_device_pointer_id = -1
			_rack_device_pointer_target = null
			card.accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _rack_device_pointer_id:
			rack_device_drag_moved.emit(card.get_global_transform_with_canvas() * drag.position)
			card.accept_event()
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed and _rack_device_pointer_id == -1:
				_rack_device_pointer_id = 99
				_rack_device_pointer_target = target
				_rack_device_pointer_start = button.position
				rack_device_drag_started.emit(target, card.get_global_transform_with_canvas() * button.position)
			elif not button.pressed and _rack_device_pointer_id == 99:
				rack_device_drag_ended.emit(card.get_global_transform_with_canvas() * button.position)
				_rack_device_pointer_id = -1
				_rack_device_pointer_target = null
			card.accept_event()
	elif event is InputEventMouseMotion and _rack_device_pointer_id == 99:
		var motion := event as InputEventMouseMotion
		rack_device_drag_moved.emit(card.get_global_transform_with_canvas() * motion.position)
		card.accept_event()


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


func _on_world_touch_area_input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _world_touch_pointer_id == -1:
			_world_touch_pointer_id = touch.index
			world_touch_started.emit(_world_touch_to_viewport(touch.position))
		elif not touch.pressed and touch.index == _world_touch_pointer_id:
			world_touch_ended.emit(_world_touch_to_viewport(touch.position))
			_world_touch_pointer_id = -1
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _world_touch_pointer_id:
			world_touch_moved.emit(_world_touch_to_viewport(drag.position))
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				_world_touch_pointer_id = 99
				world_touch_started.emit(_world_touch_to_viewport(button.position))
			elif _world_touch_pointer_id == 99:
				world_touch_ended.emit(_world_touch_to_viewport(button.position))
				_world_touch_pointer_id = -1
	elif event is InputEventMouseMotion and _world_touch_pointer_id == 99:
		var motion := event as InputEventMouseMotion
		world_touch_moved.emit(_world_touch_to_viewport(motion.position))


func _world_touch_to_viewport(local_position: Vector2) -> Vector2:
	return _world_touch_area.get_global_transform_with_canvas() * local_position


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


func _center_knob() -> void:
	_center_move_knob()


func _center_move_knob() -> void:
	if _move_pad != null and _move_knob != null:
		_move_knob.position = (_move_pad.size - _move_knob.size) * 0.5
