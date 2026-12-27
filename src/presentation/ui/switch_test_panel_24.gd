extends CanvasLayer

@onready var _switch: Node = get_node_or_null("../Switch24")

var _power_label: Label
var _port_1_label: Button
var _port_1_index: int = 0
var _port_25_linked: bool = false
var _port_28_active: bool = false

const PORT_STATES := [0, 1, 2, 3, 4, 5]
const PORT_LABELS := ["Kosong", "Link", "Activity", "No link", "Disabled", "Blocked"]


func _ready() -> void:
	if _switch == null:
		push_warning("SwitchTestPanel24 tidak menemukan ../Switch24.")
		return
	_build_panel()
	_switch.call("set_port", 1, PORT_STATES[_port_1_index])
	_switch.call("set_port", 25, 0)
	_switch.call("set_port", 28, 0)
	_refresh_power_label()


func _process(_delta: float) -> void:
	if _switch != null:
		_refresh_power_label()


func _build_panel() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(330, 18)
	panel.custom_minimum_size = Vector2(300, 0)
	add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 6)
	panel.add_child(layout)

	var title := Label.new()
	title.text = "Uji Cisco Catalyst C1000-24T-4G-L"
	layout.add_child(title)
	_power_label = Label.new()
	layout.add_child(_power_label)

	var power_row := HBoxContainer.new()
	layout.add_child(power_row)
	_add_power_button(power_row, "OFF", 0)
	_add_power_button(power_row, "Booting", 1)
	_add_power_button(power_row, "ON", 2)
	_add_power_button(power_row, "Fault", 3)

	_port_1_label = Button.new()
	_port_1_label.text = "Port 1: %s" % PORT_LABELS[_port_1_index]
	_port_1_label.pressed.connect(_cycle_port_1)
	layout.add_child(_port_1_label)

	var port_25_button := Button.new()
	port_25_button.text = "SFP 25: Kosong"
	port_25_button.pressed.connect(func() -> void:
		_port_25_linked = not _port_25_linked
		_switch.call("set_port", 25, 1 if _port_25_linked else 0)
		port_25_button.text = "SFP 25: Link" if _port_25_linked else "SFP 25: Kosong"
	)
	layout.add_child(port_25_button)

	var port_28_button := Button.new()
	port_28_button.text = "SFP 28: Kosong"
	port_28_button.pressed.connect(func() -> void:
		_port_28_active = not _port_28_active
		_switch.call("set_port", 28, 2 if _port_28_active else 0)
		port_28_button.text = "SFP 28: Activity" if _port_28_active else "SFP 28: Kosong"
	)
	layout.add_child(port_28_button)

	var help := Label.new()
	help.text = "Port 25–28 adalah slot SFP."
	layout.add_child(help)


func _add_power_button(parent: HBoxContainer, label: String, power: int) -> void:
	var button := Button.new()
	button.text = label
	button.pressed.connect(func() -> void: _switch.call("set_power", power))
	parent.add_child(button)


func _cycle_port_1() -> void:
	_port_1_index = (_port_1_index + 1) % PORT_STATES.size()
	_switch.call("set_port", 1, PORT_STATES[_port_1_index])
	_port_1_label.text = "Port 1: %s" % PORT_LABELS[_port_1_index]


func _refresh_power_label() -> void:
	var names := ["OFF", "BOOTING", "ON", "FAULT"]
	_power_label.text = "Power: %s" % names[int(_switch.get("power"))]
