extends Node3D

const RackController = preload("res://src/presentation/world/rack_controller.gd")
const PLACEMENT_CURSOR_SPEED := 2.0
const PLACEMENT_CURSOR_RADIUS := 3.0
const PLACEMENT_MIN_DISTANCE := 0.75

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


func _ready() -> void:
	_hud.move_input_changed.connect(_player.set_move_input)
	_hud.look_delta_emitted.connect(_on_look_delta)
	_hud.look_input_changed.connect(_on_look_input_changed)
	_hud.interact_pressed.connect(_player.request_interact)
	_hud.drop_pressed.connect(_player.request_drop)
	_hud.jump_pressed.connect(_player.request_jump)
	_hud.camera_toggle_pressed.connect(_player.toggle_camera_mode)
	_hud.rack_unit_scroll.connect(_on_rack_unit_scroll)
	_hud.rack_part_selected.connect(_on_rack_part_selected)
	_hud.rack_panel_closed.connect(_on_rack_panel_closed)
	_player.focused_target_changed.connect(_on_focused_target_changed)
	_player.interact_requested.connect(_on_interact_requested)
	_player.drop_requested.connect(_on_pickup_drop_requested)
	_player.camera_mode_changed.connect(_on_camera_mode_changed)
	_refresh_held_text()
	_on_camera_mode_changed(_player.get_camera_mode())
	_on_focused_target_changed(_player.get_focused_target())


func _process(delta: float) -> void:
	if _rack_install_mode:
		_update_rack_install_preview()
	elif _held_node != null and is_instance_valid(_held_node):
		_advance_placement_cursor(delta)
		_update_placement_preview()
	elif _player.get_focused_target() == _rack:
		_on_focused_target_changed(_rack)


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
		var selected_part := _get_rack_part()
		if _carry_state.is_holding_item() and _can_install_held_device():
			if selected_part.begins_with("slot_"):
				_install_held_device(selected_part)
			else:
				_request_rack_install_mode()
			return
		var part := selected_part
		if part == "front_door" or part == "rear_door":
			_toggle_rack_door("front" if part == "front_door" else "rear")
		elif part == "panel_left" or part == "panel_right":
			var side := "left" if part == "panel_left" else "right"
			var panels: Dictionary = _rack.get("panels")
			var attached := not bool(panels.get(side, true))
			_rack.set_panel(side, attached)
			_hud.show_feedback("Panel %s %s." % [side, "dipasang" if attached else "dilepas"])
		elif part.begins_with("slot_"):
			_install_held_device(part)
		else:
			_hud.show_feedback("Arahkan ke pintu, panel samping, atau slot U rak.", true)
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


func _on_pickup_drop_requested() -> void:
	if _rack_install_mode:
		_cancel_rack_install_mode()
		return
	var held_id := _carry_state.get_held_item_id()
	if held_id != "":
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
			_remove_placement_ghost()
		_hud.show_feedback(result.message, not result.ok)
		_refresh_held_text()
		_on_focused_target_changed(_player.get_focused_target())
		return

	var target := _player.get_focused_target()
	if target == _rack:
		var part := _get_rack_part()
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
	if not _is_carryable(target):
		_hud.show_feedback("Arahkan ke benda yang bisa diambil terlebih dahulu.", true)
		return

	var target_3d := target as Node3D
	var item_id := _register_carryable(target_3d)
	var pickup_result: InteractionResult = _carry_state.try_pick_up(item_id)
	if pickup_result.ok:
		_held_node = target_3d
		_held_original_parent = target_3d.get_parent()
		if _held_original_parent == _rack:
			if not bool(_rack.call("remove", target_3d)):
				_hud.show_feedback("Perangkat gagal dilepas dari rack.", true)
				return
			_held_original_parent = self
		_reparent_node_to_hold_anchor(target_3d)
		_set_target_collidable(target_3d, false)
		_create_placement_ghost(target_3d)
		_reset_placement_cursor()
	_hud.show_feedback(pickup_result.message, not pickup_result.ok)
	_refresh_held_text()
	_on_focused_target_changed(target)


func _on_focused_target_changed(target: Node) -> void:
	if _rack_install_mode:
		return
	if target == _rack:
		if not _rack_panel_dismissed:
			if _selected_rack_part.is_empty():
				_selected_rack_part = _get_rack_part_from_collider()
				if _selected_rack_part.is_empty():
					_selected_rack_part = "front_door"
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
		var part := _get_rack_part()
		if part == "front_door" or part == "rear_door":
			var side := "front" if part == "front_door" else "rear"
			var door_states: Dictionary = _rack.get("doors")
			var state: int = int(door_states[side])
			var action := "Buka kunci" if state == RackController.Door.LOCKED else "Buka pintu"
			if state == RackController.Door.OPEN:
				action = "Tutup pintu"
			elif state == RackController.Door.CLOSED_AFTER_OPEN:
				action = "Kunci pintu"
			var extra_action := ""
			_hud.set_prompt_text("%s — %s pintu %s (E)%s" % [_rack.get("display_name"), action, side, extra_action])
		elif part == "panel_left" or part == "panel_right":
			var side := "left" if part == "panel_left" else "right"
			var panels: Dictionary = _rack.get("panels")
			_hud.set_prompt_text("Panel %s — %s (E)" % [side, "pasang" if not bool(panels.get(side, true)) else "lepas"])
		elif part.begins_with("slot_"):
			var pieces := part.split("_")
			_hud.set_prompt_text("Slot U%s sisi %s — ambil perangkat dengan G lalu pasang (E)" % [pieces[2], pieces[1]])
		else:
			_hud.set_prompt_text("Arahkan ke pintu, panel samping, atau slot U rack.")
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
		"front_door":
			return "Dipilih: pintu depan"
		"rear_door":
			return "Dipilih: pintu belakang"
		"panel_left":
			return "Dipilih: panel kiri"
		"panel_right":
			return "Dipilih: panel kanan"
	var pieces := part.split("_")
	if pieces.size() >= 3 and pieces[0] == "slot":
		return "Dipilih: slot U%s sisi %s" % [pieces[2], pieces[1]]
	return "Dipilih: bagian rack"


func _toggle_rack_door(side: String) -> void:
	var door_states: Dictionary = _rack.get("doors")
	var state: int = int(door_states[side])
	var next_state: int
	var action: String
	if state == RackController.Door.LOCKED:
		next_state = RackController.Door.CLOSED
		action = "dibuka kuncinya"
	elif state == RackController.Door.CLOSED:
		next_state = RackController.Door.OPEN
		action = "dibuka"
	elif state == RackController.Door.OPEN:
		next_state = RackController.Door.CLOSED_AFTER_OPEN
		action = "ditutup"
	else:
		next_state = RackController.Door.LOCKED
		action = "dikunci"
	if bool(_rack.call("set_door", side, next_state)):
		_hud.show_feedback("Pintu %s %s." % [side, action])
	else:
		_hud.show_feedback("State pintu rack tidak valid.", true)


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
