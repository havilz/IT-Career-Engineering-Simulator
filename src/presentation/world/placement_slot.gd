class_name PlacementSlot
extends Node3D

## Thin 3D presentation adapter for a placement slot registered in CarryState.
## Visual tint reflects occupancy state supplied by the scene coordinator.

@export var slot_id: String = ""
@export var display_name: String = ""
@export var accepted_category: String = "any"

var _area: Area3D = null
var _indicator_mesh: MeshInstance3D = null
var _place_point: Node3D = null


func _ready() -> void:
	add_to_group("interactable")
	for child in get_children():
		if child is Area3D:
			_area = child
			_area.set_meta("interactable_owner", self)
		elif child is MeshInstance3D:
			_indicator_mesh = child
		elif child.name == "PlacePoint":
			_place_point = child


func get_place_global_position() -> Vector3:
	if _place_point != null:
		return _place_point.global_position
	return global_position + Vector3(0.0, 0.15, 0.0)


func set_occupied_visual(occupied: bool) -> void:
	if _indicator_mesh == null:
		return
	var mat := _indicator_mesh.get_surface_override_material(0)
	if mat is StandardMaterial3D:
		var std := mat as StandardMaterial3D
		std.albedo_color = Color(0.2, 0.72, 0.35, 0.85) if occupied else Color(0.95, 0.72, 0.2, 0.65)
