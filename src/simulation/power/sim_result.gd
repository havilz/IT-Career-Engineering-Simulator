class_name SimResult
extends RefCounted

## Explicit result returned by rack, power, and network simulation commands.

const ERR_NONE: StringName = &""
const ERR_UNKNOWN_ENTITY: StringName = &"UNKNOWN_ENTITY"
const ERR_OUT_OF_RANGE: StringName = &"OUT_OF_RANGE"
const ERR_UNIT_OCCUPIED: StringName = &"UNIT_OCCUPIED"
const ERR_ALREADY_MOUNTED: StringName = &"ALREADY_MOUNTED"
const ERR_NOT_MOUNTED: StringName = &"NOT_MOUNTED"
const ERR_OUTLET_OCCUPIED: StringName = &"OUTLET_OCCUPIED"
const ERR_ALREADY_CONNECTED: StringName = &"ALREADY_CONNECTED"
const ERR_NOT_CONNECTED: StringName = &"NOT_CONNECTED"
const ERR_OVERLOAD: StringName = &"OVERLOAD"
const ERR_PORT_TYPE_MISMATCH: StringName = &"PORT_TYPE_MISMATCH"
const ERR_PORT_OCCUPIED: StringName = &"PORT_OCCUPIED"
const ERR_SELF_LINK: StringName = &"SELF_LINK"
const ERR_DAMAGED_CABLE: StringName = &"DAMAGED_CABLE"

var ok: bool = false
var error_code: StringName = ERR_NONE
var message: String = ""


static func success(msg: String = "") -> SimResult:
	var res := SimResult.new()
	res.ok = true
	res.error_code = ERR_NONE
	res.message = msg
	return res


static func failure(code: StringName, msg: String) -> SimResult:
	var res := SimResult.new()
	res.ok = false
	res.error_code = code
	res.message = msg
	return res
