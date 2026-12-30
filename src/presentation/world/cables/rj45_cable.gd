class_name RJ45Cable
extends Node3D
## Kabel patch RJ45. Konektor dari rj45_plug.glb, badan kabel dibentuk di sini.
## Badan kabel disimulasikan seperti tali: menjuntai, berayun, dan tidak melar.
## Panjang = ujung konektor ke ujung konektor (meter), sama seperti kabel asli.

signal changed
## Ujung yang dipegang tertahan karena kabel sudah mentok.
signal taut(end: int)

const GRAVITY := Vector3(0.0, -9.8, 0.0)
const DAMPING := 0.95
const ITERATIONS := 40
const SLEEP_AFTER := 45  # frame diam sebelum simulasi berhenti
const SIDES := 8

@export var plug_scene: PackedScene
@export var display_name := "Kabel LAN RJ45 Cat6"
@export var lengths: Array[float] = [0.5, 1.0, 1.5, 2.0, 3.0, 5.0]
@export var length := 1.0
@export var color := Color(0.11, 0.37, 0.82)
@export var crossover := false
@export var plug_overhead := 0.042
@export var plug_exit := 0.030
@export var radius := 0.003
@export var min_bend := 0.024
@export var end_clearance := 0.0
## Tinggi lantai (global). Kabel yang menjuntai tidak akan tembus.
@export var floor_y := 0.0

var condition := "baik"  # baik | latch-patah | putus
var _sockets := [null, null]
var _holders := [null, null]
var _flips := [false, false]
var _plugs := []
var _mesh := MeshInstance3D.new()
var _mat := StandardMaterial3D.new()
var _pos := PackedVector3Array()
var _prev := PackedVector3Array()
var _seg := 0.0
var _still := 0
var _anchor_state := []


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("carryable")
	if not lengths.has(length):
		push_warning("Panjang tidak standar: %s m" % length)
	var interaction_body := get_node_or_null("InteractionBody")
	if interaction_body != null:
		interaction_body.set_meta("interactable_owner", self)
	_mat.albedo_color = color
	_mat.roughness = 0.6
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	add_child(_mesh)
	_mesh.top_level = true  # titik simulasi memakai koordinat global
	_mesh.global_transform = Transform3D.IDENTITY
	for i in 2:
		var plug: Node3D = plug_scene.instantiate()
		add_child(plug)
		plug.top_level = true
		_plugs.append(plug)
	_reset_points()


## Awalnya berupa gulungan di posisi node ini.
func _reset_points() -> void:
	var count := clampi(roundi(_jacket() / 0.045), 14, 40)
	_seg = _jacket() / count
	_pos.clear()
	var r := minf(0.14, _jacket() / TAU)
	for i in count + 1:
		var a := i * _seg / r
		_pos.append(global_position + Vector3(r * sin(a), i * 0.0002, r * (1.0 - cos(a))))
	_prev = _pos.duplicate()
	wake()


func wake() -> void:
	_still = 0


## end: 0 atau 1. flip = true untuk port yang latch-nya di atas (port genap switch 24).
## Mengembalikan false jika port tidak ada, ujung sudah terpasang, atau kabel kurang panjang.
func plug_in(end: int, socket: Node3D, flip := false) -> bool:
	if socket == null or _sockets[end] != null or _sockets[1 - end] == socket:
		return false
	_anchor(1 - end)  # bersihkan port yang perangkatnya sudah dihapus
	var other: Node3D = _sockets[1 - end]
	if other != null and not reaches(socket.global_position, _outward(socket), other.global_position, _outward(other)):
		return false
	_sockets[end] = socket
	_holders[end] = null
	_flips[end] = flip
	wake()
	changed.emit()
	return true


## Aturan asli: tekan latch dulu, baru tarik konektornya (bukan kabelnya).
## Latch patah tidak perlu ditekan.
func unplug(end: int, latch_pressed: bool) -> bool:
	if _sockets[end] == null:
		return false
	if not latch_pressed and condition != "latch-patah":
		return false
	_sockets[end] = null
	wake()
	changed.emit()
	return true


## Konektor mengikuti node ini (tangan pemain). Sumbu +Z node = arah keluar kabel.
func hold(end: int, holder: Node3D) -> bool:
	if _sockets[end] != null:
		return false
	_holders[end] = holder
	wake()
	return true


func release(end: int) -> void:
	_holders[end] = null
	wake()


func set_condition(value: String) -> void:
	if value not in ["baik", "latch-patah", "putus"]:
		push_error("Kondisi tidak ada: " + value)
		return
	condition = value
	wake()
	changed.emit()


func is_plugged(end: int) -> bool:
	return _sockets[end] != null


func socket_of(end: int) -> Node3D:
	return _sockets[end]


## Apakah kabel ini bisa menghasilkan link. Status daya dan port tetap diatur controller switch.
## Straight dan crossover sama-sama bisa di switch dengan Auto-MDIX.
func can_link() -> bool:
	return condition != "putus" and is_plugged(0) and is_plugged(1)


## Apakah panjang kabel cukup untuk dua posisi ini.
func reaches(a: Vector3, dir_a: Vector3, b: Vector3, dir_b: Vector3) -> bool:
	var p0 := a + dir_a * plug_exit
	var p3 := b + dir_b * plug_exit
	return _curve_length(_curve(p0, dir_a, p3, dir_b)) <= _jacket()


func _jacket() -> float:
	return length - 2.0 * plug_overhead


func _outward(node: Node3D) -> Vector3:
	return node.global_basis.z.normalized()


func _anchor(end: int) -> Node3D:
	for list in [_sockets, _holders]:
		if not is_instance_valid(list[end]):
			list[end] = null
	return _sockets[end] if _sockets[end] != null else _holders[end]


func _physics_process(delta: float) -> void:
	var state := []
	for i in 2:
		var a := _anchor(i)
		state.append(null if a == null else a.global_transform)
	if state != _anchor_state:
		_anchor_state = state
		wake()
	if _still >= SLEEP_AFTER:
		return
	var moved := _simulate(delta)
	_still = _still + 1 if moved < 0.0004 else 0
	_place_plugs()
	_build_mesh()


## Simulasi Verlet. Mengembalikan gerakan titik terbesar pada langkah ini.
func _simulate(delta: float) -> float:
	var n := _pos.size()
	var before := _pos.duplicate()
	for i in n:
		var p := _pos[i]
		_pos[i] = p + (p - _prev[i]) * DAMPING + GRAVITY * delta * delta
		_prev[i] = p

	# Titik yang dikunci: dua titik pertama di tiap ujung, supaya kabel keluar lurus dari boot.
	var pinned := {}
	var exits := [null, null]
	for end in 2:
		var a := _anchor(end)
		if a == null:
			continue
		exits[end] = [a.global_position + _outward(a) * plug_exit, _outward(a)]
	# Kabel tidak bisa melar: konektor yang dipegang tertahan di jarak maksimum.
	for end in 2:
		if exits[end] == null or exits[1 - end] == null or _sockets[end] != null or condition == "putus":
			continue
		var from: Vector3 = exits[1 - end][0]
		# Diukur antar titik lurus di luar boot, karena arah keluarnya tetap.
		var near: Vector3 = from + exits[1 - end][1] * _seg
		var offset: Vector3 = exits[end][0] + exits[end][1] * _seg - near
		var limit := (n - 3) * _seg * 0.99
		if offset.length() > limit:
			exits[end][0] -= offset - offset.normalized() * limit
			taut.emit(end)
	for end in 2:
		if exits[end] == null:
			continue
		var first := 0 if end == 0 else n - 1
		var second := 1 if end == 0 else n - 2
		_pos[first] = exits[end][0]
		_pos[second] = exits[end][0] + exits[end][1] * _seg
		pinned[first] = true
		pinned[second] = true

	var cut := n / 2 if condition == "putus" else -1  # sambungan yang terputus
	for iteration in ITERATIONS:
		for k in n - 1:
			var i := k if iteration % 2 == 0 else n - 2 - k
			if i != cut:
				_constrain(i, i + 1, _seg, false, pinned)
		# Kekakuan: cegah tekukan yang terlalu tajam.
		if iteration % 4 == 0:
			for i in n - 2:
				if i != cut and i + 1 != cut:
					_constrain(i, i + 2, _seg * 1.7, true, pinned)
		# Jaga panjang total: tiap titik tidak boleh lebih jauh dari panjang kabel ke ujung terkunci.
		for end in 2:
			if exits[end] == null:
				continue
			var root_i := 1 if end == 0 else n - 2
			for i in range(2, n - 2):
				if cut >= 0 and (i <= cut) != (end == 0):
					continue
				var d := _pos[i] - _pos[root_i]
				var reach := absi(i - root_i) * _seg
				if d.length() > reach:
					_pos[i] = _pos[root_i] + d.normalized() * reach
		for i in n:
			var floor_height := floor_y + (0.006 if i < 2 or i > n - 3 else radius)
			if _pos[i].y < floor_height and not pinned.has(i):
				_pos[i].y = floor_height
				_prev[i] = _prev[i].lerp(_pos[i], 0.5)  # gesekan lantai

	var moved := 0.0
	for i in n:
		moved = maxf(moved, _pos[i].distance_to(before[i]))
	return moved


func _constrain(i: int, j: int, rest: float, only_push: bool, pinned: Dictionary) -> void:
	var d := _pos[j] - _pos[i]
	var dist := d.length()
	if dist < 0.00001 or (only_push and dist >= rest):
		return
	var wi := 0.0 if pinned.has(i) else 1.0
	var wj := 0.0 if pinned.has(j) else 1.0
	if wi + wj == 0.0:
		return
	var fix := d * ((dist - rest) / dist / (wi + wj))
	_pos[i] += fix * wi
	_pos[j] -= fix * wj


func _place_plugs() -> void:
	var n := _pos.size()
	for i in 2:
		var plug: Node3D = _plugs[i]
		var latch := plug.find_child("Latch", true, false) as Node3D
		if latch != null:
			latch.visible = not (condition == "latch-patah" and i == 0)
		var first := 0 if i == 0 else n - 1
		var second := 1 if i == 0 else n - 2
		var anchor := _anchor(i)
		var b: Basis
		if anchor != null:
			b = anchor.global_basis.orthonormalized()
			if _sockets[i] != null and _flips[i]:
				b = b * Basis(Vector3.BACK, PI)
		else:
			var z := (_pos[second] - _pos[first]).normalized()
			var x := Vector3.UP.cross(z)
			x = Vector3.RIGHT if x.length() < 0.01 else x.normalized()
			b = Basis(x, z.cross(x), z)
		plug.global_transform = Transform3D(b, _pos[first] - b.z * plug_exit)


func _build_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if condition == "putus":
		var half := _pos.size() / 2
		_tube(st, _smooth(_pos.slice(0, half + 1)))
		_tube(st, _smooth(_pos.slice(half + 1)))
	else:
		_tube(st, _smooth(_pos))
	st.set_material(_mat)
	_mesh.mesh = st.commit()


## Satu titik tambahan di tiap ruas supaya lengkungannya halus.
func _smooth(points: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	var last := points.size() - 1
	for i in last:
		out.append(points[i])
		out.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, last)], 0.5))
	out.append(points[last])
	return out


func _curve(p0: Vector3, d0: Vector3, p3: Vector3, d3: Vector3) -> PackedVector3Array:
	var bend := clampf(p0.distance_to(p3) * 0.3, min_bend, 0.12)
	var points := PackedVector3Array()
	for i in 33:
		points.append(p0.bezier_interpolate(p0 + d0 * bend, p3 + d3 * bend, p3, i / 32.0))
	return points


func _curve_length(points: PackedVector3Array) -> float:
	var total := 0.0
	for i in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
	return total


func _tube(st: SurfaceTool, points: PackedVector3Array) -> void:
	var rings := []
	var side := Vector3.RIGHT
	for i in points.size():
		var tangent := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		side = (side - tangent * side.dot(tangent))
		if side.length() < 0.001:
			side = tangent.cross(Vector3.FORWARD)
		side = side.normalized()
		var up := tangent.cross(side)
		var ring := []
		for k in SIDES:
			var a := TAU * k / SIDES
			var n := side * cos(a) + up * sin(a)
			ring.append([points[i] + n * radius, n])
		rings.append(ring)
	for i in rings.size() - 1:
		for k in SIDES:
			var j := (k + 1) % SIDES
			for v in [rings[i][k], rings[i + 1][k], rings[i + 1][j], rings[i][k], rings[i + 1][j], rings[i][j]]:
				st.set_normal(v[1])
				st.add_vertex(v[0])
