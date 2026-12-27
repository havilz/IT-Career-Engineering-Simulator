class_name Phase3RackNetworkScene
extends Node3D

## Interactive Phase 3 showcase linking 3D rack/server/PDU/switch visuals,
## curved visual cables, and status LEDs directly to RackState, PowerSimulation,
## and NetworkSimulation.

const SRV_ID: String = "srv_01"
const SW_ID: String = "sw_01"
const PDU_ID: String = "pdu_01"
const SRV_NIC: String = "srv_01:nic_1"
const SW_PORT: String = "sw_01:port_1"

@onready var _server_unit: Node3D = $RackRoot/ServerUnit
@onready var _server_power_led: MeshInstance3D = $RackRoot/ServerUnit/PowerLed
@onready var _server_nic_led: MeshInstance3D = $RackRoot/ServerUnit/NicLed
@onready var _switch_power_led: MeshInstance3D = $RackRoot/SwitchUnit/PowerLed
@onready var _switch_port_led: MeshInstance3D = $RackRoot/SwitchUnit/PortLed
@onready var _pdu_led: MeshInstance3D = $RackRoot/PduUnit/PowerLed

@onready var _srv_pwr_start: Node3D = $RackRoot/ServerUnit/PowerPort
@onready var _pdu_out_1: Node3D = $RackRoot/PduUnit/Outlet1
@onready var _sw_pwr_start: Node3D = $RackRoot/SwitchUnit/PowerPort
@onready var _pdu_out_2: Node3D = $RackRoot/PduUnit/Outlet2
@onready var _srv_lan_port: Node3D = $RackRoot/ServerUnit/LanPort
@onready var _sw_lan_port: Node3D = $RackRoot/SwitchUnit/LanPort1
@onready var _cables_root: Node3D = $CablesRoot

@onready var _status_label: Label = %StatusLabel
@onready var _feedback_label: Label = %FeedbackLabel
@onready var _btn_mount: Button = %BtnMount
@onready var _btn_pdu_switch: Button = %BtnPduSwitch
@onready var _btn_srv_pwr_cable: Button = %BtnSrvPwrCable
@onready var _btn_srv_switch: Button = %BtnSrvSwitch
@onready var _btn_sw_pwr_cable: Button = %BtnSwPwrCable
@onready var _btn_lan_cable: Button = %BtnLanCable

var _rack := RackState.new("rack_01", 12)
var _power := PowerSimulation.new()
var _network: NetworkSimulation

var _cable_srv_pwr: CableVisual
var _cable_sw_pwr: CableVisual
var _cable_lan: CableVisual
var _server_mounted_pos: Vector3
var _server_unmounted_pos: Vector3


func _ready() -> void:
	_server_mounted_pos = _server_unit.position
	_server_unmounted_pos = _server_mounted_pos + Vector3(-1.35, -0.35, 0.2)

	_network = NetworkSimulation.new(_power)
	_power.register_pdu(PDU_ID, "PDU Rack A", 1200, 6, true)
	_power.register_device(SRV_ID, "Server 2U", 116, true)
	_power.register_device(SW_ID, "Switch 8-Port", 25, true)
	_network.register_port(SRV_ID, "nic_1", "ethernet")
	_network.register_port(SW_ID, "port_1", "ethernet")

	_rack.mount_device(SRV_ID, 2, 2, "Server 2U")
	_rack.mount_device(SW_ID, 6, 1, "Switch 8-Port")

	_cable_srv_pwr = CableVisual.create_cable(_srv_pwr_start.global_position, _pdu_out_1.global_position, Color(0.18, 0.18, 0.2), 0.018, 0.24)
	_cable_sw_pwr = CableVisual.create_cable(_sw_pwr_start.global_position, _pdu_out_2.global_position, Color(0.24, 0.24, 0.28), 0.016, 0.18)
	_cable_lan = CableVisual.create_cable(_srv_lan_port.global_position, _sw_lan_port.global_position, Color(0.16, 0.58, 0.96), 0.015, 0.22)
	_cables_root.add_child(_cable_srv_pwr)
	_cables_root.add_child(_cable_sw_pwr)
	_cables_root.add_child(_cable_lan)

	_btn_mount.pressed.connect(_on_toggle_mount)
	_btn_pdu_switch.pressed.connect(_on_toggle_pdu_switch)
	_btn_srv_pwr_cable.pressed.connect(_on_toggle_srv_pwr_cable)
	_btn_srv_switch.pressed.connect(_on_toggle_srv_switch)
	_btn_sw_pwr_cable.pressed.connect(_on_toggle_sw_pwr_cable)
	_btn_lan_cable.pressed.connect(_on_toggle_lan_cable)

	_sync_visuals()
	_show_feedback("Coba sambungkan kabel power Server & Switch, lalu kabel LAN.", false)


func _on_toggle_mount() -> void:
	var res: SimResult
	if _rack.is_mounted(SRV_ID):
		if _power.is_power_cable_connected(SRV_ID):
			_power.disconnect_power_cable(SRV_ID)
		if _network.is_endpoint_connected(SRV_NIC):
			_network.disconnect_endpoint(SRV_NIC)
		res = _rack.unmount_device(SRV_ID)
	else:
		res = _rack.mount_device(SRV_ID, 2, 2, "Server 2U")
	_sync_visuals()
	_show_feedback(res.message, not res.ok)


func _on_toggle_pdu_switch() -> void:
	var res: SimResult = _power.set_pdu_switch(PDU_ID, not _power.is_pdu_on(PDU_ID))
	_sync_visuals()
	_show_feedback(res.message, not res.ok)


func _on_toggle_srv_pwr_cable() -> void:
	if not _rack.is_mounted(SRV_ID):
		_show_feedback("Pasang Server 2U ke rack terlebih dahulu sebelum mencolok kabel power.", true)
		return
	var res: SimResult
	if _power.is_power_cable_connected(SRV_ID):
		res = _power.disconnect_power_cable(SRV_ID)
	else:
		res = _power.connect_power_cable(SRV_ID, PDU_ID, 1)
	_sync_visuals()
	_show_feedback(res.message, not res.ok)


func _on_toggle_srv_switch() -> void:
	var res: SimResult = _power.set_device_switch(SRV_ID, not _power.is_device_switch_on(SRV_ID))
	_sync_visuals()
	_show_feedback(res.message, not res.ok)


func _on_toggle_sw_pwr_cable() -> void:
	var res: SimResult
	if _power.is_power_cable_connected(SW_ID):
		res = _power.disconnect_power_cable(SW_ID)
	else:
		res = _power.connect_power_cable(SW_ID, PDU_ID, 2)
	_sync_visuals()
	_show_feedback(res.message, not res.ok)


func _on_toggle_lan_cable() -> void:
	if not _rack.is_mounted(SRV_ID):
		_show_feedback("Pasang Server 2U ke rack terlebih dahulu sebelum mencolok kabel LAN.", true)
		return
	var res: SimResult
	if _network.is_endpoint_connected(SRV_NIC):
		res = _network.disconnect_endpoint(SRV_NIC)
	else:
		res = _network.connect_cable(SRV_NIC, SW_PORT, "ethernet", true)
	_sync_visuals()
	_show_feedback(res.message, not res.ok)


func _sync_visuals() -> void:
	var mounted: bool = _rack.is_mounted(SRV_ID)
	var pdu_on: bool = _power.is_pdu_on(PDU_ID)
	var srv_pwr_cable: bool = _power.is_power_cable_connected(SRV_ID)
	var srv_sw_on: bool = _power.is_device_switch_on(SRV_ID)
	var srv_powered: bool = _power.is_device_powered(SRV_ID)
	var sw_pwr_cable: bool = _power.is_power_cable_connected(SW_ID)
	var sw_powered: bool = _power.is_device_powered(SW_ID)
	var lan_connected: bool = _network.is_endpoint_connected(SRV_NIC)
	var link_up: bool = _network.is_endpoint_link_up(SRV_NIC)

	_server_unit.position = _server_mounted_pos if mounted else _server_unmounted_pos
	_cable_srv_pwr.visible = mounted and srv_pwr_cable
	_cable_sw_pwr.visible = sw_pwr_cable
	_cable_lan.visible = mounted and lan_connected

	_set_led_color(_pdu_led, Color(0.2, 0.95, 0.35) if pdu_on else Color(0.45, 0.12, 0.12))
	_set_led_color(_server_power_led, Color(0.2, 0.95, 0.35) if srv_powered else Color(0.45, 0.12, 0.12))
	_set_led_color(_switch_power_led, Color(0.2, 0.95, 0.35) if sw_powered else Color(0.45, 0.12, 0.12))
	_set_led_color(_server_nic_led, Color(0.2, 0.9, 1.0) if link_up else Color(0.25, 0.25, 0.28))
	_set_led_color(_switch_port_led, Color(0.2, 0.9, 1.0) if link_up else Color(0.25, 0.25, 0.28))

	_btn_mount.text = "Lepas Server dari Rack" if mounted else "Pasang Server ke Rack"
	_btn_pdu_switch.text = "PDU: ON (Matikan)" if pdu_on else "PDU: OFF (Nyalakan)"
	_btn_srv_pwr_cable.text = "Kabel Power Server: Cabut" if srv_pwr_cable else "Kabel Power Server: Colok"
	_btn_srv_switch.text = "Saklar Server: ON" if srv_sw_on else "Saklar Server: OFF"
	_btn_sw_pwr_cable.text = "Kabel Power Switch: Cabut" if sw_pwr_cable else "Kabel Power Switch: Colok"
	_btn_lan_cable.text = "Kabel LAN: Cabut" if lan_connected else "Kabel LAN: Colok"

	var load_w: int = _power.get_pdu_load_watts(PDU_ID)
	var max_w: int = _power.get_pdu_max_watts(PDU_ID)
	_status_label.text = (
		"PDU: %s (%dW / %dW)\n" % ["ON" if pdu_on else "OFF", load_w, max_w]
		+ "Server: %s\n" % _power.get_power_status_reason(SRV_ID)
		+ "Switch: %s\n" % _power.get_power_status_reason(SW_ID)
		+ "LAN Link: %s" % _network.get_link_status_reason(SRV_NIC)
	)


func _set_led_color(led_mesh: MeshInstance3D, color: Color) -> void:
	var mat := led_mesh.get_surface_override_material(0)
	if mat is StandardMaterial3D:
		var std := mat as StandardMaterial3D
		std.albedo_color = color
		std.emission_enabled = true
		std.emission = color
		std.emission_energy_multiplier = 1.4


func _show_feedback(msg: String, is_error: bool) -> void:
	_feedback_label.text = msg
	_feedback_label.modulate = Color(1.0, 0.45, 0.42) if is_error else Color(0.55, 0.95, 0.62)
