extends "res://scripts/world/furnishings.gd"

const FERN = preload("res://assets/models/fern_02.glb")
const ROCK = preload("res://assets/models/coast_rocks_02.glb")
const MICROSCOPE = preload("res://assets/models/industrial_microscope.glb")


func conservatory() -> void:
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://shaders/salt_glass.gdshader")
	mats["glass"] = glass
	material("soil", "38382c")
	material("earthenware", "886956")
	mats["earthenware"].roughness = .90
	var pot_mesh := preload("res://scripts/world/pottery.gd").turn()
	var middle := -44.
	box(Vector3(0, -.13, middle), Vector3(14, .26, 18), "floor", true)
	# Iron hoop trusses and individual pitched panes admit the actual coastal sky.
	for i in 7:
		var z := -35. - 3. * i
		for side in [-1., 1.]:
			var eave := Vector3(7. * side, 4.3, z)
			var ridge := Vector3(0, 7.25, z)
			var foot := Vector3(7. * side, .74, z)
			rod(foot, eave, .085, "iron")
			rod(eave, ridge, .084, "iron")
			rod(eave + Vector3.DOWN * .32, ridge + Vector3.DOWN * .32, .032, "rail")
			for j in 6:
				var u := float(j) / 6.
				rod(eave.lerp(ridge, u), eave.lerp(ridge, u + 1. / 6.) + Vector3.DOWN * .32, .023, "rail")
			if i == 6:
				continue
			var slope := atan2(2.95, 7.)
			for j in 5:
				var t := (j + .5) / 5.
				var p := eave.lerp(ridge, t) + Vector3.FORWARD * 1.5
				box(p, Vector3(1.49, .018, 2.93), "glass", false, Vector3(0, 0, -side * slope))
				rod(eave.lerp(ridge, t + .1), eave.lerp(ridge, t + .1) + Vector3.FORWARD * 3, .022, "iron")
			box(Vector3(7. * side, .45, z - 1.5), Vector3(.34, .90, 3.), "wainscot", true)
			box(Vector3(7. * side, 2.52, z - 1.5), Vector3(.028, 3.5, 2.93), "glass")
			body_box(Vector3(7. * side, 2.52, z - 1.5), Vector3(.15, 3.5, 3.))
			rod(eave + Vector3.DOWN * 1.48, eave + Vector3(0, -1.48, -3.), .032, "rail")
			rod(foot, eave + Vector3.FORWARD * 3, .026, "rail")
	for z in [-35., -53.]:
		for side in [-1., 1.]:
			var length := 5.85 if z == -35 else 7.0
			box(Vector3(side * (7. - length * .5), .55, z), Vector3(length, 1.1, .25), "wainscot", true)
			body_box(Vector3(side * (7. - length * .5), 2.6, z), Vector3(length, 3.2, .12))
		for i in range(-6, 7):
			if z == -35 and absi(i) < 2:
				continue
			var height := 7.2 - .42 * absf(i)
			rod(Vector3(i, 1.08, z), Vector3(i, height, z), .035, "iron")
			box(Vector3(i, (height + 1.1) * .5, z), Vector3(.95, height - 1.1, .025), "glass")
	for side in [-1., 1.]:
		for i in 3:
			var z := -38. - 5. * i
			var x: float = side * 5.28
			for j in 3:
				var foot := Vector3(x + sin(i + j * 1.72) * .27, .008, z + (j - 1) * 1.13)
				var size := .94 + .33 * absf(sin(i * 1.41 + j * 2.53))
				var pot := MeshInstance3D.new()
				pot.mesh = pot_mesh
				pot.material_override = mats["earthenware"]
				add_child(pot)
				pot.position = foot
				pot.scale = Vector3.ONE * size
				rod(foot + Vector3.UP * .48 * size, foot + Vector3.UP * .50 * size, .398 * size, "soil")
				body_box(foot + Vector3.UP * .28 * size, Vector3(.63, .56, .63) * size)
				prop(FERN, foot + Vector3.UP * .49 * size, j * 2.1 + i, Vector3.ONE * (2.15 + .53 * sin(i + j)))

	propagation_lines()
	prop(preload("res://assets/models/watering_can_metal_01.glb"), Vector3(-3.74, .96, -38.92), -.66, Vector3.ONE * 1.25)
	table(-2.85, -39., 2.)
	table(2.85, -39., 2.)
	box(Vector3(-2.85, .99, -39.), Vector3(.88, .08, .5), "enamel")
	for i in 6:
		var x: float = -3.12 + (i % 3) * .27
		var z: float = -39.12 + floori(i / 3.) * .24
		rod(Vector3(x - .08, 1.065, z), Vector3(x, 1.065, z), .026, "rail")
		rod(Vector3(x, 1.065, z), Vector3(x, 1.065, z + .08), .026, "rail")
		sheet(2.15 + (i % 2) * .18, -39.13 + floori(i / 2.) * .13, i * .05)
	box(Vector3(2.95, .99, -39.), Vector3(.42, .08, .22), "wood")
	rod(Vector3(2.95, 1.02, -39.), Vector3(2.95, 1.44, -39.), .025, "iron")
	rod(Vector3(2.62, 1.44, -39.), Vector3(3.28, 1.44, -39.), .018, "rail")
	for x in [2.62, 3.28]:
		for dx in [-.10, .10]:
			rod(Vector3(x, 1.44, -39.), Vector3(x + dx, 1.15, -39.), .007, "rail")
		box(Vector3(x, 1.145, -39.), Vector3(.22, .018, .19), "enamel")
	table(-2.6, -43., 2.3)
	prop(MICROSCOPE, Vector3(-3.14, .97, -43.), .42)
	sheet(-2.1, -42.84, -.09)
	table(2.65, -47.7, 2.2)
	sheet(2.24, -47.65, .16)
	table(.45, -50.9, 2.45)
	# A sprung glass contact frame, held shut by two brass clips.
	box(Vector3(.45, 1.005, -50.9), Vector3(.77, .085, .54), "wood")
	box(Vector3(.45, 1.057, -50.9), Vector3(.66, .018, .44), "paper")
	for dx in [-.31, .31]:
		box(Vector3(.45 + dx, 1.082, -50.9), Vector3(.052, .024, .22), "rail")
	prop(FERN, Vector3(2.94, .97, -47.70), 1.3, Vector3.ONE * .79)
	chair(-1.28, -43.7, -1.42)
	chair(1.95, -50.65, 1.0)
	prop(preload("res://assets/models/wheelchair_01.glb"), Vector3(5.02, .01, -51.7), -.85)
	body_box(Vector3(5.02, .45, -51.7), Vector3(.72, .90, .84))
	for i in 4:
		prop(ROCK, Vector3(-27 + i * 21, -3.2, -66. - (i % 2) * 12), i * .91, Vector3(1.0, 2.5, 1.0))
	coast_marker()
	light(Vector3(-2.8, 2.5, -42.9), Color("f7c398"), .66, 5.)


## The gardeners hung propagation baskets and shade cloth from the old steam main.
func propagation_lines() -> void:
	var weave := QuadMesh.new()
	weave.size = Vector2(1.36, .86)
	weave.subdivide_width = 22
	weave.subdivide_depth = 8
	for side in [-1., 1.]:
		var x: float = side * 4.9
		rod(Vector3(x, 3.35, -35.4), Vector3(x, 3.35, -52.8), .058, "rust")
		for i in 4:
			var z := -36.7 - i * 4.1
			var height := 2.05 + .25 * sin(i * 3. + side)
			var centre := Vector3(x, height, z)
			for j in 3:
				var angle := TAU * j / 3.
				var rim := centre + Vector3(cos(angle) * .22, .14, sin(angle) * .22)
				rod(rim, Vector3(x, 3.35, z), .008, "iron")
			var pot := MeshInstance3D.new()
			var pot_shape := CylinderMesh.new()
			pot_shape.radial_segments = 18
			pot_shape.top_radius = .24
			pot_shape.bottom_radius = .15
			pot_shape.height = .29
			pot.mesh = pot_shape
			pot.material_override = mats["rust"]
			add_child(pot)
			pot.position = centre
			prop(FERN, centre + Vector3.UP * .13, i * 2. + side, Vector3(1.22, .92, 1.22))
	for i in 5:
		var z := -40.2 - i * 2.2
		var start := Vector3(2.9, 3.15, z)
		rod(start + Vector3.LEFT * .92, start + Vector3.RIGHT * .92, .009, "iron")
		rod(start + Vector3.RIGHT * .92, Vector3(6.9, 3.48, z), .009, "iron")
		rod(start + Vector3.LEFT * .92, Vector3(1.98, 6.32, z), .008, "iron")
		var linen := MeshInstance3D.new()
		var shade := ShaderMaterial.new()
		shade.shader = preload("res://shaders/drying_linen.gdshader")
		shade.set_shader_parameter("cloth_map", preload("res://assets/art/concrete.png"))
		shade.set_shader_parameter("phase", float(i) * 2.7)
		linen.mesh = weave
		linen.material_override = shade
		add_child(linen)
		linen.position = start - Vector3.UP * .40
		linen.rotation.z = sin(i * 11.) * .045


func coast_marker() -> void:
	var base := Vector3(-4.5, -1.7, -75.)
	var tower := MeshInstance3D.new()
	var masonry := CylinderMesh.new()
	masonry.top_radius = 1.10
	masonry.bottom_radius = 1.83
	masonry.height = 10.5
	tower.mesh = masonry
	tower.material_override = mats["wainscot"]
	add_child(tower)
	tower.position = base + Vector3.UP * 5.25
	rod(base + Vector3.UP * 10.5, base + Vector3.UP * 10.73, 1.65, "iron")
	for i in 12:
		var edge := Vector3(cos(TAU * i / 12.), 0, sin(TAU * i / 12.))
		rod(base + edge * 1.5 + Vector3.UP * 10.7, base + edge * 1.5 + Vector3.UP * 11.4, .026, "iron")
		var next := Vector3(cos(TAU * (i + 1) / 12.), 0, sin(TAU * (i + 1) / 12.))
		rod(base + edge * 1.5 + Vector3.UP * 11.4, base + next * 1.5 + Vector3.UP * 11.4, .035, "iron")
		if i % 2 == 0:
			rod(base + edge + Vector3.UP * 10.7, base + edge + Vector3.UP * 12.25, .048, "iron")
	rod(base + Vector3.UP * 11.15, base + Vector3.UP * 11.9, .42, "lamp")
	rod(base + Vector3.UP * 12.24, base + Vector3.UP * 12.47, 1.22, "iron")
