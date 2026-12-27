class_name NetworkSwitch24Controller
extends Node3D
## Pasang di node root instance GLB switch 24 port (Godot 4).

enum Power { OFF, BOOTING, ON, FAULT }
enum Port { EMPTY, NO_LINK, LINK, ACTIVITY, DISABLED, BLOCKED }

const PORT_COUNT := 28  # 1-24 RJ45, 25-28 SFP
const BOOT_SECONDS := 4.0  # durasi untuk game, bukan durasi perangkat asli
const COLOR_OFF := Color("252a2d")
const COLOR_GREEN := Color("3cda78")
const COLOR_AMBER := Color("f1a53c")

@export var display_name: String = "Cisco Catalyst C1000-24T-4G-L"

signal power_changed(state: Power)
signal port_changed(number: int, state: Port)

var power: Power = Power.OFF
var ports := {}
var _leds := {}
var _clock := 0.0
var _boot_clock := 0.0


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("carryable")
	var interaction_body := get_node_or_null("InteractionBody") as CollisionObject3D
	if interaction_body != null:
		interaction_body.set_meta("interactable_owner", self)
	_register("SYST_LED")
	for n in range(1, PORT_COUNT + 1):
		ports[n] = Port.EMPTY
		_register("Port_%d_Link_LED" % n)
	_refresh()


func _register(led_name: String) -> void:
	var mesh := find_child(led_name, true, false) as MeshInstance3D
	if mesh == null:
		push_warning("LED tidak ditemukan: " + led_name)
		return
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	mesh.set_surface_override_material(0, mat)
	_leds[led_name] = mat


func set_power(state: Power) -> void:
	power = state
	_boot_clock = 0.0
	_refresh()
	power_changed.emit(state)


func set_port(number: int, state: Port) -> void:
	if not ports.has(number):
		push_error("Port tidak ada: %d" % number)
		return
	ports[number] = state
	_refresh()
	port_changed.emit(number, state)


## Titik pasang kabel: "Port_1_Socket" .. "Port_28_Socket", "Power_Socket", "Console_Socket", "USB_Socket".
func get_socket(socket_name: String) -> Node3D:
	return find_child(socket_name, true, false) as Node3D


func _process(delta: float) -> void:
	_clock += delta
	if power == Power.BOOTING:
		_boot_clock += delta
		if _boot_clock >= BOOT_SECONDS:
			set_power(Power.ON)
	_refresh()


func _refresh() -> void:
	var syst := COLOR_OFF
	if power == Power.ON:
		syst = COLOR_GREEN
	elif power == Power.FAULT:
		syst = COLOR_AMBER
	elif power == Power.BOOTING and int(_clock * 2.0) % 2 == 0:
		syst = COLOR_GREEN
	_paint("SYST_LED", syst)

	for n in ports:
		var state: Port = ports[n]
		var blink := sin(_clock * 23.0 + n * 1.7) + sin(_clock * 9.0 + n * 4.1) > -0.2
		var lit := power == Power.ON and (state == Port.LINK or (state == Port.ACTIVITY and blink))
		_paint("Port_%d_Link_LED" % n, COLOR_GREEN if lit else COLOR_OFF)


func _paint(led_name: String, color: Color) -> void:
	var mat: StandardMaterial3D = _leds.get(led_name)
	if mat == null:
		return
	mat.albedo_color = color
	mat.emission = color
	mat.emission_energy_multiplier = 0.0 if color == COLOR_OFF else 0.8
