class_name PowerSimulation
extends RefCounted

## Tier 1–2 power simulation core modeling PDU outlets, power cables,
## switch states, and overload protection. No scene/UI dependencies.

const SCHEMA_VERSION: int = 1

signal power_state_changed(device_id: String, is_powered: bool)
signal topology_changed

# pdu_id -> { "label": String, "max_watts": int, "outlet_count": int, "switch_on": bool, "outlets": Dictionary (outlet_idx_str -> device_id) }
var _pdus: Dictionary = {}
# device_id -> { "label": String, "draw_watts": int, "switch_on": bool, "connected_pdu": String, "connected_outlet": int, "last_powered": bool }
var _devices: Dictionary = {}


func register_pdu(pdu_id: String, label: String, max_watts: int, outlet_count: int = 6, switch_on: bool = true) -> void:
	_pdus[pdu_id] = {
		"label": label,
		"max_watts": maxi(max_watts, 0),
		"outlet_count": maxi(outlet_count, 1),
		"switch_on": switch_on,
		"outlets": {},
	}


func register_device(device_id: String, label: String, draw_watts: int, switch_on: bool = false) -> void:
	_devices[device_id] = {
		"label": label,
		"draw_watts": maxi(draw_watts, 0),
		"switch_on": switch_on,
		"connected_pdu": "",
		"connected_outlet": -1,
		"last_powered": false,
	}


func set_device_draw_watts(device_id: String, draw_watts: int) -> void:
	if not _devices.has(device_id):
		return
	_devices[device_id]["draw_watts"] = maxi(draw_watts, 0)
	_recompute_all_power()


func connect_power_cable(device_id: String, pdu_id: String, outlet_index: int) -> SimResult:
	if not _devices.has(device_id):
		return SimResult.failure(SimResult.ERR_UNKNOWN_ENTITY, "Perangkat tidak dikenal: %s" % device_id)
	if not _pdus.has(pdu_id):
		return SimResult.failure(SimResult.ERR_UNKNOWN_ENTITY, "PDU tidak dikenal: %s" % pdu_id)

	var pdu: Dictionary = _pdus[pdu_id]
	var max_outlets: int = int(pdu["outlet_count"])
	if outlet_index < 1 or outlet_index > max_outlets:
		return SimResult.failure(
			SimResult.ERR_OUT_OF_RANGE,
			"Outlet #%d tidak ada pada %s (1–%d)." % [outlet_index, str(pdu["label"]), max_outlets]
		)

	var dev: Dictionary = _devices[device_id]
	if str(dev["connected_pdu"]) != "":
		return SimResult.failure(
			SimResult.ERR_ALREADY_CONNECTED,
			"Kabel power %s sudah terhubung." % str(dev["label"])
		)

	var outlets: Dictionary = pdu["outlets"]
	var outlet_key: String = str(outlet_index)
	if outlets.has(outlet_key):
		var occupant_id: String = str(outlets[outlet_key])
		return SimResult.failure(
			SimResult.ERR_OUTLET_OCCUPIED,
			"Outlet #%d sudah dipakai oleh %s." % [outlet_index, str(_devices[occupant_id]["label"])]
		)

	outlets[outlet_key] = device_id
	dev["connected_pdu"] = pdu_id
	dev["connected_outlet"] = outlet_index
	_recompute_all_power()
	topology_changed.emit()
	return SimResult.success("Kabel power %s tersambung ke %s outlet #%d." % [str(dev["label"]), str(pdu["label"]), outlet_index])


func disconnect_power_cable(device_id: String) -> SimResult:
	if not _devices.has(device_id):
		return SimResult.failure(SimResult.ERR_UNKNOWN_ENTITY, "Perangkat tidak dikenal: %s" % device_id)
	var dev: Dictionary = _devices[device_id]
	var pdu_id: String = str(dev["connected_pdu"])
	if pdu_id == "":
		return SimResult.failure(SimResult.ERR_NOT_CONNECTED, "Kabel power %s belum terhubung." % str(dev["label"]))

	var outlet_key: String = str(dev["connected_outlet"])
	if _pdus.has(pdu_id):
		(_pdus[pdu_id]["outlets"] as Dictionary).erase(outlet_key)

	dev["connected_pdu"] = ""
	dev["connected_outlet"] = -1
	_recompute_all_power()
	topology_changed.emit()
	return SimResult.success("Kabel power %s dilepas." % str(dev["label"]))


func set_pdu_switch(pdu_id: String, is_on: bool) -> SimResult:
	if not _pdus.has(pdu_id):
		return SimResult.failure(SimResult.ERR_UNKNOWN_ENTITY, "PDU tidak dikenal: %s" % pdu_id)
	_pdus[pdu_id]["switch_on"] = is_on
	_recompute_all_power()
	topology_changed.emit()
	var label: String = str(_pdus[pdu_id]["label"])
	return SimResult.success("%s %s." % [label, "dinyalakan" if is_on else "dimatikan"])


func set_device_switch(device_id: String, is_on: bool) -> SimResult:
	if not _devices.has(device_id):
		return SimResult.failure(SimResult.ERR_UNKNOWN_ENTITY, "Perangkat tidak dikenal: %s" % device_id)
	_devices[device_id]["switch_on"] = is_on
	_recompute_all_power()
	topology_changed.emit()
	var label: String = str(_devices[device_id]["label"])
	return SimResult.success("Saklar %s %s." % [label, "ON" if is_on else "OFF"])


func is_pdu_on(pdu_id: String) -> bool:
	return _pdus.has(pdu_id) and bool(_pdus[pdu_id]["switch_on"])


func get_pdu_load_watts(pdu_id: String) -> int:
	if not _pdus.has(pdu_id):
		return 0
	var total: int = 0
	var outlets: Dictionary = _pdus[pdu_id]["outlets"]
	for key in outlets.keys():
		var dev_id: String = str(outlets[key])
		if _devices.has(dev_id) and bool(_devices[dev_id]["switch_on"]):
			total += int(_devices[dev_id]["draw_watts"])
	return total


func get_pdu_max_watts(pdu_id: String) -> int:
	if not _pdus.has(pdu_id):
		return 0
	return int(_pdus[pdu_id]["max_watts"])


func is_pdu_overloaded(pdu_id: String) -> bool:
	if not _pdus.has(pdu_id):
		return false
	return get_pdu_load_watts(pdu_id) > get_pdu_max_watts(pdu_id)


func is_power_cable_connected(device_id: String) -> bool:
	if not _devices.has(device_id):
		return false
	return str(_devices[device_id]["connected_pdu"]) != ""


func is_device_switch_on(device_id: String) -> bool:
	if not _devices.has(device_id):
		return false
	return bool(_devices[device_id]["switch_on"])


func is_device_powered(device_id: String) -> bool:
	if not _devices.has(device_id):
		return false
	return bool(_devices[device_id]["last_powered"])


func get_power_status_reason(device_id: String) -> String:
	if not _devices.has(device_id):
		return "Perangkat tidak dikenal."
	var dev: Dictionary = _devices[device_id]
	var pdu_id: String = str(dev["connected_pdu"])
	if pdu_id == "":
		return "Kabel power belum terhubung ke PDU."
	if not is_pdu_on(pdu_id):
		return "PDU dalam kondisi OFF."
	if is_pdu_overloaded(pdu_id):
		return "PDU overload (%dW / %dW) — daya diputus." % [get_pdu_load_watts(pdu_id), get_pdu_max_watts(pdu_id)]
	if not bool(dev["switch_on"]):
		return "Saklar daya perangkat OFF."
	return "Menyala normal (%dW)." % int(dev["draw_watts"])


func to_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"pdus": _pdus.duplicate(true),
		"devices": _devices.duplicate(true),
	}


func from_dict(data: Dictionary) -> bool:
	_pdus.clear()
	_devices.clear()
	var raw_pdus: Variant = data.get("pdus", {})
	if raw_pdus is Dictionary:
		for pid in (raw_pdus as Dictionary).keys():
			_pdus[str(pid)] = (raw_pdus[pid] as Dictionary).duplicate(true)
	var raw_devs: Variant = data.get("devices", {})
	if raw_devs is Dictionary:
		for did in (raw_devs as Dictionary).keys():
			_devices[str(did)] = (raw_devs[did] as Dictionary).duplicate(true)
	_recompute_all_power(true)
	topology_changed.emit()
	return true


func _recompute_all_power(silent: bool = false) -> void:
	for dev_id in _devices.keys():
		var dev: Dictionary = _devices[dev_id]
		var pdu_id: String = str(dev["connected_pdu"])
		var powered: bool = (
			pdu_id != ""
			and _pdus.has(pdu_id)
			and bool(_pdus[pdu_id]["switch_on"])
			and not is_pdu_overloaded(pdu_id)
			and bool(dev["switch_on"])
		)
		var prev: bool = bool(dev.get("last_powered", false))
		dev["last_powered"] = powered
		if not silent and powered != prev:
			power_state_changed.emit(str(dev_id), powered)
