extends Node3D

## Interactive preview controller for testing the imported PDU GLB in Godot.

@onready var _pdu: Pdu1uController = $"../SM_PDU_Strip_01"
@onready var _btn_power: Button = %BtnPower
@onready var _btn_warning: Button = %BtnWarning
@onready var _btn_fault: Button = %BtnFault
@onready var _btn_volt_down: Button = %BtnVoltDown
@onready var _btn_volt_up: Button = %BtnVoltUp
@onready var _volt_label: Label = %VoltLabel


func _ready() -> void:
	_btn_power.pressed.connect(_on_toggle_power)
	_btn_warning.pressed.connect(_on_toggle_warning)
	_btn_fault.pressed.connect(_on_toggle_fault)
	_btn_volt_down.pressed.connect(func() -> void: _change_volt(-5))
	_btn_volt_up.pressed.connect(func() -> void: _change_volt(5))
	_sync_labels()


func _on_toggle_power() -> void:
	_pdu.set_power(not _pdu.is_powered())
	_sync_labels()


func _on_toggle_warning() -> void:
	_pdu.set_indicators(not _pdu.is_warning_on(), _pdu.is_fault_on())
	_sync_labels()


func _on_toggle_fault() -> void:
	_pdu.set_indicators(_pdu.is_warning_on(), not _pdu.is_fault_on())
	_sync_labels()


func _change_volt(delta_v: int) -> void:
	_pdu.set_voltage(_pdu.get_voltage() + delta_v)
	_sync_labels()


func _sync_labels() -> void:
	_btn_power.text = "Daya: ON" if _pdu.is_powered() else "Daya: OFF"
	_btn_warning.text = "Peringatan: ON" if _pdu.is_warning_on() else "Peringatan: OFF"
	_btn_fault.text = "Gangguan: ON" if _pdu.is_fault_on() else "Gangguan: OFF"
	_volt_label.text = "%d V" % _pdu.get_voltage()
