extends RefCounted


## A bedspread falls over both rails. Continuous normals preserve the rolled hem.
## A bed someone got out of has its spread thrown back into a heap at the foot.
static func spread(parent: Node3D, mat: Material, p: Vector3, thrown_back := false) -> void:
	var start := .44 if thrown_back else -.42
	var length := .62 if thrown_back else 1.48
	var ruck := 3.4 if thrown_back else 1.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 32
	var nz := 34
	for iz in nz + 1:
		var v := float(iz) / nz
		for ix in nx + 1:
			var u := float(ix) / nx * 2. - 1.
			var drop := smoothstep(.78, 1., absf(u))
			var x := signf(u) * (.49 * minf(.82, absf(u)) + .50 * minf(.18, maxf(absf(u) - .82, 0.)) * (1. - drop * .67))
			var fold := (.012 * sin(v * 25. + u * 2.4) + .009 * sin(u * 16. - v * 6.)) * ruck
			var y := .735 + fold * (.45 + drop) - drop * (.21 + .028 * sin(v * 21.))
			st.set_uv(Vector2(u, v))
			var heap := .05 * sin(v * PI) * (ruck - 1.) * (1. - drop)
			st.add_vertex(Vector3(x, y + heap, v * length + start + .022 * sin(u * 5.) * (1. - v)))
	for z in nz:
		for x in nx:
			var a := z * (nx + 1) + x
			for k in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]:
				st.add_index(k)
	st.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = mat
	parent.add_child(n)
	n.position = p
