class_name MainVerticalSliceUi
extends Control

## Unified Server Technician vertical slice UI (Phases 2–6).
## Thin presentation layer over GameSession; all validation lives in Simulation Core.

@onready var _header_stats: Label = %HeaderStats
@onready var _feedback_label: Label = %FeedbackLabel

@onready var _jobs_list: VBoxContainer = %JobsList
@onready var _active_job_label: Label = %ActiveJobLabel
@onready var _btn_eval_job: Button = %BtnEvalJob
@onready var _btn_complete_job: Button = %BtnCompleteJob
@onready var _btn_abandon_job: Button = %BtnAbandonJob

@onready var _inv_list: VBoxContainer = %InventoryList
@onready var _slots_list: VBoxContainer = %SlotsList
@onready var _wb_summary: Label = %WorkbenchSummary
@onready var _btn_check_boot: Button = %BtnCheckBoot

@onready var _rack_status: Label = %RackStatus
@onready var _btn_mount: Button = %BtnMount
@onready var _btn_pdu_switch: Button = %BtnPduSwitch
@onready var _btn_srv_pwr: Button = %BtnSrvPwr
@onready var _btn_srv_switch: Button = %BtnSrvSwitch
@onready var _btn_sw_pwr: Button = %BtnSwPwr
@onready var _btn_lan: Button = %BtnLan

@onready var _monitoring_label: Label = %MonitoringLabel
@onready var _terminal_output: TextEdit = %TerminalOutput
@onready var _terminal_input: LineEdit = %TerminalInput
@onready var _btn_install_os: Button = %BtnInstallOs
@onready var _btn_boot_os: Button = %BtnBootOs
@onready var _btn_run_cmd: Button = %BtnRunCmd

@onready var _btn_save: Button = %BtnSave
@onready var _btn_load: Button = %BtnLoad
@onready var _btn_new_game: Button = %BtnNewGame
@onready var _btn_open_p0: Button = %BtnOpenPhase0
@onready var _btn_open_p1: Button = %BtnOpenPhase1
@onready var _btn_open_p3: Button = %BtnOpenPhase3

var _session: GameSession


func _ready() -> void:
	_session = GameSession.new()

	_btn_eval_job.pressed.connect(_on_eval_job)
	_btn_complete_job.pressed.connect(_on_complete_job)
	_btn_abandon_job.pressed.connect(_on_abandon_job)
	_btn_check_boot.pressed.connect(_on_check_boot)

	_btn_mount.pressed.connect(_on_toggle_mount)
	_btn_pdu_switch.pressed.connect(_on_toggle_pdu)
	_btn_srv_pwr.pressed.connect(_on_toggle_srv_pwr)
	_btn_srv_switch.pressed.connect(_on_toggle_srv_switch)
	_btn_sw_pwr.pressed.connect(_on_toggle_sw_pwr)
	_btn_lan.pressed.connect(_on_toggle_lan)

	_btn_install_os.pressed.connect(_on_install_os)
	_btn_boot_os.pressed.connect(_on_boot_os)
	_btn_run_cmd.pressed.connect(_on_run_terminal_command)
	_terminal_input.text_submitted.connect(func(_t: String) -> void: _on_run_terminal_command())

	_btn_save.pressed.connect(_on_save_game)
	_btn_load.pressed.connect(_on_load_game)
	_btn_new_game.pressed.connect(_on_new_game)
	_btn_open_p0.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/world/phase0_test_scene.tscn"))
	_btn_open_p1.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/world/phase1_prototype_scene.tscn"))
	_btn_open_p3.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/world/phase3_rack_network_scene.tscn"))

	_append_terminal("Ketik 'help' setelah OS terpasang & boot untuk melihat daftar perintah.")
	_refresh_all()


func _refresh_all() -> void:
	_session.sync_all()
	_refresh_header()
	_refresh_jobs()
	_refresh_workbench()
	_refresh_rack()
	_refresh_monitoring()


func _refresh_header() -> void:
	var c: CareerState = _session.career
	_header_stats.text = "$%d  |  Lv.%d (%d XP)  |  Rep: %d  |  Selesai: %d" % [
		c.money, c.get_level(), c.xp, c.reputation, c.completed_job_ids.size()
	]


func _refresh_jobs() -> void:
	_clear_children(_jobs_list)
	var active_id: String = _session.jobs.get_active_job_id()
	if active_id == "":
		_active_job_label.text = "Kontrak aktif: (belum ada — pilih di bawah)"
	else:
		var aj: Dictionary = _session.jobs.get_job(active_id)
		_active_job_label.text = "Aktif: %s (%s)\n%s\nHadiah: $%d | +%d XP | +%d Rep" % [
			str(aj["title"]), str(aj["client"]), str(aj["description"]),
			int(aj["reward_money"]), int(aj["reward_xp"]), int(aj["reward_reputation"])
		]

	for jid in _session.jobs.get_all_job_ids():
		var job: Dictionary = _session.jobs.get_job(jid)
		var done: bool = _session.career.has_completed_job(jid)
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 42)
		var prefix: String = "[SELESAI] " if done else ("[AKTIF] " if jid == active_id else "")
		btn.text = "%s%s — $%d (+%d XP)" % [prefix, str(job["title"]), int(job["reward_money"]), int(job["reward_xp"])]
		btn.disabled = done or (active_id != "" and active_id != jid)
		var cap_id: String = jid
		btn.pressed.connect(func() -> void:
			var res: SimResult = _session.jobs.accept_job(cap_id, _session.career)
			_show_feedback(res.message, not res.ok)
			_refresh_all()
		)
		_jobs_list.add_child(btn)


func _refresh_workbench() -> void:
	_clear_children(_inv_list)
	_clear_children(_slots_list)

	for comp_id in _session.catalog.get_all_ids():
		var count: int = _session.assembly.inventory.get_count(comp_id)
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 34)
		btn.text = "%s [stok: %d]" % [_session.catalog.get_component_name(comp_id), count]
		btn.disabled = count <= 0
		var cap_id: String = comp_id
		btn.pressed.connect(func() -> void:
			var res: HardwareResult = _session.assembly.install_from_inventory(cap_id)
			_show_feedback(res.message, not res.ok)
			_refresh_all()
		)
		_inv_list.add_child(btn)

	var b: ServerBuild = _session.assembly.server_build
	_add_slot_row("Chassis", _name_or_empty(b.get_chassis_id()), "chassis", b.get_chassis_id() != "")
	_add_slot_row("Motherboard", _name_or_empty(b.get_motherboard_id()), "motherboard", b.get_motherboard_id() != "")
	_add_slot_row("CPU", _name_or_empty(b.get_cpu_id()), "cpu", b.get_cpu_id() != "")
	_add_slot_row("Thermal Paste", "Terpasang" if b.is_thermal_paste_applied() else "(belum)", "", false)
	_add_slot_row("Cooler", _name_or_empty(b.get_cooler_id()), "cooler", b.get_cooler_id() != "")
	for rid in b.get_ram_ids():
		_add_slot_row("RAM", _session.catalog.get_component_name(rid), "ram", true, rid)
	for sid in b.get_storage_ids():
		_add_slot_row("Storage", _session.catalog.get_component_name(sid), "storage", true, sid)
	_add_slot_row("PSU", _name_or_empty(b.get_psu_id()), "psu", b.get_psu_id() != "")

	_wb_summary.text = "Daya: %dW / PSU %dW | RAM: %dGB" % [
		b.calculate_power_draw_watts(), b.get_psu_wattage(), b.get_total_ram_gb()
	]


func _refresh_rack() -> void:
	var mounted: bool = _session.rack.is_mounted(GameSession.SRV_ID)
	var pdu_on: bool = _session.power.is_pdu_on(GameSession.PDU_ID)
	var srv_pwr: bool = _session.power.is_power_cable_connected(GameSession.SRV_ID)
	var srv_sw: bool = _session.power.is_device_switch_on(GameSession.SRV_ID)
	var sw_pwr: bool = _session.power.is_power_cable_connected(GameSession.SW_ID)
	var lan: bool = _session.network.is_endpoint_connected(GameSession.SRV_NIC)

	_btn_mount.text = "Lepas Server dari Rack" if mounted else "Pasang Server ke Rack (U2–U3)"
	_btn_pdu_switch.text = "PDU: ON (Matikan)" if pdu_on else "PDU: OFF (Nyalakan)"
	_btn_srv_pwr.text = "Kabel Power Server: Cabut" if srv_pwr else "Kabel Power Server: Colok"
	_btn_srv_switch.text = "Saklar Server: ON" if srv_sw else "Saklar Server: OFF"
	_btn_sw_pwr.text = "Kabel Power Switch: Cabut" if sw_pwr else "Kabel Power Switch: Colok"
	_btn_lan.text = "Kabel LAN: Cabut" if lan else "Kabel LAN: Colok"

	_rack_status.text = (
		"Rack: %s\n" % ("Server terpasang (U2–U3)" if mounted else "Server belum terpasang")
		+ "PDU: %s (%dW / %dW)\n" % ["ON" if pdu_on else "OFF", _session.power.get_pdu_load_watts(GameSession.PDU_ID), _session.power.get_pdu_max_watts(GameSession.PDU_ID)]
		+ "Server Power: %s\n" % _session.power.get_power_status_reason(GameSession.SRV_ID)
		+ "Switch Power: %s\n" % _session.power.get_power_status_reason(GameSession.SW_ID)
		+ "LAN Link: %s" % _session.network.get_link_status_reason(GameSession.SRV_NIC)
	)


func _refresh_monitoring() -> void:
	var m: Dictionary = _session.get_monitoring_snapshot()
	var lines: Array[String] = [
		"Power: %s | Host: %s | OS: %s | Link: %s" % [
			"ON" if bool(m["powered"]) else "OFF",
			"RUNNING" if bool(m["host_running"]) else "STOPPED",
			"INSTALLED" if bool(m["os_installed"]) else "MISSING",
			"UP" if bool(m["link_up"]) else "DOWN",
		],
		"CPU: %.1f%% | RAM: %d MB / %d MB | Daya: %dW" % [
			float(m["cpu_usage_pct"]), int(m["ram_used_mb"]), int(m["ram_total_mb"]), int(m["power_draw_watts"])
		],
	]
	var svc_map: Dictionary = m["services"]
	for svc_name in svc_map.keys():
		var info: Dictionary = svc_map[svc_name]
		lines.append("Service %s: %s (%s)" % [str(svc_name), str(info["state"]).to_upper(), str(info["detail"])])
	_monitoring_label.text = "\n".join(lines)


func _add_slot_row(lbl_text: String, val_text: String, category: String, removable: bool, comp_id: String = "") -> void:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.text = "%s: %s" % [lbl_text, val_text]
	row.add_child(lbl)
	if removable:
		var btn := Button.new()
		btn.text = "Lepas"
		btn.pressed.connect(func() -> void:
			var res: HardwareResult = _session.assembly.remove_to_inventory(category, comp_id)
			_show_feedback(res.message, not res.ok)
			_refresh_all()
		)
		row.add_child(btn)
	_slots_list.add_child(row)


func _on_eval_job() -> void:
	var jid: String = _session.jobs.get_active_job_id()
	if jid == "":
		_show_feedback("Pilih dan terima kontrak terlebih dahulu.", true)
		return
	var res: HardwareResult = _session.jobs.evaluate_job(
		jid, _session.assembly.server_build, _session.rack, _session.power, _session.network, _session.host, _session.services
	)
	if res.ok:
		_show_feedback(res.message, false)
	else:
		_show_feedback("%s\n- %s" % [res.message, "\n- ".join(res.details)], true)


func _on_complete_job() -> void:
	var res: HardwareResult = _session.jobs.complete_active_job(
		_session.career, _session.assembly.server_build, _session.rack, _session.power, _session.network, _session.host, _session.services
	)
	if res.ok:
		_show_feedback(res.message, false)
	else:
		_show_feedback("%s\n- %s" % [res.message, "\n- ".join(res.details)], true)
	_refresh_all()


func _on_abandon_job() -> void:
	var res: SimResult = _session.jobs.abandon_active_job()
	_show_feedback(res.message, not res.ok)
	_refresh_all()


func _on_check_boot() -> void:
	var res: HardwareResult = _session.assembly.check_boot_readiness()
	if res.ok:
		_show_feedback(res.message, false)
	else:
		_show_feedback("%s\n- %s" % [res.message, "\n- ".join(res.details)], true)


func _on_toggle_mount() -> void:
	var res: SimResult
	if _session.rack.is_mounted(GameSession.SRV_ID):
		if _session.power.is_power_cable_connected(GameSession.SRV_ID):
			_session.power.disconnect_power_cable(GameSession.SRV_ID)
		if _session.network.is_endpoint_connected(GameSession.SRV_NIC):
			_session.network.disconnect_endpoint(GameSession.SRV_NIC)
		res = _session.rack.unmount_device(GameSession.SRV_ID)
	else:
		res = _session.rack.mount_device(GameSession.SRV_ID, 2, 2, "Server 2U")
	_show_feedback(res.message, not res.ok)
	_refresh_all()


func _on_toggle_pdu() -> void:
	var res: SimResult = _session.power.set_pdu_switch(GameSession.PDU_ID, not _session.power.is_pdu_on(GameSession.PDU_ID))
	_show_feedback(res.message, not res.ok)
	_refresh_all()


func _on_toggle_srv_pwr() -> void:
	var res: SimResult
	if _session.power.is_power_cable_connected(GameSession.SRV_ID):
		res = _session.power.disconnect_power_cable(GameSession.SRV_ID)
	else:
		res = _session.power.connect_power_cable(GameSession.SRV_ID, GameSession.PDU_ID, 1)
	_show_feedback(res.message, not res.ok)
	_refresh_all()


func _on_toggle_srv_switch() -> void:
	var res: SimResult = _session.power.set_device_switch(GameSession.SRV_ID, not _session.power.is_device_switch_on(GameSession.SRV_ID))
	_show_feedback(res.message, not res.ok)
	_refresh_all()


func _on_toggle_sw_pwr() -> void:
	var res: SimResult
	if _session.power.is_power_cable_connected(GameSession.SW_ID):
		res = _session.power.disconnect_power_cable(GameSession.SW_ID)
	else:
		res = _session.power.connect_power_cable(GameSession.SW_ID, GameSession.PDU_ID, 2)
	_show_feedback(res.message, not res.ok)
	_refresh_all()


func _on_toggle_lan() -> void:
	var res: SimResult
	if _session.network.is_endpoint_connected(GameSession.SRV_NIC):
		res = _session.network.disconnect_endpoint(GameSession.SRV_NIC)
	else:
		res = _session.network.connect_cable(GameSession.SRV_NIC, GameSession.SW_PORT, "ethernet", true)
	_show_feedback(res.message, not res.ok)
	_refresh_all()


func _on_install_os() -> void:
	var res: SimResult = _session.host.install_os()
	_show_feedback(res.message, not res.ok)
	_append_terminal("[OS] %s" % res.message)
	_refresh_all()


func _on_boot_os() -> void:
	var res: SimResult = _session.host.boot_host()
	_show_feedback(res.message, not res.ok)
	_append_terminal("[BOOT] %s" % res.message)
	_refresh_all()


func _on_run_terminal_command() -> void:
	var cmd: String = _terminal_input.text.strip_edges()
	if cmd == "":
		return
	_terminal_input.text = ""
	if cmd == "clear":
		_terminal_output.text = ""
		return
	var out: String = _session.host.execute_command(cmd)
	_append_terminal("$ %s\n%s" % [cmd, out])
	_refresh_all()


func _on_save_game() -> void:
	var res: SimResult = _session.save_game()
	_show_feedback(res.message, not res.ok)


func _on_load_game() -> void:
	var res: SimResult = _session.load_game()
	_show_feedback(res.message, not res.ok)
	_refresh_all()


func _on_new_game() -> void:
	_session.reset_new_game()
	_terminal_output.text = ""
	_append_terminal("Sesi baru dimulai. Ketik 'help' setelah OS terpasang & boot.")
	_show_feedback("Game baru dimulai.", false)
	_refresh_all()


func _append_terminal(text: String) -> void:
	if _terminal_output.text != "":
		_terminal_output.text += "\n"
	_terminal_output.text += text
	_terminal_output.scroll_vertical = _terminal_output.get_line_count()


func _name_or_empty(component_id: String) -> String:
	return "(kosong)" if component_id == "" else _session.catalog.get_component_name(component_id)


func _show_feedback(msg: String, is_error: bool) -> void:
	_feedback_label.text = msg
	_feedback_label.modulate = Color(1.0, 0.45, 0.42) if is_error else Color(0.55, 0.95, 0.62)


func _clear_children(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
