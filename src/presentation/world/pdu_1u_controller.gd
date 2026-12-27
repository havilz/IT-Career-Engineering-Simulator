class_name Pdu1uController
extends Node3D

## GDScript controller for the imported PDU_Rack_1U_8xC13.glb asset.
## Mirrors the state controls from Three.js src/pdu-controls.js so Simulation Core
## can drive power LEDs, warning/fault indicators, and the 3-digit 7-segment LCD.

const DIGIT_SEGMENTS: Dictionary = {
	"0": "abcdef",
	"1": "bc",
	"2": "abged",
	"3": "abgcd",
	"4": "fgbc",
	"5": "afgcd",
	"6": "afgecd",
	"7": "abc",
	"8": "abcdefg",
	"9": "abfgcd",
}

@export var initial_powered: bool = true
@export var initial_voltage: int = 228

var _powered: bool = false
var _voltage: int = 228
var _warning_on: bool = false
var _fault_on: bool = false


func _ready() -> void:
	set_voltage(initial_voltage)
	set_power(initial_powered)
	set_indicators(_warning_on, _fault_on)


func set_power(powered: bool) -> void:
	_powered = powered

	var lamp := _find_mesh("Power status indicator lamp")
	if lamp != null:
		_apply_mat_color(
			lamp,
			Color("#38ce70") if _powered else Color("#e52b28"),
			Color("#0b5124") if _powered else Color("#4a0907"),
			2.4 if _powered else 0.7
		)

	var power_led := _find_mesh("PDU_LED_power")
	if power_led != null:
		_apply_mat_color(
			power_led,
			Color("#38ce70") if _powered else Color("#e52b28"),
			Color("#0b5124") if _powered else Color("#4a0907"),
			2.4
		)

	var shutter := _find_mesh("LCD_PowerOff_Shutter")
	if shutter != null:
		shutter.visible = not _powered

	_refresh_digits()


func set_voltage(value: int) -> int:
	_voltage = clampi(value, 0, 999)
	_refresh_digits()
	return _voltage


func set_indicators(warning: bool, fault: bool) -> void:
	_warning_on = warning
	_fault_on = fault

	var warn_led := _find_mesh("PDU_LED_warning")
	if warn_led != null:
		_apply_mat_color(
			warn_led,
			Color("#ffbd42") if _warning_on else Color("#33383c"),
			Color("#613400") if _warning_on else Color("#080a0c"),
			2.4 if _warning_on else 0.12
		)

	var fault_led := _find_mesh("PDU_LED_fault")
	if fault_led != null:
		_apply_mat_color(
			fault_led,
			Color("#e52b28") if _fault_on else Color("#33383c"),
			Color("#4a0907") if _fault_on else Color("#080a0c"),
			2.4 if _fault_on else 0.12
		)


func is_powered() -> bool:
	return _powered


func get_voltage() -> int:
	return _voltage


func is_warning_on() -> bool:
	return _warning_on


func is_fault_on() -> bool:
	return _fault_on


func _refresh_digits() -> void:
	var digits_str: String = "%03d" % _voltage
	for idx in range(3):
		var digit_char: String = digits_str.substr(idx, 1)
		var active_segments: String = str(DIGIT_SEGMENTS.get(digit_char, ""))
		for seg in ["a", "b", "c", "d", "e", "f", "g"]:
			var mesh_node := _find_mesh("LCD_Digit_%d_Segment_%s" % [idx, seg])
			if mesh_node == null:
				continue
			var is_on: bool = active_segments.contains(seg)
			var lit: bool = _powered and is_on
			_apply_mat_color(
				mesh_node,
				Color("#a8e5ff") if is_on else Color("#26333a"),
				Color("#57cfff") if lit else Color("#10171b"),
				2.0 if lit else 0.25
			)


func _find_mesh(node_name: String) -> MeshInstance3D:
	var found: Node = find_child(node_name, true, false)
	if found is MeshInstance3D:
		return found as MeshInstance3D
	return null


func _apply_mat_color(mi: MeshInstance3D, albedo: Color, emission: Color, emission_energy: float) -> void:
	var mat: Material = mi.get_active_material(0)
	var std: StandardMaterial3D
	if mat is StandardMaterial3D:
		std = (mat as StandardMaterial3D).duplicate()
	else:
		std = StandardMaterial3D.new()
	std.albedo_color = albedo
	std.emission_enabled = true
	std.emission = emission
	std.emission_energy_multiplier = emission_energy
	std.roughness = 0.4
	mi.set_surface_override_material(0, std)
