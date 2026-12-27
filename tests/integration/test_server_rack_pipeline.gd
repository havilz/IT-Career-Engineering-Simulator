extends GdUnitTestSuite

## Integration test covering the full Phase 2 -> Phase 3 pipeline:
## ServerBuild -> RackState -> PowerSimulation -> NetworkSimulation -> snapshot roundtrip.


func test_end_to_end_server_rack_power_and_network_pipeline() -> void:
	var catalog := HardwareCatalog.new()
	assert_bool(catalog.load_from_file()).is_true()

	var build := ServerBuild.new(catalog)
	assert_bool(build.install_component("chassis_2u_basic").ok).is_true()
	assert_bool(build.install_component("mb_lga1700_ddr4").ok).is_true()
	assert_bool(build.install_component("cpu_i5_12400").ok).is_true()
	assert_bool(build.install_component("thermal_paste_basic").ok).is_true()
	assert_bool(build.install_component("cooler_air_basic").ok).is_true()
	assert_bool(build.install_component("ram_ddr4_16gb").ok).is_true()
	assert_bool(build.install_component("ssd_nvme_512gb").ok).is_true()
	assert_bool(build.install_component("psu_550w_basic").ok).is_true()
	assert_bool(build.evaluate_boot_eligibility().ok).is_true()

	var rack := RackState.new("rack_01", 12)
	var power := PowerSimulation.new()
	var network := NetworkSimulation.new(power)

	assert_bool(rack.mount_device("srv_01", 2, 2, "Server Utama 2U").ok).is_true()
	assert_bool(rack.mount_device("sw_01", 6, 1, "Switch 8-Port").ok).is_true()

	power.register_pdu("pdu_01", "PDU Rack A", 1200, 6, true)
	power.register_device("srv_01", "Server Utama 2U", build.calculate_power_draw_watts(), true)
	power.register_device("sw_01", "Switch 8-Port", 25, true)

	network.register_port("srv_01", "nic_1", "ethernet")
	network.register_port("sw_01", "port_1", "ethernet")

	# Connect LAN first while unpowered -> link must stay DOWN
	assert_bool(network.connect_cable("srv_01:nic_1", "sw_01:port_1", "ethernet").ok).is_true()
	assert_bool(network.is_endpoint_link_up("srv_01:nic_1")).is_false()

	# Power only server -> link still DOWN (switch is off)
	assert_bool(power.connect_power_cable("srv_01", "pdu_01", 1).ok).is_true()
	assert_bool(power.is_device_powered("srv_01")).is_true()
	assert_bool(network.is_endpoint_link_up("srv_01:nic_1")).is_false()

	# Power switch -> link automatically becomes UP
	assert_bool(power.connect_power_cable("sw_01", "pdu_01", 2).ok).is_true()
	assert_bool(power.is_device_powered("sw_01")).is_true()
	assert_bool(network.is_endpoint_link_up("srv_01:nic_1")).is_true()
	assert_bool(network.is_endpoint_link_up("sw_01:port_1")).is_true()

	# Disconnect LAN cable -> link goes DOWN immediately
	assert_bool(network.disconnect_endpoint("srv_01:nic_1").ok).is_true()
	assert_bool(network.is_endpoint_link_up("srv_01:nic_1")).is_false()
	assert_bool(network.is_endpoint_link_up("sw_01:port_1")).is_false()

	# Reconnect LAN -> link UP again; then turn off PDU -> link DOWN
	assert_bool(network.connect_cable("srv_01:nic_1", "sw_01:port_1", "ethernet").ok).is_true()
	assert_bool(network.is_endpoint_link_up("srv_01:nic_1")).is_true()
	assert_bool(power.set_pdu_switch("pdu_01", false).ok).is_true()
	assert_bool(power.is_device_powered("srv_01")).is_false()
	assert_bool(network.is_endpoint_link_up("srv_01:nic_1")).is_false()

	# Turn PDU back on and verify snapshot roundtrip restores full topology
	assert_bool(power.set_pdu_switch("pdu_01", true).ok).is_true()
	assert_bool(network.is_endpoint_link_up("srv_01:nic_1")).is_true()

	var snapshot_json: String = JSON.stringify({
		"rack": rack.to_dict(),
		"power": power.to_dict(),
		"network": network.to_dict(),
	})
	var parsed: Dictionary = JSON.parse_string(snapshot_json)

	var rack2 := RackState.new("rack_01", 12)
	var power2 := PowerSimulation.new()
	var network2 := NetworkSimulation.new(power2)
	rack2.from_dict(parsed["rack"])
	power2.from_dict(parsed["power"])
	network2.from_dict(parsed["network"])

	assert_bool(rack2.is_mounted("srv_01")).is_true()
	assert_bool(power2.is_device_powered("srv_01")).is_true()
	assert_bool(power2.is_device_powered("sw_01")).is_true()
	assert_bool(network2.is_endpoint_link_up("srv_01:nic_1")).is_true()
