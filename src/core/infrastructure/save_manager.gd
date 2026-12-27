class_name SaveManager
extends RefCounted

## Versioned JSON persistence manager with validation and safe error recovery.

const CURRENT_SCHEMA_VERSION: int = 1
const DEFAULT_SAVE_PATH: String = "user://save_slot_01.json"


func save_dict(payload: Dictionary, path: String = DEFAULT_SAVE_PATH) -> SimResult:
	var wrapper: Dictionary = {
		"schema_version": CURRENT_SCHEMA_VERSION,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"data": payload.duplicate(true),
	}
	var json_text: String = JSON.stringify(wrapper, "\t")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return SimResult.failure(SimResult.ERR_UNKNOWN_ENTITY, "Gagal membuka file save untuk ditulis: %s" % path)
	file.store_string(json_text)
	file.close()
	return SimResult.success("Game berhasil disimpan ke %s." % path)


func load_dict(path: String = DEFAULT_SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {
			"ok": false,
			"error_code": "FILE_NOT_FOUND",
			"message": "File save belum ada.",
			"data": {},
		}

	var raw_text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		return {
			"ok": false,
			"error_code": "CORRUPTED_SAVE",
			"message": "File save rusak atau bukan JSON valid.",
			"data": {},
		}

	var wrapper: Dictionary = parsed as Dictionary
	if not wrapper.has("schema_version") or not wrapper.has("data") or not (wrapper["data"] is Dictionary):
		return {
			"ok": false,
			"error_code": "INVALID_SCHEMA",
			"message": "Struktur save tidak valid.",
			"data": {},
		}

	var version: int = int(wrapper["schema_version"])
	if version != CURRENT_SCHEMA_VERSION:
		return {
			"ok": false,
			"error_code": "UNSUPPORTED_VERSION",
			"message": "Versi save (%d) tidak didukung (versi saat ini: %d)." % [version, CURRENT_SCHEMA_VERSION],
			"data": {},
		}

	return {
		"ok": true,
		"error_code": "",
		"message": "Save berhasil dimuat.",
		"data": (wrapper["data"] as Dictionary).duplicate(true),
	}


func delete_save(path: String = DEFAULT_SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var err: Error = DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return err == OK
