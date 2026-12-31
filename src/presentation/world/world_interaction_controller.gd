extends Node3D

const RackController = preload("res://src/presentation/world/rack_controller.gd")
const RACK_ZOOM_VISIBLE_UNITS := 12
const RACK_ZOOM_INITIAL_BOTTOM_U := 16

@onready var _player: PlayerController = $Player
@onready var _hud: TouchControlsHud = $TouchControlsHud
@onready var _switch: NetworkSwitchController = $Switch
@onready var _switch24: Node = $Switch24
@onready var _pdu: PduController = $Pdu
@onready var _rack: Node = $Rack

var _carry_state := CarryState.new()
var _registered_carryables: Dictionary = {}
var _held_node: Node3D = null
var _held_original_parent: Node = null
var _held_cancel_parent: Node = null
var _held_cancel_transform: Transform3D = Transform3D.IDENTITY
var _held_origin_rack_u: int = 0
var _held_origin_rack_side: String = ""
var _placement_ghost: Node3D = null
var _placement_valid: bool = false
var _placement_screen_position: Vector2 = Vector2.ZERO
var _placement_has_screen_position: bool = false
var _placement_dragging: bool = false
var _ghost_materials: Array[StandardMaterial3D] = []
var _rack_placement_active: bool = false
var _rack_placement_dragging: bool = false
var _rack_placement_released: bool = false
var _rack_placement_target: Node3D
var _rack_placement_start_screen: Vector2 = Vector2.ZERO
var _rack_placement_screen_position: Vector2 = Vector2.ZERO
var _rack_placement_valid: bool = false
var _rack_placement_reason: String = ""
var _rack_placement_u: int = 1
var _rack_placement_side: String = "front"
var _rack_placement_ear_offset: float = 0.0
var _rack_placement_label: Label3D
var _rack_selected_device: Node3D
var _nearby_refresh_timer: float = 0.0
var _nearby_objects: Array[Node3D] = []
var _nearby_selected: Node3D
var _nearby_highlight_overlays: Dictionary = {}
var _nearby_selection_material: StandardMaterial3D
var _nearby_object_zoom_active: bool = false
var _nearby_object_zoom_target: Node3D
var _nearby_object_zoom_camera: Camera3D
var _nearby_object_zoom_previous_camera: Camera3D
var _nearby_zoom_player_physics_was_enabled: bool = true
var _nearby_zoom_player_input_was_enabled: bool = true
var _nearby_zoom_player_model: Node3D
var _nearby_zoom_player_model_was_visible: bool = true
var _nearby_zoom_reticle: CanvasLayer
var _nearby_zoom_reticle_was_visible: bool = true
var _nearby_zoom_mouse_mode: int = Input.MOUSE_MODE_VISIBLE
var _rack_zoom_active: bool = false
var _rack_zoom_side: String = "front"
var _rack_zoom_view: String = "overview"
var _rack_zoom_bottom_u: int = RACK_ZOOM_INITIAL_BOTTOM_U
var _rack_zoom_closing: bool = false
var _rack_zoom_camera: Camera3D
var _rack_zoom_previous_camera: Camera3D
var _rack_zoom_player_physics_was_enabled: bool = true
var _rack_zoom_player_input_was_enabled: bool = true
var _rack_zoom_player_model: Node3D
var _rack_zoom_player_model_was_visible: bool = true
var _rack_zoom_reticle: CanvasLayer
var _rack_zoom_reticle_was_visible: bool = true
var _rack_zoom_mouse_mode: int = Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	_hud.move_input_changed.connect(_player.set_move_input)
	_hud.world_touch_started.connect(_on_world_touch_started)
	_hud.world_touch_moved.connect(_on_world_touch_moved)
	_hud.world_touch_ended.connect(_on_world_touch_ended)
	_hud.interact_pressed.connect(_player.request_interact)
	_hud.drop_pressed.connect(_player.request_drop)
	_hud.cancel_pressed.connect(_on_cancel_pressed)
	_hud.jump_pressed.connect(_player.request_jump)
	_hud.camera_toggle_pressed.connect(_player.toggle_camera_mode)
	_hud.rack_device_drag_started.connect(_on_rack_device_drag_started)
	_hud.rack_device_drag_moved.connect(_on_rack_device_drag_moved)
	_hud.rack_device_drag_ended.connect(_on_rack_device_drag_ended)
	_hud.rack_install_confirm_requested.connect(_confirm_rack_install)
	_hud.rack_install_cancel_requested.connect(_on_rack_install_cancel_requested)
	_hud.rack_installed_device_remove_requested.connect(_on_rack_installed_device_remove_requested)
	_hud.nearby_object_selected.connect(_on_nearby_object_selected)
	_hud.nearby_action_selected.connect(_on_nearby_action_selected)
	_hud.nearby_object_zoom_exit_requested.connect(_exit_nearby_object_zoom)
	_hud.rack_zoom_exit_requested.connect(_exit_rack_zoom)
	_hud.rack_zoom_rotate_requested.connect(_rotate_rack_zoom_side)
	_hud.rack_zoom_close_door_requested.connect(_close_rack_zoom_door)
	_hud.rack_zoom_tapped.connect(_on_rack_zoom_tapped)
	_hud.rack_zoom_focus_changed.connect(_on_rack_zoom_focus_changed)
	_player.focused_target_changed.connect(_on_focused_target_changed)
	_player.interact_requested.connect(_on_interact_requested)
	_player.drop_requested.connect(_on_pickup_drop_requested)
	_player.camera_mode_changed.connect(_on_camera_mode_changed)
	_nearby_selection_material = StandardMaterial3D.new()
	_nearby_selection_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_nearby_selection_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_nearby_selection_material.no_depth_test = true
	_nearby_selection_material.albedo_color = Color(0.1, 1.0, 0.28, 0.26)
	_nearby_selection_material.emission_enabled = true
	_nearby_selection_material.emission = Color(0.08, 1.0, 0.18)
	_refresh_held_text()
	_on_camera_mode_changed(_player.get_camera_mode())
	_on_focused_target_changed(_player.get_focused_target())
	_update_context_actions()


func _process(delta: float) -> void:
	if _rack_zoom_active:
		_update_rack_zoom_camera()
		_update_rack_zoom_transition()
		if _rack_placement_active:
			_update_rack_placement_preview()
		return
	if _nearby_object_zoom_active:
		_update_nearby_object_zoom_camera()
		return
	if _held_node != null and is_instance_valid(_held_node):
		_update_placement_preview()
	elif _player.get_focused_target() == _rack:
		_on_focused_target_changed(_rack)
	_nearby_refresh_timer -= delta
	if _nearby_refresh_timer <= 0.0:
		_refresh_nearby_objects()
		_nearby_refresh_timer = 0.25
	_update_context_actions()


func _on_world_touch_started(screen_position: Vector2) -> void:
	if _rack_zoom_active or _held_node == null or _placement_ghost == null:
		return
	_placement_dragging = true
	_placement_has_screen_position = true
	_placement_screen_position = screen_position
	_update_placement_preview()


func _on_world_touch_moved(screen_position: Vector2) -> void:
	if not _placement_dragging or _placement_ghost == null:
		return
	_placement_has_screen_position = true
	_placement_screen_position = screen_position
	_update_placement_preview()


func _on_world_touch_ended(screen_position: Vector2) -> void:
	if not _placement_dragging or _placement_ghost == null:
		return
	_placement_has_screen_position = true
	_placement_screen_position = screen_position
	_placement_dragging = false
	_update_placement_preview()


func _on_interact_requested(target: Node) -> void:
	if target == _rack:
		_enter_rack_zoom()
	elif target == _switch:
		if _switch.get_power() == NetworkSwitchController.Power.OFF:
			_switch.set_power(NetworkSwitchController.Power.BOOTING)
			_hud.show_feedback("Switch 8 port mulai booting.")
		else:
			_switch.set_power(NetworkSwitchController.Power.OFF)
			_hud.show_feedback("Switch 8 port dimatikan.")
	elif target == _switch24:
		if int(_switch24.get("power")) == 0:
			_switch24.call("set_power", 1)
			_hud.show_feedback("Switch 24 port mulai booting.")
		else:
			_switch24.call("set_power", 0)
			_hud.show_feedback("Switch 24 port dimatikan.")
	elif target == _pdu:
		if _pdu.power == PduController.Power.OFF:
			_pdu.set_power(PduController.Power.BOOTING)
			_hud.show_feedback("PDU mulai booting.")
		else:
			_pdu.set_power(PduController.Power.OFF)
			_hud.show_feedback("PDU dimatikan.")
	else:
		_hud.show_feedback("Arahkan ke switch terlebih dahulu.", true)


func _enter_rack_zoom() -> void:
	if _rack_zoom_active:
		return
	_rack_zoom_active = true
	_rack_zoom_closing = false
	var to_player: Vector3 = _player.global_position - (_rack as Node3D).global_position
	_rack_zoom_side = "front" if to_player.dot(_rack.global_basis.z) >= 0.0 else "rear"
	_rack_zoom_bottom_u = RACK_ZOOM_INITIAL_BOTTOM_U
	var rack_type := int(_rack.get("rack_type"))
	var door_states: Dictionary = _rack.get("doors")
	_rack_zoom_view = "detail" if rack_type == RackController.RackType.OPEN_RACK else "overview"
	if rack_type == RackController.RackType.CABINET and int(door_states[_rack_zoom_side]) == RackController.Door.OPEN and bool(_rack.call("is_door_animation_complete", _rack_zoom_side)):
		_rack_zoom_view = "detail"

	_rack_zoom_previous_camera = get_viewport().get_camera_3d()
	if _rack_zoom_previous_camera == null:
		_rack_zoom_previous_camera = _player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	_rack_zoom_player_physics_was_enabled = _player.is_physics_processing()
	_rack_zoom_player_input_was_enabled = _player.is_processing_unhandled_input()
	_rack_zoom_mouse_mode = Input.mouse_mode
	_player.velocity = Vector3.ZERO
	_player.set_move_input(Vector2.ZERO)
	_player.set_look_input(Vector2.ZERO)
	var idle_animation := _player.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if idle_animation != null and idle_animation.has_animation("idle"):
		idle_animation.play("idle", 0.2)
	_rack_zoom_player_model = _player.get_node_or_null("Model") as Node3D
	if _rack_zoom_player_model != null:
		_rack_zoom_player_model_was_visible = _rack_zoom_player_model.visible
		_rack_zoom_player_model.visible = false
	_player.set_physics_process(false)
	_player.set_process_unhandled_input(false)

	_rack_zoom_reticle = get_node_or_null("TargetReticle") as CanvasLayer
	if _rack_zoom_reticle != null:
		_rack_zoom_reticle_was_visible = _rack_zoom_reticle.visible
		_rack_zoom_reticle.visible = false
	_clear_nearby_selection()
	_hud.set_rack_zoom_active(true)
	_create_rack_zoom_camera()
	_update_rack_zoom_camera()
	_update_rack_zoom_hud()
	_rack_selected_device = null
	_hud.set_rack_selected_device()
	_refresh_nearby_objects()
	_refresh_rack_device_panel()
	if _placement_ghost != null:
		_placement_ghost.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _create_rack_zoom_camera() -> void:
	if _rack_zoom_camera != null and is_instance_valid(_rack_zoom_camera):
		_rack_zoom_camera.queue_free()
	_rack_zoom_camera = Camera3D.new()
	_rack_zoom_camera.name = "RackZoomCamera"
	_rack_zoom_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_rack_zoom_camera.current = false
	add_child(_rack_zoom_camera)
	var fill_light := OmniLight3D.new()
	fill_light.name = "RackZoomFillLight"
	fill_light.position = Vector3(0.0, 0.2, -0.12)
	fill_light.light_energy = 1.35
	fill_light.omni_range = 4.0
	fill_light.shadow_enabled = false
	_rack_zoom_camera.add_child(fill_light)
	_rack_zoom_camera.make_current()


func _update_rack_zoom_camera() -> void:
	if not is_instance_valid(_rack_zoom_camera):
		return
	var u1_name := "Slot_Rear_U1" if _rack_zoom_side == "rear" else "Slot_U1"
	var u42_name := "Slot_Rear_U42" if _rack_zoom_side == "rear" else "Slot_U42"
	var u1 := _rack.call("_part", u1_name) as Node3D
	var u42 := _rack.call("_part", u42_name) as Node3D
	if u1 == null or u42 == null:
		return
	var target := Vector3.ZERO
	var view_size := 2.25
	if _rack_zoom_view == "detail":
		var center_u := float(_rack_zoom_bottom_u) + (float(RACK_ZOOM_VISIBLE_UNITS) - 1.0) * 0.5
		target = u1.global_position + _rack.global_basis.y * ((center_u - 1.0) * RackController.U_METERS)
		view_size = 0.66
	else:
		target = (u1.global_position + u42.global_position) * 0.5
		view_size = 2.2
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect := viewport_size.x / maxf(viewport_size.y, 1.0)
	var minimum_width := 0.72 if _rack_zoom_view == "detail" else 0.74
	_rack_zoom_camera.size = maxf(view_size, minimum_width / maxf(aspect, 0.1))
	var side_direction: Vector3 = (_rack as Node3D).global_basis.z.normalized() * (1.0 if _rack_zoom_side == "front" else -1.0)
	_rack_zoom_camera.global_position = target + side_direction * 1.2
	_rack_zoom_camera.look_at(target, Vector3.UP)


func _update_rack_zoom_transition() -> void:
	var previous_view := _rack_zoom_view
	var rack_type := int(_rack.get("rack_type"))
	if rack_type == RackController.RackType.OPEN_RACK:
		_rack_zoom_view = "detail"
		_rack_zoom_closing = false
		_update_rack_zoom_hud()
		return
	var door_states: Dictionary = _rack.get("doors")
	var state := int(door_states[_rack_zoom_side])
	var animation_done := bool(_rack.call("is_door_animation_complete", _rack_zoom_side))
	if _rack_zoom_closing:
		if animation_done:
			_rack_zoom_view = "overview"
			_rack_zoom_closing = false
	elif state == RackController.Door.OPEN and animation_done:
		_rack_zoom_view = "detail"
	else:
		_rack_zoom_view = "overview"
	_update_rack_zoom_hud()
	if previous_view != _rack_zoom_view:
		if _rack_zoom_view == "detail":
			_refresh_rack_device_panel()
		else:
			_clear_rack_placement(false)
			_rack_selected_device = null
			_hud.set_rack_selected_device()
			if _placement_ghost != null:
				_placement_ghost.visible = false


func _update_rack_zoom_hud() -> void:
	_hud.set_rack_zoom_state(int(_rack.get("rack_type")), _rack_zoom_side, _rack_zoom_view, _rack_zoom_bottom_u, _rack_zoom_closing)


func _rotate_rack_zoom_side() -> void:
	if not _rack_zoom_active:
		return
	_clear_rack_placement(false)
	_rack_selected_device = null
	_hud.set_rack_selected_device()
	_rack_zoom_side = "rear" if _rack_zoom_side == "front" else "front"
	_rack_zoom_closing = false
	_update_rack_zoom_transition()
	_update_rack_zoom_camera()


func _close_rack_zoom_door() -> void:
	if not _rack_zoom_active or int(_rack.get("rack_type")) != RackController.RackType.CABINET:
		return
	var door_states: Dictionary = _rack.get("doors")
	if int(door_states[_rack_zoom_side]) != RackController.Door.OPEN:
		return
	_clear_rack_placement(false)
	_rack_selected_device = null
	_hud.set_rack_selected_device()
	_rack_zoom_closing = bool(_rack.call("set_door", _rack_zoom_side, RackController.Door.CLOSED))
	_update_rack_zoom_hud()


func _on_rack_zoom_focus_changed(focus_u: float) -> void:
	if not _rack_zoom_active or _rack_zoom_view != "detail":
		return
	_rack_zoom_bottom_u = clampi(roundi(focus_u - 5.5), 1, RackController.UNITS - RACK_ZOOM_VISIBLE_UNITS + 1)
	_update_rack_zoom_camera()
	_update_rack_zoom_hud()


func _on_rack_zoom_tapped(viewport_position: Vector2) -> void:
	if not _rack_zoom_active or not is_instance_valid(_rack_zoom_camera):
		return
	if _rack_zoom_view == "detail":
		_select_installed_rack_device_at(viewport_position)
		return
	var ray_origin := _rack_zoom_camera.project_ray_origin(viewport_position)
	var ray_end := ray_origin + _rack_zoom_camera.project_ray_normal(viewport_position) * 5.0
	var exclusions: Array[RID] = [_player.get_rid()]
	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_end, 0xFFFFFFFF, exclusions)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider: Object = hit.get("collider")
	if not collider is Node or not (collider as Node).has_meta("interactable_owner"):
		return
	var area := collider as Node
	if area.get_meta("interactable_owner") != _rack:
		return
	var part := str(area.get_meta("rack_part", ""))
	if part == "front_handle" or part == "rear_handle":
		_toggle_rack_handle("front" if part == "front_handle" else "rear")
	elif part == "front_door" or part == "rear_door":
		_toggle_rack_door("front" if part == "front_door" else "rear")
	_update_rack_zoom_transition()


func _select_installed_rack_device_at(viewport_position: Vector2) -> void:
	var ray_origin := _rack_zoom_camera.project_ray_origin(viewport_position)
	var ray_end := ray_origin + _rack_zoom_camera.project_ray_normal(viewport_position) * 5.0
	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_end, 1, [_player.get_rid()])
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var selected: Node3D
	if not hit.is_empty():
		var collider := hit.get("collider") as Node
		var owner := _get_interactable_owner(collider)
		if owner == _rack and collider != null and collider.has_meta("rack_part"):
			var rack_part := str(collider.get_meta("rack_part", ""))
			if rack_part.begins_with("slot_"):
				var pieces := rack_part.split("_")
				if pieces.size() >= 3:
					selected = _rack.call("get_installed_device", int(pieces[2]), pieces[1]) as Node3D
		elif owner is Node3D and _rack.is_ancestor_of(owner):
			selected = owner as Node3D
	if selected != null and not _is_rack_mountable_device(selected):
		selected = null
	_rack_selected_device = selected
	if selected == null:
		_hud.set_rack_selected_device()
	else:
		_hud.set_rack_selected_device(_get_display_name(selected), not _carry_state.is_holding_item())


func _find_installed_rack_slot(device: Node3D) -> String:
	for side: String in ["front", "rear"]:
		for unit in range(1, RackController.UNITS + 1):
			if _rack.call("get_installed_device", unit, side) == device:
				return "slot_%s_%d" % [side, unit]
	return ""


func _is_rack_mountable_device(target: Node) -> bool:
	return target is NetworkSwitch24Controller or target is PduController or target is NetworkSwitchController


func _exit_rack_zoom() -> void:
	if not _rack_zoom_active:
		return
	_clear_rack_placement(false)
	_rack_selected_device = null
	_hud.set_rack_selected_device()
	_rack_zoom_active = false
	if _rack_zoom_camera != null and is_instance_valid(_rack_zoom_camera):
		_rack_zoom_camera.queue_free()
	_rack_zoom_camera = null
	if _rack_zoom_previous_camera != null and is_instance_valid(_rack_zoom_previous_camera):
		_rack_zoom_previous_camera.make_current()
	_rack_zoom_previous_camera = null
	if _rack_zoom_reticle != null and is_instance_valid(_rack_zoom_reticle):
		_rack_zoom_reticle.visible = _rack_zoom_reticle_was_visible
	_rack_zoom_reticle = null
	if _rack_zoom_player_model != null and is_instance_valid(_rack_zoom_player_model):
		_rack_zoom_player_model.visible = _rack_zoom_player_model_was_visible
	_rack_zoom_player_model = null
	_hud.set_rack_zoom_active(false)
	_player.set_physics_process(_rack_zoom_player_physics_was_enabled)
	_player.set_process_unhandled_input(_rack_zoom_player_input_was_enabled)
	_player.set_move_input(Vector2.ZERO)
	_player.set_look_input(Vector2.ZERO)
	Input.mouse_mode = _rack_zoom_mouse_mode
	if _placement_ghost != null and is_instance_valid(_placement_ghost):
		_placement_ghost.visible = true
		_placement_has_screen_position = false
		_update_placement_preview()
	_player.call("_update_focus_target")
	_on_focused_target_changed(_player.get_focused_target())
	_update_context_actions()
	_refresh_nearby_objects()


func _enter_nearby_object_zoom(target: Node3D) -> void:
	if _nearby_object_zoom_active or not is_instance_valid(target):
		return
	_nearby_object_zoom_active = true
	_nearby_object_zoom_target = target
	_nearby_object_zoom_previous_camera = get_viewport().get_camera_3d()
	if _nearby_object_zoom_previous_camera == null:
		_nearby_object_zoom_previous_camera = _player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	_nearby_zoom_player_physics_was_enabled = _player.is_physics_processing()
	_nearby_zoom_player_input_was_enabled = _player.is_processing_unhandled_input()
	_nearby_zoom_mouse_mode = Input.mouse_mode
	_player.velocity = Vector3.ZERO
	_player.set_move_input(Vector2.ZERO)
	_player.set_look_input(Vector2.ZERO)
	_nearby_zoom_player_model = _player.get_node_or_null("Model") as Node3D
	if _nearby_zoom_player_model != null:
		_nearby_zoom_player_model_was_visible = _nearby_zoom_player_model.visible
		_nearby_zoom_player_model.visible = false
	_player.set_physics_process(false)
	_player.set_process_unhandled_input(false)
	_nearby_zoom_reticle = get_node_or_null("TargetReticle") as CanvasLayer
	if _nearby_zoom_reticle != null:
		_nearby_zoom_reticle_was_visible = _nearby_zoom_reticle.visible
		_nearby_zoom_reticle.visible = false
	_hud.set_nearby_object_zoom_active(true, _get_display_name(target))
	_create_nearby_object_zoom_camera()
	_update_nearby_object_zoom_camera()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _create_nearby_object_zoom_camera() -> void:
	if _nearby_object_zoom_camera != null and is_instance_valid(_nearby_object_zoom_camera):
		_nearby_object_zoom_camera.queue_free()
	_nearby_object_zoom_camera = Camera3D.new()
	_nearby_object_zoom_camera.name = "NearbyObjectZoomCamera"
	_nearby_object_zoom_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_nearby_object_zoom_camera.near = 0.02
	_nearby_object_zoom_camera.far = 100.0
	add_child(_nearby_object_zoom_camera)
	var fill_light := OmniLight3D.new()
	fill_light.name = "NearbyObjectZoomFillLight"
	fill_light.position = Vector3(0.0, 0.0, -0.1)
	fill_light.light_energy = 1.2
	fill_light.omni_range = 3.0
	fill_light.shadow_enabled = false
	_nearby_object_zoom_camera.add_child(fill_light)
	_nearby_object_zoom_camera.make_current()


func _update_nearby_object_zoom_camera() -> void:
	if not is_instance_valid(_nearby_object_zoom_camera) or not is_instance_valid(_nearby_object_zoom_target):
		return
	var bounds := _get_visual_bounds(_nearby_object_zoom_target)
	var center := _nearby_object_zoom_target.to_global(bounds.position + bounds.size * 0.5)
	var horizontal_extent := maxf(bounds.size.x, bounds.size.z)
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect := viewport_size.x / maxf(viewport_size.y, 1.0)
	var wanted_height := maxf(bounds.size.y * 1.8, 0.35)
	var wanted_width := maxf(horizontal_extent * 1.55, 0.35)
	_nearby_object_zoom_camera.size = maxf(wanted_height, wanted_width / maxf(aspect, 0.2))
	var back_direction := Vector3(0.4, 0.65, 0.65)
	if is_instance_valid(_nearby_object_zoom_previous_camera):
		back_direction = _nearby_object_zoom_previous_camera.global_basis.z.normalized()
	var distance := maxf(bounds.size.length() * 2.0, 1.0)
	_nearby_object_zoom_camera.global_position = center + back_direction * distance
	_nearby_object_zoom_camera.look_at(center, Vector3.UP)


func _exit_nearby_object_zoom() -> void:
	if not _nearby_object_zoom_active:
		return
	_nearby_object_zoom_active = false
	if _nearby_object_zoom_camera != null and is_instance_valid(_nearby_object_zoom_camera):
		_nearby_object_zoom_camera.queue_free()
	_nearby_object_zoom_camera = null
	if is_instance_valid(_nearby_object_zoom_previous_camera):
		_nearby_object_zoom_previous_camera.make_current()
	_nearby_object_zoom_previous_camera = null
	if is_instance_valid(_nearby_zoom_reticle):
		_nearby_zoom_reticle.visible = _nearby_zoom_reticle_was_visible
	_nearby_zoom_reticle = null
	if is_instance_valid(_nearby_zoom_player_model):
		_nearby_zoom_player_model.visible = _nearby_zoom_player_model_was_visible
	_nearby_zoom_player_model = null
	_hud.set_nearby_object_zoom_active(false)
	_player.set_physics_process(_nearby_zoom_player_physics_was_enabled)
	_player.set_process_unhandled_input(_nearby_zoom_player_input_was_enabled)
	_player.set_move_input(Vector2.ZERO)
	_player.set_look_input(Vector2.ZERO)
	Input.mouse_mode = _nearby_zoom_mouse_mode
	_nearby_object_zoom_target = null
	_nearby_refresh_timer = 0.0
	_player.call("_update_focus_target")
	_on_focused_target_changed(_player.get_focused_target())
	_update_context_actions()
	_refresh_nearby_objects()


func _on_pickup_drop_requested() -> void:
	var held_id := _carry_state.get_held_item_id()
	if held_id != "":
		if _held_node is RJ45Cable:
			var cable := _held_node as RJ45Cable
			var cable_drop_result: InteractionResult = _carry_state.try_drop()
			if cable_drop_result.ok:
				cable.release(0)
				_reparent_held_node(_player.get_drop_world_position())
				cable.call("_reset_points")
				_set_target_collidable(_held_node, true)
				_held_node = null
				_held_original_parent = null
				_clear_held_origin()
				_remove_placement_ghost()
			_hud.show_feedback(cable_drop_result.message, not cable_drop_result.ok)
			_refresh_held_text()
			_on_focused_target_changed(_player.get_focused_target())
			return
		if not _placement_valid or _placement_ghost == null:
			_hud.show_feedback("Arahkan ghost hijau ke permukaan yang kosong untuk menaruh objek.", true)
			return
		var result: InteractionResult = _carry_state.try_drop()
		if result.ok:
			var placement_position := _placement_ghost.global_position
			_reparent_held_node(placement_position)
			_set_target_collidable(_held_node, true)
			_held_node = null
			_held_original_parent = null
			_clear_held_origin()
			_remove_placement_ghost()
		_hud.show_feedback(result.message, not result.ok)
		_refresh_held_text()
		_on_focused_target_changed(_player.get_focused_target())
		return

	var target := _player.get_focused_target()
	if target == _rack:
		_hud.show_feedback("Buka tampilan rack untuk memilih perangkat terpasang.", true)
		return
	_pick_up_target(target)


func _pick_up_target(target: Node, rack_origin_part: String = "") -> void:
	if not _is_carryable(target):
		_hud.show_feedback("Arahkan ke benda yang bisa diambil terlebih dahulu.", true)
		return

	var target_3d := target as Node3D
	var item_id := _register_carryable(target_3d)
	var pickup_result: InteractionResult = _carry_state.try_pick_up(item_id)
	if pickup_result.ok:
		_held_node = target_3d
		_held_original_parent = target_3d.get_parent()
		_held_cancel_parent = target_3d.get_parent()
		_held_cancel_transform = target_3d.global_transform
		_held_origin_rack_u = 0
		_held_origin_rack_side = ""
		if _held_original_parent == _rack:
			var pieces := rack_origin_part.split("_")
			if pieces.size() >= 3 and pieces[0] == "slot":
				_held_origin_rack_side = pieces[1]
				_held_origin_rack_u = int(pieces[2])
			if not bool(_rack.call("remove", target_3d)):
				_hud.show_feedback("Perangkat gagal dilepas dari rack.", true)
				return
			_held_original_parent = self
		_reparent_node_to_hold_anchor(target_3d)
		_set_target_collidable(target_3d, false)
		if target_3d is RJ45Cable:
			(target_3d as RJ45Cable).hold(0, _player.get_hold_anchor())
		else:
			_create_placement_ghost(target_3d)
			if _rack_zoom_active and _placement_ghost != null:
				_placement_ghost.visible = false
	_hud.show_feedback(pickup_result.message, not pickup_result.ok)
	_refresh_held_text()
	_on_focused_target_changed(_player.get_focused_target())
	if _hud.is_nearby_panel_open():
		_refresh_nearby_objects()


func _on_cancel_pressed() -> void:
	if _held_node != null and is_instance_valid(_held_node):
		_cancel_held_object()


func _cancel_held_object() -> void:
	if _held_node == null or not is_instance_valid(_held_node):
		return
	var item_name := _get_display_name(_held_node)
	var result: InteractionResult = _carry_state.try_drop()
	if not result.ok:
		_hud.show_feedback(result.message, true)
		return
	if _held_node is RJ45Cable:
		(_held_node as RJ45Cable).release(0)

	var restored_to_rack := false
	if _held_cancel_parent == _rack and _held_origin_rack_u > 0 and not _held_origin_rack_side.is_empty():
		var script_path: String = _held_node.get_script().resource_path
		var ear_offset := 117.0 if script_path.ends_with("switch_controller_24.gd") else 51.0
		restored_to_rack = bool(_rack.call("install", _held_node, _held_origin_rack_u, ear_offset, _held_origin_rack_side, 1))
	if not restored_to_rack:
		_restore_held_node_to_origin()
		if _held_node is RJ45Cable:
			(_held_node as RJ45Cable).call("_reset_points")
	_set_target_collidable(_held_node, true)
	_held_node = null
	_held_original_parent = null
	_clear_held_origin()
	_remove_placement_ghost()
	_refresh_held_text()
	_hud.show_feedback("Batal. %s kembali ke posisi awal." % item_name)
	_clear_rack_placement(false)
	_on_focused_target_changed(_player.get_focused_target())
	if _rack_zoom_active:
		_refresh_rack_device_panel()


func _restore_held_node_to_origin() -> void:
	if _held_node == null:
		return
	var destination_parent := _held_cancel_parent if is_instance_valid(_held_cancel_parent) else self
	var old_parent := _held_node.get_parent()
	if old_parent != destination_parent:
		if old_parent != null:
			old_parent.remove_child(_held_node)
		destination_parent.add_child(_held_node)
	_held_node.global_transform = _held_cancel_transform


func _clear_held_origin() -> void:
	_held_cancel_parent = null
	_held_cancel_transform = Transform3D.IDENTITY
	_held_origin_rack_u = 0
	_held_origin_rack_side = ""


func _update_context_actions() -> void:
	if _rack_zoom_active:
		_hud.set_context_actions()
		return
	var interact_text := ""
	var item_text := ""
	var show_cancel := false
	var target := _player.get_focused_target()
	if _carry_state.is_holding_item():
		item_text = "Taruh"
		show_cancel = true
		if target == _rack:
			interact_text = "Interaksi"
	elif target == _rack:
		interact_text = "Interaksi"
	_hud.set_context_actions(interact_text, item_text, show_cancel)


func _refresh_nearby_objects() -> void:
	var candidates: Array[Node3D] = []
	for candidate in get_tree().get_nodes_in_group("interactable"):
		if not candidate is Node3D:
			continue
		var target := candidate as Node3D
		if not is_instance_valid(target) or not _is_nearby_panel_candidate(target):
			continue
		if target == _held_node or target == _placement_ghost:
			continue
		if _rack.is_ancestor_of(target) or _player.is_ancestor_of(target):
			continue
		var point := _nearby_target_point(target)
		if _player.global_position.distance_to(point) > _player.interact_distance:
			continue
		if not _has_nearby_line_of_sight(target, point):
			continue
		candidates.append(target)
	candidates.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return _player.global_position.distance_squared_to(a.global_position) < _player.global_position.distance_squared_to(b.global_position)
	)
	_nearby_objects = candidates
	if _nearby_selected != null and (not is_instance_valid(_nearby_selected) or not _nearby_objects.has(_nearby_selected)):
		_clear_nearby_selection()
	_hud.set_nearby_objects(_nearby_objects, _nearby_selected)


func _is_nearby_panel_candidate(target: Node3D) -> bool:
	return target is NetworkSwitchController or target is NetworkSwitch24Controller or target is PduController or target is RJ45Cable


func _nearby_target_point(target: Node3D) -> Vector3:
	var collision_nodes := target.find_children("*", "CollisionShape3D", true, false)
	for collision_node in collision_nodes:
		var collision := collision_node as CollisionShape3D
		if collision.shape != null and not collision.disabled:
			return collision.global_position
	var bounds := _get_visual_bounds(target)
	return target.to_global(bounds.position + bounds.size * 0.5)


func _has_nearby_line_of_sight(target: Node3D, target_point: Vector3) -> bool:
	var ray_origin := _player.global_position + Vector3.UP * 1.2
	if ray_origin.distance_to(target_point) <= 0.05:
		return true
	var exclusions: Array[RID] = [_player.get_rid()]
	for candidate in get_tree().get_nodes_in_group("interactable"):
		if candidate == target or not candidate is Node3D:
			continue
		if candidate is CollisionObject3D:
			exclusions.append((candidate as CollisionObject3D).get_rid())
		for collision_node in (candidate as Node3D).find_children("*", "CollisionObject3D", true, false):
			exclusions.append((collision_node as CollisionObject3D).get_rid())
	var query := PhysicsRayQueryParameters3D.create(ray_origin, target_point, 0xFFFFFFFF, exclusions)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	var collider := hit.get("collider") as Node
	return _get_interactable_owner(collider) == target


func _get_interactable_owner(node: Node) -> Node:
	var current := node
	while current != null:
		if current.has_meta("interactable_owner"):
			var owner: Variant = current.get_meta("interactable_owner")
			if owner is Node:
				return owner
		if current.is_in_group("interactable"):
			return current
		current = current.get_parent()
	return null


func _on_nearby_object_selected(target: Node3D) -> void:
	if not is_instance_valid(target) or not _nearby_objects.has(target):
		return
	_clear_nearby_highlight()
	_nearby_selected = target
	for mesh_node in target.find_children("*", "MeshInstance3D", true, false):
		var mesh := mesh_node as MeshInstance3D
		_nearby_highlight_overlays[mesh] = mesh.material_overlay
		mesh.material_overlay = _nearby_selection_material
	_hud.set_nearby_objects(_nearby_objects, _nearby_selected)
	_update_nearby_action_menu()


func _clear_nearby_highlight() -> void:
	for mesh_value in _nearby_highlight_overlays.keys():
		var mesh := mesh_value as MeshInstance3D
		if is_instance_valid(mesh):
			mesh.material_overlay = _nearby_highlight_overlays[mesh_value] as Material
	_nearby_highlight_overlays.clear()


func _clear_nearby_selection() -> void:
	_clear_nearby_highlight()
	_nearby_selected = null
	_hud.set_nearby_actions([])


func _update_nearby_action_menu() -> void:
	if _nearby_selected == null or not is_instance_valid(_nearby_selected):
		_hud.set_nearby_actions([])
		return
	var actions: Array[Dictionary] = []
	actions.append({"id": "interact", "label": "Interaksi"})
	if not _carry_state.is_holding_item() and _is_carryable(_nearby_selected):
		actions.append({"id": "pickup", "label": "Angkat"})
	if not _get_connected_cables_for_target(_nearby_selected).is_empty():
		actions.append({"id": "unplug_all", "label": "Cabut semua kabel"})
	if _is_power_interactable(_nearby_selected):
		actions.append({"id": "power", "label": _power_action_label(_nearby_selected)})
	_hud.set_nearby_actions(actions)


func _get_connected_cables_for_target(target: Node3D) -> Array[RJ45Cable]:
	var connected: Array[RJ45Cable] = []
	if target is RJ45Cable:
		var selected_cable := target as RJ45Cable
		for end in 2:
			if selected_cable.is_plugged(end) and is_instance_valid(selected_cable.socket_of(end)):
				connected.append(selected_cable)
				break
		return connected
	for candidate in get_tree().get_nodes_in_group("interactable"):
		if not candidate is RJ45Cable:
			continue
		var cable := candidate as RJ45Cable
		for end in 2:
			if not cable.is_plugged(end):
				continue
			var socket := cable.socket_of(end)
			if is_instance_valid(socket) and _node_is_descendant_of(socket, target):
				connected.append(cable)
				break
	return connected


func _node_is_descendant_of(node: Node, ancestor: Node) -> bool:
	var current := node
	while current != null:
		if current == ancestor:
			return true
		current = current.get_parent()
	return false


func _unplug_all_nearby_connections(target: Node3D) -> void:
	var disconnected_ends := 0
	for cable in _get_connected_cables_for_target(target):
		for end in 2:
			if not cable.is_plugged(end):
				continue
			var socket := cable.socket_of(end)
			if target != cable and (not is_instance_valid(socket) or not _node_is_descendant_of(socket, target)):
				continue
			if cable.unplug(end, true):
				disconnected_ends += 1
	var message := "Kabel dilepas dari %s." % _get_display_name(target) if disconnected_ends > 0 else "Tidak ada kabel terpasang."
	_hud.show_feedback(message, disconnected_ends == 0)


func _is_power_interactable(target: Node) -> bool:
	return target is NetworkSwitchController or target is NetworkSwitch24Controller or target is PduController


func _power_action_label(target: Node) -> String:
	if target is NetworkSwitchController:
		return "Matikan" if (target as NetworkSwitchController).get_power() != NetworkSwitchController.Power.OFF else "Nyalakan"
	if target is NetworkSwitch24Controller:
		return "Matikan" if (target as NetworkSwitch24Controller).power != NetworkSwitch24Controller.Power.OFF else "Nyalakan"
	if target is PduController:
		return "Matikan" if (target as PduController).power != PduController.Power.OFF else "Nyalakan"
	return "Pakai"


func _toggle_nearby_device_power(target: Node) -> void:
	var action_text := _power_action_label(target)
	if target is NetworkSwitchController:
		var switch := target as NetworkSwitchController
		switch.set_power(NetworkSwitchController.Power.BOOTING if switch.get_power() == NetworkSwitchController.Power.OFF else NetworkSwitchController.Power.OFF)
	elif target is NetworkSwitch24Controller:
		var switch := target as NetworkSwitch24Controller
		switch.set_power(NetworkSwitch24Controller.Power.BOOTING if switch.power == NetworkSwitch24Controller.Power.OFF else NetworkSwitch24Controller.Power.OFF)
	elif target is PduController:
		var pdu := target as PduController
		pdu.set_power(PduController.Power.BOOTING if pdu.power == PduController.Power.OFF else PduController.Power.OFF)
	_hud.show_feedback("%s: %s." % [_get_display_name(target), action_text])


func _on_nearby_action_selected(action: String) -> void:
	if _nearby_selected == null or not is_instance_valid(_nearby_selected):
		return
	match action:
		"interact":
			_enter_nearby_object_zoom(_nearby_selected)
		"pickup":
			if _carry_state.is_holding_item():
				_hud.show_feedback("Tangan hanya bisa membawa satu objek.", true)
				return
			_pick_up_target(_nearby_selected)
		"power":
			if _is_power_interactable(_nearby_selected):
				_toggle_nearby_device_power(_nearby_selected)
				_update_nearby_action_menu()
		"unplug_all":
			_unplug_all_nearby_connections(_nearby_selected)
			_update_nearby_action_menu()


func _on_focused_target_changed(target: Node) -> void:
	if _rack_zoom_active:
		return
	if _carry_state.is_holding_item():
		_hud.set_prompt_text("Arahkan ghost hijau lalu tekan G untuk menaruh %s" % _carry_state.get_item_display_name(_carry_state.get_held_item_id()))
	elif target == _rack:
		_hud.set_prompt_text("%s - buka tampilan rack (E)" % _rack.get("display_name"))
	elif _is_carryable(target):
		_hud.set_prompt_text("%s ? Ambil (G)" % _get_display_name(target))
	elif target == _switch or target == _switch24 or target == _pdu:
		_hud.set_prompt_text("%s ? Ubah daya (E)" % target.get("display_name"))
	else:
		_hud.set_prompt_text("Arahkan ke benda untuk mengambil (G), atau switch untuk interaksi (E).")


func _reparent_held_node(world_position: Vector3) -> void:
	if _held_node == null:
		return
	var destination_parent := _held_original_parent if is_instance_valid(_held_original_parent) else self
	var old_parent := _held_node.get_parent()
	if old_parent != destination_parent:
		old_parent.remove_child(_held_node)
		destination_parent.add_child(_held_node)
	_held_node.global_position = world_position
	_held_node.global_rotation = Vector3.ZERO


func _reparent_node_to_hold_anchor(item: Node3D) -> void:
	var old_parent := item.get_parent()
	var hold_anchor := _player.get_hold_anchor()
	if old_parent != null and old_parent != hold_anchor:
		old_parent.remove_child(item)
	if item.get_parent() == null:
		hold_anchor.add_child(item)
	item.position = Vector3.ZERO
	item.rotation = Vector3.ZERO


func _create_placement_ghost(source: Node3D) -> void:
	_remove_placement_ghost()
	_placement_ghost = source.duplicate() as Node3D
	_placement_ghost.name = "PlacementGhost"
	_placement_ghost.set_script(null)
	_placement_ghost.process_mode = Node.PROCESS_MODE_DISABLED
	var interaction_body := _placement_ghost.get_node_or_null("InteractionBody")
	if interaction_body != null:
		_placement_ghost.remove_child(interaction_body)
		interaction_body.free()
	var pickup_area := _placement_ghost.get_node_or_null("PickupArea")
	if pickup_area != null:
		_placement_ghost.remove_child(pickup_area)
		pickup_area.free()
	_ghost_materials.clear()
	_build_ghost_materials()
	_set_ghost_color(Color(0.12, 1.0, 0.28, 0.42))
	add_child(_placement_ghost)


func _remove_placement_ghost() -> void:
	if _placement_ghost != null and is_instance_valid(_placement_ghost):
		_placement_ghost.queue_free()
	_placement_ghost = null
	_rack_placement_label = null
	_placement_valid = false
	_placement_has_screen_position = false
	_placement_dragging = false
	_ghost_materials.clear()


func _build_ghost_materials() -> void:
	if _placement_ghost == null:
		return
	for node in _placement_ghost.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.no_depth_test = true
		mesh_instance.material_override = material
		_ghost_materials.append(material)


func _set_ghost_color(color: Color) -> void:
	for material in _ghost_materials:
		material.albedo_color = color
	for node in _placement_ghost.find_children("*", "Label3D", true, false):
		(node as Label3D).modulate = color


func _update_placement_preview() -> void:
	if _placement_ghost == null:
		return
	_placement_ghost.visible = true
	var camera := get_viewport().get_camera_3d()
	var default_position := _player.get_drop_world_position()
	var ray_origin: Vector3
	var ray_end: Vector3
	if _placement_has_screen_position and camera != null:
		ray_origin = camera.project_ray_origin(_placement_screen_position)
		ray_end = ray_origin + camera.project_ray_normal(_placement_screen_position) * 100.0
	else:
		_placement_ghost.global_position = default_position
		ray_origin = default_position + Vector3.UP * 4.0
		ray_end = default_position + Vector3.DOWN * 8.0
	var exclusions: Array[RID] = [_player.get_rid()]
	var ray_query := PhysicsRayQueryParameters3D.create(ray_origin, ray_end, 0xFFFFFFFF, exclusions)
	ray_query.collide_with_areas = false
	ray_query.collide_with_bodies = true
	var hit := get_world_3d().direct_space_state.intersect_ray(ray_query)
	var valid_surface := false
	if not hit.is_empty():
		var surface_normal: Vector3 = hit.get("normal", Vector3.ZERO)
		valid_surface = surface_normal.dot(Vector3.UP) >= 0.7
		if valid_surface:
			var bounds := _get_visual_bounds(_held_node)
			var surface_position: Vector3 = hit["position"]
			_placement_ghost.global_position = surface_position + Vector3.UP * (0.035 - bounds.position.y)
			valid_surface = not _placement_overlaps_another_object(bounds)
		elif _placement_has_screen_position:
			_placement_ghost.global_position = hit["position"]

	_placement_valid = valid_surface
	_set_ghost_color(Color(0.12, 1.0, 0.28, 0.42) if valid_surface else Color(1.0, 0.12, 0.08, 0.38))
	if valid_surface:
		_hud.set_prompt_text("Lokasi valid — seret ghost, lalu Taruh (G)")
	else:
		_hud.set_prompt_text("Lokasi tidak valid — seret ghost ke lantai atau meja yang kosong")


func _get_visual_bounds(root: Node3D) -> AABB:
	var bounds := AABB()
	var has_bounds := false
	var root_inverse := root.global_transform.affine_inverse()
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		var local_transform := root_inverse * mesh_instance.global_transform
		var mesh_bounds := mesh_instance.get_aabb() * local_transform
		if not has_bounds:
			bounds = mesh_bounds
			has_bounds = true
		else:
			bounds = bounds.merge(mesh_bounds)
	return bounds if has_bounds else AABB(Vector3(-0.1, 0.0, -0.1), Vector3(0.2, 0.2, 0.2))


func _placement_overlaps_another_object(bounds: AABB) -> bool:
	var test_size := bounds.size - Vector3(0.05, 0.04, 0.05)
	test_size.x = maxf(test_size.x, 0.04)
	test_size.y = maxf(test_size.y, 0.04)
	test_size.z = maxf(test_size.z, 0.04)
	var shape := BoxShape3D.new()
	shape.size = test_size
	var center_local := bounds.position + bounds.size * 0.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(_placement_ghost.global_basis, _placement_ghost.to_global(center_local))
	query.collision_mask = 0xFFFFFFFF
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [_player.get_rid()]
	return not get_world_3d().direct_space_state.intersect_shape(query, 16).is_empty()


func _toggle_rack_door(side: String) -> void:
	var door_states: Dictionary = _rack.get("doors")
	var state: int = int(door_states[side])
	if state == RackController.Door.LOCKED:
		_hud.show_feedback("Pintu %s terkunci. Bidik gagangnya untuk membuka kunci." % side, true)
		return
	var next_state := RackController.Door.CLOSED if state == RackController.Door.OPEN else RackController.Door.OPEN
	var action := "ditutup" if next_state == RackController.Door.CLOSED else "dibuka"
	if bool(_rack.call("set_door", side, next_state)):
		_hud.show_feedback("Pintu %s %s." % [side, action])
	else:
		_hud.show_feedback("State pintu rack tidak valid.", true)


func _toggle_rack_handle(side: String) -> void:
	var door_states: Dictionary = _rack.get("doors")
	var state: int = int(door_states[side])
	if state == RackController.Door.OPEN:
		_hud.show_feedback("Tutup pintu %s sebelum menguncinya." % side, true)
		return
	var next_state := RackController.Door.CLOSED if state == RackController.Door.LOCKED else RackController.Door.LOCKED
	var action := "dibuka kuncinya" if next_state == RackController.Door.CLOSED else "dikunci"
	if bool(_rack.call("set_door", side, next_state)):
		_hud.show_feedback("Pintu %s %s." % [side, action])
	else:
		_hud.show_feedback("State gagang rack tidak valid.", true)


func _rack_device_profile(target: Node) -> Dictionary:
	if target is NetworkSwitch24Controller:
		return {"side": "front", "ear_offset": 117.0, "reason": ""}
	if target is PduController:
		return {"side": "rear", "ear_offset": 51.0, "reason": ""}
	if target is NetworkSwitchController:
		return {"side": "front", "ear_offset": 0.0, "reason": "Butuh tray"}
	return {"side": "front", "ear_offset": 0.0, "reason": "Tidak cocok untuk rail rack"}


func _refresh_rack_device_panel() -> void:
	if not _rack_zoom_active:
		return
	var nearby_devices: Array[Node3D] = []
	for target in _nearby_objects:
		if is_instance_valid(target) and _is_rack_mountable_device(target) and target != _held_node:
			nearby_devices.append(target)
	_hud.set_rack_device_items(_held_node, nearby_devices)


func _on_rack_device_drag_started(target: Node3D, screen_position: Vector2) -> void:
	if not _rack_zoom_active or _rack_zoom_view != "detail" or not is_instance_valid(target):
		return
	if _rack_placement_active and target != _held_node:
		_rack_placement_target = null
		_hud.show_feedback("Selesaikan atau batalkan penempatan yang sedang aktif dulu.", true)
		return
	_rack_placement_target = target
	_rack_placement_start_screen = screen_position
	_rack_placement_screen_position = screen_position
	_rack_placement_dragging = false
	_rack_placement_released = false


func _on_rack_device_drag_moved(screen_position: Vector2) -> void:
	if not _rack_zoom_active or not is_instance_valid(_rack_placement_target):
		return
	if not _rack_placement_dragging and screen_position.distance_to(_rack_placement_start_screen) < 8.0:
		return
	if not _rack_placement_dragging:
		if _held_node != null and _held_node != _rack_placement_target:
			_hud.show_feedback("Tangan hanya bisa membawa satu barang. Selesaikan atau batalkan barang yang sedang dipegang.", true)
			_rack_placement_target = null
			return
		_rack_placement_dragging = true
		_rack_placement_active = true
		if _held_node == null:
			_pick_up_target(_rack_placement_target)
		if _held_node != _rack_placement_target:
			_clear_rack_placement(false)
			return
		_ensure_rack_placement_label()
	_rack_placement_screen_position = screen_position
	_rack_placement_released = false
	_update_rack_placement_preview()


func _on_rack_device_drag_ended(screen_position: Vector2) -> void:
	if not _rack_zoom_active or not is_instance_valid(_rack_placement_target):
		return
	if _rack_placement_dragging:
		_rack_placement_screen_position = screen_position
		_rack_placement_dragging = false
		_rack_placement_released = true
		_update_rack_placement_preview()
		_refresh_rack_device_panel()
	else:
		if _held_node == null:
			_pick_up_target(_rack_placement_target)
		elif _held_node != _rack_placement_target:
			_hud.show_feedback("Tangan hanya bisa membawa satu barang.", true)
		_rack_placement_target = null
		_refresh_rack_device_panel()


func _ensure_rack_placement_label() -> void:
	if _placement_ghost == null or _rack_placement_label != null and is_instance_valid(_rack_placement_label):
		return
	_rack_placement_label = Label3D.new()
	_rack_placement_label.name = "RackUnitLabel"
	_rack_placement_label.text = "U1"
	_rack_placement_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rack_placement_label.no_depth_test = true
	_rack_placement_label.font_size = 48
	_rack_placement_label.outline_size = 8
	_rack_placement_label.fixed_size = true
	var bounds := _get_visual_bounds(_placement_ghost)
	_rack_placement_label.position = Vector3(0.0, bounds.position.y + bounds.size.y + 0.09, 0.0)
	_placement_ghost.add_child(_rack_placement_label)


func _update_rack_placement_preview() -> void:
	if not _rack_placement_active or _placement_ghost == null or _held_node == null or not is_instance_valid(_held_node) or not is_instance_valid(_rack_zoom_camera):
		return
	_placement_ghost.visible = true
	var profile := _rack_device_profile(_held_node)
	var required_side := str(profile.get("side", "front"))
	var ear_offset := float(profile.get("ear_offset", 0.0))
	var reason := str(profile.get("reason", ""))
	var visible_side := _rack_zoom_side
	var is_valid := reason.is_empty()
	var ray_origin := _rack_zoom_camera.project_ray_origin(_rack_placement_screen_position)
	var ray_direction := _rack_zoom_camera.project_ray_normal(_rack_placement_screen_position)
	var plane_z := 0.42 if visible_side == "front" else -0.32
	var rack_node := _rack as Node3D
	var plane_point := rack_node.to_global(Vector3(0.0, 0.0, plane_z))
	var plane_normal := rack_node.global_basis.z.normalized()
	var denominator := ray_direction.dot(plane_normal)
	var local_hit := Vector3.ZERO
	var has_plane_hit := absf(denominator) > 0.0001
	if has_plane_hit:
		var distance := (plane_point - ray_origin).dot(plane_normal) / denominator
		has_plane_hit = distance >= 0.0
		if has_plane_hit:
			local_hit = rack_node.to_local(ray_origin + ray_direction * distance)
	if has_plane_hit:
		_rack_placement_u = clampi(floori((local_hit.y - 0.075) / RackController.U_METERS) + 1, 1, RackController.UNITS)
	else:
		_rack_placement_u = 1
	_rack_placement_side = required_side
	_rack_placement_ear_offset = ear_offset
	var display_reason := reason
	if display_reason.is_empty() and visible_side != required_side:
		display_reason = "Lihat %s" % ("depan" if required_side == "front" else "belakang")
		is_valid = false
	if display_reason.is_empty() and not has_plane_hit:
		display_reason = "Arahkan ke rail"
		is_valid = false
	var in_rail_bounds := has_plane_hit and absf(local_hit.x) <= 0.34 and local_hit.y >= 0.075 and local_hit.y <= 0.075 + RackController.UNITS * RackController.U_METERS
	if display_reason.is_empty() and not in_rail_bounds:
		display_reason = "Arahkan ke rail"
		is_valid = false
	var doors: Dictionary = _rack.get("doors")
	if display_reason.is_empty() and int(_rack.get("rack_type")) == RackController.RackType.CABINET and int(doors[required_side]) != RackController.Door.OPEN:
		display_reason = "Buka pintu %s" % ("depan" if required_side == "front" else "belakang")
		is_valid = false
	if display_reason.is_empty() and not bool(_rack.call("is_free", _rack_placement_u, 1, required_side)):
		display_reason = "Slot terisi"
		is_valid = false
	var preview_slot := _rack.call("_part", ("Slot_Rear_U%d" if visible_side == "rear" else "Slot_U%d") % _rack_placement_u) as Node3D
	if preview_slot != null:
		var rotation := preview_slot.global_basis.orthonormalized()
		_placement_ghost.global_transform = Transform3D(rotation.scaled_local(_held_node.scale), preview_slot.global_position + rotation * Vector3(0.0, 0.0, -ear_offset / 1000.0))
	else:
		display_reason = "Slot tidak ditemukan"
		_rack_placement_valid = false
		is_valid = false
	_rack_placement_valid = is_valid
	var label_text := "U%d" % _rack_placement_u
	if not display_reason.is_empty():
		label_text += " - " + display_reason
	if is_instance_valid(_rack_placement_label):
		_rack_placement_label.text = "Butuh tray" if reason == "Butuh tray" else label_text
	_set_ghost_color(Color(0.12, 1.0, 0.28, 0.46) if is_valid else Color(1.0, 0.12, 0.08, 0.42))
	_hud.set_rack_placement_state(true, label_text, is_valid, is_valid and _rack_placement_released)


func _confirm_rack_install() -> void:
	if not _rack_placement_active or not _rack_placement_released or _held_node == null:
		return
	_update_rack_placement_preview()
	if not _rack_placement_valid:
		_hud.show_feedback("Slot ini belum valid. Geser ghost ke posisi hijau atau tekan Batal.", true)
		return
	var device_name := _get_display_name(_held_node)
	var unit := _rack_placement_u
	var side := _rack_placement_side
	if not bool(_rack.call("install", _held_node, unit, _rack_placement_ear_offset, side, 1)):
		_hud.show_feedback("Pemasangan gagal. Slot U%d sisi %s mungkin sudah terisi." % [unit, side], true)
		return
	_carry_state.try_drop()
	_set_target_collidable(_held_node, true)
	_held_node = null
	_held_original_parent = null
	_clear_held_origin()
	_remove_placement_ghost()
	_clear_rack_placement(false)
	_refresh_held_text()
	_hud.show_feedback("%s dipasang di U%d sisi %s." % [device_name, unit, side])
	_rack_selected_device = null
	_hud.set_rack_selected_device()
	_refresh_nearby_objects()
	_refresh_rack_device_panel()
	_on_focused_target_changed(_player.get_focused_target())


func _on_rack_install_cancel_requested() -> void:
	if _held_node != null and is_instance_valid(_held_node):
		_cancel_held_object()
	else:
		_clear_rack_placement(false)


func _on_rack_installed_device_remove_requested() -> void:
	if _carry_state.is_holding_item():
		_hud.show_feedback("Kosongkan tangan sebelum melepas perangkat lain.", true)
		return
	if not is_instance_valid(_rack_selected_device):
		return
	var rack_origin_part := _find_installed_rack_slot(_rack_selected_device)
	if rack_origin_part.is_empty():
		_hud.show_feedback("Perangkat itu sudah tidak terpasang di rack.", true)
		_rack_selected_device = null
		_hud.set_rack_selected_device()
		return
	var target := _rack_selected_device
	_rack_selected_device = null
	_hud.set_rack_selected_device()
	_pick_up_target(target, rack_origin_part)
	_refresh_rack_device_panel()


func _clear_rack_placement(restore_world_ghost: bool) -> void:
	_rack_placement_active = false
	_rack_placement_dragging = false
	_rack_placement_released = false
	_rack_placement_target = null
	_rack_placement_valid = false
	_rack_placement_reason = ""
	_hud.set_rack_placement_state(false)
	if _placement_ghost != null and is_instance_valid(_placement_ghost):
		_placement_ghost.visible = restore_world_ghost and not _rack_zoom_active


func _unhandled_input(event: InputEvent) -> void:
	if _rack_zoom_active:
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
			var key := event as InputEventKey
			if key.keycode == KEY_ESCAPE:
				_exit_rack_zoom()
				get_viewport().set_input_as_handled()
			elif key.keycode == KEY_E:
				_on_rack_zoom_tapped(get_viewport().get_visible_rect().size * 0.5)
				get_viewport().set_input_as_handled()
		return
	if _nearby_object_zoom_active and event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var key := event as InputEventKey
		if key.keycode == KEY_ESCAPE or key.keycode == KEY_BACKSPACE:
			_exit_nearby_object_zoom()
			get_viewport().set_input_as_handled()


func _register_carryable(target: Node3D) -> String:
	var key := target.get_instance_id()
	if _registered_carryables.has(key):
		return str(_registered_carryables[key])
	var item_id := "world_item_%d" % key
	var category := "equipment"
	if target is InteractableItem:
		var interactable_item := target as InteractableItem
		item_id = interactable_item.item_id
		category = interactable_item.category
	_carry_state.register_item(item_id, _get_display_name(target), category)
	_registered_carryables[key] = item_id
	return item_id


func _is_carryable(target: Node) -> bool:
	return target is Node3D and target.is_in_group("interactable") and target.is_in_group("carryable")


func _get_display_name(target: Node) -> String:
	if target is InteractableItem and target.display_name != "":
		return target.display_name
	for property: Dictionary in target.get_property_list():
		if str(property.get("name", "")) == "display_name":
			var value: Variant = target.get("display_name")
			if value is String and not (value as String).is_empty():
				return value
	return target.name


func _set_target_collidable(target: Node3D, enabled: bool) -> void:
	if target is InteractableItem:
		(target as InteractableItem).set_interactable_enabled(enabled)
	var interaction_body := target.get_node_or_null("InteractionBody")
	if interaction_body != null:
		for child in interaction_body.find_children("*", "CollisionShape3D", true, false):
			(child as CollisionShape3D).set_deferred("disabled", not enabled)


func _refresh_held_text() -> void:
	if _carry_state.is_holding_item():
		_hud.set_held_text("Tangan: %s" % _carry_state.get_item_display_name(_carry_state.get_held_item_id()))
	else:
		_hud.set_held_text("Tangan: kosong")


func _on_camera_mode_changed(mode: PlayerController.CameraMode) -> void:
	_hud.set_camera_mode_label("FPP" if mode == PlayerController.CameraMode.FPS else "TPP")
