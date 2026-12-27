class_name CableVisual
extends MeshInstance3D

## Lightweight curved cable mesh visualization between two 3D points.
## Pure presentation: uses no physics and stores no simulation authority.


static func create_cable(start_pos: Vector3, end_pos: Vector3, color: Color, radius: float = 0.018, sag: float = 0.28, segments: int = 12) -> CableVisual:
	var visual := CableVisual.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.45
	visual.material_override = mat
	visual.mesh = _build_tube_mesh(start_pos, end_pos, radius, sag, segments)
	return visual


static func _build_tube_mesh(start_pos: Vector3, end_pos: Vector3, radius: float, sag: float, segments: int) -> ArrayMesh:
	var mid: Vector3 = (start_pos + end_pos) * 0.5 + Vector3(0.0, -sag, 0.14)
	var radial_sides: int = 6

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings: Array = []
	for i in range(segments + 1):
		var t: float = float(i) / float(segments)
		var one_minus_t: float = 1.0 - t
		var pt: Vector3 = (
			one_minus_t * one_minus_t * start_pos
			+ 2.0 * one_minus_t * t * mid
			+ t * t * end_pos
		)
		var tangent: Vector3 = (
			2.0 * one_minus_t * (mid - start_pos)
			+ 2.0 * t * (end_pos - mid)
		).normalized()
		if tangent.length_squared() < 0.0001:
			tangent = Vector3.DOWN

		var up_ref: Vector3 = Vector3.FORWARD if absf(tangent.dot(Vector3.UP)) > 0.9 else Vector3.UP
		var right: Vector3 = tangent.cross(up_ref).normalized()
		var normal: Vector3 = right.cross(tangent).normalized()

		var ring: Array[Vector3] = []
		for s in range(radial_sides):
			var angle: float = (TAU * float(s)) / float(radial_sides)
			var offset: Vector3 = (right * cos(angle) + normal * sin(angle)) * radius
			ring.append(pt + offset)
		rings.append(ring)

	for i in range(segments):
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
