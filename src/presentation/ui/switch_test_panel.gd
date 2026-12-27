extends CanvasLayer

@onready var _switch: NetworkSwitchController = get_node_or_null("../Switch") as NetworkSwitchController

var _power_label: Label
var _port_1_button: Button
var _port_1_index: int = 0
var _port_9_sfp: bool = false

const PORT_1_STATES: Array[NetworkSwitchController.Port] = [
	NetworkSwitchController.Port.EMPTY,
	NetworkSwitchController.Port.LINK,
	NetworkSwitchController.Port.ACTIVITY,
	NetworkSwitchController.Port.NO_LINK,
	NetworkSwitchController.Port.DISABLED,
	NetworkSwitchController.Port.BLOCKED,
]
const PORT_LABELS := ["Kosong", "Link", "Activity", "No link", "Disabled", "Blocked"]


func _ready() -> void:
	if _switch == null:
		push_warning("SwitchTestPanel tidak menemukan ../Switch.")
		return
	_build_panel()
	_switch.set_port(1, PORT_1_STATES[_port_1_index])
	_switch.set_port(9, NetworkSwitchController.Port.EMPTY)
	_refresh_power_label()


func _process(_delta: float) -> void:
	if _switch != null:
		_refresh_power_label()


func _build_panel() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(300, 0)
	add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 6)
	panel.add_child(layout)

	var title := Label.new()
	title.text = "Uji Cisco Catalyst C1000"
	layout.add_child(title)

	_power_label = Label.new()
	layout.add_child(_power_label)

	var power_row := HBoxContainer.new()
	layout.add_child(power_row)
	_add_power_button(power_row, "OFF", NetworkSwitchController.Power.OFF)
	_add_power_button(power_row, "Booting", NetworkSwitchController.Power.BOOTING)
	_add_power_button(power_row, "ON", NetworkSwitchController.Power.ON)
	_add_power_button(power_row, "Fault", NetworkSwitchController.Power.FAULT)

	_port_1_button = Button.new()
	_port_1_button.text = "Port 1: %s" % PORT_LABELS[_port_1_index]
	_port_1_button.pressed.connect(_cycle_port_1)
	layout.add_child(_port_1_button)

	var port_9_row := HBoxContainer.new()
	layout.add_child(port_9_row)
	var port_9_state := Button.new()
	port_9_state.text = "Port 9: Kosong"
	port_9_state.pressed.connect(func() -> void:
		var next_state: NetworkSwitchController.Port = NetworkSwitchController.Port.EMPTY if _port_9_sfp else NetworkSwitchController.Port.LINK
		_switch.set_port(9, next_state, _port_9_sfp)
		port_9_state.text = "Port 9: Kosong" if next_state == NetworkSwitchController.Port.EMPTY else "Port 9: Link"
	)
	port_9_row.add_child(port_9_state)

	var media_button := Button.new()
	media_button.text = "Media: RJ45"
	media_button.pressed.connect(func() -> void:
		_port_9_sfp = not _port_9_sfp
		media_button.text = "Media: SFP" if _port_9_sfp else "Media: RJ45"
		_switch.set_port(9, NetworkSwitchController.Port.LINK, _port_9_sfp)
		port_9_state.text = "Port 9: Link"
	)
	port_9_row.add_child(media_button)

	var help := Label.new()
	help.text = "Arahkan pandangan ke switch untuk melihat target."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(help)


func _add_power_button(parent: HBoxContainer, label: String, power: NetworkSwitchController.Power) -> void:
	var button := Button.new()
	button.text = label
	button.pressed.connect(func() -> void: _switch.set_power(power))
	parent.add_child(button)


func _cycle_port_1() -> void:
	_port_1_index = (_port_1_index + 1) % PORT_1_STATES.size()
	_switch.set_port(1, PORT_1_STATES[_port_1_index])
	_port_1_button.text = "Port 1: %s" % PORT_LABELS[_port_1_index]


func _refresh_power_label() -> void:
	var names := ["OFF", "BOOTING", "ON", "FAULT"]
	_power_label.text = "Power: %s" % names[_switch.get_power()]
