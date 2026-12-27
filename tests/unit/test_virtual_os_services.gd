extends GdUnitTestSuite

## Unit tests for Phase 4 VirtualHost, ServiceRuntime, and MonitoringState.


func _create_ready_session() -> GameSession:
	var session := GameSession.new()
	session.assembly.install_from_inventory("chassis_2u_basic")
	session.assembly.install_from_inventory("mb_lga1700_ddr4")
	session.assembly.install_from_inventory("cpu_i5_12400")
	session.assembly.install_from_inventory("thermal_paste_basic")
	session.assembly.install_from_inventory("cooler_air_basic")
	session.assembly.install_from_inventory("ram_ddr4_16gb")
	session.assembly.install_from_inventory("ssd_nvme_512gb")
	session.assembly.install_from_inventory("psu_550w_basic")
	session.rack.mount_device(GameSession.SRV_ID, 2, 2, "Server 2U")
	session.power.connect_power_cable(GameSession.SRV_ID, GameSession.PDU_ID, 1)
	session.power.connect_power_cable(GameSession.SW_ID, GameSession.PDU_ID, 2)
	session.power.set_device_switch(GameSession.SRV_ID, true)
	session.network.connect_cable(GameSession.SRV_NIC, GameSession.SW_PORT, "ethernet", true)
	session.sync_all()
	return session


func test_boot_requires_os_and_power() -> void:
	var session: GameSession = _create_ready_session()
	assert_bool(session.host.boot_host().ok).is_false()
	assert_bool(session.host.install_os().ok).is_true()
	assert_bool(session.host.is_running()).is_true()

	# Cut power -> host stops automatically
	session.power.set_device_switch(GameSession.SRV_ID, false)
	session.sync_all()
	assert_bool(session.host.is_running()).is_false()


func test_terminal_commands_and_service_network_dependency() -> void:
	var session: GameSession = _create_ready_session()
	assert_bool(session.host.install_os().ok).is_true()

	var ip_out: String = session.host.execute_command("ip addr")
	assert_str(ip_out).contains("UP")

	# Install & start nginx via terminal commands
	assert_str(session.host.execute_command("systemctl start nginx")).contains("belum terpasang")
	assert_str(session.host.execute_command("apt install nginx")).contains("Berhasil memasang")
	assert_str(session.host.execute_command("systemctl start nginx")).contains("running")
	assert_str(session.host.execute_command("curl nginx")).contains("HEALTHY")

	# Monitoring matches live running state
	var m_up: Dictionary = session.get_monitoring_snapshot()
	assert_bool(bool(m_up["host_running"])).is_true()
	assert_bool(bool(m_up["services"]["nginx"]["healthy"])).is_true()

	# Disconnect LAN -> nginx degrades to unhealthy & ip addr reports DOWN
	session.network.disconnect_endpoint(GameSession.SRV_NIC)
	session.sync_all()
	assert_str(session.host.execute_command("ip addr")).contains("DOWN")
	assert_str(session.host.execute_command("curl nginx")).contains("UNHEALTHY")

	var m_down: Dictionary = session.get_monitoring_snapshot()
	assert_bool(bool(m_down["link_up"])).is_false()
	assert_bool(bool(m_down["services"]["nginx"]["healthy"])).is_false()


func test_non_root_user_cannot_install_or_start_service() -> void:
	var session: GameSession = _create_ready_session()
	assert_bool(session.host.install_os().ok).is_true()
	session.host.is_root = false

	assert_str(session.host.execute_command("apt install nginx")).contains("Permission denied")
	assert_str(session.host.execute_command("systemctl start ssh")).contains("Permission denied")
