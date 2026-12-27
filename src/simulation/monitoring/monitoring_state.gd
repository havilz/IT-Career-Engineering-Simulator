class_name MonitoringState
extends RefCounted

## Read-only monitoring snapshot computed strictly from Simulation Core state.
## Never invents metrics independent of source state.


static func capture_metrics(
	server_build: ServerBuild,
	power_sim: PowerSimulation,
	network_sim: NetworkSimulation,
	virtual_host: VirtualHost,
	service_runtime: ServiceRuntime,
	device_id: String = "srv_01",
	nic_endpoint: String = "srv_01:nic_1"
) -> Dictionary:
	virtual_host.sync_runtime_state()
	var powered: bool = power_sim.is_device_powered(device_id)
	var running: bool = virtual_host.is_running()
	var link_up: bool = network_sim.is_endpoint_link_up(nic_endpoint)
	var total_ram_mb: int = server_build.get_total_ram_gb() * 1024
	var used_ram_mb: int = (320 + service_runtime.get_total_ram_usage_mb()) if running else 0
	var cpu_pct: float = (3.5 + service_runtime.get_total_cpu_usage_pct()) if running else 0.0

	var services_status: Dictionary = {}
	for svc_name in service_runtime.get_service_names():
		var health: SimResult = service_runtime.check_service_health(svc_name, running, link_up)
		services_status[svc_name] = {
			"state": str(service_runtime.get_service_info(svc_name).get("state", "stopped")),
			"healthy": health.ok,
			"detail": health.message,
		}

	return {
		"device_id": device_id,
		"powered": powered,
		"host_running": running,
		"os_installed": virtual_host.os_installed,
		"link_up": link_up,
		"power_draw_watts": server_build.calculate_power_draw_watts() if powered else 0,
		"cpu_usage_pct": cpu_pct,
		"ram_used_mb": used_ram_mb,
		"ram_total_mb": total_ram_mb,
		"services": services_status,
	}
