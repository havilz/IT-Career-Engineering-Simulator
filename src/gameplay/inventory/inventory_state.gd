class_name InventoryState
extends RefCounted

## Simple stable-ID inventory counter with snapshot serialization.
## Contains no UI or scene dependencies.

const SCHEMA_VERSION: int = 1

signal inventory_changed

# component_id (String) -> count (int)
var _counts: Dictionary = {}


func add_item(component_id: String, amount: int = 1) -> void:
	if component_id == "" or amount <= 0:
		return
	_counts[component_id] = int(_counts.get(component_id, 0)) + amount
	inventory_changed.emit()


func get_count(component_id: String) -> int:
	return int(_counts.get(component_id, 0))


func has_item(component_id: String, amount: int = 1) -> bool:
	return get_count(component_id) >= amount


func consume_item(component_id: String, amount: int = 1) -> bool:
	if amount <= 0 or not has_item(component_id, amount):
		return false
	var remaining: int = get_count(component_id) - amount
	if remaining <= 0:
		_counts.erase(component_id)
	else:
		_counts[component_id] = remaining
	inventory_changed.emit()
	return true


func get_all_counts() -> Dictionary:
	return _counts.duplicate(true)


func to_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"counts": _counts.duplicate(true),
	}


func from_dict(data: Dictionary) -> bool:
	_counts.clear()
	var raw_counts: Variant = data.get("counts", {})
	if raw_counts is Dictionary:
		for key in (raw_counts as Dictionary).keys():
			var amount: int = int(raw_counts[key])
			if amount > 0:
				_counts[str(key)] = amount
	inventory_changed.emit()
	return true
