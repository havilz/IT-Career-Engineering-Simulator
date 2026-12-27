class_name PduController
extends Node3D
## Pasang di node root instance GLB PDU (Godot 4).

enum Power { OFF, BOOTING, ON }
enum Net { OK, NO_IP, DHCP, FAULT }
enum Link { NONE, LINK_10, LINK_100, ACTIVITY }

const WARNING_AMPS := 12.0  # ambang untuk game
const OVERLOAD_AMPS := 16.0
const BOOT_SECONDS := 4.0
const OFF := Color("1d2124")
const GREEN := Color("35e06b")
const ORANGE := Color("ff8a1e")
const YELLOW := Color("ffd21e")
const RED := Color("ff2b24")
const DIGITS := ["abcdef", "bc", "abged", "abgcd", "fgbc", "afgcd", "afgecd", "abc", "abcdefg", "abfgcd"]

@export var display_name: String = "APC AP7921B Rack PDU"

signal state_changed

var power: Power = Power.OFF
var net: Net = Net.OK
var link: Link = Link.NONE
var amps := 0.0
var outlets: Array[bool] = [true, true, true, true, true, true, true, true]
var _mats := {}
var _clock := 0.0
var _boot_clock := 0.0


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("carryable")
	var interaction_body := get_node_or_null("InteractionBody") as CollisionObject3D
	if interaction_body != null:
		interaction_body.set_meta("interactable_owner", self)
	for n in range(1, 9):
		_own_material("Outlet_%d_LED" % n)
	for led_name in ["LED_Network_Status", "LED_Link", "LED_Load", "LCD_Glass"]:
		_own_material(led_name)
	_refresh()


func _find(node_name: String) -> Node3D:
	return find_child(node_name, true, false) as Node3D


func _own_material(node_name: String) -> void:
	var mesh := _find(node_name) as MeshInstance3D
	if mesh == null:
		push_warning("Node tidak ditemukan: " + node_name)
		return
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	mesh.set_surface_override_material(0, mat)
	_mats[node_name] = mat


func set_power(value: Power) -> void:
	power = value
	_boot_clock = 0.0
	_changed()


func set_outlet(number: int, enabled: bool) -> void:
	if number < 1 or number > 8:
		push_error("Outlet tidak ada: %d" % number)
		return
	outlets[number - 1] = enabled
	_changed()


func set_current(value: float) -> void:
	amps = clampf(value, 0.0, 99.9)
	_changed()


func set_network(value: Net) -> void:
	net = value
	_changed()


func set_link(value: Link) -> void:
	link = value
	_changed()


## true jika perangkat yang tercolok di outlet ini mendapat listrik.
func is_outlet_live(number: int) -> bool:
	return power != Power.OFF and outlets[number - 1]


## Titik pasang kabel: "Outlet_1_Socket", "Inlet_Socket", "Ethernet_Socket", "Serial_Socket".
func get_socket(socket_name: String) -> Node3D:
	return _find(socket_name)


func _changed() -> void:
	_refresh()
	state_changed.emit()


func _process(delta: float) -> void:
	_clock += delta
	if power == Power.BOOTING:
		_boot_clock += delta
		if _boot_clock >= BOOT_SECONDS:
			set_power(Power.ON)
	_refresh()


func _blink(hz: float) -> bool:
	return int(_clock * hz * 2.0) % 2 == 0


func _refresh() -> void:
	var on := power == Power.ON
	for n in range(1, 9):
		_paint("Outlet_%d_LED" % n, GREEN if is_outlet_live(n) else OFF)

	var net_color := OFF
	var link_color := OFF
	var load_color := OFF
	if power == Power.BOOTING:
		net_color = GREEN if _blink(4.0) else ORANGE
	elif on:
		match net:
			Net.OK: net_color = GREEN
			Net.FAULT: net_color = ORANGE
			Net.NO_IP: net_color = GREEN if _blink(1.0) else OFF
			Net.DHCP: net_color = GREEN if _blink(0.5) else ORANGE
		match link:
			Link.LINK_10: link_color = GREEN
			Link.LINK_100: link_color = ORANGE
			Link.ACTIVITY: link_color = ORANGE if _blink(6.0) else OFF
		if amps >= OVERLOAD_AMPS:
			load_color = RED if _blink(2.0) else OFF
		elif amps >= WARNING_AMPS:
			load_color = YELLOW
		else:
			load_color = GREEN
	_paint("LED_Network_Status", net_color)
	_paint("LED_Link", link_color)
	_paint("LED_Load", load_color)
	_refresh_lcd(on)


func _refresh_lcd(on: bool) -> void:
	var tenths := roundi(amps * 10.0)
	var chars := [tenths / 100 if tenths >= 100 else -1, (tenths / 10) % 10, tenths % 10]
	for i in 3:
		for seg in "abcdefg":
			var mesh := _find("LCD_D%d_%s" % [i, seg])
			if mesh:
				mesh.visible = on and chars[i] >= 0 and DIGITS[chars[i]].contains(seg)
	var dot := _find("LCD_DP")
	if dot:
		dot.visible = on
	var glass: StandardMaterial3D = _mats.get("LCD_Glass")
	if glass:
		glass.albedo_color = Color("8fd8b8") if on else Color("202a27")
		glass.emission = Color("2b6650") if on else Color.BLACK


func _paint(node_name: String, color: Color) -> void:
	var mat: StandardMaterial3D = _mats.get(node_name)
	if mat == null:
		return
	mat.albedo_color = color
	mat.emission = color
	mat.emission_energy_multiplier = 0.0 if color == OFF else 0.8
