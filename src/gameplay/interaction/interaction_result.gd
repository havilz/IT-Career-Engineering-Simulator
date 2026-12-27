class_name InteractionResult
extends RefCounted

## Explicit result object returned by gameplay interaction commands.

const ERR_NONE: StringName = &""
const ERR_UNKNOWN_ITEM: StringName = &"UNKNOWN_ITEM"
const ERR_UNKNOWN_SLOT: StringName = &"UNKNOWN_SLOT"
const ERR_HANDS_FULL: StringName = &"HANDS_FULL"
const ERR_NOTHING_HELD: StringName = &"NOTHING_HELD"
const ERR_SLOT_OCCUPIED: StringName = &"SLOT_OCCUPIED"
const ERR_INVALID_SLOT_CATEGORY: StringName = &"INVALID_SLOT_CATEGORY"
const ERR_ALREADY_HELD: StringName = &"ALREADY_HELD"

var ok: bool = false
var error_code: StringName = ERR_NONE
var message: String = ""


static func success(msg: String = "") -> InteractionResult:
	var result := InteractionResult.new()
	result.ok = true
	result.error_code = ERR_NONE
	result.message = msg
	return result


static func failure(code: StringName, msg: String) -> InteractionResult:
	var result := InteractionResult.new()
	result.ok = false
	result.error_code = code
	result.message = msg
	return result
