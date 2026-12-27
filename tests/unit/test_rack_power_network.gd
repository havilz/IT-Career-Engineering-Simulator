extends GdUnitTestSuite

## Unit tests for RackState, PowerSimulation, and NetworkSimulation rules.


func test_rack_mount_bounds_and_collision_validation() -> void:
	var rack := RackState.new("rack_01", 12)
	assert_bool(rack.mount_device("srv_01", 1, 2, "Server 2U").ok).is_true()

	# Out of range
	var oor: SimResult = rack.mount_device("srv_oor", 12, 2, "Terlalu besar")
	assert_bool(oor.ok).is_false()
	assert_str(String(oor.error_code)).is_equal(String(SimResult.ERR_OUT_OF_RANGE))

	# Overlapping unit U2
	var overlap: SimResult = rack.mount_device("srv_02", 2, 2, "Tabrakan")
	assert_bool(overlap.ok).is_false()
	assert_str(String(overlap.error_code)).is_equal(String(SimResult.ERR_UNIT_OCCUPIED))

	# Duplicate device ID
	var dup: SimResult = rack.mount_device("srv_01", 5, 2, "Duplikat")
	assert_bool(dup.ok).is_false()
	assert_str(String(dup.error_code)).is_equal(String(SimResult.ERR_ALREADY_MOUNTED))

	# Valid next free slot
	assert_bool(rack.mount_device("sw_01", 3, 1, "Switch 1U").ok).is_true()
	assert_bool(rack.unmount_device("srv_01").ok).is_true()
	assert_bool(rack.is_mounted("srv_01")).is_false()


func test_pdu_overload_cuts_device_power() -> void:
	var power := PowerSimulation.new()
	power.register_pdu("pdu_a", "PDU A", 150, 4, true)
	power.register_device("srv_01", "Server 01", 116, true)
	power.register_device("srv_02", "Server 02", 80, true)

	assert_bool(power.connect_power_cable("srv_01", "pdu_a", 1).ok).is_true()
	assert_bool(power.is_device_powered("srv_01")).is_true()
	assert_bool(power.is_pdu_overloaded("pdu_a")).is_false()

	# Connecting second powered-on server pushes load to 196W > 150W
	assert_bool(power.connect_power_cable("srv_02", "pdu_a", 2).ok).is_true()
	assert_bool(power.is_pdu_overloaded("pdu_a")).is_true()
	assert_bool(power.is_device_powered("srv_01")).is_false()
	assert_bool(power.is_device_powered("srv_02")).is_false()

	# Turning off srv_02 restores srv_01
	assert_bool(power.set_device_switch("srv_02", false).ok).is_true()
	assert_bool(power.is_pdu_overloaded("pdu_a")).is_false()
	assert_bool(power.is_device_powered("srv_01")).is_true()


func test_network_cable_validation_and_link_health() -> void:
	var net := NetworkSimulation.new()
	net.register_port("srv_01", "nic_1", "ethernet")
	net.register_port("sw_01", "port_1", "ethernet")
	net.register_port("sw_01", "sfp_1", "fiber")

	# Self-link
	var self_res: SimResult = net.connect_cable("srv_01:nic_1", "srv_01:nic_1", "ethernet")
	assert_bool(self_res.ok).is_false()
	assert_str(String(self_res.error_code)).is_equal(String(SimResult.ERR_SELF_LINK))

	# Port type mismatch
	var mismatch: SimResult = net.connect_cable("srv_01:nic_1", "sw_01:sfp_1", "ethernet")
	assert_bool(mismatch.ok).is_false()
	assert_str(String(mismatch.error_code)).is_equal(String(SimResult.ERR_PORT_TYPE_MISMATCH))

	# Damaged cable connects physically but link stays DOWN
	var dmg_res: SimResult = net.connect_cable("srv_01:nic_1", "sw_01:port_1", "ethernet", false)
	assert_bool(dmg_res.ok).is_true()
	assert_bool(net.is_endpoint_connected("srv_01:nic_1")).is_true()
	assert_bool(net.is_endpoint_link_up("srv_01:nic_1")).is_false()

	# Occupied port rejected
	var occ_res: SimResult = net.connect_cable("srv_01:nic_1", "sw_01:port_1", "ethernet", true)
	assert_bool(occ_res.ok).is_false()
	assert_str(String(occ_res.error_code)).is_equal(String(SimResult.ERR_PORT_OCCUPIED))

	# Replace with healthy cable -> link UP
	assert_bool(net.disconnect_endpoint("srv_01:nic_1").ok).is_true()
	assert_bool(net.connect_cable("srv_01:nic_1", "sw_01:port_1", "ethernet", true).ok).is_true()
	assert_bool(net.is_endpoint_link_up("srv_01:nic_1")).is_true()
