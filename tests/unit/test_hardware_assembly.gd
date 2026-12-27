extends GdUnitTestSuite

## Unit tests for Phase 2 HardwareCatalog and ServerBuild rules.


func _load_catalog() -> HardwareCatalog:
	var catalog := HardwareCatalog.new()
	assert_bool(catalog.load_from_file()).is_true()
	return catalog


func _assemble_valid_lga1700(build: ServerBuild) -> void:
	assert_bool(build.install_component("chassis_2u_basic").ok).is_true()
	assert_bool(build.install_component("mb_lga1700_ddr4").ok).is_true()
	assert_bool(build.install_component("cpu_i5_12400").ok).is_true()
	assert_bool(build.install_component("thermal_paste_basic").ok).is_true()
	assert_bool(build.install_component("cooler_air_basic").ok).is_true()
	assert_bool(build.install_component("ram_ddr4_16gb").ok).is_true()
	assert_bool(build.install_component("ssd_nvme_512gb").ok).is_true()
	assert_bool(build.install_component("psu_550w_basic").ok).is_true()


func test_catalog_loads_valid_components_with_stable_ids() -> void:
	var catalog: HardwareCatalog = _load_catalog()
	assert_int(catalog.get_schema_version()).is_equal(1)
	assert_bool(catalog.has_component("chassis_2u_basic")).is_true()
	assert_bool(catalog.has_component("mb_lga1700_ddr4")).is_true()
	assert_bool(catalog.has_component("psu_550w_basic")).is_true()
	assert_int(catalog.get_ids_by_category("ram").size()).is_equal(2)


func test_valid_full_server_is_boot_eligible() -> void:
	var catalog: HardwareCatalog = _load_catalog()
	var build := ServerBuild.new(catalog)
	_assemble_valid_lga1700(build)

	# mb(35) + cpu(65) + cooler(5) + ram(5) + nvme(6) = 116W
	assert_int(build.calculate_power_draw_watts()).is_equal(116)
	assert_int(build.get_total_ram_gb()).is_equal(16)
	var boot: HardwareResult = build.evaluate_boot_eligibility()
	assert_bool(boot.ok).is_true()
	assert_int(boot.details.size()).is_equal(0)


func test_incompatible_cpu_socket_is_rejected() -> void:
	var catalog: HardwareCatalog = _load_catalog()
	var build := ServerBuild.new(catalog)
	assert_bool(build.install_component("chassis_2u_basic").ok).is_true()
	assert_bool(build.install_component("mb_lga1700_ddr4").ok).is_true()

	var res: HardwareResult = build.install_component("cpu_ryzen5_5600")
	assert_bool(res.ok).is_false()
	assert_str(String(res.error_code)).is_equal(String(HardwareResult.ERR_INCOMPATIBLE_SOCKET))


func test_incompatible_ram_type_is_rejected() -> void:
	var catalog: HardwareCatalog = _load_catalog()
	var build := ServerBuild.new(catalog)
	assert_bool(build.install_component("chassis_2u_basic").ok).is_true()
	assert_bool(build.install_component("mb_lga1700_ddr4").ok).is_true()

	var res: HardwareResult = build.install_component("ram_ddr5_16gb")
	assert_bool(res.ok).is_false()
	assert_str(String(res.error_code)).is_equal(String(HardwareResult.ERR_INCOMPATIBLE_RAM_TYPE))


func test_ram_slots_full_is_rejected() -> void:
	var catalog: HardwareCatalog = _load_catalog()
	var build := ServerBuild.new(catalog)
	assert_bool(build.install_component("chassis_2u_basic").ok).is_true()
	assert_bool(build.install_component("mb_lga1700_ddr4").ok).is_true()
	assert_bool(build.install_component("ram_ddr4_16gb").ok).is_true()
	assert_bool(build.install_component("ram_ddr4_16gb").ok).is_true()

	var res: HardwareResult = build.install_component("ram_ddr4_16gb")
	assert_bool(res.ok).is_false()
	assert_str(String(res.error_code)).is_equal(String(HardwareResult.ERR_SLOTS_FULL))


func test_incompatible_storage_interface_is_rejected() -> void:
	var catalog: HardwareCatalog = _load_catalog()
	var build := ServerBuild.new(catalog)
	assert_bool(build.install_component("chassis_2u_basic").ok).is_true()
	assert_bool(build.install_component("mb_am4_ddr4").ok).is_true()

	var res: HardwareResult = build.install_component("ssd_nvme_512gb")
	assert_bool(res.ok).is_false()
	assert_str(String(res.error_code)).is_equal(String(HardwareResult.ERR_INCOMPATIBLE_STORAGE_IFACE))


func test_missing_thermal_paste_and_cooler_fail_boot() -> void:
	var catalog: HardwareCatalog = _load_catalog()
	var build := ServerBuild.new(catalog)
	assert_bool(build.install_component("chassis_2u_basic").ok).is_true()
	assert_bool(build.install_component("mb_lga1700_ddr4").ok).is_true()
	assert_bool(build.install_component("cpu_i5_12400").ok).is_true()
	assert_bool(build.install_component("ram_ddr4_16gb").ok).is_true()
	assert_bool(build.install_component("ssd_sata_512gb").ok).is_true()
	assert_bool(build.install_component("psu_550w_basic").ok).is_true()

	var boot: HardwareResult = build.evaluate_boot_eligibility()
	assert_bool(boot.ok).is_false()
	assert_str(String(boot.error_code)).is_equal(String(HardwareResult.ERR_MISSING_THERMAL_PASTE))
	assert_int(boot.details.size()).is_equal(2)


func test_insufficient_psu_fails_boot() -> void:
	var catalog: HardwareCatalog = _load_catalog()
	var build := ServerBuild.new(catalog)
	assert_bool(build.install_component("chassis_2u_basic").ok).is_true()
	assert_bool(build.install_component("mb_lga1700_ddr4").ok).is_true()
	assert_bool(build.install_component("cpu_i5_12400").ok).is_true()
	assert_bool(build.install_component("thermal_paste_basic").ok).is_true()
	assert_bool(build.install_component("cooler_air_basic").ok).is_true()
	assert_bool(build.install_component("ram_ddr4_16gb").ok).is_true()
	assert_bool(build.install_component("ssd_nvme_512gb").ok).is_true()
	assert_bool(build.install_component("psu_100w_weak").ok).is_true()

	var boot: HardwareResult = build.evaluate_boot_eligibility()
	assert_bool(boot.ok).is_false()
	assert_str(String(boot.error_code)).is_equal(String(HardwareResult.ERR_INSUFFICIENT_PSU))


func test_remove_respects_dependency_order() -> void:
	var catalog: HardwareCatalog = _load_catalog()
	var build := ServerBuild.new(catalog)
	_assemble_valid_lga1700(build)

	# Cannot remove CPU while cooler is still installed
	var fail_cpu: HardwareResult = build.remove_component("cpu")
	assert_bool(fail_cpu.ok).is_false()
	assert_str(String(fail_cpu.error_code)).is_equal(String(HardwareResult.ERR_DEPENDENCY_INSTALLED))

	assert_bool(build.remove_component("cooler").ok).is_true()
	var ok_cpu: HardwareResult = build.remove_component("cpu")
	assert_bool(ok_cpu.ok).is_true()
	assert_bool(build.is_thermal_paste_applied()).is_false()
