class_name GameSession
extends RefCounted

## Unified composition root for the full single-player Server Technician vertical slice.
## Connects Phases 2–6 without relying on global mutable singletons or scene nodes.

const SRV_ID: String = "srv_01"
const SW_ID: String = "sw_01"
const PDU_ID: String = "pdu_01"
const SRV_NIC: String = "srv_01:nic_1"
const SW_PORT: String = "sw_01:port_1"

var catalog: HardwareCatalog
var assembly: AssemblySession
var rack: RackState
var power: PowerSimulation
var network: NetworkSimulation
var services: ServiceRuntime
var host: VirtualHost
var career: CareerState
var jobs: JobSystem
var save_manager: SaveManager


func _init() -> void:
	catalog = HardwareCatalog.new()
	catalog.load_from_file()

	assembly = AssemblySession.new(catalog)
	rack = RackState.new("rack_01", 12)
	power = PowerSimulation.new()
	network = NetworkSimulation.new(power)
	services = ServiceRuntime.new()
	host = VirtualHost.new(services, assembly.server_build, power, network)
	career = CareerState.new()
	jobs = JobSystem.new()
	jobs.load_from_file()
	save_manager = SaveManager.new()

	reset_new_game()


func reset_new_game() -> void:
	assembly.server_build.from_dict({})
	assembly.seed_default_workbench_inventory()
	rack = RackState.new("rack_01", 12)
	rack.mount_device(SW_ID, 6, 1, "Switch 8-Port")

	power = PowerSimulation.new()
	power.register_pdu(PDU_ID, "PDU Rack A", 1200, 6, true)
	power.register_device(SRV_ID, "Server 2U", 0, false)
	power.register_device(SW_ID, "Switch 8-Port", 25, true)

	network = NetworkSimulation.new(power)
	network.register_port(SRV_ID, "nic_1", "ethernet")
	network.register_port(SW_ID, "port_1", "ethernet")

	services.seed_default_services()
	host = VirtualHost.new(services, assembly.server_build, power, network)
	career.reset_default()
	jobs.from_dict({"active_job_id": ""})

	power.power_state_changed.connect(_on_sim_changed)
	network.link_state_changed.connect(_on_link_changed)
	sync_all()


func sync_all() -> void:
	power.set_device_draw_watts(SRV_ID, assembly.server_build.calculate_power_draw_watts())
	network.recompute_all_links()
	host.sync_runtime_state()


func get_monitoring_snapshot() -> Dictionary:
	return MonitoringState.capture_metrics(
		assembly.server_build, power, network, host, services, SRV_ID, SRV_NIC
	)


func to_dict() -> Dictionary:
	sync_all()
	return {
		"assembly": assembly.to_dict(),
		"rack": rack.to_dict(),
		"power": power.to_dict(),
		"network": network.to_dict(),
		"services": services.to_dict(),
		"host": host.to_dict(),
		"career": career.to_dict(),
		"jobs": jobs.to_dict(),
	}


func from_dict(data: Dictionary) -> bool:
	if data.has("assembly") and data["assembly"] is Dictionary:
		assembly.from_dict(data["assembly"] as Dictionary)
	if data.has("rack") and data["rack"] is Dictionary:
		rack.from_dict(data["rack"] as Dictionary)
	if data.has("power") and data["power"] is Dictionary:
		power.from_dict(data["power"] as Dictionary)
	if data.has("network") and data["network"] is Dictionary:
		network = NetworkSimulation.new(power)
		network.from_dict(data["network"] as Dictionary)
		network.link_state_changed.connect(_on_link_changed)
	if data.has("services") and data["services"] is Dictionary:
		services.from_dict(data["services"] as Dictionary)
	host.bind_dependencies(assembly.server_build, power, network)
	if data.has("host") and data["host"] is Dictionary:
		host.from_dict(data["host"] as Dictionary)
	if data.has("career") and data["career"] is Dictionary:
		career.from_dict(data["career"] as Dictionary)
	if data.has("jobs") and data["jobs"] is Dictionary:
		jobs.from_dict(data["jobs"] as Dictionary)
	sync_all()
	return true


func save_game(path: String = SaveManager.DEFAULT_SAVE_PATH) -> SimResult:
	return save_manager.save_dict(to_dict(), path)


func load_game(path: String = SaveManager.DEFAULT_SAVE_PATH) -> SimResult:
	var result: Dictionary = save_manager.load_dict(path)
	if not bool(result.get("ok", false)):
		return SimResult.failure(StringName(str(result.get("error_code", "LOAD_FAILED"))), str(result.get("message", "Gagal memuat save.")))
	from_dict(result["data"] as Dictionary)
	return SimResult.success(str(result.get("message", "Save berhasil dimuat.")))


func _on_sim_changed(_device_id: String, _is_powered: bool) -> void:
	host.sync_runtime_state()


func _on_link_changed(_link_id: String, _is_up: bool) -> void:
	host.sync_runtime_state()
