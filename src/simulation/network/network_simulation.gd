class_name NetworkSimulation
extends RefCounted

## Tier 1–2 network topology & link state simulation core.
## Link UP requires: cable connected, cable healthy, and both endpoint devices powered.
## Has no scene/UI dependencies.

const SCHEMA_VERSION: int = 1

signal cable_connected(link_id: String, endpoint_a: String, endpoint_b: String)
signal cable_disconnected(link_id: String, endpoint_a: String, endpoint_b: String)
signal link_state_changed(link_id: String, is_up: bool)

var _power_sim: PowerSimulation

# "device_id:port_id" -> { "device_id": String, "port_id": String, "port_type": String, "link_id": String }
var _ports: Dictionary = {}
# link_id -> { "a": String, "b": String, "cable_type": String, "healthy": bool, "is_up": bool }
var _links: Dictionary = {}
var _next_link_num: int = 1


func _init(power_sim: PowerSimulation = null) -> void:
	_power_sim = power_sim
	if _power_sim != null:
		_power_sim.power_state_changed.connect(_on_device_power_changed)


func register_port(device_id: String, port_id: String, port_type: String = "ethernet") -> void:
	var key: String = make_endpoint_key(device_id, port_id)
	_ports[key] = {
		"device_id": device_id,
		"port_id": port_id,
		"port_type": port_type,
		"link_id": "",
	}


static func make_endpoint_key(device_id: String, port_id: String) -> String:
	return "%s:%s" % [device_id, port_id]


func connect_cable(endpoint_a: String, endpoint_b: String, cable_type: String = "ethernet", cable_healthy: bool = true) -> SimResult:
	if not _ports.has(endpoint_a):
		return SimResult.failure(SimResult.ERR_UNKNOWN_ENTITY, "Port asal tidak ditemukan: %s" % endpoint_a)
	if not _ports.has(endpoint_b):
		return SimResult.failure(SimResult.ERR_UNKNOWN_ENTITY, "Port tujuan tidak ditemukan: %s" % endpoint_b)
	if endpoint_a == endpoint_b:
		return SimResult.failure(SimResult.ERR_SELF_LINK, "Tidak bisa menghubungkan port ke dirinya sendiri.")

	var port_a: Dictionary = _ports[endpoint_a]
	var port_b: Dictionary = _ports[endpoint_b]
	if str(port_a["link_id"]) != "":
		return SimResult.failure(SimResult.ERR_PORT_OCCUPIED, "Port %s sudah terhubung kabel." % endpoint_a)
	if str(port_b["link_id"]) != "":
		return SimResult.failure(SimResult.ERR_PORT_OCCUPIED, "Port %s sudah terhubung kabel." % endpoint_b)

	if str(port_a["port_type"]) != cable_type or str(port_b["port_type"]) != cable_type:
		return SimResult.failure(
			SimResult.ERR_PORT_TYPE_MISMATCH,
			"Tipe kabel (%s) tidak cocok dengan port (%s / %s)." % [cable_type, str(port_a["port_type"]), str(port_b["port_type"])]
		)

	var link_id: String = "link_%d" % _next_link_num
	_next_link_num += 1
	_links[link_id] = {
		"a": endpoint_a,
		"b": endpoint_b,
		"cable_type": cable_type,
		"healthy": cable_healthy,
		"is_up": false,
	}
	port_a["link_id"] = link_id
	port_b["link_id"] = link_id

	cable_connected.emit(link_id, endpoint_a, endpoint_b)
	_recompute_link(link_id, false)

	var msg: String = "Kabel %s terhubung (%s ↔ %s)." % [cable_type, endpoint_a, endpoint_b]
	if not cable_healthy:
		msg += " (Peringatan: kondisi kabel rusak, link DOWN)"
	return SimResult.success(msg)


func disconnect_endpoint(endpoint_key: String) -> SimResult:
	if not _ports.has(endpoint_key):
		return SimResult.failure(SimResult.ERR_UNKNOWN_ENTITY, "Port tidak ditemukan: %s" % endpoint_key)
	var link_id: String = str(_ports[endpoint_key]["link_id"])
	if link_id == "":
		return SimResult.failure(SimResult.ERR_NOT_CONNECTED, "Tidak ada kabel pada port %s." % endpoint_key)
	return disconnect_link(link_id)


func disconnect_link(link_id: String) -> SimResult:
	if not _links.has(link_id):
		return SimResult.failure(SimResult.ERR_NOT_CONNECTED, "Link tidak ditemukan: %s" % link_id)

	var link: Dictionary = _links[link_id]
	var ep_a: String = str(link["a"])
	var ep_b: String = str(link["b"])
	var was_up: bool = bool(link["is_up"])

	if _ports.has(ep_a):
		_ports[ep_a]["link_id"] = ""
	if _ports.has(ep_b):
		_ports[ep_b]["link_id"] = ""
	_links.erase(link_id)

	if was_up:
		link_state_changed.emit(link_id, false)
	cable_disconnected.emit(link_id, ep_a, ep_b)
	return SimResult.success("Kabel dilepas dari %s ↔ %s." % [ep_a, ep_b])


func is_endpoint_connected(endpoint_key: String) -> bool:
	return _ports.has(endpoint_key) and str(_ports[endpoint_key]["link_id"]) != ""


func is_endpoint_link_up(endpoint_key: String) -> bool:
	if not _ports.has(endpoint_key):
		return false
	var link_id: String = str(_ports[endpoint_key]["link_id"])
	if link_id == "" or not _links.has(link_id):
		return false
	return bool(_links[link_id]["is_up"])


func get_endpoint_link_id(endpoint_key: String) -> String:
	if not _ports.has(endpoint_key):
		return ""
	return str(_ports[endpoint_key]["link_id"])


func get_link_peer(endpoint_key: String) -> String:
	var link_id: String = get_endpoint_link_id(endpoint_key)
	if link_id == "" or not _links.has(link_id):
		return ""
	var link: Dictionary = _links[link_id]
	return str(link["b"]) if str(link["a"]) == endpoint_key else str(link["a"])


func get_link_status_reason(endpoint_key: String) -> String:
	if not _ports.has(endpoint_key):
		return "Port tidak dikenal."
	var link_id: String = str(_ports[endpoint_key]["link_id"])
	if link_id == "" or not _links.has(link_id):
		return "Kabel jaringan belum terhubung."
	var link: Dictionary = _links[link_id]
	if not bool(link["healthy"]):
		return "Kabel jaringan rusak — link DOWN."
	var dev_a: String = str(_ports[str(link["a"])]["device_id"])
	var dev_b: String = str(_ports[str(link["b"])]["device_id"])
	if _power_sim != null:
		if not _power_sim.is_device_powered(dev_a):
			return "Perangkat %s belum menyala — link DOWN." % dev_a
		if not _power_sim.is_device_powered(dev_b):
			return "Perangkat %s belum menyala — link DOWN." % dev_b
	return "Link UP (%s ↔ %s)." % [str(link["a"]), str(link["b"])]


func recompute_all_links() -> void:
	for link_id in _links.keys():
		_recompute_link(str(link_id), false)


func to_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"next_link_num": _next_link_num,
		"ports": _ports.duplicate(true),
		"links": _links.duplicate(true),
	}


func from_dict(data: Dictionary) -> bool:
	_next_link_num = int(data.get("next_link_num", 1))
	_ports.clear()
	_links.clear()
	var raw_ports: Variant = data.get("ports", {})
	if raw_ports is Dictionary:
		for pk in (raw_ports as Dictionary).keys():
			_ports[str(pk)] = (raw_ports[pk] as Dictionary).duplicate(true)
	var raw_links: Variant = data.get("links", {})
	if raw_links is Dictionary:
		for lk in (raw_links as Dictionary).keys():
			_links[str(lk)] = (raw_links[lk] as Dictionary).duplicate(true)
	for link_id in _links.keys():
		_recompute_link(str(link_id), true)
	return true


func _on_device_power_changed(_device_id: String, _is_powered: bool) -> void:
	recompute_all_links()


func _recompute_link(link_id: String, silent: bool) -> void:
	if not _links.has(link_id):
		return
	var link: Dictionary = _links[link_id]
	var ep_a: String = str(link["a"])
	var ep_b: String = str(link["b"])
	var healthy: bool = bool(link["healthy"])
	var powered_a: bool = true
	var powered_b: bool = true
	if _power_sim != null:
		powered_a = _power_sim.is_device_powered(str(_ports[ep_a]["device_id"]))
		powered_b = _power_sim.is_device_powered(str(_ports[ep_b]["device_id"]))

	var is_up: bool = healthy and powered_a and powered_b
	var prev: bool = bool(link.get("is_up", false))
	link["is_up"] = is_up
	if not silent and is_up != prev:
		link_state_changed.emit(link_id, is_up)
