extends GdUnitTestSuite

## Smoke unit test to verify GdUnit4 runs cleanly inside Godot 4.8.


func test_runner_is_operational() -> void:
	assert_bool(true).is_true()
	assert_int(2 + 2).is_equal(4)


func test_engine_version_is_godot_4_8() -> void:
	var version_info: Dictionary = Engine.get_version_info()
	assert_int(int(version_info.get("major", 0))).is_equal(4)
	assert_int(int(version_info.get("minor", 0))).is_equal(8)
