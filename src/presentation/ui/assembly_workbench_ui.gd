class_name AssemblyWorkbenchUi
extends Control

## Thin UI controller for the Phase 2 hardware assembly vertical slice.
## Delegates all validation and state changes to AssemblySession.

const SNAPSHOT_PATH: String = "user://phase2_session_snapshot.json"

@onready var _inventory_list: VBoxContainer = %InventoryList
@onready var _slots_list: VBoxContainer = %SlotsList
@onready var _power_label: Label = %PowerLabel
@onready var _feedback_label: Label = %FeedbackLabel
@onready var _check_boot_button: Button = %CheckBootButton
@onready var _reload_button: Button = %ReloadSceneButton
@onready var _reset_button: Button = %ResetButton

var _catalog: HardwareCatalog
var _session: AssemblySession


func _ready() -> void:
	_catalog = HardwareCatalog.new()
	if not _catalog.load_from_file():
		_show_message("Gagal memuat katalog: %s" % _catalog.get_last_error(), true)
		return

	_session = AssemblySession.new(_catalog)
	if not _try_load_snapshot():
		_session.seed_default_workbench_inventory()
	else:
		_show_message("State rakitan dipulihkan dari snapshot sebelumnya.", false)

	_session.state_changed.connect(_rebuild_ui)
	_check_boot_button.pressed.connect(_on_check_boot_pressed)
	_reload_button.pressed.connect(_on_reload_scene_pressed)
	_reset_button.pressed.connect(_on_reset_pressed)

	_rebuild_ui()


func _rebuild_ui() -> void:
	_clear_children(_inventory_list)
	_clear_children(_slots_list)

	for comp_id in _catalog.get_all_ids():
		var count: int = _session.inventory.get_count(comp_id)
		var comp_name: String = _catalog.get_component_name(comp_id)
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 38)
		btn.text = "%s  [stok: %d]" % [comp_name, count]
		btn.disabled = count <= 0
		var captured_id: String = comp_id
		btn.pressed.connect(func() -> void: _on_install_clicked(captured_id))
		_inventory_list.add_child(btn)

	var b: ServerBuild = _session.server_build
	_add_slot_row("Chassis", _name_or_empty(b.get_chassis_id()), "chassis", b.get_chassis_id() != "")
	_add_slot_row("Motherboard", _name_or_empty(b.get_motherboard_id()), "motherboard", b.get_motherboard_id() != "")
	_add_slot_row("CPU", _name_or_empty(b.get_cpu_id()), "cpu", b.get_cpu_id() != "")
	_add_slot_row("Thermal Paste", "Sudah dioles" if b.is_thermal_paste_applied() else "(belum)", "", false)
	_add_slot_row("CPU Cooler", _name_or_empty(b.get_cooler_id()), "cooler", b.get_cooler_id() != "")

	var ram_ids: Array[String] = b.get_ram_ids()
	if ram_ids.is_empty():
		_add_slot_row("RAM (0/%d)" % b.get_max_ram_slots(), "(kosong)", "", false)
	else:
		for rid in ram_ids:
			_add_slot_row("RAM (%d/%d)" % [ram_ids.size(), b.get_max_ram_slots()], _catalog.get_component_name(rid), "ram", true, rid)

	var storage_ids: Array[String] = b.get_storage_ids()
	if storage_ids.is_empty():
		_add_slot_row("Storage (0/%d)" % b.get_max_storage_bays(), "(kosong)", "", false)
	else:
		for sid in storage_ids:
			_add_slot_row("Storage (%d/%d)" % [storage_ids.size(), b.get_max_storage_bays()], _catalog.get_component_name(sid), "storage", true, sid)

	_add_slot_row("PSU", _name_or_empty(b.get_psu_id()), "psu", b.get_psu_id() != "")

	var draw_w: int = b.calculate_power_draw_watts()
	var cap_w: int = b.get_psu_wattage()
	_power_label.text = "Daya terpakai: %dW / Kapasitas PSU: %dW | Total RAM: %dGB" % [
		draw_w, cap_w, b.get_total_ram_gb()
	]


func _add_slot_row(label_text: String, value_text: String, category: String, removable: bool, component_id: String = "") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.text = "%s: %s" % [label_text, value_text]
	row.add_child(lbl)

	if removable:
		var remove_btn := Button.new()
		remove_btn.text = "Lepas"
		remove_btn.custom_minimum_size = Vector2(76, 32)
		remove_btn.pressed.connect(func() -> void: _on_remove_clicked(category, component_id))
		row.add_child(remove_btn)

	_slots_list.add_child(row)


func _on_install_clicked(component_id: String) -> void:
	var res: HardwareResult = _session.install_from_inventory(component_id)
	_show_message(res.message, not res.ok)
	if res.ok:
		_save_snapshot()


func _on_remove_clicked(category: String, component_id: String) -> void:
	var res: HardwareResult = _session.remove_to_inventory(category, component_id)
	_show_message(res.message, not res.ok)
	if res.ok:
		_save_snapshot()


func _on_check_boot_pressed() -> void:
	var res: HardwareResult = _session.check_boot_readiness()
	if res.ok:
		_show_message(res.message, false)
	else:
		var detail_text: String = "\n- ".join(res.details)
		_show_message("%s\n- %s" % [res.message, detail_text], true)


func _on_reload_scene_pressed() -> void:
	_save_snapshot()
	get_tree().reload_current_scene()


func _on_reset_pressed() -> void:
	if FileAccess.file_exists(SNAPSHOT_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SNAPSHOT_PATH))
	_session.server_build.from_dict({})
	_session.seed_default_workbench_inventory()
	_show_message("Workbench direset ke kondisi awal.", false)


func _save_snapshot() -> void:
	var file := FileAccess.open(SNAPSHOT_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_session.to_dict(), "\t"))
		file.close()


func _try_load_snapshot() -> bool:
	if not FileAccess.file_exists(SNAPSHOT_PATH):
		return false
	var raw_text: String = FileAccess.get_file_as_string(SNAPSHOT_PATH)
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		return false
	return _session.from_dict(parsed as Dictionary)


func _name_or_empty(component_id: String) -> String:
	return "(kosong)" if component_id == "" else _catalog.get_component_name(component_id)


func _show_message(text: String, is_error: bool) -> void:
	_feedback_label.text = text
	_feedback_label.modulate = Color(1.0, 0.45, 0.42) if is_error else Color(0.55, 0.95, 0.62)


func _clear_children(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
