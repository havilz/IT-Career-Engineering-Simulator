class_name CarryState
extends RefCounted

## Pure gameplay state & validation rules for picking up and placing items in Phase 1.
## Has no dependency on Node3D, Control, or the scene tree.

signal state_changed

# item_id (String) -> { "display_name": String, "category": String, "slot_id": String }
var _items: Dictionary = {}
# slot_id (String) -> { "display_name": String, "accepted_category": String, "item_id": String }
var _slots: Dictionary = {}
var _held_item_id: String = ""


func register_item(item_id: String, display_name: String, category: String, initial_slot_id: String = "") -> void:
	_items[item_id] = {
		"display_name": display_name,
		"category": category,
		"slot_id": "",
	}
	if initial_slot_id != "" and _slots.has(initial_slot_id):
		var slot: Dictionary = _slots[initial_slot_id]
		if str(slot["item_id"]) == "" and _is_category_allowed(category, str(slot["accepted_category"])):
			slot["item_id"] = item_id
			_items[item_id]["slot_id"] = initial_slot_id


func register_slot(slot_id: String, display_name: String, accepted_category: String = "any") -> void:
	_slots[slot_id] = {
		"display_name": display_name,
		"accepted_category": accepted_category,
		"item_id": "",
	}


func get_held_item_id() -> String:
	return _held_item_id


func is_holding_item() -> bool:
	return _held_item_id != ""


func get_item_display_name(item_id: String) -> String:
	if not _items.has(item_id):
		return ""
	return str(_items[item_id]["display_name"])


func get_item_slot_id(item_id: String) -> String:
	if not _items.has(item_id):
		return ""
	return str(_items[item_id]["slot_id"])


func get_slot_display_name(slot_id: String) -> String:
	if not _slots.has(slot_id):
		return ""
	return str(_slots[slot_id]["display_name"])


func get_slot_item_id(slot_id: String) -> String:
	if not _slots.has(slot_id):
		return ""
	return str(_slots[slot_id]["item_id"])


func get_slot_accepted_category(slot_id: String) -> String:
	if not _slots.has(slot_id):
		return ""
	return str(_slots[slot_id]["accepted_category"])


func can_pick_up(item_id: String) -> InteractionResult:
	if not _items.has(item_id):
		return InteractionResult.failure(
			InteractionResult.ERR_UNKNOWN_ITEM,
			"Barang tidak dikenal: %s" % item_id
		)
	if _held_item_id == item_id:
		return InteractionResult.failure(
			InteractionResult.ERR_ALREADY_HELD,
			"Barang ini sudah kamu pegang."
		)
	if _held_item_id != "":
		var held_name: String = get_item_display_name(_held_item_id)
		return InteractionResult.failure(
			InteractionResult.ERR_HANDS_FULL,
			"Tangan penuh (sedang pegang %s)." % held_name
		)
	return InteractionResult.success("Bisa diambil.")


func try_pick_up(item_id: String) -> InteractionResult:
	var check: InteractionResult = can_pick_up(item_id)
	if not check.ok:
		return check

	var prev_slot_id: String = str(_items[item_id]["slot_id"])
	if prev_slot_id != "" and _slots.has(prev_slot_id):
		_slots[prev_slot_id]["item_id"] = ""

	_items[item_id]["slot_id"] = ""
	_held_item_id = item_id
	state_changed.emit()
	return InteractionResult.success("Mengambil %s." % get_item_display_name(item_id))


func can_place_in_slot(slot_id: String) -> InteractionResult:
	if not _slots.has(slot_id):
		return InteractionResult.failure(
			InteractionResult.ERR_UNKNOWN_SLOT,
			"Slot tidak dikenal: %s" % slot_id
		)
	if _held_item_id == "":
		return InteractionResult.failure(
			InteractionResult.ERR_NOTHING_HELD,
			"Tidak ada barang yang sedang dipegang."
		)
	var slot: Dictionary = _slots[slot_id]
	var occupant_id: String = str(slot["item_id"])
	if occupant_id != "":
		return InteractionResult.failure(
			InteractionResult.ERR_SLOT_OCCUPIED,
			"Slot %s sudah terisi (%s)." % [str(slot["display_name"]), get_item_display_name(occupant_id)]
		)
	var item_category: String = str(_items[_held_item_id]["category"])
	var accepted: String = str(slot["accepted_category"])
	if not _is_category_allowed(item_category, accepted):
		return InteractionResult.failure(
			InteractionResult.ERR_INVALID_SLOT_CATEGORY,
			"%s tidak cocok untuk %s." % [get_item_display_name(_held_item_id), str(slot["display_name"])]
		)
	return InteractionResult.success("Bisa dipasang.")


func try_place_in_slot(slot_id: String) -> InteractionResult:
	var check: InteractionResult = can_place_in_slot(slot_id)
	if not check.ok:
		return check

	var placed_id: String = _held_item_id
	_slots[slot_id]["item_id"] = placed_id
	_items[placed_id]["slot_id"] = slot_id
	_held_item_id = ""
	state_changed.emit()
	return InteractionResult.success(
		"Memasang %s di %s." % [get_item_display_name(placed_id), get_slot_display_name(slot_id)]
	)


func try_drop() -> InteractionResult:
	if _held_item_id == "":
		return InteractionResult.failure(
			InteractionResult.ERR_NOTHING_HELD,
			"Tidak ada barang yang bisa ditaruh."
		)
	var dropped_name: String = get_item_display_name(_held_item_id)
	_held_item_id = ""
	state_changed.emit()
	return InteractionResult.success("Meletakkan %s." % dropped_name)


func _is_category_allowed(item_category: String, accepted_category: String) -> bool:
	return accepted_category == "any" or item_category == accepted_category
