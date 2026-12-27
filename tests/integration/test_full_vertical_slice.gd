extends GdUnitTestSuite

## End-to-end integration test for the entire Server Technician vertical slice:
## Accept job -> assemble server -> rack/power/network -> install OS -> start SSH & Nginx
## -> validate & complete job -> save to disk -> load into fresh GameSession.


func test_complete_vertical_slice_and_save_load_roundtrip() -> void:
	var test_save_path: String = "user://test_vertical_slice_save.json"
	var session := GameSession.new()

	# 1. Accept job_ssh_setup_01
	assert_bool(session.jobs.accept_job("job_ssh_setup_01", session.career).ok).is_true()

	# Cannot complete before requirements are satisfied
	var early_eval: HardwareResult = session.jobs.complete_active_job(
		session.career, session.assembly.server_build, session.rack,
		session.power, session.network, session.host, session.services
	)
	assert_bool(early_eval.ok).is_false()

	# 2. Assemble valid server with 32GB RAM (2x DDR4 16GB)
	assert_bool(session.assembly.install_from_inventory("chassis_2u_basic").ok).is_true()
	assert_bool(session.assembly.install_from_inventory("mb_lga1700_ddr4").ok).is_true()
	assert_bool(session.assembly.install_from_inventory("cpu_i5_12400").ok).is_true()
	assert_bool(session.assembly.install_from_inventory("thermal_paste_basic").ok).is_true()
	assert_bool(session.assembly.install_from_inventory("cooler_air_basic").ok).is_true()
	assert_bool(session.assembly.install_from_inventory("ram_ddr4_16gb").ok).is_true()
	assert_bool(session.assembly.install_from_inventory("ram_ddr4_16gb").ok).is_true()
	assert_bool(session.assembly.install_from_inventory("ssd_nvme_512gb").ok).is_true()
	assert_bool(session.assembly.install_from_inventory("psu_550w_basic").ok).is_true()

	# 3. Mount server, wire power & LAN
	assert_bool(session.rack.mount_device(GameSession.SRV_ID, 2, 2, "Server 2U").ok).is_true()
	assert_bool(session.power.connect_power_cable(GameSession.SRV_ID, GameSession.PDU_ID, 1).ok).is_true()
	assert_bool(session.power.connect_power_cable(GameSession.SW_ID, GameSession.PDU_ID, 2).ok).is_true()
	assert_bool(session.power.set_device_switch(GameSession.SRV_ID, true).ok).is_true()
	assert_bool(session.network.connect_cable(GameSession.SRV_NIC, GameSession.SW_PORT, "ethernet", true).ok).is_true()
	session.sync_all()

	# 4. Install OS & start SSH
	assert_bool(session.host.install_os().ok).is_true()
	assert_str(session.host.execute_command("systemctl start ssh")).contains("running")

	# 5. Complete job & verify reward
	var done_res: HardwareResult = session.jobs.complete_active_job(
		session.career, session.assembly.server_build, session.rack,
		session.power, session.network, session.host, session.services
	)
	assert_bool(done_res.ok).is_true()
	assert_int(session.career.money).is_equal(950)
	assert_int(session.career.xp).is_equal(120)
	assert_int(session.career.reputation).is_equal(10)
	assert_bool(session.career.has_completed_job("job_ssh_setup_01")).is_true()

	# 6. Install & start Nginx, then save to disk
	session.host.execute_command("apt install nginx")
	session.host.execute_command("systemctl start nginx")
	assert_bool(session.save_game(test_save_path).ok).is_true()

	# 7. Load into brand-new GameSession and verify full restoration
	var loaded := GameSession.new()
	assert_bool(loaded.load_game(test_save_path).ok).is_true()
	assert_int(loaded.career.money).is_equal(950)
	assert_int(loaded.career.xp).is_equal(120)
	assert_bool(loaded.career.has_completed_job("job_ssh_setup_01")).is_true()
	assert_int(loaded.assembly.server_build.get_total_ram_gb()).is_equal(32)
	assert_bool(loaded.rack.is_mounted(GameSession.SRV_ID)).is_true()
	assert_bool(loaded.power.is_device_powered(GameSession.SRV_ID)).is_true()
	assert_bool(loaded.network.is_endpoint_link_up(GameSession.SRV_NIC)).is_true()
	assert_bool(loaded.host.is_running()).is_true()
	assert_bool(loaded.services.is_service_running("ssh")).is_true()
	assert_bool(loaded.services.is_service_running("nginx")).is_true()

	# Cleanup test save file
	loaded.save_manager.delete_save(test_save_path)
