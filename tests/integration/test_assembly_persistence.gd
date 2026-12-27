extends GdUnitTestSuite

## Integration tests verifying inventory <-> ServerBuild transitions and
## snapshot persistence across simulated scene reloads.


func test_assembly_session_roundtrip_and_snapshot_restore() -> void:
	var catalog := HardwareCatalog.new()
	assert_bool(catalog.load_from_file()).is_true()

	var session_a := AssemblySession.new(catalog)
	session_a.seed_default_workbench_inventory()

	assert_bool(session_a.install_from_inventory("chassis_2u_basic").ok).is_true()
	assert_bool(session_a.install_from_inventory("mb_lga1700_ddr4").ok).is_true()
	assert_bool(session_a.install_from_inventory("cpu_i5_12400").ok).is_true()
	assert_bool(session_a.install_from_inventory("thermal_paste_basic").ok).is_true()
	assert_bool(session_a.install_from_inventory("cooler_air_basic").ok).is_true()
	assert_bool(session_a.install_from_inventory("ram_ddr4_16gb").ok).is_true()
	assert_bool(session_a.install_from_inventory("ssd_nvme_512gb").ok).is_true()
	assert_bool(session_a.install_from_inventory("psu_550w_basic").ok).is_true()

	assert_int(session_a.inventory.get_count("chassis_2u_basic")).is_equal(0)
	assert_int(session_a.inventory.get_count("ram_ddr4_16gb")).is_equal(1)
	assert_int(session_a.inventory.get_count("thermal_paste_basic")).is_equal(1)
	assert_bool(session_a.check_boot_readiness().ok).is_true()

	# Serialize via JSON string to mirror real scene transition / save file
	var json_text: String = JSON.stringify(session_a.to_dict())
	var parsed: Variant = JSON.parse_string(json_text)
	assert_bool(parsed is Dictionary).is_true()

	var session_b := AssemblySession.new(catalog)
	assert_bool(session_b.from_dict(parsed as Dictionary)).is_true()

	assert_str(session_b.server_build.get_chassis_id()).is_equal("chassis_2u_basic")
	assert_str(session_b.server_build.get_motherboard_id()).is_equal("mb_lga1700_ddr4")
	assert_str(session_b.server_build.get_cpu_id()).is_equal("cpu_i5_12400")
	assert_str(session_b.server_build.get_cooler_id()).is_equal("cooler_air_basic")
	assert_bool(session_b.server_build.is_thermal_paste_applied()).is_true()
	assert_int(session_b.server_build.get_ram_ids().size()).is_equal(1)
	assert_int(session_b.server_build.get_storage_ids().size()).is_equal(1)
	assert_str(session_b.server_build.get_psu_id()).is_equal("psu_550w_basic")
	assert_int(session_b.inventory.get_count("ram_ddr4_16gb")).is_equal(1)
	assert_bool(session_b.check_boot_readiness().ok).is_true()


func test_failed_install_does_not_consume_inventory() -> void:
	var catalog := HardwareCatalog.new()
	assert_bool(catalog.load_from_file()).is_true()

	var session := AssemblySession.new(catalog)
	session.seed_default_workbench_inventory()
	assert_bool(session.install_from_inventory("chassis_2u_basic").ok).is_true()
	assert_bool(session.install_from_inventory("mb_lga1700_ddr4").ok).is_true()

	var bad_cpu: HardwareResult = session.install_from_inventory("cpu_ryzen5_5600")
	assert_bool(bad_cpu.ok).is_false()
	assert_int(session.inventory.get_count("cpu_ryzen5_5600")).is_equal(1)

	var bad_ram: HardwareResult = session.install_from_inventory("ram_ddr5_16gb")
	assert_bool(bad_ram.ok).is_false()
	assert_int(session.inventory.get_count("ram_ddr5_16gb")).is_equal(1)


func test_remove_component_returns_item_to_inventory() -> void:
	var catalog := HardwareCatalog.new()
	assert_bool(catalog.load_from_file()).is_true()

	var session := AssemblySession.new(catalog)
	session.seed_default_workbench_inventory()
	assert_bool(session.install_from_inventory("chassis_2u_basic").ok).is_true()
	assert_bool(session.install_from_inventory("psu_100w_weak").ok).is_true()
	assert_int(session.inventory.get_count("psu_100w_weak")).is_equal(0)

	var removed: HardwareResult = session.remove_to_inventory("psu")
	assert_bool(removed.ok).is_true()
	assert_int(session.inventory.get_count("psu_100w_weak")).is_equal(1)
	assert_str(session.server_build.get_psu_id()).is_equal("")
