extends Node3D
## Replace this articulated stand-in at the Visual socket when the rig is ready.
var materials := {}
var shoulders: Array[Node3D] = []
var hips: Array[Node3D] = []
var knees: Array[Node3D] = []
var trunk := Node3D.new()
var head := Node3D.new()
var rise_offset := 0.0
var phase := 0.0


func joint(parent: Node3D, p: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = p
	return n


func oval(parent: Node3D, p: Vector3, s: Vector3, key: String) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radial_segments = 16
	shape.rings = 9
	var n := MeshInstance3D.new()
	n.mesh = shape
	n.material_override = materials[key]
	parent.add_child(n)
	n.position = p
	n.scale = s
	return n


func form(parent: Node3D, levels: Array, key: String) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector3] = []
	var count := 20
	for l in levels:
		for j in count:
			var a := TAU * j / count
			var drape := 1. + .025 * cos(6. * a + l[0] * 9.)
			points.append(Vector3(sin(a) * l[1] * drape, l[0], cos(a) * l[2] * drape + l[3]))
	for k in levels.size() - 1:
		for j in count:
			var a := k * count + j
			var b := k * count + (j + 1) % count
			for index in [a, a + count, b, b, a + count, b + count]:
				tool.add_vertex(points[index])
	tool.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = tool.commit()
	n.material_override = materials[key]
	parent.add_child(n)


func _ready() -> void:
	for item in [
		["skin", "a16b4c"],
		["hair", "261e1c"],
		["hair_light", "362824"],
		["smock", "a8a798"],
		["hem", "7a8178"],
		["pants", "59635f"],
		["shoe", "534e44"],
		["eye", "312825"]
	]:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(item[1])
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = .92
		materials[item[0]] = m
	add_child(trunk)
	tailoring()
	form(
		trunk,
		[
			[.77, .216, .15, 0],
			[.82, .225, .145, 0],
			[1.00, .185, .13, .005],
			[1.22, .196, .135, -.008],
			[1.38, .215, .12, .006],
			[1.405, .11, .082, .01]
		],
		"smock"
	)
	form(trunk, [[.775, .22, .152, 0], [.796, .224, .151, 0]], "hem")
	oval(trunk, Vector3(0, 1.44, 0), Vector3(.13, .18, .13), "skin")
	trunk.add_child(head)
	head.position.y = 1.55
	oval(head, Vector3(0, .015, 0), Vector3(.195, .25, .201), "skin")
	oval(head, Vector3(0, -.008, -.093), Vector3(.040, .06, .039), "skin")
	for side in [-1, 1]:
		oval(head, Vector3(side * .041, .032, -.088), Vector3(.027, .01, .014), "eye")
	oval(head, Vector3(0, .063, .017), Vector3(.215, .225, .218), "hair")
	oval(head, Vector3(0, -.088, .064), Vector3(.212, .37, .132), "hair")
	for i in 11:
		var a: float = lerpf(-1.82, 1.82, i / 10.)
		var lock := oval(
			head,
			Vector3(sin(a) * .093, -.116, cos(a) * .085),
			Vector3(.056, .39 + .052 * cos(i * 2.), .06),
			"hair_light" if i % 4 == 0 else "hair"
		)
		lock.rotation.z = sin(a) * .075
	for side in [-1, 1]:
		var shoulder := joint(trunk, Vector3(side * .197, 1.355, 0))
		shoulders.append(shoulder)
		form(
			shoulder,
			[[-.221, .061, .070, 0], [-.195, .065, .072, 0], [-.093, .074, .081, 0], [-.012, .069, .075, 0], [.034, .035, .041, 0]],
			"smock"
		)
		oval(shoulder, Vector3(side * .018, -.248, -.010), Vector3(.085, .17, .093), "skin")
		oval(shoulder, Vector3(side * .016, -.351, -.023), Vector3(.075, .18, .079), "skin")
		oval(shoulder, Vector3(side * .025, -.453, -.024), Vector3(.065, .116, .078), "skin")
		var hip := joint(self, Vector3(side * .096, .85, 0))
		hips.append(hip)
		form(hip, [[-.43, .073, .078, -.011], [-.36, .079, .085, -.009], [-.18, .096, .102, 0], [.02, .096, .109, .007]], "pants")
		var knee := joint(hip, Vector3(0, -.405, 0))
		knees.append(knee)
		form(
			knee,
			[[-.355, .061, .066, 0], [-.324, .072, .071, .008], [-.19, .076, .083, .012], [-.07, .073, .079, 0], [.025, .071, .076, -.008]],
			"pants"
		)
		oval(knee, Vector3(0, -.367, -.049), Vector3(.152, .124, .261), "shoe")


func pose(dt: float, speed: float, crouch: bool, quiet: bool) -> void:
	phase += dt * (minf(speed, 4.5) * 2.75 if speed > .1 else 1.8)
	var gait := minf(speed / 2.5, 1)
	var swing := sin(phase) * gait
	trunk.position.y = lerpf(
		trunk.position.y,
		rise_offset + (-.39 if crouch else (.004 * sin(phase) if not quiet else 0.)) + (.011 * absf(swing) if not quiet else 0.),
		1 - exp(-dt * 12)
	)
	head.rotation.z = sin(phase * .5) * .014
	trunk.rotation.x = lerpf(trunk.rotation.x, -.24 if crouch else -.035 * gait, 1 - exp(-dt * 10))
	for i in 2:
		var s := 1 if i == 0 else -1
		shoulders[i].rotation.x = s * swing * .37 + (.24 if crouch else -.08) + s * .047
		shoulders[i].rotation.z = s * .064
		hips[i].position.y = .85 + trunk.position.y
		hips[i].rotation.x = s * swing * .56 + (.94 if crouch else 0.)
		knees[i].rotation.x = -maxf(0, s * swing) * .6 - (1.6 if crouch else .04)


func seam(a: Vector3, b: Vector3, r: float, key: String) -> void:
	var n := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = 8
	cylinder.rings = 1
	cylinder.top_radius = r
	cylinder.bottom_radius = r
	cylinder.height = a.distance_to(b)
	n.mesh = cylinder
	n.material_override = materials[key]
	trunk.add_child(n)
	var axis := (b - a).normalized()
	var tangent := axis.cross(Vector3.FORWARD if absf(axis.z) < .9 else Vector3.UP).normalized()
	n.transform = Transform3D(Basis(tangent, axis, tangent.cross(axis)), (a + b) * .5)


func tailoring() -> void:
	for side in [-1, 1]:
		seam(Vector3(0, 1.286, .14), Vector3(side * .148, 1.324, .102), .004, "hem")
		seam(Vector3(side * .148, 1.324, .102), Vector3(side * .196, 1.366, .06), .004, "hem")
		seam(Vector3(side * .18, 1.29, .087), Vector3(side * .187, 1.05, .038), .003, "hem")
		seam(Vector3(side * .188, 1.05, .038), Vector3(side * .212, .818, .043), .003, "hem")
	seam(Vector3(-.09, 1.145, -.135), Vector3(-.166, 1.16, -.092), .005, "hem")
	seam(Vector3(-.092, 1.145, -.135), Vector3(-.092, 1.07, -.125), .003, "hem")
	seam(Vector3(.02, 1.27, -.139), Vector3(.015, 1.393, -.097), .005, "hem")
	for i in 3:
		oval(trunk, Vector3(.01, 1.285 + i * .034, -.141 + i * .009), Vector3(.014, .014, .011), "hem")
	var laundry := Label3D.new()
	laundry.text = "O B S   /   0 4"
	laundry.font = preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
	laundry.font_size = 28
	laundry.pixel_size = .00061
	laundry.outline_size = 0
	laundry.modulate = Color("454b43")
	trunk.add_child(laundry)
	laundry.position = Vector3(0, 1.225, .138)
