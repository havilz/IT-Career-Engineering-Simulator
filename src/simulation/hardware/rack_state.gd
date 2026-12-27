class_name RackState
extends RefCounted

## Pure simulation model for rack unit (U) mounting.
## Validates unit bounds, collisions, and duplicate device mounts.

const SCHEMA_VERSION: int = 1

signal rack_changed

var rack_id: String = ""
var total_units: int = 12

# device_id (String) -> { "start_u": int, "height_u": int, "label": String }
var _mounts: Dictionary = {}


func _init(p_rack_id: String = "rack_01", p_total_units: int = 12) -> void:
	rack_id = p_rack_id
	total_units = maxi(p_total_units, 1)


func is_mounted(device_id: String) -> bool:
	return _mounts.has(device_id)


func get_mount_info(device_id: String) -> Dictionary:
	if not _mounts.has(device_id):
		return {}
	return (_mounts[device_id] as Dictionary).duplicate(true)


func get_all_mounts() -> Dictionary:
	return _mounts.duplicate(true)


func mount_device(device_id: String, start_u: int, height_u: int, label: String = "") -> SimResult:
	if device_id == "":
		return SimResult.failure(SimResult.ERR_UNKNOWN_ENTITY, "ID perangkat tidak valid.")
	if _mounts.has(device_id):
		return SimResult.failure(SimResult.ERR_ALREADY_MOUNTED, "Perangkat %s sudah terpasang di rack." % device_id)
	if height_u <= 0 or start_u < 1 or (start_u + height_u - 1) > total_units:
		return SimResult.failure(
			SimResult.ERR_OUT_OF_RANGE,
			"Posisi U%d–U%d di luar kapasitas rack (1–%dU)." % [start_u, start_u + height_u - 1, total_units]
		)

	var end_u: int = start_u + height_u - 1
	for existing_id in _mounts.keys():
		var info: Dictionary = _mounts[existing_id]
		var ex_start: int = int(info["start_u"])
		var ex_end: int = ex_start + int(info["height_u"]) - 1
		if start_u <= ex_end and end_u >= ex_start:
			return SimResult.failure(
				SimResult.ERR_UNIT_OCCUPIED,
				"Unit U%d–U%d bertabrakan dengan %s (U%d–U%d)." % [start_u, end_u, str(info["label"]), ex_start, ex_end]
			)

	var display_label: String = device_id if label == "" else label
	_mounts[device_id] = {
		"start_u": start_u,
		"height_u": height_u,
		"label": display_label,
	}
	rack_changed.emit()
	return SimResult.success("Memasang %s pada U%d–U%d." % [display_label, start_u, end_u])


func unmount_device(device_id: String) -> SimResult:
	if not _mounts.has(device_id):
		return SimResult.failure(SimResult.ERR_NOT_MOUNTED, "Perangkat %s belum terpasang di rack." % device_id)
	var label: String = str(_mounts[device_id]["label"])
	_mounts.erase(device_id)
	rack_changed.emit()
	return SimResult.success("Melepas %s dari rack." % label)


func to_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"rack_id": rack_id,
		"total_units": total_units,
		"mounts": _mounts.duplicate(true),
	}


func from_dict(data: Dictionary) -> bool:
	rack_id = str(data.get("rack_id", rack_id))
	total_units = maxi(int(data.get("total_units", total_units)), 1)
	_mounts.clear()
	var raw_mounts: Variant = data.get("mounts", {})
	if raw_mounts is Dictionary:
		for key in (raw_mounts as Dictionary).keys():
			var info: Variant = raw_mounts[key]
			if info is Dictionary:
				_mounts[str(key)] = (info as Dictionary).duplicate(true)
	rack_changed.emit()
	return true
