class_name Phase1PrototypeScene
extends Node3D

## Coordinates the Phase 1 prototype scene by wiring PlayerController,
## CarryState (validated rules), visual adapters, and TouchControlsHud.

@onready var _player: PlayerController = $Player
@onready var _hud: TouchControlsHud = $TouchControlsHud
@onready var _items_root: Node3D = $Interactables
@onready var _slots_root: Node3D = $Slots

var _carry_state := CarryState.new()
var _item_nodes: Dictionary = {}
var _slot_nodes: Dictionary = {}
var _dropped_positions: Dictionary = {}


func _ready() -> void:
	_register_slots()
	_register_items()

	_carry_state.state_changed.connect(_sync_visuals)
	_player.focused_target_changed.connect(_on_focused_target_changed)
	_player.interact_requested.connect(_on_interact_requested)
	_player.drop_requested.connect(_on_drop_requested)
	_player.camera_mode_changed.connect(_on_camera_mode_changed)

	_hud.move_input_changed.connect(_player.set_move_input)
	_hud.look_delta_emitted.connect(func(d: Vector2) -> void: _player.add_look_delta(d))
	_hud.look_input_changed.connect(_player.set_look_input)
	_hud.interact_pressed.connect(_player.request_interact)
	_hud.drop_pressed.connect(_player.request_drop)
	_hud.jump_pressed.connect(_player.request_jump)
	_hud.camera_toggle_pressed.connect(_player.toggle_camera_mode)

	_on_camera_mode_changed(_player.get_camera_mode())
	_sync_visuals()
	_update_prompt(_player.get_focused_target())


func _register_slots() -> void:
	for child in _slots_root.get_children():
		if child is PlacementSlot:
			var slot := child as PlacementSlot
			_slot_nodes[slot.slot_id] = slot
			_carry_state.register_slot(slot.slot_id, slot.display_name, slot.accepted_category)


func _register_items() -> void:
	for child in _items_root.get_children():
		if child is InteractableItem:
			var item := child as InteractableItem
			_item_nodes[item.item_id] = item
			var initial_slot: String = str(item.get_meta("initial_slot_id", ""))
			_carry_state.register_item(item.item_id, item.display_name, item.category, initial_slot)


func _on_focused_target_changed(target: Node) -> void:
	_update_prompt(target)


func _on_interact_requested(target: Node) -> void:
	if target == null:
		_hud.show_feedback("Arahkan kamera ke barang atau slot terlebih dahulu.", true, 1.8)
		return

	var res: InteractionResult
	if target is InteractableItem:
		var item := target as InteractableItem
		res = _carry_state.try_pick_up(item.item_id)
	elif target is PlacementSlot:
		var slot := target as PlacementSlot
		res = _carry_state.try_place_in_slot(slot.slot_id)
	else:
		return

	_hud.show_feedback(res.message, not res.ok)
	_update_prompt(_player.get_focused_target())


func _on_drop_requested() -> void:
	var held_id: String = _carry_state.get_held_item_id()
	var drop_pos: Vector3 = _player.get_drop_world_position()
	var res: InteractionResult = _carry_state.try_drop()
	if res.ok and held_id != "":
		_dropped_positions[held_id] = drop_pos
		_sync_visuals()
	_hud.show_feedback(res.message, not res.ok)
	_update_prompt(_player.get_focused_target())


func _on_camera_mode_changed(mode: PlayerController.CameraMode) -> void:
	var label: String = "FPS" if mode == PlayerController.CameraMode.FPS else "TPS"
	_hud.set_camera_mode_label(label)


func _sync_visuals() -> void:
	var held_id: String = _carry_state.get_held_item_id()
	if held_id == "":
		_hud.set_held_text("Tangan: kosong")
	else:
		_hud.set_held_text("Tangan: %s" % _carry_state.get_item_display_name(held_id))

	for slot_id in _slot_nodes.keys():
		var slot: PlacementSlot = _slot_nodes[slot_id]
		slot.set_occupied_visual(_carry_state.get_slot_item_id(str(slot_id)) != "")

	for item_id in _item_nodes.keys():
		var item: InteractableItem = _item_nodes[item_id]
		var id_str: String = str(item_id)
		if id_str == held_id:
			_reparent_keep_local(item, _player.get_hold_anchor(), Vector3.ZERO)
			item.set_interactable_enabled(false)
		else:
			var slot_id: String = _carry_state.get_item_slot_id(id_str)
			if slot_id != "" and _slot_nodes.has(slot_id):
				var slot: PlacementSlot = _slot_nodes[slot_id]
				_reparent_keep_local(item, _items_root, Vector3.ZERO)
				item.global_position = slot.get_place_global_position()
			elif _dropped_positions.has(id_str):
				_reparent_keep_local(item, _items_root, Vector3.ZERO)
				item.global_position = _dropped_positions[id_str]
			else:
				_reparent_keep_local(item, _items_root, Vector3.ZERO)
				item.global_position = item.home_position
			item.set_interactable_enabled(true)


func _reparent_keep_local(node: Node3D, new_parent: Node, local_pos: Vector3) -> void:
	if node.get_parent() != new_parent:
		node.get_parent().remove_child(node)
		new_parent.add_child(node)
	node.position = local_pos
	node.rotation = Vector3.ZERO


func _update_prompt(target: Node) -> void:
	if target is InteractableItem:
		var item := target as InteractableItem
		_hud.set_prompt_text("%s — Ambil (E)" % item.display_name)
	elif target is PlacementSlot:
		var slot := target as PlacementSlot
		_hud.set_prompt_text("%s [%s] — Pasang (E)" % [slot.display_name, slot.accepted_category])
	else:
		_hud.set_prompt_text("Arahkan ke barang atau slot...")
