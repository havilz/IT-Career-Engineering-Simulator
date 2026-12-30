class_name PowerCable
extends RJ45Cable
## Kabel daya C13–C14. Butuh rj45_cable.gd (simulasi kabelnya dipakai bersama).
## Ujung 0 = C14 (ke outlet PDU). Ujung 1 = C13 (ke inlet switch).

const PLUG_NAMES := ["C14", "C13"]


func _init() -> void:
	lengths = [0.5, 1.0, 1.5, 2.0, 3.0]
	plug_overhead = 0.065
	plug_exit = 0.050
	radius = 0.0035
	min_bend = 0.035
	end_clearance = 0.012
	color = Color(0.03, 0.03, 0.035)


## plug_scene = power_plugs.glb (berisi C14 dan C13). Tiap ujung menyimpan satu.
func _ready() -> void:
	super._ready()
	for i in 2:
		var other: Node = _plugs[i].find_child(PLUG_NAMES[1 - i], true, false)
		if other != null:
			other.get_parent().remove_child(other)
			other.queue_free()


## Ujung 0 hanya masuk ke Outlet_N_Socket, ujung 1 hanya ke Power_Socket.
func plug_in(end: int, socket: Node3D, _flip := false) -> bool:
	if socket == null:
		return false
	var socket_name := String(socket.name)
	var fits := socket_name.begins_with("Outlet_") if end == 0 else socket_name.begins_with("Power_Socket")
	return fits and super.plug_in(end, socket, false)


## Cabut dengan memegang badan konektor. Tidak ada latch.
func pull(end: int) -> bool:
	return super.unplug(end, true)


func set_condition(value: String) -> void:
	if value not in ["baik", "terkelupas", "putus"]:
		push_error("Kondisi tidak ada: " + value)
		return
	condition = value
	wake()
	changed.emit()


## Kedua ujung terpasang dan kabel baik. Outlet PDU hidup atau tidak diatur controller PDU.
func can_power() -> bool:
	return condition == "baik" and is_plugged(0) and is_plugged(1)


func can_link() -> bool:
	return false


func _build_mesh() -> void:
	super._build_mesh()
	if condition != "terkelupas":
		return
	# Tembaga terlihat di satu titik.
	var i := _pos.size() / 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normal_radius := radius
	radius = normal_radius * 1.08
	_tube(st, _pos.slice(i, i + 2))
	radius = normal_radius
	var copper := StandardMaterial3D.new()
	copper.albedo_color = Color(0.78, 0.48, 0.22)
	copper.metallic = 0.7
	copper.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(copper)
	st.commit(_mesh.mesh)
