class_name ServerBuild
extends RefCounted

## Hardware Simulation Core model for a single server chassis assembly.
## Enforces slot, socket, RAM type, storage interface, cooling, and PSU checks.
## Contains no Node3D, Control, or scene tree dependencies.

const SCHEMA_VERSION: int = 1

var _catalog: HardwareCatalog
var _chassis_id: String = ""
var _motherboard_id: String = ""
var _cpu_id: String = ""
var _cooler_id: String = ""
var _thermal_paste_applied: bool = false
var _ram_ids: Array[String] = []
var _storage_ids: Array[String] = []
var _psu_id: String = ""


func _init(catalog: HardwareCatalog) -> void:
	_catalog = catalog


func get_chassis_id() -> String:
	return _chassis_id


func get_motherboard_id() -> String:
	return _motherboard_id


func get_cpu_id() -> String:
	return _cpu_id


func get_cooler_id() -> String:
	return _cooler_id


func is_thermal_paste_applied() -> bool:
	return _thermal_paste_applied


func get_ram_ids() -> Array[String]:
	return _ram_ids.duplicate()


func get_storage_ids() -> Array[String]:
	return _storage_ids.duplicate()


func get_psu_id() -> String:
	return _psu_id


func get_max_ram_slots() -> int:
	if _motherboard_id == "":
		return 0
	return int(_catalog.get_component(_motherboard_id).get("ram_slots", 0))


func get_max_storage_bays() -> int:
	if _chassis_id == "":
		return 0
	return int(_catalog.get_component(_chassis_id).get("max_storage_bays", 0))


func get_psu_wattage() -> int:
	if _psu_id == "":
		return 0
	return int(_catalog.get_component(_psu_id).get("wattage", 0))


func calculate_power_draw_watts() -> int:
	var total: int = 0
	for comp_id in [_chassis_id, _motherboard_id, _cpu_id, _cooler_id, _psu_id]:
		if comp_id != "":
			total += int(_catalog.get_component(comp_id).get("power_watts", 0))
	for ram_id in _ram_ids:
		total += int(_catalog.get_component(ram_id).get("power_watts", 0))
	for drive_id in _storage_ids:
		total += int(_catalog.get_component(drive_id).get("power_watts", 0))
	return total


func get_total_ram_gb() -> int:
	var total: int = 0
	for ram_id in _ram_ids:
		total += int(_catalog.get_component(ram_id).get("capacity_gb", 0))
	return total


func can_install(component_id: String) -> HardwareResult:
	if not _catalog.has_component(component_id):
		return HardwareResult.failure(
			HardwareResult.ERR_UNKNOWN_COMPONENT,
			"Komponen tidak dikenal: %s" % component_id
		)

	var comp: Dictionary = _catalog.get_component(component_id)
	var category: String = str(comp.get("category", ""))
	var comp_name: String = str(comp.get("name", component_id))

	match category:
		"chassis":
			if _chassis_id != "":
				return HardwareResult.failure(HardwareResult.ERR_SLOT_OCCUPIED, "Chassis sudah terpasang.")
			return HardwareResult.success("Chassis siap dipasang.")

		"motherboard":
			if _chassis_id == "":
				return HardwareResult.failure(HardwareResult.ERR_MISSING_CHASSIS, "Pasang chassis terlebih dahulu.")
			if _motherboard_id != "":
				return HardwareResult.failure(HardwareResult.ERR_SLOT_OCCUPIED, "Motherboard sudah terpasang. Lepas dulu untuk mengganti.")
			var chassis: Dictionary = _catalog.get_component(_chassis_id)
			var supported: Array = chassis.get("supported_form_factors", [])
			var ff: String = str(comp.get("form_factor", ""))
			if not supported.has(ff):
				return HardwareResult.failure(
					HardwareResult.ERR_INCOMPATIBLE_FORM_FACTOR,
					"Ukuran motherboard (%s) tidak cocok dengan chassis." % ff
				)
			return HardwareResult.success("Motherboard kompatibel.")

		"cpu":
			if _motherboard_id == "":
				return HardwareResult.failure(HardwareResult.ERR_MISSING_MOTHERBOARD, "Pasang motherboard terlebih dahulu.")
			if _cpu_id != "":
				return HardwareResult.failure(HardwareResult.ERR_SLOT_OCCUPIED, "CPU sudah terpasang. Lepas dulu untuk mengganti.")
			var mb: Dictionary = _catalog.get_component(_motherboard_id)
			var mb_socket: String = str(mb.get("socket", ""))
			var cpu_socket: String = str(comp.get("socket", ""))
			if mb_socket != cpu_socket:
				return HardwareResult.failure(
					HardwareResult.ERR_INCOMPATIBLE_SOCKET,
					"Socket %s (%s) tidak cocok dengan motherboard (%s)." % [comp_name, cpu_socket, mb_socket]
				)
			return HardwareResult.success("CPU kompatibel.")

		"cooler":
			if _cpu_id == "":
				return HardwareResult.failure(HardwareResult.ERR_MISSING_CPU, "Pasang CPU terlebih dahulu sebelum cooler.")
			if _cooler_id != "":
				return HardwareResult.failure(HardwareResult.ERR_SLOT_OCCUPIED, "CPU cooler sudah terpasang.")
			var cpu: Dictionary = _catalog.get_component(_cpu_id)
			var target_socket: String = str(cpu.get("socket", ""))
			var cooler_sockets: Array = comp.get("supported_sockets", [])
			if not cooler_sockets.has(target_socket):
				return HardwareResult.failure(
					HardwareResult.ERR_INCOMPATIBLE_SOCKET,
					"%s tidak mendukung socket %s." % [comp_name, target_socket]
				)
			return HardwareResult.success("Cooler kompatibel.")

		"thermal_paste":
			if _cpu_id == "":
				return HardwareResult.failure(HardwareResult.ERR_MISSING_CPU, "Pasang CPU terlebih dahulu sebelum mengoles thermal paste.")
			if _thermal_paste_applied:
				return HardwareResult.failure(HardwareResult.ERR_ALREADY_APPLIED, "Thermal paste sudah dioleskan pada CPU ini.")
			return HardwareResult.success("Siap mengoles thermal paste.")

		"ram":
			if _motherboard_id == "":
				return HardwareResult.failure(HardwareResult.ERR_MISSING_MOTHERBOARD, "Pasang motherboard terlebih dahulu.")
			var mb_ram: Dictionary = _catalog.get_component(_motherboard_id)
			var expected_type: String = str(mb_ram.get("ram_type", ""))
			var actual_type: String = str(comp.get("ram_type", ""))
			if expected_type != actual_type:
				return HardwareResult.failure(
					HardwareResult.ERR_INCOMPATIBLE_RAM_TYPE,
					"Tipe RAM %s tidak cocok dengan motherboard (%s)." % [actual_type, expected_type]
				)
			var max_slots: int = int(mb_ram.get("ram_slots", 0))
			if _ram_ids.size() >= max_slots:
				return HardwareResult.failure(
					HardwareResult.ERR_SLOTS_FULL,
					"Semua slot RAM penuh (%d/%d)." % [_ram_ids.size(), max_slots]
				)
			return HardwareResult.success("RAM kompatibel.")

		"storage":
			if _chassis_id == "":
				return HardwareResult.failure(HardwareResult.ERR_MISSING_CHASSIS, "Pasang chassis terlebih dahulu.")
			if _motherboard_id == "":
				return HardwareResult.failure(HardwareResult.ERR_MISSING_MOTHERBOARD, "Pasang motherboard terlebih dahulu.")
			var mb_st: Dictionary = _catalog.get_component(_motherboard_id)
			var supported_ifaces: Array = mb_st.get("storage_interfaces", [])
			var iface: String = str(comp.get("interface", ""))
			if not supported_ifaces.has(iface):
				return HardwareResult.failure(
					HardwareResult.ERR_INCOMPATIBLE_STORAGE_IFACE,
					"Interface storage %s tidak didukung motherboard ini." % iface
				)
			var max_bays: int = get_max_storage_bays()
			if _storage_ids.size() >= max_bays:
				return HardwareResult.failure(
					HardwareResult.ERR_SLOTS_FULL,
					"Semua bay storage penuh (%d/%d)." % [_storage_ids.size(), max_bays]
				)
			return HardwareResult.success("Storage kompatibel.")

		"psu":
			if _chassis_id == "":
				return HardwareResult.failure(HardwareResult.ERR_MISSING_CHASSIS, "Pasang chassis terlebih dahulu.")
			if _psu_id != "":
				return HardwareResult.failure(HardwareResult.ERR_SLOT_OCCUPIED, "PSU sudah terpasang. Lepas dulu untuk mengganti.")
			return HardwareResult.success("PSU siap dipasang.")

		_:
			return HardwareResult.failure(
				HardwareResult.ERR_INVALID_CATEGORY,
				"Kategori komponen tidak didukung: %s" % category
			)


func install_component(component_id: String) -> HardwareResult:
	var check: HardwareResult = can_install(component_id)
	if not check.ok:
		return check

	var comp: Dictionary = _catalog.get_component(component_id)
	var category: String = str(comp.get("category", ""))
	var comp_name: String = str(comp.get("name", component_id))

	match category:
		"chassis":
			_chassis_id = component_id
		"motherboard":
			_motherboard_id = component_id
		"cpu":
			_cpu_id = component_id
		"cooler":
			_cooler_id = component_id
		"thermal_paste":
			_thermal_paste_applied = true
			return HardwareResult.success("Thermal paste berhasil dioleskan.")
		"ram":
			_ram_ids.append(component_id)
		"storage":
			_storage_ids.append(component_id)
		"psu":
			_psu_id = component_id

	return HardwareResult.success("Berhasil memasang %s." % comp_name)


func remove_component(category: String, component_id: String = "") -> HardwareResult:
	match category:
		"chassis":
			if _chassis_id == "":
				return HardwareResult.failure(HardwareResult.ERR_NOT_INSTALLED, "Chassis belum terpasang.")
			if _motherboard_id != "" or _psu_id != "" or not _storage_ids.is_empty():
				return HardwareResult.failure(HardwareResult.ERR_DEPENDENCY_INSTALLED, "Lepas motherboard, PSU, dan storage dulu sebelum melepas chassis.")
			var removed_chassis: String = _chassis_id
			_chassis_id = ""
			return HardwareResult.success("Melepas %s." % _catalog.get_component_name(removed_chassis), [removed_chassis])

		"motherboard":
			if _motherboard_id == "":
				return HardwareResult.failure(HardwareResult.ERR_NOT_INSTALLED, "Motherboard belum terpasang.")
			if _cpu_id != "" or not _ram_ids.is_empty() or not _storage_ids.is_empty():
				return HardwareResult.failure(HardwareResult.ERR_DEPENDENCY_INSTALLED, "Lepas CPU, RAM, dan storage dulu sebelum melepas motherboard.")
			var removed_mb: String = _motherboard_id
			_motherboard_id = ""
			return HardwareResult.success("Melepas %s." % _catalog.get_component_name(removed_mb), [removed_mb])

		"cpu":
			if _cpu_id == "":
				return HardwareResult.failure(HardwareResult.ERR_NOT_INSTALLED, "CPU belum terpasang.")
			if _cooler_id != "":
				return HardwareResult.failure(HardwareResult.ERR_DEPENDENCY_INSTALLED, "Lepas CPU cooler dulu sebelum melepas CPU.")
			var removed_cpu: String = _cpu_id
			_cpu_id = ""
			_thermal_paste_applied = false
			return HardwareResult.success("Melepas %s." % _catalog.get_component_name(removed_cpu), [removed_cpu])

		"cooler":
			if _cooler_id == "":
				return HardwareResult.failure(HardwareResult.ERR_NOT_INSTALLED, "CPU cooler belum terpasang.")
			var removed_cooler: String = _cooler_id
			_cooler_id = ""
			return HardwareResult.success("Melepas %s." % _catalog.get_component_name(removed_cooler), [removed_cooler])

		"ram":
			if _ram_ids.is_empty():
				return HardwareResult.failure(HardwareResult.ERR_NOT_INSTALLED, "Tidak ada RAM yang terpasang.")
			var idx: int = _ram_ids.size() - 1 if component_id == "" else _ram_ids.find(component_id)
			if idx == -1:
				return HardwareResult.failure(HardwareResult.ERR_NOT_INSTALLED, "RAM %s tidak terpasang." % component_id)
			var removed_ram: String = _ram_ids[idx]
			_ram_ids.remove_at(idx)
			return HardwareResult.success("Melepas %s." % _catalog.get_component_name(removed_ram), [removed_ram])

		"storage":
			if _storage_ids.is_empty():
				return HardwareResult.failure(HardwareResult.ERR_NOT_INSTALLED, "Tidak ada storage yang terpasang.")
			var s_idx: int = _storage_ids.size() - 1 if component_id == "" else _storage_ids.find(component_id)
			if s_idx == -1:
				return HardwareResult.failure(HardwareResult.ERR_NOT_INSTALLED, "Storage %s tidak terpasang." % component_id)
			var removed_drive: String = _storage_ids[s_idx]
			_storage_ids.remove_at(s_idx)
			return HardwareResult.success("Melepas %s." % _catalog.get_component_name(removed_drive), [removed_drive])

		"psu":
			if _psu_id == "":
				return HardwareResult.failure(HardwareResult.ERR_NOT_INSTALLED, "PSU belum terpasang.")
			var removed_psu: String = _psu_id
			_psu_id = ""
			return HardwareResult.success("Melepas %s." % _catalog.get_component_name(removed_psu), [removed_psu])

		_:
			return HardwareResult.failure(HardwareResult.ERR_INVALID_CATEGORY, "Kategori tidak dapat dilepas: %s" % category)


func evaluate_boot_eligibility() -> HardwareResult:
	var issues: Array[String] = []
	var first_code: StringName = HardwareResult.ERR_NONE

	if _chassis_id == "":
		first_code = _keep_first(first_code, HardwareResult.ERR_MISSING_CHASSIS)
		issues.append("Chassis belum terpasang.")
	if _motherboard_id == "":
		first_code = _keep_first(first_code, HardwareResult.ERR_MISSING_MOTHERBOARD)
		issues.append("Motherboard belum terpasang.")
	if _cpu_id == "":
		first_code = _keep_first(first_code, HardwareResult.ERR_MISSING_CPU)
		issues.append("CPU belum terpasang.")
	if _cpu_id != "" and not _thermal_paste_applied:
		first_code = _keep_first(first_code, HardwareResult.ERR_MISSING_THERMAL_PASTE)
		issues.append("Thermal paste belum dioleskan pada CPU.")
	if _cooler_id == "":
		first_code = _keep_first(first_code, HardwareResult.ERR_MISSING_COOLER)
		issues.append("CPU cooler belum terpasang.")
	if _ram_ids.is_empty():
		first_code = _keep_first(first_code, HardwareResult.ERR_MISSING_RAM)
		issues.append("Minimal 1 keping RAM harus terpasang.")
	if _storage_ids.is_empty():
		first_code = _keep_first(first_code, HardwareResult.ERR_MISSING_STORAGE)
		issues.append("Minimal 1 storage harus terpasang.")
	if _psu_id == "":
		first_code = _keep_first(first_code, HardwareResult.ERR_MISSING_PSU)
		issues.append("PSU belum terpasang.")
	else:
		var draw_w: int = calculate_power_draw_watts()
		var capacity_w: int = get_psu_wattage()
		if draw_w > capacity_w:
			first_code = _keep_first(first_code, HardwareResult.ERR_INSUFFICIENT_PSU)
			issues.append("Daya PSU tidak cukup (%dW dibutuhkan, PSU hanya %dW)." % [draw_w, capacity_w])

	if not issues.is_empty():
		return HardwareResult.failure(
			first_code,
			"Server belum siap menyala (%d masalah)." % issues.size(),
			issues
		)

	var draw_ok: int = calculate_power_draw_watts()
	var cap_ok: int = get_psu_wattage()
	return HardwareResult.success(
		"Server siap boot! Daya %dW / %dW, RAM %dGB." % [draw_ok, cap_ok, get_total_ram_gb()]
	)


func to_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"chassis_id": _chassis_id,
		"motherboard_id": _motherboard_id,
		"cpu_id": _cpu_id,
		"cooler_id": _cooler_id,
		"thermal_paste_applied": _thermal_paste_applied,
		"ram_ids": _ram_ids.duplicate(),
		"storage_ids": _storage_ids.duplicate(),
		"psu_id": _psu_id,
	}


func from_dict(data: Dictionary) -> bool:
	_chassis_id = str(data.get("chassis_id", ""))
	_motherboard_id = str(data.get("motherboard_id", ""))
	_cpu_id = str(data.get("cpu_id", ""))
	_cooler_id = str(data.get("cooler_id", ""))
	_thermal_paste_applied = bool(data.get("thermal_paste_applied", false))
	_ram_ids.clear()
	var raw_ram: Variant = data.get("ram_ids", [])
	if raw_ram is Array:
		for rid in raw_ram:
			_ram_ids.append(str(rid))
	_storage_ids.clear()
	var raw_storage: Variant = data.get("storage_ids", [])
	if raw_storage is Array:
		for sid in raw_storage:
			_storage_ids.append(str(sid))
	_psu_id = str(data.get("psu_id", ""))
	return true


func _keep_first(current: StringName, candidate: StringName) -> StringName:
	return candidate if current == HardwareResult.ERR_NONE else current
