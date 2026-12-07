extends RefCounted


## A turned earthenware pot with a recessed foot and a rolled, open rim.
static func turn() -> ArrayMesh:
	var section := [
		Vector2(.25, 0),
		Vector2(.27, .03),
		Vector2(.27, .075),
		Vector2(.3, .10),
		Vector2(.42, .48),
		Vector2(.435, .52),
		Vector2(.465, .525),
		Vector2(.47, .57),
		Vector2(.455, .59),
		Vector2(.422, .584),
		Vector2(.405, .545),
		Vector2(.399, .49)
	]
	var clay := SurfaceTool.new()
	clay.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		var a := TAU * i / 48.
		var b := TAU * (i + 1) / 48.
		for j in section.size() - 1:
			var lo: Vector2 = section[j]
			var hi: Vector2 = section[j + 1]
			var normal := Vector2(hi.y - lo.y, lo.x - hi.x).normalized()
			for corner in [[a, lo], [b, lo], [a, hi], [b, lo], [b, hi], [a, hi]]:
				var angle: float = corner[0]
				var p: Vector2 = corner[1]
				clay.set_normal(Vector3(cos(angle) * normal.x, normal.y, sin(angle) * normal.x))
				clay.add_vertex(Vector3(cos(angle) * p.x, p.y, sin(angle) * p.x))
	clay.index()
	return clay.commit()
