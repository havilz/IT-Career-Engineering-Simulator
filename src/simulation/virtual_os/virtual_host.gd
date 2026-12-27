class_name VirtualHost
extends RefCounted

## Simulated virtual OS host (NOT a real Linux kernel).
## Reads real hardware/power/network/service state and executes validated CLI commands.

const SCHEMA_VERSION: int = 1

signal host_state_changed

var hostname: String = "srv-01"
var os_installed: bool = false
var os_name: String = ""
var is_booted: bool = false
var current_user: String = "tech"
var is_root: bool = true
var ip_address: String = "192.168.10.20/24"
var uptime_seconds: int = 0
var _files: Dictionary = {}
var _logs: Array[String] = []

var _service_runtime: ServiceRuntime
var _device_id: String = "srv_01"
var _nic_endpoint: String = "srv_01:nic_1"
var _server_build: ServerBuild
var _power_sim: PowerSimulation
var _network_sim: NetworkSimulation


func _init(
	p_service_runtime: ServiceRuntime,
	p_server_build: ServerBuild = null,
	p_power_sim: PowerSimulation = null,
	p_network_sim: NetworkSimulation = null
) -> void:
	_service_runtime = p_service_runtime
	_server_build = p_server_build
	_power_sim = p_power_sim
	_network_sim = p_network_sim
	_files = {
		"/etc/hostname": hostname,
		"/etc/os-release": "PRETTY_NAME=\"Not Installed\"",
		"/var/log/syslog": "system initialized",
	}


func bind_dependencies(p_server_build: ServerBuild, p_power_sim: PowerSimulation, p_network_sim: NetworkSimulation) -> void:
	_server_build = p_server_build
	_power_sim = p_power_sim
	_network_sim = p_network_sim


func is_hardware_powered() -> bool:
	return _power_sim != null and _power_sim.is_device_powered(_device_id)


func is_hardware_boot_eligible() -> bool:
	return _server_build != null and _server_build.evaluate_boot_eligibility().ok


func is_network_up() -> bool:
	return _network_sim != null and _network_sim.is_endpoint_link_up(_nic_endpoint)


func is_running() -> bool:
	return is_booted and os_installed and is_hardware_powered() and is_hardware_boot_eligible()


func sync_runtime_state() -> void:
	if is_booted and (not is_hardware_powered() or not is_hardware_boot_eligible()):
		is_booted = false
		uptime_seconds = 0
		_append_log("host powered off or hardware invalid")
	_service_runtime.evaluate_dependencies(is_running(), is_network_up())


func install_os(p_os_name: String = "Linux Server LTS 24.04") -> SimResult:
	if not is_hardware_boot_eligible():
		return SimResult.failure(SimResult.ERR_NOT_MOUNTED, "Server belum lulus cek boot hardware.")
	if not is_hardware_powered():
		return SimResult.failure(SimResult.ERR_NOT_CONNECTED, "Server belum menyala / tidak ada daya.")
	os_installed = true
	os_name = p_os_name
	_files["/etc/os-release"] = "PRETTY_NAME=\"%s\"" % os_name
	is_booted = true
	uptime_seconds = 1
	_append_log("installed OS: %s" % os_name)
	sync_runtime_state()
	host_state_changed.emit()
	return SimResult.success("OS '%s' terpasang dan server berhasil boot." % os_name)


func boot_host() -> SimResult:
	if not is_hardware_boot_eligible():
		return SimResult.failure(SimResult.ERR_NOT_MOUNTED, "Boot gagal: rakitan hardware belum lengkap/valid.")
	if not is_hardware_powered():
		return SimResult.failure(SimResult.ERR_NOT_CONNECTED, "Boot gagal: daya server OFF atau kabel power terlepas.")
	if not os_installed:
		return SimResult.failure(SimResult.ERR_NOT_MOUNTED, "Boot gagal: NO BOOTABLE OS (install OS terlebih dahulu).")
	is_booted = true
	uptime_seconds = maxi(uptime_seconds, 1)
	_append_log("host booted")
	sync_runtime_state()
	host_state_changed.emit()
	return SimResult.success("Host %s berhasil boot (%s)." % [hostname, os_name])


func execute_command(raw_command: String) -> String:
	sync_runtime_state()
	var cmd_line: String = raw_command.strip_edges()
	if cmd_line == "":
		return ""

	if not is_running():
		return "ERROR: host belum berjalan (pastikan hardware valid, daya ON, dan OS terpasang lalu boot)."

	var parts: PackedStringArray = cmd_line.split(" ", false)
	var cmd: String = parts[0].to_lower()
	_append_log("cmd: %s" % cmd_line)

	match cmd:
		"help":
			return "Perintah: help, whoami, hostname, ip addr, ls, cat <path>, apt install <svc>, systemctl <status|start|stop|enable> <svc>, curl <svc>, reboot"
		"whoami":
			return "root" if is_root else current_user
		"hostname":
			return hostname
		"ls":
			var keys: Array = _files.keys()
			keys.sort()
			return "\n".join(keys)
		"cat":
			if parts.size() < 2:
				return "Usage: cat <path>"
			var path: String = parts[1]
			if path == "/var/log/syslog":
				return "\n".join(_logs)
			if _files.has(path):
				return str(_files[path])
			return "cat: %s: No such file" % path
		"ip":
			var link_state: String = "UP" if is_network_up() else "DOWN"
			return "eth0: state %s  inet %s" % [link_state, ip_address]
		"apt":
			if parts.size() < 3 or parts[1] != "install":
				return "Usage: apt install <service>"
			if not is_root:
				return "Permission denied: butuh hak root."
			var svc_name: String = parts[2]
			var install_res: SimResult = _service_runtime.install_service(svc_name)
			host_state_changed.emit()
			return install_res.message
		"systemctl":
			if parts.size() < 3:
				return "Usage: systemctl <status|start|stop|enable> <service>"
			var action: String = parts[1]
			var svc: String = parts[2]
			if not _service_runtime.has_service(svc):
				return "Unit %s.service could not be found." % svc
			match action:
				"status":
					var info: Dictionary = _service_runtime.get_service_info(svc)
					var inst_str: String = "installed" if bool(info["installed"]) else "not-installed"
					return "%s.service (%s) — active: %s, enabled: %s, port: %d" % [
						svc, inst_str, str(info["state"]), str(info["enabled"]), int(info["port"])
					]
				"start":
					if not is_root:
						return "Permission denied: butuh hak root."
					var sr: SimResult = _service_runtime.start_service(svc, is_running(), is_network_up())
					host_state_changed.emit()
					return sr.message
				"stop":
					if not is_root:
						return "Permission denied: butuh hak root."
					var st: SimResult = _service_runtime.stop_service(svc)
					host_state_changed.emit()
					return st.message
				"enable":
					if not is_root:
						return "Permission denied: butuh hak root."
					var en: SimResult = _service_runtime.enable_service(svc)
					host_state_changed.emit()
					return en.message
				_:
					return "Unknown systemctl action: %s" % action
		"curl":
			if parts.size() < 2:
				return "Usage: curl <service>"
			var target: String = parts[1].replace("http://", "").replace("localhost", "nginx").strip_edges()
			if target == "":
				target = "nginx"
			var health: SimResult = _service_runtime.check_service_health(target, is_running(), is_network_up())
			return health.message
		"reboot":
			is_booted = false
			var reboot_res: SimResult = boot_host()
			return reboot_res.message
		_:
			return "sh: %s: command not found (ketik 'help')" % cmd


func get_recent_logs() -> Array[String]:
	return _logs.duplicate()


func _append_log(entry: String) -> void:
	_logs.append(entry)
	if _logs.size() > 40:
		_logs.remove_at(0)


func to_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"hostname": hostname,
		"os_installed": os_installed,
		"os_name": os_name,
		"is_booted": is_booted,
		"current_user": current_user,
		"is_root": is_root,
		"ip_address": ip_address,
		"uptime_seconds": uptime_seconds,
		"logs": _logs.duplicate(),
	}


func from_dict(data: Dictionary) -> bool:
	hostname = str(data.get("hostname", hostname))
	os_installed = bool(data.get("os_installed", false))
	os_name = str(data.get("os_name", ""))
	is_booted = bool(data.get("is_booted", false))
	current_user = str(data.get("current_user", "tech"))
	is_root = bool(data.get("is_root", true))
	ip_address = str(data.get("ip_address", "192.168.10.20/24"))
	uptime_seconds = int(data.get("uptime_seconds", 0))
	_files["/etc/hostname"] = hostname
	_files["/etc/os-release"] = "PRETTY_NAME=\"%s\"" % (os_name if os_installed else "Not Installed")
	_logs.clear()
	var raw_logs: Variant = data.get("logs", [])
	if raw_logs is Array:
		for l in raw_logs:
			_logs.append(str(l))
	sync_runtime_state()
	host_state_changed.emit()
	return true
