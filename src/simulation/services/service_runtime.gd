class_name ServiceRuntime
extends RefCounted

## Service lifecycle & dependency engine for the simulated virtual host.
## Services depend on real host boot state, installation state, and network link state.

const SCHEMA_VERSION: int = 1

signal service_changed(service_name: String, state: String)

enum State { STOPPED, RUNNING, DEGRADED }

# service_name -> { "display_name": String, "port": int, "requires_network": bool, "installed": bool, "enabled": bool, "state": String, "ram_mb": int, "cpu_pct": float }
var _services: Dictionary = {}


func _init() -> void:
	seed_default_services()


func seed_default_services() -> void:
	_services = {
		"ssh": {
			"display_name": "OpenSSH Server",
			"port": 22,
			"requires_network": true,
			"installed": true,
			"enabled": false,
			"state": "stopped",
			"ram_mb": 48,
			"cpu_pct": 2.0,
		},
		"nginx": {
			"display_name": "Nginx Web Server",
			"port": 80,
			"requires_network": true,
			"installed": false,
			"enabled": false,
			"state": "stopped",
			"ram_mb": 128,
			"cpu_pct": 8.0,
		},
	}


func has_service(service_name: String) -> bool:
	return _services.has(service_name)


func get_service_names() -> Array[String]:
	var names: Array[String] = []
	for key in _services.keys():
		names.append(str(key))
	names.sort()
	return names


func get_service_info(service_name: String) -> Dictionary:
	if not _services.has(service_name):
		return {}
	return (_services[service_name] as Dictionary).duplicate(true)


func is_service_installed(service_name: String) -> bool:
	return _services.has(service_name) and bool(_services[service_name]["installed"])


func is_service_running(service_name: String) -> bool:
	return _services.has(service_name) and str(_services[service_name]["state"]) == "running"


func is_service_enabled(service_name: String) -> bool:
	return _services.has(service_name) and bool(_services[service_name]["enabled"])


func install_service(service_name: String) -> SimResult:
	if not _services.has(service_name):
		return SimResult.failure(SimResult.ERR_UNKNOWN_ENTITY, "Paket '%s' tidak ditemukan di repositori." % service_name)
	var svc: Dictionary = _services[service_name]
	if bool(svc["installed"]):
		return SimResult.success("%s sudah terpasang." % str(svc["display_name"]))
	svc["installed"] = true
	service_changed.emit(service_name, str(svc["state"]))
	return SimResult.success("Berhasil memasang %s (%s)." % [str(svc["display_name"]), service_name])


func enable_service(service_name: String) -> SimResult:
	if not _services.has(service_name):
		return SimResult.failure(SimResult.ERR_UNKNOWN_ENTITY, "Service '%s' tidak dikenal." % service_name)
	if not bool(_services[service_name]["installed"]):
		return SimResult.failure(SimResult.ERR_NOT_CONNECTED, "Service '%s' belum terpasang." % service_name)
	_services[service_name]["enabled"] = true
	service_changed.emit(service_name, str(_services[service_name]["state"]))
	return SimResult.success("Service %s di-enable saat boot." % service_name)


func start_service(service_name: String, host_running: bool, network_up: bool) -> SimResult:
	if not _services.has(service_name):
		return SimResult.failure(SimResult.ERR_UNKNOWN_ENTITY, "Service '%s' tidak dikenal." % service_name)
	var svc: Dictionary = _services[service_name]
	if not bool(svc["installed"]):
		return SimResult.failure(SimResult.ERR_NOT_CONNECTED, "Service '%s' belum terpasang. Jalankan: apt install %s" % [service_name, service_name])
	if not host_running:
		return SimResult.failure(SimResult.ERR_NOT_MOUNTED, "Host belum menyala / OS belum boot.")
	if bool(svc["requires_network"]) and not network_up:
		svc["state"] = "degraded"
		service_changed.emit(service_name, "degraded")
		return SimResult.failure(SimResult.ERR_NOT_CONNECTED, "Service '%s' gagal jalan: link jaringan DOWN." % service_name)

	svc["state"] = "running"
	service_changed.emit(service_name, "running")
	return SimResult.success("Service %s aktif (running) di port %d." % [service_name, int(svc["port"])])


func stop_service(service_name: String) -> SimResult:
	if not _services.has(service_name):
		return SimResult.failure(SimResult.ERR_UNKNOWN_ENTITY, "Service '%s' tidak dikenal." % service_name)
	_services[service_name]["state"] = "stopped"
	service_changed.emit(service_name, "stopped")
	return SimResult.success("Service %s dihentikan." % service_name)


func evaluate_dependencies(host_running: bool, network_up: bool) -> void:
	for key in _services.keys():
		var name_str: String = str(key)
		var svc: Dictionary = _services[name_str]
		var state_str: String = str(svc["state"])
		if not host_running:
			if state_str != "stopped":
				svc["state"] = "stopped"
				service_changed.emit(name_str, "stopped")
		elif state_str == "running" and bool(svc["requires_network"]) and not network_up:
			svc["state"] = "degraded"
			service_changed.emit(name_str, "degraded")
		elif state_str == "degraded" and bool(svc["requires_network"]) and network_up:
			svc["state"] = "running"
			service_changed.emit(name_str, "running")


func check_service_health(service_name: String, host_running: bool, network_up: bool) -> SimResult:
	if not _services.has(service_name):
		return SimResult.failure(SimResult.ERR_UNKNOWN_ENTITY, "Service '%s' tidak dikenal." % service_name)
	var svc: Dictionary = _services[service_name]
	if not bool(svc["installed"]):
		return SimResult.failure(SimResult.ERR_NOT_CONNECTED, "UNHEALTHY: %s belum terpasang." % service_name)
	if not host_running:
		return SimResult.failure(SimResult.ERR_NOT_MOUNTED, "UNHEALTHY: host tidak sedang berjalan.")
	var state_str: String = str(svc["state"])
	if state_str != "running":
		return SimResult.failure(SimResult.ERR_NOT_CONNECTED, "UNHEALTHY: %s berstatus %s." % [service_name, state_str])
	if bool(svc["requires_network"]) and not network_up:
		return SimResult.failure(SimResult.ERR_NOT_CONNECTED, "UNHEALTHY: link jaringan host DOWN.")
	return SimResult.success("HEALTHY: %s merespons pada port %d." % [service_name, int(svc["port"])])


func get_total_ram_usage_mb() -> int:
	var total: int = 0
	for key in _services.keys():
		if str(_services[key]["state"]) == "running":
			total += int(_services[key]["ram_mb"])
	return total


func get_total_cpu_usage_pct() -> float:
	var total: float = 0.0
	for key in _services.keys():
		if str(_services[key]["state"]) == "running":
			total += float(_services[key]["cpu_pct"])
	return total


func to_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"services": _services.duplicate(true),
	}


func from_dict(data: Dictionary) -> bool:
	var raw: Variant = data.get("services", {})
	if raw is Dictionary:
		_services = (raw as Dictionary).duplicate(true)
	return true
