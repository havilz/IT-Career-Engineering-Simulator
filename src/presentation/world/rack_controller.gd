class_name ServerRackController
extends Node3D
## Pasang di node root instance GLB rak (Godot 4).

enum Door { LOCKED, CLOSED, OPEN }
enum RackType { CABINET, OPEN_RACK }

const UNITS := 42
const U_METERS := 0.04445
const UNLOCKED_HANDLE := 35.0

@export var display_name: String = "Rak Server 42U"
@export var rack_type: RackType = RackType.CABINET

signal door_changed(side: String, state: Door)

var doors := {"front": Door.LOCKED, "rear": Door.LOCKED}
var _installed := {}  # Node3D -> {u, size, side}
var _selected_interaction_highlight: MeshInstance3D
var _follow_interaction_areas: Array[Dictionary] = []


func _ready() -> void:
	add_to_group("interactable")
	_apply_rack_type()
	if rack_type == RackType.CABINET:
		_create_handle_interaction_area("front_handle", "Handle_Front")
		_create_handle_interaction_area("rear_handle", "Handle_Rear")
		_create_door_interaction_area("front_door", "Door_Front", Vector3(299.0, 1010.5, 0.0), Vector3(0.6, 1.9, 0.08))
		_create_door_interaction_area("rear_door", "Door_Rear_A", Vector3(149.0, 1010.5, 0.0), Vector3(0.3, 1.9, 0.08))
		_create_door_interaction_area("rear_door", "Door_Rear_B", Vector3(-149.0, 1010.5, 0.0), Vector3(0.3, 1.9, 0.08))
	for side: String in ["front", "rear"]:
		for u: int in range(1, UNITS + 1):
			var slot_name := ("Slot_Rear_U%d" if side == "rear" else "Slot_U%d") % u
			var slot := _part(slot_name)
			if slot == null:
				continue
			var local_transform := global_transform.affine_inverse() * slot.global_transform
			_create_interaction_area("slot_%s_%d" % [side, u], local_transform.origin, Vector3(0.58, 0.034, 0.12), local_transform.basis)


func _apply_rack_type() -> void:
	var open_rack := rack_type == RackType.OPEN_RACK
	for node_name in ["Panel_Left", "Panel_Right", "Door_Front", "Door_Rear_A", "Door_Rear_B", "Handle_Front", "Handle_Rear"]:
		var part := _part(node_name)
		if part != null:
			part.visible = not open_rack
	var cabinet_collision := get_node_or_null("RackBody/CabinetEnvelopeCollision") as CollisionShape3D
	if cabinet_collision != null:
		cabinet_collision.disabled = open_rack
	var rack_body := get_node_or_null("RackBody")
	if rack_body != null:
		for child in rack_body.get_children():
			if child is CollisionShape3D and str(child.name).begins_with("OpenFrameCollision"):
				(child as CollisionShape3D).disabled = not open_rack


func _create_interaction_area(part: String, local_position: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void:
	var area := Area3D.new()
	area.name = "RackInteract_%s" % part
	area.collision_layer = 1
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	area.position = local_position
	area.basis = basis
	area.set_meta("interactable_owner", self)
	area.set_meta("rack_part", part)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	area.add_child(collision)
	add_child(area)


func _create_handle_interaction_area(part: String, handle_name: String) -> void:
	var handle := _part(handle_name)
	if handle == null:
		push_warning("Gagang rack tidak ditemukan: " + handle_name)
		return
	_create_follow_interaction_area(part, handle, Vector3(0.0, -55.0, 0.0), Vector3(0.28, 0.46, 0.26), true)


func _create_door_interaction_area(part: String, door_name: String, local_position: Vector3, size: Vector3) -> void:
	var door := _part(door_name)
	if door == null:
		push_warning("Daun pintu rack tidak ditemukan: " + door_name)
		return
	_create_follow_interaction_area(part, door, local_position, size)


func _create_follow_interaction_area(part: String, follow_node: Node3D, offset_mm: Vector3, size: Vector3, aim_assist := false) -> void:
	var area := Area3D.new()
	area.name = "RackInteract_%s" % part
	area.collision_layer = 1
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	area.set_meta("interactable_owner", self)
	area.set_meta("rack_part", part)
	if aim_assist:
		area.add_to_group("interaction_aim_assist")
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	area.add_child(collision)
	add_child(area)
	_follow_interaction_areas.append({"area": area, "node": follow_node, "offset_mm": offset_mm})
	_sync_follow_interaction_area(_follow_interaction_areas.back())


func _sync_follow_interaction_area(entry: Dictionary) -> void:
	var area := entry.get("area") as Area3D
	var follow_node := entry.get("node") as Node3D
	if not is_instance_valid(area) or not is_instance_valid(follow_node):
		return
	var offset_mm: Vector3 = entry.get("offset_mm", Vector3.ZERO)
	area.global_transform = Transform3D(follow_node.global_basis.orthonormalized(), follow_node.to_global(offset_mm))


func _part(node_name: String) -> Node3D:
	return find_child(node_name, true, false) as Node3D


func set_selected_interaction_part(part: String) -> void:
	if _selected_interaction_highlight != null and is_instance_valid(_selected_interaction_highlight):
		_selected_interaction_highlight.queue_free()
	_selected_interaction_highlight = null
	if part.is_empty():
		return
	var area := find_child("RackInteract_%s" % part, true, false) as Area3D
	if area == null:
		return
	var collision := area.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision == null or not collision.shape is BoxShape3D:
		return
	var marker := MeshInstance3D.new()
	marker.name = "SelectedPartHighlight"
	var box := BoxMesh.new()
	box.size = (collision.shape as BoxShape3D).size + Vector3(0.025, 0.025, 0.025)
	marker.mesh = box
	marker.position = collision.position
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.wireframe = true
	material.no_depth_test = true
	material.albedo_color = Color(0.12, 1.0, 0.24, 0.95)
	material.emission_enabled = true
	material.emission = Color(0.08, 1.0, 0.18)
	marker.material_override = material
	area.add_child(marker)
	_selected_interaction_highlight = marker


func get_installed_device(u: int, side: String) -> Node3D:
	for device: Node3D in _installed.keys():
		var info: Dictionary = _installed[device]
		if int(info.get("u", 0)) == u and str(info.get("side", "")) == side:
			return device
	return null


## Pintu hanya berpindah satu langkah pada LOCKED <-> CLOSED <-> OPEN.
func set_door(side: String, state: Door) -> bool:
	if not doors.has(side):
		push_error("Pintu tidak ada: " + side)
		return false
	var now: Door = doors[side]
	var valid_next := (now == Door.LOCKED and state == Door.CLOSED) \
		or (now == Door.CLOSED and state == Door.LOCKED) \
		or (now == Door.CLOSED and state == Door.OPEN) \
		or (now == Door.OPEN and state == Door.CLOSED)
	if not valid_next:
		return false
	_set_door_leaves_visible(side, true)
	doors[side] = state
	door_changed.emit(side, state)
	return true


func is_door_animation_complete(side: String) -> bool:
	if rack_type == RackType.OPEN_RACK:
		return true
	if not doors.has(side):
		return false
	var targets := {"Door_Front": -110.0 if doors[side] == Door.OPEN else 0.0} if side == "front" else {
		"Door_Rear_A": 100.0 if doors[side] == Door.OPEN else 0.0,
		"Door_Rear_B": -100.0 if doors[side] == Door.OPEN else 0.0
	}
	for node_name: String in targets:
		var leaf := _part(node_name)
		if leaf == null or absf(wrapf(leaf.rotation.y - deg_to_rad(float(targets[node_name])), -PI, PI)) > deg_to_rad(1.0):
			return false
	return true


func _set_door_leaves_visible(side: String, visible: bool) -> void:
	var node_names := ["Door_Front"] if side == "front" else ["Door_Rear_A", "Door_Rear_B"]
	for node_name: String in node_names:
		var leaf := _part(node_name)
		if leaf != null:
			leaf.visible = visible


func is_free(u: int, size := 1, side := "front") -> bool:
	if u < 1 or size < 1 or u + size - 1 > UNITS:
		return false
	for d in _installed.values():
		if d.side == side and not (u + size - 1 < d.u or u > d.u + d.size - 1):
			return false
	return true


## side: "front" atau "rear". U1 paling bawah. ear_offset_mm: PDU 51, switch 24 port 117.
func install(device: Node3D, u: int, ear_offset_mm: float, side := "front", size := 1) -> bool:
	if side != "front" and side != "rear":
		push_error("Sisi tidak ada: " + side)
		return false
	var slot := _part(("Slot_Rear_U%d" if side == "rear" else "Slot_U%d") % u)
	if slot == null or _installed.has(device) or not is_free(u, size, side):
		return false
	var own_scale := device.scale
	if device.get_parent():
		device.reparent(self)
	else:
		add_child(device)
	var rot := slot.global_basis.orthonormalized()
	var offset := Vector3(0.0, (size - 1) * U_METERS / 2.0, -ear_offset_mm / 1000.0)
	device.global_transform = Transform3D(rot.scaled_local(own_scale), slot.global_position + rot * offset)
	_installed[device] = {"u": u, "size": size, "side": side}
	return true


## Melepas dari rak. Node tidak dihapus; pindahkan atau queue_free() sesuai kebutuhan.
func remove(device: Node3D) -> bool:
	if not _installed.erase(device):
		return false
	remove_child(device)
	return true


func _turn(node_name: String, degrees: float, axis: int, weight: float) -> void:
	var node := _part(node_name)
	if node:
		var r := node.rotation
		r[axis] = lerp_angle(r[axis], deg_to_rad(degrees), weight)
		node.rotation = r


func _process(delta: float) -> void:
	if rack_type == RackType.OPEN_RACK:
		return
	var w := minf(1.0, delta * 6.0)
	_turn("Door_Front", -110.0 if doors["front"] == Door.OPEN else 0.0, 1, w)
	var rear := 100.0 if doors["rear"] == Door.OPEN else 0.0
	_turn("Door_Rear_A", rear, 1, w)
	_turn("Door_Rear_B", -rear, 1, w)
	_turn("Handle_Front", 0.0 if doors["front"] == Door.LOCKED else UNLOCKED_HANDLE, 2, w)
	_turn("Handle_Rear", 0.0 if doors["rear"] == Door.LOCKED else UNLOCKED_HANDLE, 2, w)
	for side: String in ["front", "rear"]:
		if doors[side] == Door.OPEN and is_door_animation_complete(side):
			_set_door_leaves_visible(side, false)
	for entry in _follow_interaction_areas:
		_sync_follow_interaction_area(entry)
