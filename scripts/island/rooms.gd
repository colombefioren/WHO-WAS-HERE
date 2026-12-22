extends "res://scripts/world/furnishings.gd"

const GUIDE = preload("res://resources/island/field_guide.tres")
const SEA = preload("res://shaders/sea.gdshader")
const VISITOR = preload("res://assets/models/visitor/mother.glb")
const WHEELCHAIR = preload("res://assets/models/wheelchair_01.glb")
var targets := {}
var floats: Array[MeshInstance3D] = []
var environment := Environment.new()
var weather := preload("res://scripts/world/atmosphere.gd").new()
var visitor: Node3D
var obstruction: Node3D
var daughter: Node3D
var living_chair: Node3D
var feed_lamp: MeshInstance3D
var water: MeshInstance3D
var moon := DirectionalLight3D.new()
var outdoor := false


func apply_quality(quality: bool) -> void:
	var advanced := RenderingServer.get_current_rendering_method() == "forward_plus"
	environment.volumetric_fog_enabled = advanced and quality and outdoor
	environment.ssao_enabled = advanced and quality
	environment.glow_enabled = quality
	moon.shadow_enabled = quality
	if is_instance_valid(weather):
		weather.visible = quality


func build(place: String, state: Dictionary, quality: bool) -> void:
	palette()
	outdoor = (
		place == "tide" or (place == "dock" and state.get("ending") != "inheritance")
	)
	# The crossing is made at night in the storm; only the landing comes at first light.
	var dawn: bool = place == "dock" and state.get("ending") != "inheritance"
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c9b8ae") if dawn else Color("8796a6")
	environment.ambient_light_energy = (.55 if dawn else .32) if outdoor else .3
	environment.fog_enabled = true
	environment.fog_sky_affect = .55
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.15
	environment.fog_density = .024 if outdoor else .010
	environment.fog_light_color = Color("7d7470") if dawn else Color("2e3a44")
	environment.volumetric_fog_enabled = quality and outdoor
	environment.volumetric_fog_density = .012
	environment.volumetric_fog_albedo = Color("9aa8b2")
	environment.volumetric_fog_length = 48
	environment.glow_enabled = true
	environment.glow_intensity = .5
	environment.glow_bloom = .03
	environment.ssao_enabled = quality
	environment.adjustment_enabled = true
	environment.adjustment_saturation = .8
	environment.adjustment_contrast = 1.06
	var atmosphere := WorldEnvironment.new()
	atmosphere.environment = environment
	add_child(atmosphere)
	moon.rotation_degrees = Vector3(-24, -45, 0)
	moon.light_color = Color("ffd2b0") if dawn else Color("a9bccf")
	moon.light_energy = (1.1 if dawn else .55) if outdoor else .3
	moon.light_volumetric_fog_energy = .8
	moon.shadow_enabled = quality
	add_child(moon)
	apply_quality(quality)
	var storm := preload("res://scripts/world/storm.gd").new()
	add_child(storm)
	storm.setup(environment, moon, dawn)
	shore()
	if outdoor:
		add_child(weather)
		weather.rain_fields()
	else:
		weather.free()
	if place == "dock":
		landing(state)
	else:
		if outdoor:
			pier()
		else:
			interior(place)
		match place:
			"tide":
				sounding_house()
			"office":
				night_office()
			"recovery":
				recovery()
			"lab":
				laboratory()
		dress(place)
		target(
			"back",
			"Return to the glasshouse" if place == "tide" else "Return through the south door",
			Vector3(0, 1.3, 7.72)
		)
		target(
			"exit",
			{
				"tide": "Take the harbour gate",
				"office": "Enter recovery",
				"recovery": "Take the chair to the laboratory",
				"lab": "Examine the writer"
			}[place],
			Vector3(0, 1.25, -6.94 if place == "lab" else -7.60)
		)
	bake_boxes(cubes)
	bake_geometry(rods, round_mesh)
	refresh(state)


func target(id: String, words: String, p: Vector3) -> void:
	targets[id] = {"words": words, "pos": p}


func shore() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(180, 180)
	plane.subdivide_width = 155
	plane.subdivide_depth = 155
	water = MeshInstance3D.new()
	water.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = SEA
	water.material_override = mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position.y = -2.20
	water.extra_cull_margin = 3.
	add_child(water)
	preload("res://scripts/world/storm.gd").far_sea(self, -2.20)
	for p in [Vector3(-16, -3, -13), Vector3(21, -2.9, 2), Vector3(-29, -3, 9)]:
		prop(
			preload("res://assets/models/coast_rocks_02.glb"), p, p.x * .16, Vector3(.28, .53, .25)
		)
	rod(Vector3(24, -2, -42), Vector3(24, 9, -42), 1.8, "concrete")
	rod(Vector3(24, 9, -42), Vector3(24, 10, -42), 1.3, "lamp")
	rod(Vector3(24, 10, -42), Vector3(24, 10.38, -42), 1.65, "iron")


func rail(a: Vector3, b: Vector3) -> void:
	var count := ceili(a.distance_to(b) / 2.)
	for i in count + 1:
		var foot := a.lerp(b, float(i) / count)
		rod(foot, foot + Vector3.UP * 1.02, .035, "rail")
	for h in [.48, 1.02]:
		rod(a + Vector3.UP * h, b + Vector3.UP * h, .032, "rail")
	var midpoint := (a + b) * .5 + Vector3.UP * .48
	body_box(midpoint, Vector3(absf(b.x - a.x) + .1, .96, absf(b.z - a.z) + .1))


func pier() -> void:
	box(Vector3(0, -.22, 0), Vector3(12, .44, 16.2), "wood", true)
	for x in [-5.9, 5.9]:
		rail(Vector3(x, 0, -8), Vector3(x, 0, 8))
		for z in [-7, -2, 3, 7]:
			rod(Vector3(x, -3, z), Vector3(x, .15, z), .22, "wood")
	rail(Vector3(-5.9, 0, 8), Vector3(5.9, 0, 8))
	rail(Vector3(-5.9, 0, -8), Vector3(5.9, 0, -8))
	box(Vector3(-3.7, 3.15, 2.2), Vector3(4.5, .17, 8.1), "iron")
	for z in [-1.7, 6.0]:
		for x in [-5.65, -1.7]:
			rod(Vector3(x, 0, z), Vector3(x, 3.14, z), .08, "iron")
	box(Vector3(-5.65, 1.48, 2.2), Vector3(.13, 2.96, 8), "service_wall", true)
	fixture(-3.5, 1.5, 3.0, true)
	light(Vector3(0, 2.5, -7), Color("edba80"), 2.2, 7.)


func interior(place: String) -> void:
	var floor_mat: String = {
		"office": "dorm_floor", "recovery": "clinic_tile", "lab": "service_floor"
	}[place]
	var wall_mat: String = {
		"office": "office_wall", "recovery": "clinic_wall", "lab": "gallery_wall"
	}[place]
	box(Vector3(0, -.15, 0), Vector3(12, .3, 16.4), floor_mat, true)
	box(Vector3(0, 3.95, 0), Vector3(12, .22, 16.4), "ceiling", true)
	for z in [-8, 8]:
		box(Vector3(0, 1.95, z), Vector3(12, 3.9, .26), wall_mat, true)
		box(Vector3(0, 1.18, z - signf(z) * .16), Vector3(1.65, 2.36, .12), "iron")
		box(Vector3(.54, 1.04, z - signf(z) * .26), Vector3(.22, .06, .09), "rail")
	for x in [-6, 6]:
		box(Vector3(x, .59, 0), Vector3(.24, 1.18, 16.1), wall_mat, true)
		box(Vector3(x, 3.58, 0), Vector3(.24, .72, 16.1), wall_mat, true)
		box(Vector3(x, 2.18, 0), Vector3(.085, 2.04, 16), "pane", true)
		for z in range(-8, 9, 2):
			box(Vector3(x, 2.18, z), Vector3(.25, 2.12, .12), "rail")
		rod(Vector3(x * .94, 3.54, -8), Vector3(x * .94, 3.54, 8), .07, "rust")
	if place == "office":
		box(Vector3(-4.3, 1.7, .2), Vector3(3.4, 3.4, .19), wall_mat, true)
	elif place == "recovery":
		box(Vector3(4.40, 1.43, .10), Vector3(3.15, 2.86, .14), "frosted", true)
	else:
		for x in [-4, 4]:
			rack(x, -6.6)
	fixture(-2, 3, 3.70, place == "office")
	fixture(2, -4, 3.70, place == "recovery")


func paper(id: String, x: float, z: float) -> void:
	table(x, z, 1.65)
	box(Vector3(x, .985, z), Vector3(.40, .017, .30), "paper", false, Vector3(0, -.13, 0))
	for i in 5:
		box(Vector3(x, 1.0, z - .075 + i * .034), Vector3(.26 - i * .014, .004, .005), "wood")
	target(id, GUIDE.records[id][0], Vector3(x, 1.05, z))


func scan(id: String, p: Vector3, angle := 0., size := 1.) -> Node3D:
	var n := prop(load("res://assets/props/%s/%s.gltf" % [id, id]), p, angle, Vector3.ONE * size)
	# Furniture standing on the floor is solid, so Paloma walks round it, not through it.
	if p.y > .05:
		return n
	var bounds := AABB()
	var first := true
	for mesh: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var placed := Transform3D()
		var node: Node = mesh
		while node != n:
			placed = (node as Node3D).transform * placed
			node = node.get_parent()
		var part := placed * mesh.get_aabb()
		bounds = part if first else bounds.merge(part)
		first = false
	if not first and bounds.size.x * bounds.size.z * size * size > .09:
		body_box(n.transform * bounds.get_center(), bounds.size * size).rotation.y = angle
	return n


func drum_reel(center: Vector3, radius: float) -> void:
	rod(center - Vector3(.035, 0, 0), center + Vector3(.035, 0, 0), radius, "rail")
	rod(center - Vector3(.14, 0, 0), center - Vector3(.03, 0, 0), radius * .74, "black")
	rod(center - Vector3(.155, 0, 0), center - Vector3(.14, 0, 0), radius, "rail")


func asset_station(id: String, title: String, x: float, z: float) -> void:
	cabinet(x, z, 2)
	clip_board(Vector3(x, 1.39, z + .12))
	target(id, title, Vector3(x, 1.22, z + .40))


func sounding_house() -> void:
	for i in 5:
		var a := i * .13
		var radius := .42 + i * .047
		for j in 32:
			var t := TAU * j / 32. + a
			var u := TAU * (j + 1) / 32. + a
			rod(
				Vector3(-4.7 + cos(t) * radius, .037, -5.2 + sin(t) * radius),
				Vector3(-4.7 + cos(u) * radius, .037, -5.2 + sin(u) * radius),
				.021,
				"wood"
			)
	scan("plastic_crate_01", Vector3(4.93, 0, 5.86), .36)
	scan("plastic_crate_01", Vector3(4.99, .35, 5.89), .21)
	for x in [-4.0, 4.0]:
		rod(Vector3(x, 0, -7.5), Vector3(x, 2.6, -7.5), .068, "iron")
		prop(preload("res://assets/models/industrial_caged_sconce.glb"), Vector3(x, 2.3, -7.46))
	paper("rubbing", -3.8, 4.2)
	chair(-4.9, 3.6, .5)
	paper("soundings", -3.8, -.45)
	paper("dispatch", 3.9, 3)
	var names := ["HOUSE", "PIER", "SEA"]
	for i in 3:
		var x := 2.0 + i * 1.14
		rod(Vector3(x, .1, -3.90), Vector3(x, 2.5, -3.90), .065, "rail")
		rod(Vector3(x - .30, .12, -3.88), Vector3(x - .30, 2.37, -3.88), .025, "rust")
		for h in 4:
			box(Vector3(x - .19, .48 + h * .45, -3.86), Vector3(.20, .025, .08), "paper")
		var bob := MeshInstance3D.new()
		bob.mesh = SphereMesh.new()
		bob.material_override = mats["signal"]
		bob.scale = Vector3(.48, .28, .48)
		bob.position = Vector3(x, .5, -3.9)
		add_child(bob)
		floats.append(bob)
		sign3(names[i], Vector3(x, 2.56, -3.91), 0, .0028)
	rod(Vector3(1.5, 2.45, -3.9), Vector3(4.8, 2.45, -3.9), .06, "iron")
	target("weights", "Work the counterweights", Vector3(3.0, 1.26, -3.77))
	chalk_marks(Vector3(-5.57, .66, .4))


func night_office() -> void:
	paper("order", -3.9, 4.0)
	chair(-4.9, 4.1, 1.1)
	paper("clock", 3.8, 4.15)
	box(Vector3(3.85, 1.37, 3.82), Vector3(.5, .82, .08), "wood")
	prop(preload("res://assets/props/wall_clock/wall_clock.gltf"), Vector3(3.85, 1.55, 3.93))
	paper("strips", 3.65, -2.7)
	recorder(4.14, -2.71)
	table(-3.4, -3.85, 1.85)
	for i in 3:
		drum_reel(Vector3(-3.9 + .47 * i, 1.17, -3.89), .20)
		rod(
			Vector3(-4.08 + i * .47, .96, -3.89),
			Vector3(-4.08 + i * .47, 1.18, -3.89),
			.037,
			"iron"
		)
	prop(preload("res://assets/models/vintage_cabinet_01.glb"), Vector3(-5.20, 0, -6.43), .25)
	scan("cardboard_box_01", Vector3(-5.1, 0, 2.3), .15)
	scan("cardboard_box_01", Vector3(-5.08, .42, 2.3), -.22, .88)
	binders(-4.51, 3.79, .957, 5)
	target("file", "Set the incident filing drum", Vector3(-3.4, 1.19, -3.53))
	paper("manual", 3.9, -6.75)
	binders(3.30, -6.91, .96, 4)
	paper_star(Vector3(-3.55, .02, 4.55))


func seated_mother(p: Vector3) -> void:
	living_chair = Node3D.new()
	add_child(living_chair)
	living_chair.position = p
	visitor = VISITOR.instantiate()
	living_chair.add_child(visitor)
	var wheelchair: Node3D = WHEELCHAIR.instantiate()
	living_chair.add_child(wheelchair)
	wheelchair.position = Vector3(0, 0, -.12)
	wheelchair.rotation.y = 0.
	light(p + Vector3(-.64, 2.15, 1.3), Color("f5d6bd"), 1.25, 3.4)
	target("mother", "Speak to the woman", p + Vector3(0, 1.22, .28))


func recovery() -> void:
	paper("trace", -3.9, 4.5)
	paper("lamp_note", 3.7, 4.)
	table(-4., .5, 1.78)
	recorder(-3.85, .48)
	drum_reel(Vector3(-4.42, 1.16, .47), .17)
	scan("medical_box", Vector3(-4.43, .97, -4.86), .17, .72)
	scan("vintage_crutches_01", Vector3(5.27, 0, -3.36), -1.04)
	scan("WetFloorSign_01", Vector3(-5.05, 0, 3.12), .5, .86)
	target("birth", "Listen to the accident recorder", Vector3(-4., 1.22, .84))
	trolley(-3.9, -4.9)
	rod(Vector3(-4.2, 1.02, -4.9), Vector3(-3.74, 1.02, -4.9), .032, "signal")
	target("trolley", "Search the service trolley", Vector3(-3.88, 1.08, -4.8))
	asset_station("power", "Inspect the chair lift feed", 3.92, -6.35)
	feed_lamp = MeshInstance3D.new()
	feed_lamp.mesh = SphereMesh.new()
	feed_lamp.scale = Vector3(.10, .10, .10)
	add_child(feed_lamp)
	feed_lamp.position = Vector3(3.93, 1.35, -5.99)
	seated_mother(Vector3(3.75, .02, -2.57))
	box(Vector3(3.16, .035, -1.99), Vector3(.37, .065, .35), "iron")
	rod(Vector3(3.16, .06, -1.99), Vector3(3.16, .42, -1.99), .062, "steel")
	for x in [3.12, 4.41]:
		rod(Vector3(x, .05, -2.76), Vector3(x, .43, -1.96), .047, "rail")
	obstruction = MeshInstance3D.new()
	var beam := BoxMesh.new()
	beam.size = Vector3(1.82, .13, .14)
	(obstruction as MeshInstance3D).mesh = beam
	(obstruction as MeshInstance3D).material_override = mats["rust"]
	add_child(obstruction)
	obstruction.position = Vector3(3.72, .48, -1.98)
	obstruction.rotation.z = -.16
	cot(-3.8, -2.25, true)


func laboratory() -> void:
	asset_station("backup", GUIDE.records.backup[0], -3.93, 3.35)
	seated_mother(Vector3(3.74, 0, 3.02))
	asset_station("bridge", "Work the relief circuit", -3.8, -2.8)
	cot(2.65, -3.5)
	scan("chemistry_set", Vector3(-4.46, 1.04, 3.4), .22, .58)
	prop(
		preload("res://assets/models/industrial_microscope.glb"),
		Vector3(-3.87, 1.06, -2.88),
		-.2,
		Vector3.ONE * .72
	)
	for z in [-4.4, -1.5]:
		box(Vector3(5.14, 1.1, z), Vector3(.62, 2.20, .9), "iron", true)
		vent(Vector3(5.14, 1.5, z + .49))
	terminal(0, -7.33)
	cable(Vector3(2.65, .58, -3.45), Vector3(.30, .69, -7.28), .50)
	cable(Vector3(3.74, .4, 3.), Vector3(-3.65, .56, -2.9), .32)
	fixture(0, -6.65, 3.7, true)


func landing(state: Dictionary) -> void:
	var inheritance: bool = state.get("ending", "") == "inheritance"
	if inheritance:
		interior("lab")
		cot(-2.2, -3)
		daughter = preload("res://scripts/island/reunion.gd").new()
		add_child(daughter)
		daughter.position = Vector3(0, 0, -2.94)
		daughter.rotation.y = PI
		daughter.pose(.3, 0., false, true)
		target("passenger", "Reach for her hand", Vector3(0, 1.3, -2.68))
		return
	box(Vector3(0, -.2, 0), Vector3(4.4, .4, 13.2), "wood", true)
	for x in [-2.15, 2.15]:
		rail(Vector3(x, 0, -6.5), Vector3(x, 0, 6.5))
		box(Vector3(x, -.78, 0), Vector3(.17, 1.6, 13.0), "iron")
	rail(Vector3(-2.15, 0, 6.5), Vector3(2.15, 0, 6.5))
	rail(Vector3(-2.15, 0, -6.5), Vector3(2.15, 0, -6.5))
	for x in [-1.85, 1.85]:
		rod(Vector3(x, .04, 2.6), Vector3(x, 2.66, 2.6), .048, "rail")
	box(Vector3(0, 2.70, 3.9), Vector3(4.35, .12, 3.4), "iron")
	box(Vector3(0, .37, -3.92), Vector3(3.0, .14, .63), "wood", true)
	prop(VISITOR, Vector3(.15, 0, -3.87), 0.)
	target("passenger", "Reach for her hand", Vector3(.1, 1.23, -2.88))
	small_passenger(Vector3(-1.35, .02, -4.9))
	light(Vector3(.5, 2.4, -3), Color("e9c3a0"), 2., 6.)


func refresh(state: Dictionary) -> void:
	if not floats.is_empty():
		var values: Array = state.get("weights", [1, 2, 0])
		for i in 3:
			floats[i].position.y = .48 + float(values[i]) * .45
	if is_instance_valid(obstruction):
		obstruction.visible = not state.get("freed", false)
		if state.get("rescued"):
			living_chair.position.y = .08
	if is_instance_valid(feed_lamp):
		feed_lamp.material_override = mats["go"] if state.get("lift") else mats["stop"]


## Mara's trail across the island: what a child leaves for the one person she expects to
## follow her. Chalk at her own height on the shelter wall: an arrow, a little boat, an M.
func chalk_marks(p: Vector3) -> void:
	var chalk := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(.62, .31)
	chalk.mesh = quad
	var dust := StandardMaterial3D.new()
	dust.albedo_texture = preload("res://assets/art/chalk_trail.png")
	dust.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust.roughness = 1.
	chalk.material_override = dust
	chalk.position = p
	# Drawn on the shelter wall, facing the deck.
	chalk.rotation.y = PI * .5
	add_child(chalk)
	target("chalk", GUIDE.records.chalk[0], p)


## A paper star dropped where a child crawled under a desk to fold it.
func paper_star(p: Vector3) -> void:
	var star := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(.09, .035, .09)
	star.mesh = prism
	star.material_override = mats["paper"]
	star.position = p
	star.rotation = Vector3(PI * .5, .4, 0)
	add_child(star)
	var second := star.duplicate()
	second.rotation = Vector3(PI * .5, .4 + PI, 0)
	second.position = p + Vector3(0, .004, 0)
	add_child(second)
	target("star", GUIDE.records.star[0], p + Vector3(0, .05, 0))


## Mara, waiting at the bow in the oilskin the woman put on her: a small figure standing at
## the rail, turned to watch for whoever she is waiting for.
func small_passenger(p: Vector3) -> void:
	var child := preload("res://scripts/player/paloma_model.gd").new()
	add_child(child)
	child.position = p
	child.scale = Vector3.ONE * .7
	child.rotation.y = PI * .85
	child.pose(.3, 0., false, true)
	for mesh: MeshInstance3D in child.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.get_surface_override_material_count():
			var worn := mesh.get_active_material(i) as StandardMaterial3D
			if worn == null:
				continue
			var oilskin := worn.duplicate() as StandardMaterial3D
			if worn.albedo_texture == preload("res://assets/models/paloma_ward_issue.jpg"):
				# Red rain trousers painted on the body; skin and hair keep their colour.
				oilskin.albedo_texture = preload("res://assets/models/mara_oilskin.jpg")
			elif worn.resource_name == "Observation cotton":
				# The tunic becomes the woman's oilskin coat, glossy with rain.
				oilskin.albedo_texture = null
				oilskin.albedo_color = Color("8f2318")
			else:
				continue
			oilskin.roughness = .3
			oilskin.clearcoat_enabled = true
			oilskin.clearcoat = .6
			mesh.set_surface_override_material(i, oilskin)
	target("mara_boat", GUIDE.records.mara_boat[0], p + Vector3(0, .95, 0))


## What was left lying about in each place: the harbour's floats and crates, the director's
## lamp, wireless and shelves, the spare beds in recovery and the tool carts in the
## laboratory. Poly Haven models (CC0), placed clear of the walkway down the middle.
func dress(place: String) -> void:
	match place:
		"tide":
			scan("lifebuoy", Vector3(5.82, .95, 1.1), -PI * .5)
			scan("ocean_buoy", Vector3(10.5, -2.05, -9.), .4)
			scan("ocean_buoy", Vector3(-12., -2.1, 5.5), 1.9)
			scan("wooden_crate_01", Vector3(4.6, 0, -6.7), .2)
			scan("wooden_crate_01", Vector3(4.65, .35, -6.68), -.1)
			scan("metal_toolbox", Vector3(3.4, 0, -6.95), .5)
			scan("Lantern_01", Vector3(4.25, .97, 3.25), .3)
			scan("wooden_bucket_01", Vector3(-1.55, 0, 6.7), .8)
		"office":
			scan("desk_lamp_arm_01", Vector3(-3.3, .97, 4.2), PI * .85)
			scan("binder_notebook", Vector3(-4.35, .975, 3.75), .2)
			scan("wooden_bookshelf_worn", Vector3(-5.6, 0, -1.6), PI * .5)
			scan("drawer_cabinet", Vector3(5.6, 0, -4.6), -PI * .5)
			scan("side_table_01", Vector3(5.4, 0, 1.2), -PI * .5)
			scan("vintage_radio_transceiver", Vector3(5.4, .55, 1.2), -PI * .5)
			scan("metal_stool_01", Vector3(2.9, 0, -2.1), .4)
			scan("hanging_industrial_lamp", Vector3(-3.8, 3.84, 4.0))
		"recovery":
			scan("old_bed_frame", Vector3(5.3, 0, 6.2))
			scan("side_table_01", Vector3(5.2, 0, -1.2), -PI * .5)
			scan("bleach_bottle", Vector3(5.15, .55, -1.25), .4)
			scan("industrial_storage_cart", Vector3(-5.3, 0, 6.3), PI * .5)
			scan("hanging_industrial_lamp", Vector3(3.75, 3.84, -2.6))
		"lab":
			scan("tool_cart", Vector3(-5.3, 0, .3), PI * .5)
			scan("metal_tool_chest", Vector3(-5.5, 0, -4.7), PI * .5)
			scan("metal_stool_01", Vector3(1.6, 0, -2.5), .3)
			scan("hanging_industrial_lamp", Vector3(3.74, 3.84, 3.02))
			scan("hanging_industrial_lamp", Vector3(2.65, 3.84, -3.5))
