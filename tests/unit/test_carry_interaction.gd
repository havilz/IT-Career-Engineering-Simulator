extends GdUnitTestSuite

## Unit tests for Phase 1 CarryState interaction rules (no scene dependencies).


func _create_fixture() -> CarryState:
	var state := CarryState.new()
	state.register_slot("workbench_slot_a", "Meja Kerja", "any")
	state.register_slot("rack_psu_slot", "Slot PSU Rak", "psu")
	state.register_item("psu_basic_01", "PSU Server 650W", "psu", "workbench_slot_a")
	state.register_item("ram_kit_01", "RAM DDR4 16GB", "ram")
	return state


func test_pick_up_from_slot_frees_slot_and_holds_item() -> void:
	var state: CarryState = _create_fixture()
	var res: InteractionResult = state.try_pick_up("psu_basic_01")

	assert_bool(res.ok).is_true()
	assert_str(state.get_held_item_id()).is_equal("psu_basic_01")
	assert_str(state.get_slot_item_id("workbench_slot_a")).is_equal("")
	assert_str(state.get_item_slot_id("psu_basic_01")).is_equal("")


func test_pick_up_fails_when_hands_full() -> void:
	var state: CarryState = _create_fixture()
	assert_bool(state.try_pick_up("psu_basic_01").ok).is_true()

	var res: InteractionResult = state.try_pick_up("ram_kit_01")
	assert_bool(res.ok).is_false()
	assert_str(String(res.error_code)).is_equal(String(InteractionResult.ERR_HANDS_FULL))
	assert_str(state.get_held_item_id()).is_equal("psu_basic_01")


func test_place_in_valid_slot_succeeds_and_clears_hands() -> void:
	var state: CarryState = _create_fixture()
	assert_bool(state.try_pick_up("psu_basic_01").ok).is_true()

	var res: InteractionResult = state.try_place_in_slot("rack_psu_slot")
	assert_bool(res.ok).is_true()
	assert_str(state.get_held_item_id()).is_equal("")
	assert_str(state.get_slot_item_id("rack_psu_slot")).is_equal("psu_basic_01")
	assert_str(state.get_item_slot_id("psu_basic_01")).is_equal("rack_psu_slot")


func test_place_fails_when_slot_category_mismatch() -> void:
	var state: CarryState = _create_fixture()
	assert_bool(state.try_pick_up("ram_kit_01").ok).is_true()

	var res: InteractionResult = state.try_place_in_slot("rack_psu_slot")
	assert_bool(res.ok).is_false()
	assert_str(String(res.error_code)).is_equal(String(InteractionResult.ERR_INVALID_SLOT_CATEGORY))
	assert_str(state.get_held_item_id()).is_equal("ram_kit_01")
	assert_str(state.get_slot_item_id("rack_psu_slot")).is_equal("")


func test_place_fails_when_slot_occupied() -> void:
	var state: CarryState = _create_fixture()
	assert_bool(state.try_pick_up("ram_kit_01").ok).is_true()

	var res: InteractionResult = state.try_place_in_slot("workbench_slot_a")
	assert_bool(res.ok).is_false()
	assert_str(String(res.error_code)).is_equal(String(InteractionResult.ERR_SLOT_OCCUPIED))
	assert_str(state.get_slot_item_id("workbench_slot_a")).is_equal("psu_basic_01")


func test_place_fails_when_holding_nothing() -> void:
	var state: CarryState = _create_fixture()
	var res: InteractionResult = state.try_place_in_slot("rack_psu_slot")
	assert_bool(res.ok).is_false()
	assert_str(String(res.error_code)).is_equal(String(InteractionResult.ERR_NOTHING_HELD))


func test_drop_fails_when_empty_and_succeeds_when_holding() -> void:
	var state: CarryState = _create_fixture()
	var fail_res: InteractionResult = state.try_drop()
	assert_bool(fail_res.ok).is_false()
	assert_str(String(fail_res.error_code)).is_equal(String(InteractionResult.ERR_NOTHING_HELD))

	assert_bool(state.try_pick_up("ram_kit_01").ok).is_true()
	var ok_res: InteractionResult = state.try_drop()
	assert_bool(ok_res.ok).is_true()
	assert_str(state.get_held_item_id()).is_equal("")
