extends CanvasLayer

@onready var _reticle: ColorRect = $Reticle
@onready var _target_label: Label = $TargetLabel

var _is_first_person: bool = true
var _focused_target: Node = null


func _ready() -> void:
	var player := get_node_or_null("../Player") as PlayerController
	if player == null:
		push_warning("TargetReticle tidak menemukan PlayerController di ../Player.")
		return
	player.focused_target_changed.connect(_on_focused_target_changed)
	player.camera_mode_changed.connect(_on_camera_mode_changed)
	_focused_target = player.get_focused_target()
	_on_camera_mode_changed(player.get_camera_mode())


func _on_focused_target_changed(target: Node) -> void:
	_focused_target = target
	_refresh_target_display()


func _on_camera_mode_changed(mode: PlayerController.CameraMode) -> void:
	_is_first_person = mode == PlayerController.CameraMode.FPS
	_reticle.visible = _is_first_person
	if _is_first_person:
		_target_label.anchor_top = 0.5
		_target_label.anchor_bottom = 0.5
		_target_label.offset_top = 14.0
		_target_label.offset_bottom = 46.0
	else:
		_target_label.anchor_top = 0.0
		_target_label.anchor_bottom = 0.0
		_target_label.offset_top = 72.0
		_target_label.offset_bottom = 104.0
	_refresh_target_display()


func _refresh_target_display() -> void:
	if _focused_target == null:
		_reticle.color = Color(1.0, 1.0, 1.0, 0.9)
		_target_label.text = ""
		_target_label.visible = false
		return

	_reticle.color = Color(0.35, 1.0, 0.5, 1.0)
	var target_name := _get_target_display_name(_focused_target)
	_target_label.text = target_name if _is_first_person else "Target: %s" % target_name
	_target_label.visible = true


func _get_target_display_name(target: Node) -> String:
	for property: Dictionary in target.get_property_list():
		if str(property.get("name", "")) == "display_name":
			var value: Variant = target.get("display_name")
			if value is String and not (value as String).is_empty():
				return value
	return target.name
