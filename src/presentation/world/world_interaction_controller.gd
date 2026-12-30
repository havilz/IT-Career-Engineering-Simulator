extends Node3D

const RackController = preload("res://src/presentation/world/rack_controller.gd")
const PLACEMENT_CURSOR_SPEED := 2.0
const PLACEMENT_CURSOR_RADIUS := 3.0
const PLACEMENT_MIN_DISTANCE := 0.75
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
var _placement_stick_input: Vector2 = Vector2.ZERO
var _placement_offset: Vector3 = Vector3(0.0, 0.0, -1.15)
var _ghost_materials: Array[StandardMaterial3D] = []
var _rack_install_mode: bool = false
var _rack_install_side: String = "front"
var _rack_install_u: int = 42
var _selected_rack_part: String = ""
var _rack_panel_dismissed: bool = false
var _nearby_refresh_timer: float = 0.0
var _nearby_objects: Array[Node3D] = []
var _nearby_selected: Node3D
var _nearby_highlight_overlays: Dictionary = {}
var _nearby_selection_material: StandardMaterial3D
var _rack_zoom_active: bool = false
var _rack_zoom_side: String = "front"
var _rack_zoom_view: String = "overview"
var _rack_zoom_bottom_u: int = RACK_ZOOM_INITIAL_BOTTOM_U
var _rack_zoom_closing: bool = false
var _rack_zoom_camera: Camera3D
var _rack_zoom_previous_camera: Camera3D
var _rack_zoom_player_physics_was_enabled: bool = true
var _rack_zoom_player_input_was_enabled: bool = true
var _rack_zoom_reticle: CanvasLayer
var _rack_zoom_reticle_was_visible: bool = true
var _rack_zoom_mouse_mode: int = Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	_hud.move_input_changed.connect(_player.set_move_input)
	_hud.look_delta_emitted.connect(_on_look_delta)
	_hud.look_input_changed.connect(_on_look_input_changed)
	_hud.interact_pressed.connect(_player.request_interact)
	_hud.drop_pressed.connect(_player.request_drop)
	_hud.cancel_pressed.connect(_on_cancel_pressed)
	_hud.jump_pressed.connect(_player.request_jump)
	_hud.camera_toggle_pressed.connect(_player.toggle_camera_mode)
	_hud.rack_unit_scroll.connect(_on_rack_unit_scroll)
	_hud.rack_part_selected.connect(_on_rack_part_selected)
	_hud.rack_panel_closed.connect(_on_rack_panel_closed)
	_hud.nearby_panel_toggled.connect(_on_nearby_panel_toggled)
	_hud.nearby_object_selected.connect(_on_nearby_object_selected)
	_hud.nearby_action_selected.connect(_on_nearby_action_selected)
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
		return
	if _rack_install_mode:
		_update_rack_install_preview()
	elif _held_node != null and is_instance_valid(_held_node):
		_advance_placement_cursor(delta)
		_update_placement_preview()
	elif _player.get_focused_target() == _rack:
		_on_focused_target_changed(_rack)
	if _hud.is_nearby_panel_open():
		_nearby_refresh_timer -= delta
		if _nearby_refresh_timer <= 0.0:
			_refresh_nearby_objects()
			_nearby_refresh_timer = 0.25
	_update_context_actions()


func _on_look_delta(delta: Vector2) -> void:
	_player.add_look_delta(delta)


func _on_look_input_changed(look_input: Vector2) -> void:
	_player.set_look_input(look_input)
	_placement_stick_input = look_input


func _on_interact_requested(target: Node) -> void:
	if _rack_install_mode:
		_confirm_rack_install()
		return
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
	_player.set_physics_process(false)
	_player.set_process_unhandled_input(false)

	_rack_zoom_reticle = get_node_or_null("TargetReticle") as CanvasLayer
	if _rack_zoom_reticle != null:
		_rack_zoom_reticle_was_visible = _rack_zoom_reticle.visible
		_rack_zoom_reticle.visible = false
	_clear_nearby_selection()
	_hud.hide_rack_panel()
	_rack.call("set_selected_interaction_part", "")
	_hud.set_rack_zoom_active(true)
	_create_rack_zoom_camera()
	_update_rack_zoom_camera()
	_update_rack_zoom_hud()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _create_rack_zoom_camera() -> void:
	if _rack_zoom_camera != null and is_instance_valid(_rack_zoom_camera):
		_rack_zoom_camera.queue_free()
	_rack_zoom_camera = Camera3D.new()
	_rack_zoom_camera.name = "RackZoomCamera"
	_rack_zoom_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_rack_zoom_camera.current = false
	add_child(_rack_zoom_camera)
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
	var camera_distance := 2.1 if _rack_zoom_view == "detail" else 2.5
	_rack_zoom_camera.global_position = target + side_direction * camera_distance
	_rack_zoom_camera.look_at(target, Vector3.UP)


func _update_rack_zoom_transition() -> void:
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


func _update_rack_zoom_hud() -> void:
	_hud.set_rack_zoom_state(int(_rack.get("rack_type")), _rack_zoom_side, _rack_zoom_view, _rack_zoom_bottom_u, _rack_zoom_closing)


func _rotate_rack_zoom_side() -> void:
	if not _rack_zoom_active:
		return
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
	_rack_zoom_closing = bool(_rack.call("set_door", _rack_zoom_side, RackController.Door.CLOSED))
	_update_rack_zoom_hud()


func _on_rack_zoom_focus_changed(focus_u: float) -> void:
	if not _rack_zoom_active or _rack_zoom_view != "detail":
		return
	_rack_zoom_bottom_u = clampi(roundi(focus_u - 5.5), 1, RackController.UNITS - RACK_ZOOM_VISIBLE_UNITS + 1)
	_update_rack_zoom_camera()
	_update_rack_zoom_hud()


func _on_rack_zoom_tapped(viewport_position: Vector2) -> void:
	if not _rack_zoom_active or _rack_zoom_view != "overview" or not is_instance_valid(_rack_zoom_camera):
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


func _exit_rack_zoom() -> void:
	if not _rack_zoom_active:
		return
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
	_hud.set_rack_zoom_active(false)
	_player.set_physics_process(_rack_zoom_player_physics_was_enabled)
	_player.set_process_unhandled_input(_rack_zoom_player_input_was_enabled)
	_player.set_move_input(Vector2.ZERO)
	_player.set_look_input(Vector2.ZERO)
	Input.mouse_mode = _rack_zoom_mouse_mode
	_player.call("_update_focus_target")
	_on_focused_target_changed(_player.get_focused_target())
	_update_context_actions()


func _on_pickup_drop_requested() -> void:
	if _rack_install_mode:
		_cancel_rack_install_mode()
		return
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
	var rack_origin_part := ""
	if target == _rack:
		var part := _get_rack_part()
		rack_origin_part = part
		if part.begins_with("slot_"):
			var pieces := part.split("_")
			if pieces.size() >= 3:
				var installed := _rack.call("get_installed_device", int(pieces[2]), pieces[1]) as Node3D
				if installed == null:
					_hud.show_feedback("Slot ini kosong.", true)
					return
				target = installed
		else:
			_hud.show_feedback("Pilih slot U perangkat dari panel rack untuk mengambilnya.", true)
			return
	_pick_up_target(target, rack_origin_part)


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
			_reset_placement_cursor()
	_hud.show_feedback(pickup_result.message, not pickup_result.ok)
	_refresh_held_text()
	_on_focused_target_changed(_player.get_focused_target())
	if _hud.is_nearby_panel_open():
		_refresh_nearby_objects()


func _on_cancel_pressed() -> void:
	if _rack_install_mode:
		_cancel_rack_install_mode()
	elif _held_node != null and is_instance_valid(_held_node):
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
	_on_focused_target_changed(_player.get_focused_target())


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
	if _rack_install_mode:
		interact_text = "Pasang"
		show_cancel = true
	elif _carry_state.is_holding_item():
		item_text = "Taruh"
		show_cancel = true
		if target == _rack:
			interact_text = "Interaksi"
	elif target == _rack:
		interact_text = "Interaksi"
	_hud.set_context_actions(interact_text, item_text, show_cancel)


func _on_nearby_panel_toggled(is_open: bool) -> void:
	if is_open:
		_nearby_refresh_timer = 0.0
		_refresh_nearby_objects()
		return
	_clear_nearby_selection()
	_nearby_objects.clear()
	_hud.set_nearby_objects(_nearby_objects)
	_hud.set_nearby_actions([])


func _refresh_nearby_objects() -> void:
	var candidates: Array[Node3D] = []
	for candidate in get_tree().get_nodes_in_group("interactable"):
		if not candidate is Node3D:
			continue
		var target := candidate as Node3D
		if not is_instance_valid(target) or target == _rack or target == _held_node or target == _placement_ghost:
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
	var query := PhysicsRayQueryParameters3D.create(ray_origin, target_point, 0xFFFFFFFF, [_player.get_rid()])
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


func _update_nearby_action_menu(details: String = "") -> void:
	if _nearby_selected == null or not is_instance_valid(_nearby_selected):
		_hud.set_nearby_actions([])
		return
	var actions: Array[Dictionary] = []
	if not _carry_state.is_holding_item() and _is_carryable(_nearby_selected):
		actions.append({"id": "pickup", "label": "Ambil"})
	if _is_power_interactable(_nearby_selected):
		actions.append({"id": "use", "label": _power_action_label(_nearby_selected)})
	actions.append({"id": "inspect", "label": "Periksa"})
	_hud.set_nearby_actions(actions, details)


func _is_power_interactable(target: Node) -> bool:
	return target == _switch or target == _switch24 or target == _pdu


func _power_action_label(target: Node) -> String:
	if target == _switch:
		return "Matikan" if _switch.get_power() != NetworkSwitchController.Power.OFF else "Nyalakan"
	if target == _switch24:
		return "Matikan" if int(_switch24.get("power")) != 0 else "Nyalakan"
	if target == _pdu:
		return "Matikan" if _pdu.power != PduController.Power.OFF else "Nyalakan"
	return "Pakai"


func _on_nearby_action_selected(action: String) -> void:
	if _nearby_selected == null or not is_instance_valid(_nearby_selected):
		return
	match action:
		"pickup":
			if _carry_state.is_holding_item():
				_hud.show_feedback("Tangan hanya bisa membawa satu objek.", true)
				return
			_pick_up_target(_nearby_selected)
		"use":
			if _is_power_interactable(_nearby_selected):
				_on_interact_requested(_nearby_selected)
				_update_nearby_action_menu()
		"inspect":
			var details := _inspect_nearby_object(_nearby_selected)
			_hud.show_feedback(details)
			_update_nearby_action_menu(details)


func _inspect_nearby_object(target: Node3D) -> String:
	var details := _get_display_name(target)
	if target == _switch:
		var states := ["Mati", "Booting", "Aktif", "Gangguan"]
		details += "\nDaya: %s" % states[_switch.get_power()]
	elif target == _switch24:
		var states := ["Mati", "Booting", "Aktif", "Gangguan"]
		details += "\nDaya: %s" % states[clampi(int(_switch24.get("power")), 0, states.size() - 1)]
	elif target == _pdu:
		var states := ["Mati", "Booting", "Aktif"]
		details += "\nDaya: %s" % states[_pdu.power]
	elif target is InteractableItem:
		details += "\nKategori: %s" % (target as InteractableItem).category
	return details


func _on_focused_target_changed(target: Node) -> void:
	if _rack_zoom_active or _rack_install_mode:
		return
	if target == _rack:
		if not _rack_panel_dismissed:
			var previous_part := _selected_rack_part
			var pointed_part := _get_rack_part_from_collider()
			if not pointed_part.is_empty():
				_selected_rack_part = pointed_part
			elif _selected_rack_part.is_empty() and int(_rack.get("rack_type")) == RackController.RackType.CABINET:
				_selected_rack_part = "front_door"
			if previous_part != _selected_rack_part:
				_rack.call("set_selected_interaction_part", _selected_rack_part)
			_hud.show_rack_panel(_selected_rack_part)
			_hud.set_rack_selection_text(_describe_rack_part(_selected_rack_part))
	else:
		_rack_panel_dismissed = false
		if not _selected_rack_part.is_empty():
			_rack.call("set_selected_interaction_part", "")
		_selected_rack_part = ""
		_hud.hide_rack_panel()
	if _carry_state.is_holding_item():
		if target == _rack and _can_install_held_device():
			var side := _install_side_for_held_device()
			var doors: Dictionary = _rack.get("doors")
			if int(doors[side]) == RackController.Door.OPEN:
				_hud.set_prompt_text("Pasang %s di sisi %s rack — E untuk memilih U" % [_get_display_name(_held_node), side])
			else:
				_hud.set_prompt_text("Buka pintu %s rack untuk memasang %s" % [side, _get_display_name(_held_node)])
		else:
			_hud.set_prompt_text("Arahkan ghost hijau lalu tekan G untuk menaruh %s" % _carry_state.get_item_display_name(_carry_state.get_held_item_id()))
	elif target == _rack:
		_hud.set_prompt_text("%s - buka tampilan rack (E)" % _rack.get("display_name"))
	elif _is_carryable(target):
		_hud.set_prompt_text("%s — Ambil (G)" % _get_display_name(target))
	elif target == _switch or target == _switch24 or target == _pdu:
		_hud.set_prompt_text("%s — Ubah daya (E)" % target.get("display_name"))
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
	_placement_valid = false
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
	var rack_part := _get_rack_part()
	if rack_part.begins_with("slot_"):
		_placement_ghost.visible = false
		_placement_valid = false
		var pieces := rack_part.split("_")
		_hud.set_prompt_text("Pasang %s di U%s (%s) — E" % [_get_display_name(_held_node), pieces[2], pieces[1]] if _can_install_held_device() else "Perangkat ini tidak bisa dipasang langsung di rail rack 42U.")
		return
	_placement_ghost.visible = true
	var preview_offset := Vector2(_placement_offset.x, _placement_offset.z)
	if preview_offset.length() < PLACEMENT_MIN_DISTANCE:
		if preview_offset.length_squared() < 0.001:
			var forward := _player.get_facing_direction()
			preview_offset = Vector2(forward.x, forward.z).normalized() * PLACEMENT_MIN_DISTANCE
		else:
			preview_offset = preview_offset.normalized() * PLACEMENT_MIN_DISTANCE
	var desired_position := _player.global_position + Vector3(preview_offset.x, 0.0, preview_offset.y)
	var ray_origin := desired_position + Vector3.UP * 4.0
	var ray_end := ray_origin + Vector3.DOWN * 8.0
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
		else:
			_placement_ghost.global_position = hit["position"]
	else:
		_placement_ghost.global_position = desired_position + Vector3.UP * 0.05

	_placement_valid = valid_surface
	_set_ghost_color(Color(0.12, 1.0, 0.28, 0.42) if valid_surface else Color(1.0, 0.12, 0.08, 0.38))
	if valid_surface:
		_hud.set_prompt_text("Lokasi valid — taruh %s (G)" % _carry_state.get_item_display_name(_carry_state.get_held_item_id()))
	else:
		_hud.set_prompt_text("Lokasi tidak valid — arahkan ghost hijau ke permukaan kosong")


func _reset_placement_cursor() -> void:
	var forward := _player.get_facing_direction()
	forward.y = 0.0
	if forward.length_squared() < 0.001:
		forward = Vector3(0.0, 0.0, -1.0)
	_placement_offset = forward.normalized() * 1.15


func _advance_placement_cursor(delta: float) -> void:
	if _placement_stick_input.length_squared() <= 0.01:
		return
	var local_motion := Vector3(_placement_stick_input.x, 0.0, _placement_stick_input.y)
	var world_motion := _player.global_basis * local_motion
	world_motion.y = 0.0
	var offset := Vector2(_placement_offset.x, _placement_offset.z)
	offset += Vector2(world_motion.x, world_motion.z) * PLACEMENT_CURSOR_SPEED * delta
	offset = offset.limit_length(PLACEMENT_CURSOR_RADIUS)
	_placement_offset = Vector3(offset.x, 0.0, offset.y)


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


func _get_rack_part() -> String:
	if _player.get_focused_target() == _rack and not _selected_rack_part.is_empty():
		return _selected_rack_part
	return _get_rack_part_from_collider()


func _get_rack_part_from_collider() -> String:
	var collider := _player.get_focused_collider()
	if collider != null and collider.has_meta("rack_part"):
		return str(collider.get_meta("rack_part"))
	return ""


func _on_rack_part_selected(part: String) -> void:
	if _player.get_focused_target() != _rack:
		return
	_selected_rack_part = part
	_rack.call("set_selected_interaction_part", part)
	_hud.set_rack_selection_text(_describe_rack_part(part))
	if _rack_install_mode and part.begins_with("slot_"):
		var pieces := part.split("_")
		if pieces.size() >= 3 and pieces[1] == _rack_install_side:
			_rack_install_u = int(pieces[2])
			_update_rack_install_preview()
		elif pieces.size() >= 3:
			_hud.show_feedback("Perangkat ini dipasang dari sisi %s rack." % _rack_install_side, true)
		return
	_on_focused_target_changed(_rack)


func _on_rack_panel_closed() -> void:
	_rack_panel_dismissed = true
	_selected_rack_part = ""
	_rack.call("set_selected_interaction_part", "")
	_hud.set_prompt_text("Panel rack ditutup. Arahkan kembali ke rack untuk membukanya.")


func _describe_rack_part(part: String) -> String:
	match part:
		"front_handle":
			return "Dipilih: gagang depan"
		"rear_handle":
			return "Dipilih: gagang belakang"
		"front_door":
			return "Dipilih: pintu depan"
		"rear_door":
			return "Dipilih: pintu belakang"
	var pieces := part.split("_")
	if pieces.size() >= 3 and pieces[0] == "slot":
		return "Dipilih: slot U%s sisi %s" % [pieces[2], pieces[1]]
	return "Dipilih: bagian rack"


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


func _can_install_held_device() -> bool:
	if _held_node == null or _held_node.get_script() == null:
		return false
	var script_path: String = _held_node.get_script().resource_path
	return script_path.ends_with("switch_controller_24.gd") or script_path.ends_with("pdu_controller.gd")


func _install_side_for_held_device() -> String:
	var script_path: String = _held_node.get_script().resource_path if _held_node != null and _held_node.get_script() != null else ""
	return "rear" if script_path.ends_with("pdu_controller.gd") else "front"


func _request_rack_install_mode() -> void:
	if not _carry_state.is_holding_item() or not _can_install_held_device():
		_hud.show_feedback("Bawa switch 24-port atau PDU untuk memasangnya di rack.", true)
		return
	var side := _install_side_for_held_device()
	var doors: Dictionary = _rack.get("doors")
	if int(doors[side]) != RackController.Door.OPEN:
		var part := _get_rack_part()
		var required_door := "front_door" if side == "front" else "rear_door"
		if part == required_door:
			_toggle_rack_door(side)
		else:
			_hud.show_feedback("Buka pintu %s rack dulu." % side, true)
		return
	_rack_install_side = side
	_rack_install_u = RackController.UNITS
	while _rack_install_u > 1 and not bool(_rack.call("is_free", _rack_install_u, 1, side)):
		_rack_install_u -= 1
	if not bool(_rack.call("is_free", _rack_install_u, 1, side)):
		_hud.show_feedback("Sisi %s rack penuh." % side, true)
		return
	_rack_install_mode = true
	_hud.set_rack_install_mode(true)
	_hud.show_feedback("Mode pasang aktif. Scroll untuk memilih U; E pasang, G batal.")
	_update_rack_install_preview()


func _on_rack_unit_scroll(direction: int) -> void:
	if not _rack_install_mode or direction == 0:
		return
	var candidate := _rack_install_u
	for _step in range(RackController.UNITS):
		candidate = clampi(candidate + (1 if direction > 0 else -1), 1, RackController.UNITS)
		if bool(_rack.call("is_free", candidate, 1, _rack_install_side)):
			_rack_install_u = candidate
			break


func _update_rack_install_preview() -> void:
	if _placement_ghost == null or _held_node == null:
		return
	var slot_name := ("Slot_Rear_U%d" if _rack_install_side == "rear" else "Slot_U%d") % _rack_install_u
	var slot := _rack.call("_part", slot_name) as Node3D
	var doors: Dictionary = _rack.get("doors")
	_placement_valid = slot != null and bool(_rack.call("is_free", _rack_install_u, 1, _rack_install_side)) and int(doors[_rack_install_side]) == RackController.Door.OPEN
	_placement_ghost.visible = slot != null
	if slot != null:
		var rot := slot.global_basis.orthonormalized()
		var script_path: String = _held_node.get_script().resource_path
		var ear_offset := 117.0 if script_path.ends_with("switch_controller_24.gd") else 51.0
		_placement_ghost.global_transform = Transform3D(rot.scaled_local(_held_node.scale), slot.global_position + rot * Vector3(0.0, 0.0, -ear_offset / 1000.0))
	_set_ghost_color(Color(0.12, 1.0, 0.28, 0.42) if _placement_valid else Color(1.0, 0.12, 0.08, 0.38))
	var state := "valid" if _placement_valid else "terisi / tidak tersedia"
	_hud.set_prompt_text("Pasang %s — U%d sisi %s (%s) · scroll pilih U · E pasang · G batal" % [_get_display_name(_held_node), _rack_install_u, _rack_install_side, state])


func _confirm_rack_install() -> void:
	_update_rack_install_preview()
	if not _placement_valid or _held_node == null:
		_hud.show_feedback("Posisi U ini tidak tersedia. Pilih U lain dengan scroll.", true)
		return
	var script_path: String = _held_node.get_script().resource_path
	var ear_offset := 117.0 if script_path.ends_with("switch_controller_24.gd") else 51.0
	var device_name := _carry_state.get_item_display_name(_carry_state.get_held_item_id())
	if not bool(_rack.call("install", _held_node, _rack_install_u, ear_offset, _rack_install_side, 1)):
		_hud.show_feedback("Pemasangan gagal. Pilih U lain.", true)
		return
	var unit := _rack_install_u
	var side := _rack_install_side
	_carry_state.try_drop()
	_set_target_collidable(_held_node, true)
	_held_node = null
	_held_original_parent = null
	_clear_held_origin()
	_rack_install_mode = false
	_hud.set_rack_install_mode(false)
	_remove_placement_ghost()
	_refresh_held_text()
	_hud.show_feedback("%s dipasang di U%d sisi %s." % [device_name, unit, side])
	_on_focused_target_changed(_player.get_focused_target())


func _cancel_rack_install_mode() -> void:
	_rack_install_mode = false
	_hud.set_rack_install_mode(false)
	if _placement_ghost != null:
		_placement_ghost.visible = true
	_hud.show_feedback("Mode pasang dibatalkan. Objek masih di tangan.")
	_on_focused_target_changed(_player.get_focused_target())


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
		elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_UP and (event as InputEventMouseButton).pressed:
			_on_rack_zoom_focus_changed(float(_rack_zoom_bottom_u) + 6.5)
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_DOWN and (event as InputEventMouseButton).pressed:
			_on_rack_zoom_focus_changed(float(_rack_zoom_bottom_u) + 4.5)
			get_viewport().set_input_as_handled()
		return
	if not _rack_install_mode or not (event is InputEventKey) or not (event as InputEventKey).pressed or (event as InputEventKey).echo:
		return
	if (event as InputEventKey).keycode == KEY_PAGEUP:
		_on_rack_unit_scroll(1)
	elif (event as InputEventKey).keycode == KEY_PAGEDOWN:
		_on_rack_unit_scroll(-1)


func _install_held_device(part: String) -> void:
	if _held_node == null or not _carry_state.is_holding_item():
		_hud.show_feedback("Ambil switch 24-port atau PDU sebelum memilih slot rack.", true)
		return
	if not _can_install_held_device():
		_hud.show_feedback("Hanya switch 24-port dan PDU 1U yang bisa dipasang langsung di rail.", true)
		return
	var pieces := part.split("_")
	var side: String = pieces[1]
	var unit: int = int(pieces[2])
	var door_states: Dictionary = _rack.get("doors")
	if int(door_states[side]) != RackController.Door.OPEN:
		_hud.show_feedback("Buka pintu %s rack sebelum memasang perangkat." % side, true)
		return
	var script_path: String = _held_node.get_script().resource_path
	var ear_offset := 117.0 if script_path.ends_with("switch_controller_24.gd") else 51.0
	if not bool(_rack.call("install", _held_node, unit, ear_offset, side, 1)):
		_hud.show_feedback("Slot U%d sisi %s tidak tersedia." % [unit, side], true)
		return
	var device_name := _carry_state.get_item_display_name(_carry_state.get_held_item_id())
	_carry_state.try_drop()
	_set_target_collidable(_held_node, true)
	_held_node = null
	_held_original_parent = null
	_clear_held_origin()
	_remove_placement_ghost()
	_refresh_held_text()
	_hud.show_feedback("%s dipasang di U%d sisi %s." % [device_name, unit, side])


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
