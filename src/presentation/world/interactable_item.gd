class_name InteractableItem
extends Node3D

## Thin 3D presentation adapter for a pickable item registered in CarryState.
## Contains no gameplay validation rules.

@export var item_id: String = ""
@export var display_name: String = ""
@export var category: String = "misc"

var home_position: Vector3 = Vector3.ZERO
var _area: Area3D = null


func _ready() -> void:
	home_position = global_position
	add_to_group("interactable")
	add_to_group("carryable")
	for child in get_children():
		if child is Area3D:
			_area = child
			_area.set_meta("interactable_owner", self)
			break


func set_interactable_enabled(enabled: bool) -> void:
	if _area != null:
		_area.monitoring = enabled
		_area.monitorable = enabled
		for child in _area.get_children():
			if child is CollisionShape3D:
				(child as CollisionShape3D).disabled = not enabled
