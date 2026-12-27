class_name HardwareResult
extends RefCounted

## Explicit validation/command result returned by the Hardware Simulation Core.

const ERR_NONE: StringName = &""
const ERR_UNKNOWN_COMPONENT: StringName = &"UNKNOWN_COMPONENT"
const ERR_MISSING_CHASSIS: StringName = &"MISSING_CHASSIS"
const ERR_MISSING_MOTHERBOARD: StringName = &"MISSING_MOTHERBOARD"
const ERR_MISSING_CPU: StringName = &"MISSING_CPU"
const ERR_MISSING_COOLER: StringName = &"MISSING_COOLER"
const ERR_MISSING_THERMAL_PASTE: StringName = &"MISSING_THERMAL_PASTE"
const ERR_MISSING_RAM: StringName = &"MISSING_RAM"
const ERR_MISSING_STORAGE: StringName = &"MISSING_STORAGE"
const ERR_MISSING_PSU: StringName = &"MISSING_PSU"
const ERR_SLOT_OCCUPIED: StringName = &"SLOT_OCCUPIED"
const ERR_SLOTS_FULL: StringName = &"SLOTS_FULL"
const ERR_INCOMPATIBLE_FORM_FACTOR: StringName = &"INCOMPATIBLE_FORM_FACTOR"
const ERR_INCOMPATIBLE_SOCKET: StringName = &"INCOMPATIBLE_SOCKET"
const ERR_INCOMPATIBLE_RAM_TYPE: StringName = &"INCOMPATIBLE_RAM_TYPE"
const ERR_INCOMPATIBLE_STORAGE_IFACE: StringName = &"INCOMPATIBLE_STORAGE_IFACE"
const ERR_INSUFFICIENT_PSU: StringName = &"INSUFFICIENT_PSU"
const ERR_INVALID_CATEGORY: StringName = &"INVALID_CATEGORY"
const ERR_OUT_OF_STOCK: StringName = &"OUT_OF_STOCK"
const ERR_NOT_INSTALLED: StringName = &"NOT_INSTALLED"
const ERR_DEPENDENCY_INSTALLED: StringName = &"DEPENDENCY_INSTALLED"
const ERR_ALREADY_APPLIED: StringName = &"ALREADY_APPLIED"

var ok: bool = false
var error_code: StringName = ERR_NONE
var message: String = ""
var details: Array[String] = []


static func success(msg: String = "", extra_details: Array[String] = []) -> HardwareResult:
	var result := HardwareResult.new()
	result.ok = true
	result.error_code = ERR_NONE
	result.message = msg
	result.details = extra_details.duplicate()
	return result


static func failure(code: StringName, msg: String, extra_details: Array[String] = []) -> HardwareResult:
	var result := HardwareResult.new()
	result.ok = false
	result.error_code = code
	result.message = msg
	result.details = extra_details.duplicate()
	return result
