class_name NetworkSwitchController
extends Node3D

## Runtime state controller for the Cisco Catalyst C1000-8T-2G-L visual asset.

enum Power { OFF, BOOTING, ON, FAULT }
enum Port { EMPTY, LINK, ACTIVITY, NO_LINK, DISABLED, BLOCKED }

@export var initial_power: Power = Power.BOOTING
@export var boot_duration: float = 4.0
@export var display_name: String = "Cisco Catalyst C1000-8T-2G-L"

const GREEN := Color(0.08, 1.0, 0.25)
const AMBER := Color(1.0, 0.48, 0.04)
const LED_OFF := Color(0.025, 0.03, 0.035)

@onready var _model: Node3D = $CiscoCatalystC1000

var _power_state: Power = Power.OFF
var _boot_elapsed: float = 0.0
var _blink_elapsed: float = 0.0
var _ports: Dictionary = {}
var _led_nodes: Dictionary = {}
var _led_materials: Dictionary = {}


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("carryable")
	var interaction_body := get_node_or_null("InteractionBody") as CollisionObject3D
	if interaction_body != null:
		interaction_body.set_meta("interactable_owner", self)
	_cache_led_nodes()
	set_power(initial_power)


func _process(delta: float) -> void:
	_blink_elapsed += delta
	if _power_state == Power.BOOTING:
		_boot_elapsed += delta
		if _boot_elapsed >= maxf(boot_duration, 0.0):
			_power_state = Power.ON
	_refresh_leds()


func set_power(state: Power) -> void:
	_power_state = state
	_boot_elapsed = 0.0
	_refresh_leds()


func get_power() -> Power:
	return _power_state


func set_port(port_number: int, state: Port, use_sfp: bool = false) -> void:
	if port_number < 1 or port_number > 10:
		push_warning("Nomor port switch harus berada pada rentang 1–10.")
		return
	_ports[port_number] = {"state": state, "use_sfp": use_sfp and port_number >= 9}
	_refresh_leds()


func get_socket(port_number: int, use_sfp: bool = false) -> Node3D:
	if port_number < 1 or port_number > 10:
		return null
	var socket_name := "Port_%d_Socket" % port_number
	if use_sfp and port_number >= 9:
		socket_name = "Port_%d_SFP_Socket" % port_number
	return _model.find_child(socket_name, true, false) as Node3D


func _cache_led_nodes() -> void:
	_cache_led("SYST_LED")
	for port_number: int in range(1, 11):
		_cache_led("Port_%d_Link_LED" % port_number)
	for port_number: int in range(9, 11):
		_cache_led("Port_%d_SFP_LED" % port_number)


func _cache_led(node_name: String) -> void:
	var led := _model.find_child(node_name, true, false) as MeshInstance3D
	if led != null:
		_led_nodes[node_name] = led


func _refresh_leds() -> void:
	var blinking := fposmod(_blink_elapsed, 0.8) < 0.4
	match _power_state:
		Power.OFF:
			_set_led("SYST_LED", false, GREEN)
		Power.BOOTING:
			_set_led("SYST_LED", blinking, GREEN)
		Power.ON:
			_set_led("SYST_LED", true, GREEN)
		Power.FAULT:
			_set_led("SYST_LED", true, AMBER)

	for port_number: int in range(1, 11):
		var state: Port = Port.EMPTY
		var use_sfp := false
		if _ports.has(port_number):
			var port_data: Dictionary = _ports[port_number]
			state = port_data.get("state", Port.EMPTY) as Port
			use_sfp = bool(port_data.get("use_sfp", false))

		var active := _power_state == Power.ON and (state == Port.LINK or state == Port.ACTIVITY)
		var lit := active and (state == Port.LINK or blinking)
		_set_led("Port_%d_Link_LED" % port_number, lit and not use_sfp, GREEN)
		if port_number >= 9:
			_set_led("Port_%d_SFP_LED" % port_number, lit and use_sfp, GREEN)


func _set_led(node_name: String, enabled: bool, color: Color) -> void:
	if not _led_nodes.has(node_name):
		return
	var led: MeshInstance3D = _led_nodes[node_name]
	var key := led.get_instance_id()
	if not _led_materials.has(key):
		var source: Material = led.material_override
		if source == null and led.mesh != null and led.mesh.get_surface_count() > 0:
			source = led.mesh.surface_get_material(0)
		var material := source.duplicate() as StandardMaterial3D if source is StandardMaterial3D else StandardMaterial3D.new()
		material.metallic = 0.0
		material.roughness = 0.35
		material.emission_enabled = true
		material.emission_energy_multiplier = 1.6
		led.material_override = material
		_led_materials[key] = material
	var material: StandardMaterial3D = _led_materials[key]
	material.albedo_color = color if enabled else LED_OFF
	material.emission = color if enabled else Color.BLACK
