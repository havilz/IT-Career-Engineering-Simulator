class_name HardwareCatalog
extends RefCounted

## Data-driven catalog of hardware component definitions loaded from JSON.
## Pure simulation/domain module: no scene or UI node dependencies.

const DEFAULT_CATALOG_PATH: String = "res://data/hardware/components.json"

var _schema_version: int = 0
var _components_by_id: Dictionary = {}
var _ordered_ids: Array[String] = []
var _last_error: String = ""


func load_from_file(path: String = DEFAULT_CATALOG_PATH) -> bool:
	_last_error = ""
	if not FileAccess.file_exists(path):
		_last_error = "File katalog tidak ditemukan: %s" % path
		return false

	var raw_text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		_last_error = "Format JSON katalog tidak valid: %s" % path
		return false

	return load_from_dict(parsed as Dictionary)


func load_from_dict(data: Dictionary) -> bool:
	_last_error = ""
	_components_by_id.clear()
	_ordered_ids.clear()

	if not data.has("components") or not (data["components"] is Array):
		_last_error = "Field 'components' tidak ada atau bukan array."
		return false

	_schema_version = int(data.get("schema_version", 1))
	var entries: Array = data["components"]
	for entry in entries:
		if not (entry is Dictionary):
			_last_error = "Ada entri komponen yang bukan dictionary."
			return false
		var comp: Dictionary = (entry as Dictionary).duplicate(true)
		var comp_id: String = str(comp.get("id", "")).strip_edges()
		if comp_id == "":
			_last_error = "Ada komponen tanpa stable ID."
			return false
		if _components_by_id.has(comp_id):
			_last_error = "Duplicate component ID: %s" % comp_id
			return false
		if str(comp.get("category", "")).strip_edges() == "":
			_last_error = "Komponen %s tidak memiliki kategori." % comp_id
			return false
		_components_by_id[comp_id] = comp
		_ordered_ids.append(comp_id)

	return true


func get_last_error() -> String:
	return _last_error


func get_schema_version() -> int:
	return _schema_version


func has_component(component_id: String) -> bool:
	return _components_by_id.has(component_id)


func get_component(component_id: String) -> Dictionary:
	if not _components_by_id.has(component_id):
		return {}
	return (_components_by_id[component_id] as Dictionary).duplicate(true)


func get_all_ids() -> Array[String]:
	return _ordered_ids.duplicate()


func get_ids_by_category(category: String) -> Array[String]:
	var result: Array[String] = []
	for comp_id in _ordered_ids:
		var comp: Dictionary = _components_by_id[comp_id]
		if str(comp.get("category", "")) == category:
			result.append(comp_id)
	return result


func get_component_name(component_id: String) -> String:
	if not _components_by_id.has(component_id):
		return component_id
	return str((_components_by_id[component_id] as Dictionary).get("name", component_id))
