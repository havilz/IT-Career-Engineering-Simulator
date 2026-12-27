class_name AssemblySession
extends RefCounted

## Application use-case coordinator for Phase 2 server assembly.
## Owns InventoryState + ServerBuild backed by HardwareCatalog and supports
## full snapshot serialization so state survives scene transitions.

const SCHEMA_VERSION: int = 1

signal state_changed

var catalog: HardwareCatalog
var inventory: InventoryState
var server_build: ServerBuild


func _init(p_catalog: HardwareCatalog) -> void:
	catalog = p_catalog
	inventory = InventoryState.new()
	server_build = ServerBuild.new(catalog)


func seed_default_workbench_inventory() -> void:
	inventory.from_dict({"counts": {
		"chassis_2u_basic": 1,
		"mb_lga1700_ddr4": 1,
		"mb_am4_ddr4": 1,
		"cpu_i5_12400": 1,
		"cpu_ryzen5_5600": 1,
		"cooler_air_basic": 1,
		"thermal_paste_basic": 2,
		"ram_ddr4_16gb": 2,
		"ram_ddr5_16gb": 1,
		"ssd_nvme_512gb": 1,
		"ssd_sata_512gb": 1,
		"psu_100w_weak": 1,
		"psu_550w_basic": 1,
	}})
	state_changed.emit()


func install_from_inventory(component_id: String) -> HardwareResult:
	if not inventory.has_item(component_id):
		return HardwareResult.failure(
			HardwareResult.ERR_OUT_OF_STOCK,
			"Stok %s kosong di inventory." % catalog.get_component_name(component_id)
		)

	var res: HardwareResult = server_build.install_component(component_id)
	if not res.ok:
		return res

	inventory.consume_item(component_id, 1)
	state_changed.emit()
	return res


func remove_to_inventory(category: String, component_id: String = "") -> HardwareResult:
	var res: HardwareResult = server_build.remove_component(category, component_id)
	if not res.ok:
		return res

	for removed_id in res.details:
		inventory.add_item(removed_id, 1)
	state_changed.emit()
	return res


func check_boot_readiness() -> HardwareResult:
	return server_build.evaluate_boot_eligibility()


func to_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"inventory": inventory.to_dict(),
		"server_build": server_build.to_dict(),
	}


func from_dict(data: Dictionary) -> bool:
	var inv_data: Variant = data.get("inventory", {})
	var build_data: Variant = data.get("server_build", {})
	if inv_data is Dictionary:
		inventory.from_dict(inv_data as Dictionary)
	if build_data is Dictionary:
		server_build.from_dict(build_data as Dictionary)
	state_changed.emit()
	return true
