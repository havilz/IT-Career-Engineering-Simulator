@tool
extends Node3D

## Builds crisp procedural details on SM_PDU_1U_01 (horizontal 1U rackmount PDU):
## - 8 recessed IEC C13 outlets with beveled inner cavities & 3 pin holes (labeled 1–8)
## - Far-left IEC C14 inlet + molded power cord with wall plug
## - Digital load meter, button, management ports, and rackmount ear screws

const BODY_W: float = 0.76
const BODY_H: float = 0.088
const BODY_D: float = 0.24
const FRONT_Z: float = BODY_D * 0.5

@onready var _generated_root: Node3D = get_node_or_null("GeneratedDetails")


func _ready() -> void:
	_rebuild_details()


func _rebuild_details() -> void:
	if _generated_root != null:
		for child in _generated_root.get_children():
			_generated_root.remove_child(child)
			child.queue_free()
	else:
		_generated_root = Node3D.new()
		_generated_root.name = "GeneratedDetails"
		add_child(_generated_root)

	var mat_cavity := _make_mat(Color(0.025, 0.028, 0.032), 0.9, 0.0)
	var mat_collar := _make_mat(Color(0.09, 0.1, 0.12), 0.6, 0.05)
	var mat_pin_hole := _make_mat(Color(0.01, 0.01, 0.012), 0.95, 0.0)
	var mat_metal := _make_mat(Color(0.72, 0.76, 0.82), 0.28, 0.65)
	var mat_cord := _make_mat(Color(0.06, 0.065, 0.075), 0.55, 0.0)
	var mat_display := _make_mat(Color(0.75, 0.86, 0.8), 0.35, 0.0)
	mat_display.emission_enabled = true
	mat_display.emission = Color(0.55, 0.72, 0.62)
	mat_display.emission_energy_multiplier = 0.45

	# 1. Far-left IEC C14 power inlet recess + plugged power cord
	var inlet_x: float = -0.325
	_build_iec_inlet(inlet_x, 0.0, FRONT_Z, mat_collar, mat_cavity, mat_metal)
	_build_power_cord(inlet_x, 0.0, FRONT_Z + 0.02, mat_cord, mat_metal)

	# 2. Row of 8 IEC C13 outlets (numbered 1..8)
	var start_x: float = -0.238
	var step_x: float = 0.064
	for i in range(8):
		var ox: float = start_x + float(i) * step_x
		_build_c13_outlet(ox, 0.005, FRONT_Z, mat_collar, mat_cavity, mat_pin_hole, mat_metal)
		_add_label(str(i + 1), Vector3(ox, -0.032, FRONT_Z + 0.004), 0.0012, Color(0.86, 0.88, 0.9))

	# 3. Digital Ampere/Load meter display + round button + stacked ports + logo
	var meter_x: float = 0.268
	_add_box(Vector3(0.044, 0.03, 0.01), Vector3(meter_x, 0.0, FRONT_Z + 0.001), mat_collar)
	_add_box(Vector3(0.036, 0.022, 0.008), Vector3(meter_x, 0.0, FRONT_Z + 0.003), mat_display)
	_add_label("08", Vector3(meter_x, 0.0, FRONT_Z + 0.008), 0.0014, Color(0.08, 0.16, 0.12))
	_add_label("Amps", Vector3(meter_x, -0.026, FRONT_Z + 0.004), 0.00075, Color(0.75, 0.78, 0.82))

	# Small round button next to meter
	_add_cylinder(0.009, 0.012, Vector3(0.305, 0.0, FRONT_Z + 0.005), mat_metal, Vector3(PI * 0.5, 0.0, 0.0))

	# Two stacked RJ45/serial management ports
	for py in [0.014, -0.015]:
		_add_box(Vector3(0.028, 0.024, 0.01), Vector3(0.335, py, FRONT_Z + 0.002), mat_collar)
		_add_box(Vector3(0.018, 0.014, 0.01), Vector3(0.335, py, FRONT_Z + 0.004), mat_cavity)

	# Generic brand badge (red)
	_add_label("ITX", Vector3(0.362, 0.0, FRONT_Z + 0.004), 0.00135, Color(0.92, 0.18, 0.16))

	# Rackmount ear mounting screws
	for sx in [-0.402, 0.402]:
		for sy in [-0.026, 0.026]:
			_add_cylinder(0.006, 0.008, Vector3(sx, sy, FRONT_Z - 0.004), mat_metal, Vector3(PI * 0.5, 0.0, 0.0))


func _build_c13_outlet(x: float, y: float, z: float, mat_collar: Material, mat_cavity: Material, mat_pin_hole: Material, mat_metal: Material) -> void:
	# Outer raised socket frame
	_add_box(Vector3(0.052, 0.044, 0.01), Vector3(x, y, z + 0.001), mat_collar)
	# Recessed dark socket well
	_add_box(Vector3(0.04, 0.03, 0.01), Vector3(x, y - 0.002, z + 0.003), mat_cavity)
	# Chamfered top corners to give the distinctive IEC C13 trapezoid/pentagon silhouette
	var corner_l := _add_box(Vector3(0.014, 0.014, 0.011), Vector3(x - 0.017, y + 0.012, z + 0.0035), mat_collar)
	corner_l.rotation.z = deg_to_rad(45.0)
	var corner_r := _add_box(Vector3(0.014, 0.014, 0.011), Vector3(x + 0.017, y + 0.012, z + 0.0035), mat_collar)
	corner_r.rotation.z = deg_to_rad(45.0)
	# 3 recessed IEC pin holes (Left, Right, Center-Top Ground)
	for px_py in [Vector2(-0.011, -0.004), Vector2(0.011, -0.004), Vector2(0.0, 0.007)]:
		_add_box(Vector3(0.0055, 0.01, 0.012), Vector3(x + px_py.x, y + px_py.y, z + 0.0045), mat_pin_hole)
		_add_box(Vector3(0.0025, 0.007, 0.008), Vector3(x + px_py.x, y + px_py.y, z + 0.004), mat_metal)


func _build_iec_inlet(x: float, y: float, z: float, mat_collar: Material, mat_cavity: Material, mat_metal: Material) -> void:
	_add_box(Vector3(0.048, 0.056, 0.012), Vector3(x, y, z + 0.001), mat_collar)
	_add_box(Vector3(0.036, 0.042, 0.01), Vector3(x, y, z + 0.003), mat_cavity)
	# 3 metal blades inside inlet
	for offset in [Vector2(-0.01, -0.008), Vector2(0.01, -0.008), Vector2(0.0, 0.009)]:
		_add_box(Vector3(0.004, 0.012, 0.014), Vector3(x + offset.x, y + offset.y, z + 0.004), mat_metal)


func _build_power_cord(x: float, y: float, z: float, mat_cord: Material, mat_metal: Material) -> void:
	# Molded plug boot inserted into the C14 inlet
	_add_box(Vector3(0.032, 0.038, 0.045), Vector3(x, y, z + 0.006), mat_cord)
	# Strain relief collar
	_add_cylinder(0.01, 0.03, Vector3(x, y, z + 0.04), mat_cord, Vector3(PI * 0.5, 0.0, 0.0))

	# Smooth curved power cord looping gracefully to the left/front side
	var pts: Array[Vector3] = [
		Vector3(x, y, z + 0.052),
		Vector3(x - 0.01, y - 0.012, z + 0.14),
		Vector3(x - 0.09, y - 0.032, z + 0.17),
		Vector3(x - 0.16, y - 0.034, z + 0.08),
		Vector3(x - 0.18, y - 0.032, z - 0.04),
		Vector3(x - 0.13, y - 0.032, z - 0.14),
	]
	var cable_mesh: ArrayMesh = _build_polyline_tube(pts, 0.0085, 8)
	var cable_node := MeshInstance3D.new()
	cable_node.mesh = cable_mesh
	cable_node.material_override = mat_cord
	_generated_root.add_child(cable_node)

	# Molded 3-prong wall plug head at end of cord
	var plug_pos: Vector3 = pts[pts.size() - 1]
	_add_box(Vector3(0.044, 0.034, 0.05), plug_pos + Vector3(0.0, 0.0, -0.022), mat_cord)
	# 3 metallic prongs sticking out of wall plug
	for offset in [Vector2(-0.011, 0.004), Vector2(0.011, 0.004), Vector2(0.0, -0.009)]:
		_add_box(Vector3(0.004, 0.007, 0.024), plug_pos + Vector3(offset.x, offset.y, -0.056), mat_metal)


func _build_polyline_tube(points: Array[Vector3], radius: float, radial_sides: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings: Array = []
	for i in range(points.size()):
		var tangent: Vector3
		if i == 0:
			tangent = (points[1] - points[0]).normalized()
		elif i == points.size() - 1:
			tangent = (points[i] - points[i - 1]).normalized()
		else:
			tangent = (points[i + 1] - points[i - 1]).normalized()

		var up_ref: Vector3 = Vector3.FORWARD if absf(tangent.dot(Vector3.UP)) > 0.9 else Vector3.UP
		var right: Vector3 = tangent.cross(up_ref).normalized()
		var normal: Vector3 = right.cross(tangent).normalized()

		var ring: Array[Vector3] = []
		for s in range(radial_sides):
			var angle: float = (TAU * float(s)) / float(radial_sides)
			ring.append(points[i] + (right * cos(angle) + normal * sin(angle)) * radius)
		rings.append(ring)

	for i in range(rings.size() - 1):
		var r0: Array[Vector3] = rings[i]
		var r1: Array[Vector3] = rings[i + 1]
		for s in range(radial_sides):
			var s_next: int = (s + 1) % radial_sides
			st.add_vertex(r0[s])
			st.add_vertex(r1[s])
			st.add_vertex(r1[s_next])

			st.add_vertex(r0[s])
			st.add_vertex(r1[s_next])
			st.add_vertex(r0[s_next])

	st.generate_normals()
	return st.commit()


func _add_box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	_generated_root.add_child(mi)
	return mi


func _add_cylinder(radius: float, height: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	_generated_root.add_child(mi)
	return mi


func _add_label(txt: String, pos: Vector3, pixel_size: float, color: Color) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = txt
	lbl.font_size = 18
	lbl.pixel_size = pixel_size
	lbl.modulate = color
	lbl.position = pos
	lbl.outline_size = 0
	lbl.no_depth_test = false
	_generated_root.add_child(lbl)
	return lbl


func _make_mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat
