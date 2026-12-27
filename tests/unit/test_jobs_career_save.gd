extends GdUnitTestSuite

## Unit tests for Phase 5–6 JobSystem, CareerState, and SaveManager error handling.


func test_save_manager_handles_corrupted_and_unsupported_version() -> void:
	var save_mgr := SaveManager.new()
	var bad_path: String = "user://test_corrupted_save.json"
	var old_ver_path: String = "user://test_old_ver_save.json"

	# Corrupted JSON
	var f1 := FileAccess.open(bad_path, FileAccess.WRITE)
	f1.store_string("{invalid json")
	f1.close()
	var r1: Dictionary = save_mgr.load_dict(bad_path)
	assert_bool(bool(r1["ok"])).is_false()
	assert_str(str(r1["error_code"])).is_equal("CORRUPTED_SAVE")
	save_mgr.delete_save(bad_path)

	# Unsupported schema version
	var f2 := FileAccess.open(old_ver_path, FileAccess.WRITE)
	f2.store_string(JSON.stringify({"schema_version": 99, "data": {}}))
	f2.close()
	var r2: Dictionary = save_mgr.load_dict(old_ver_path)
	assert_bool(bool(r2["ok"])).is_false()
	assert_str(str(r2["error_code"])).is_equal("UNSUPPORTED_VERSION")
	save_mgr.delete_save(old_ver_path)


func test_career_grants_reward_and_levels_up() -> void:
	var career := CareerState.new()
	assert_int(career.money).is_equal(500)
	assert_int(career.get_level()).is_equal(1)

	career.grant_job_reward("job_test", 450, 300, 15)
	assert_int(career.money).is_equal(950)
	assert_int(career.xp).is_equal(300)
	assert_int(career.reputation).is_equal(15)
	assert_int(career.get_level()).is_equal(2)
	assert_bool(career.has_completed_job("job_test")).is_true()


func test_job_system_loads_templates_and_prevents_double_accept() -> void:
	var jobs := JobSystem.new()
	assert_bool(jobs.load_from_file()).is_true()
	assert_int(jobs.get_all_job_ids().size()).is_equal(3)

	var career := CareerState.new()
	assert_bool(jobs.accept_job("job_ssh_setup_01", career).ok).is_true()
	assert_bool(jobs.accept_job("job_nginx_deploy_02", career).ok).is_false()
	assert_bool(jobs.abandon_active_job().ok).is_true()
	assert_bool(jobs.accept_job("job_nginx_deploy_02", career).ok).is_true()
