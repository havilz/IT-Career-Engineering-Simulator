class_name JobSystem
extends RefCounted

## Data-driven job marketplace & validation engine.
## Validates job requirements directly against Simulation Core state.

const DEFAULT_JOBS_PATH: String = "res://data/jobs/job_templates.json"
const SCHEMA_VERSION: int = 1

signal jobs_changed

var _jobs_by_id: Dictionary = {}
var _ordered_ids: Array[String] = []
var _active_job_id: String = ""
var _last_error: String = ""


func load_from_file(path: String = DEFAULT_JOBS_PATH) -> bool:
	_last_error = ""
	if not FileAccess.file_exists(path):
		_last_error = "File job templates tidak ditemukan: %s" % path
		return false
	var raw: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		_last_error = "Format JSON job templates tidak valid."
		return false
	return load_from_dict(parsed as Dictionary)


func load_from_dict(data: Dictionary) -> bool:
	_last_error = ""
	_jobs_by_id.clear()
	_ordered_ids.clear()
	if not data.has("jobs") or not (data["jobs"] is Array):
		_last_error = "Field 'jobs' tidak ada atau bukan array."
		return false
	for entry in data["jobs"]:
		if not (entry is Dictionary):
			continue
		var job: Dictionary = (entry as Dictionary).duplicate(true)
		var job_id: String = str(job.get("id", "")).strip_edges()
		if job_id == "" or _jobs_by_id.has(job_id):
			continue
		_jobs_by_id[job_id] = job
		_ordered_ids.append(job_id)
	return true


func get_last_error() -> String:
	return _last_error


func get_all_job_ids() -> Array[String]:
	return _ordered_ids.duplicate()


func get_job(job_id: String) -> Dictionary:
	if not _jobs_by_id.has(job_id):
		return {}
	return (_jobs_by_id[job_id] as Dictionary).duplicate(true)


func get_active_job_id() -> String:
	return _active_job_id


func accept_job(job_id: String, career: CareerState) -> SimResult:
	if not _jobs_by_id.has(job_id):
		return SimResult.failure(SimResult.ERR_UNKNOWN_ENTITY, "Pekerjaan tidak ditemukan: %s" % job_id)
	if career.has_completed_job(job_id):
		return SimResult.failure(SimResult.ERR_ALREADY_MOUNTED, "Pekerjaan ini sudah pernah diselesaikan.")
	if _active_job_id != "" and _active_job_id != job_id:
		return SimResult.failure(SimResult.ERR_PORT_OCCUPIED, "Selesaikan atau batalkan pekerjaan aktif terlebih dahulu.")
	_active_job_id = job_id
	jobs_changed.emit()
	return SimResult.success("Menerima kontrak: %s" % str(_jobs_by_id[job_id]["title"]))


func abandon_active_job() -> SimResult:
	if _active_job_id == "":
		return SimResult.failure(SimResult.ERR_NOT_MOUNTED, "Tidak ada pekerjaan aktif.")
	var old_id: String = _active_job_id
	_active_job_id = ""
	jobs_changed.emit()
	return SimResult.success("Membatalkan kontrak: %s" % str(_jobs_by_id[old_id]["title"]))


func evaluate_job(
	job_id: String,
	server_build: ServerBuild,
	rack: RackState,
	power_sim: PowerSimulation,
	network_sim: NetworkSimulation,
	virtual_host: VirtualHost,
	service_runtime: ServiceRuntime,
	device_id: String = "srv_01",
	nic_endpoint: String = "srv_01:nic_1"
) -> HardwareResult:
	if not _jobs_by_id.has(job_id):
		return HardwareResult.failure(HardwareResult.ERR_UNKNOWN_COMPONENT, "Pekerjaan tidak dikenal: %s" % job_id)

	virtual_host.sync_runtime_state()
	var job: Dictionary = _jobs_by_id[job_id]
	var req: Dictionary = job.get("requirements", {})
	var missing: Array[String] = []

	if bool(req.get("hardware_boot_ok", false)):
		var boot_check: HardwareResult = server_build.evaluate_boot_eligibility()
		if not boot_check.ok:
			missing.append("Hardware belum lulus boot check (%s)." % boot_check.message)

	var min_ram: int = int(req.get("min_ram_gb", 0))
	if min_ram > 0 and server_build.get_total_ram_gb() < min_ram:
		missing.append("RAM kurang (%dGB / minimal %dGB)." % [server_build.get_total_ram_gb(), min_ram])

	if bool(req.get("mounted_in_rack", false)) and not rack.is_mounted(device_id):
		missing.append("Server belum dipasang ke dalam rack.")

	if bool(req.get("powered", false)) and not power_sim.is_device_powered(device_id):
		missing.append("Server belum menyala (%s)" % power_sim.get_power_status_reason(device_id))

	if bool(req.get("network_link_up", false)) and not network_sim.is_endpoint_link_up(nic_endpoint):
		missing.append("Link jaringan belum UP (%s)" % network_sim.get_link_status_reason(nic_endpoint))

	if bool(req.get("os_installed", false)) and not virtual_host.os_installed:
		missing.append("OS virtual belum terpasang.")

	var host_running: bool = virtual_host.is_running()
	var link_up: bool = network_sim.is_endpoint_link_up(nic_endpoint)
	var req_services: Array = req.get("required_services", [])
	for svc in req_services:
		var svc_name: String = str(svc)
		var health: SimResult = service_runtime.check_service_health(svc_name, host_running, link_up)
		if not health.ok:
			missing.append("Service %s belum sehat (%s)." % [svc_name, health.message])

	if not missing.is_empty():
		return HardwareResult.failure(
			HardwareResult.ERR_NOT_INSTALLED,
			"Syarat pekerjaan belum terpenuhi (%d kekurangan)." % missing.size(),
			missing
		)

	return HardwareResult.success("Semua syarat pekerjaan terpenuhi! Siap diserahkan.")


func complete_active_job(
	career: CareerState,
	server_build: ServerBuild,
	rack: RackState,
	power_sim: PowerSimulation,
	network_sim: NetworkSimulation,
	virtual_host: VirtualHost,
	service_runtime: ServiceRuntime
) -> HardwareResult:
	if _active_job_id == "":
		return HardwareResult.failure(HardwareResult.ERR_NOT_INSTALLED, "Belum ada pekerjaan aktif.")

	var job_id: String = _active_job_id
	var eval_res: HardwareResult = evaluate_job(
		job_id, server_build, rack, power_sim, network_sim, virtual_host, service_runtime
	)
	if not eval_res.ok:
		return eval_res

	var job: Dictionary = _jobs_by_id[job_id]
	var reward_money: int = int(job.get("reward_money", 0))
	var reward_xp: int = int(job.get("reward_xp", 0))
	var reward_rep: int = int(job.get("reward_reputation", 0))
	career.grant_job_reward(job_id, reward_money, reward_xp, reward_rep)
	_active_job_id = ""
	jobs_changed.emit()
	return HardwareResult.success(
		"Kontrak '%s' selesai! Hadiah: $%d, +%d XP, +%d Reputasi." % [
			str(job["title"]), reward_money, reward_xp, reward_rep
		]
	)


func to_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"active_job_id": _active_job_id,
	}


func from_dict(data: Dictionary) -> bool:
	var raw_active: String = str(data.get("active_job_id", ""))
	_active_job_id = raw_active if _jobs_by_id.has(raw_active) else ""
	jobs_changed.emit()
	return true
