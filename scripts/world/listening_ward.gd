extends "res://scripts/world/lockdown.gd"

var doors := {}
## The red lamp over each door, lit while the door is held by the lockdown.
var door_lamps := {}
var release_cover: Node3D
var release_handle: Node3D
var intercom_lamp: StandardMaterial3D
var bell_figure: Node3D
var intercom_blink: Tween
var exposure_head := Node3D.new()
var arrest_grille := Node3D.new()
var scan_light := SpotLight3D.new()
var exposure_lamp: OmniLight3D
var environment: Environment
var weather := preload("res://scripts/world/atmosphere.gd").new()
var sunlight: DirectionalLight3D
# Wall, lower wall, floor and lower-wall height for each wing.
const STYLES := {
	"clinic": ["clinic_wall", "clinic_tile", "floor", 1.55],
	"hall": ["hall_wall", "wainscot", "hall_floor", 1.25],
	"dorm": ["dorm_wall", "wainscot", "dorm_floor", 1.0],
	"office": ["office_wall", "wainscot", "office_floor", 1.25],
	"service": ["service_wall", "service_wall", "service_floor", 0.0],
	"gallery": ["gallery_wall", "service_wall", "service_floor", 0.9],
	"archive": ["office_wall", "clinic_tile", "office_floor", 1.2],
}
var style: Array = STYLES["hall"]


func _ready() -> void:
	palette()
	sky_and_sea()
	add_child(weather)
	weather.rain_fields()
	room(Vector2(0, 9), Vector2(8, 8), ["n"], ["e"], 3.95, "clinic")
	room(Vector2.ZERO, Vector2(9.6, 10), ["n", "s", "e", "w"], [], 5.1, "hall")
	room(Vector2(-10, 0), Vector2(10.4, 10), ["e"], ["w"], 4.1, "dorm")
	room(Vector2(10, 0), Vector2(10.4, 10), ["w"], ["e"], 4.5, "office")
	# The relay has no windows: without power it is black inside.
	room(Vector2(0, -10), Vector2(9.6, 10), ["n", "s"], [], 4.8, "service")
	room(Vector2(0, -21), Vector2(12, 12), ["n", "s"], ["w", "e"], 8.9, "gallery")
	room(Vector2(0, -31), Vector2(9.6, 8), ["s", "n"], [], 4.65, "archive")
	observation()
	records_and_residence()
	relay_and_gallery()
	archive()
	conservatory()
	door("glass_door", "Specimen house", -35.)
	target("rinse", "Turn the rinse rack", Vector3(-2.85, 1.05, -38.9))
	target("balance", "Use the specimen balance", Vector3(2.85, 1.16, -38.9))
	target("envelope", "Read the seed envelope", Vector3(-2.10, 1.02, -42.84), true)
	target("specimen", "Examine the pressed fern", Vector3(2.28, 1.0, -47.55), true)
	target("lightframe", "Lift the contact frame", Vector3(.45, 1.10, -50.60))
	prop(preload("res://assets/models/vintage_cabinet_01.glb"), Vector3(2.78, 0, 11.98), PI)
	body_box(Vector3(2.78, 1., 11.98), Vector3(1.94, 2., .53))
	prop(preload("res://assets/models/industrial_caged_sconce.glb"), Vector3(.98, 2.35, 5.16))
	prop(preload("res://assets/models/industrial_caged_sconce.glb"), Vector3(1.38, 2.3, -4.84))
	set_dressing()
	aftermath(doors["relay_door"])
	build_exposure_head()
	scan_light.visible = false
	set_lockdown({})
	bake_boxes(cubes)
	bake_geometry(rods, round_mesh)


func sky_and_sea() -> void:
	environment = Environment.new()
	environment.background_color = Color("849493")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("a1b0b3")
	environment.ambient_light_energy = .15
	environment.glow_enabled = true
	environment.glow_intensity = .55
	environment.glow_bloom = .04
	environment.glow_hdr_threshold = 1.1
	environment.ssr_max_steps = 48
	environment.ssr_fade_in = .2
	environment.ssr_depth_tolerance = .3
	# Indoors nothing should mirror the open sky: wet floors reflect only what SSR finds.
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.fog_enabled = true
	environment.fog_light_color = Color("6f7f80")
	environment.fog_density = .008
	environment.fog_sky_affect = .36
	environment.volumetric_fog_density = .02
	environment.volumetric_fog_sky_affect = .24
	environment.volumetric_fog_albedo = Color("bccbd0")
	environment.volumetric_fog_anisotropy = .3
	environment.volumetric_fog_length = 42
	environment.volumetric_fog_ambient_inject = .24
	environment.ssao_radius = .7
	environment.ssao_intensity = 2.0
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# Storm light drained of colour: the ward should feel cold before anything is found.
	environment.adjustment_enabled = true
	environment.adjustment_saturation = .74
	environment.adjustment_contrast = 1.07
	var w := WorldEnvironment.new()
	w.environment = environment
	add_child(w)
	# Moonlight through storm cloud: what little comes in at the windows is cold and grey.
	# The storm takes it over to throw the lightning in at the same windows.
	sunlight = DirectionalLight3D.new()
	add_child(sunlight)
	sunlight.rotation_degrees = Vector3(-28, -48, 0)
	sunlight.light_color = Color("aebfd0")
	sunlight.light_energy = .7
	sunlight.light_volumetric_fog_energy = .7
	sunlight.shadow_enabled = true
	sunlight.directional_shadow_max_distance = 85
	var storm := preload("res://scripts/world/storm.gd").new()
	add_child(storm)
	storm.setup(environment, sunlight)
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(240, 240)
	plane.subdivide_width = 239
	plane.subdivide_depth = 239
	sea.mesh = plane
	var water := ShaderMaterial.new()
	water.shader = preload("res://shaders/sea.gdshader")
	sea.material_override = water
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.extra_cull_margin = 3.
	add_child(sea)
	sea.position = Vector3(0, -1.85, -23)
	preload("res://scripts/world/storm.gd").far_sea(self, -1.85)
	# Low skerries give the swell an intermittent waterline through the ward windows.
	var reefs := [
		Vector3(18, -3.1, 4),
		Vector3(27, -3.7, 9),
		Vector3(42, -4.1, -11),
		Vector3(-26, -3.8, -19),
		Vector3(-40, -3.5, 4),
		Vector3(54, -4., -39)
	]
	# Broad intertidal shelves surround the observation wing. The vertical cliff
	# scan is reserved for the distant headlands where its cut edge is submerged.
	for i in 2:
		var shelf := prop(ROCK, reefs[i] + Vector3(2., .42 + i * .35, -1.), -.52 + i * 1.71, Vector3(.33, .54, .29))
		for stone: MeshInstance3D in shelf.find_children("*", "MeshInstance3D", true, false):
			var surface := stone.get_active_material(0) as StandardMaterial3D
			if surface:
				var wet := surface.duplicate() as StandardMaterial3D
				wet.albedo_color = Color("889296")
				wet.roughness = .62
				stone.set_surface_override_material(0, wet)
	for i in range(2, reefs.size()):
		prop(
			preload("res://assets/models/rock_face_02.glb"),
			reefs[i],
			i * 1.85,
			Vector3(2.3 + i * .42, 1.32 + .23 * (i % 3), 1.72 + i * .48)
		)


func room(center: Vector2, extent: Vector2, openings: Array, windows: Array, height: float, finish: String) -> void:
	var x := center.x
	var z := center.y
	style = STYLES[finish]
	box(Vector3(x, -.145, z), Vector3(extent.x, .29, extent.y), style[2], true)
	box(Vector3(x, height + .12, z), Vector3(extent.x, .24, extent.y), "ceiling", true)
	for side in ["n", "s", "w", "e"]:
		var across: bool = side in ["n", "s"]
		var length := extent.x if across else extent.y
		var edge := Vector3(x, 0, z)
		var tangent := Vector3.RIGHT if across else Vector3.BACK
		var normal: Vector3 = {"n": Vector3.FORWARD, "s": Vector3.BACK, "w": Vector3.LEFT, "e": Vector3.RIGHT}[side]
		edge += normal * (extent.y if across else extent.x) * .5
		if side in openings:
			var gap := 2.25
			for j in [-1, 1]:
				var part := (length - gap) * .5
				wall(edge + tangent * j * (gap + part) * .5, across, part, 0, height)
				var jamb: Vector3 = edge + tangent * j * (gap * .5 + .03)
				box(jamb + Vector3.UP * 1.58, Vector3(.16, 3.16, .36) if across else Vector3(.36, 3.16, .16), "iron")
			wall(edge, across, gap, 3.13, height)
		elif side in windows:
			wall(edge, across, length, 0, .83)
			wall(edge, across, length, height - .63, height)
			var count := int(length / 1.45)
			for j in count + 1:
				var p := edge + tangent * (float(j) / count - .5) * length
				box(
					p + Vector3.UP * (height + .20) * .5,
					Vector3(.15, height - 1.43, .25) if across else Vector3(.25, height - 1.43, .15),
					"iron"
				)
			# Wired glass, with every fourth or so pane blown out by the storm.
			for j in count:
				if (j * 7 + int(absf(x + z) * 3.)) % 4 == 1:
					continue
				var mid := edge + tangent * ((j + .5) / count - .5) * length + Vector3.UP * (.83 + height - .63) * .5
				var span := length / count - .16
				box(mid, Vector3(span, height - 1.46, .02) if across else Vector3(.02, height - 1.46, span), "pane")
			var rail_height := height * .62
			box(edge + Vector3.UP * rail_height, Vector3(length, .072, .13) if across else Vector3(.13, .072, length), "rail")
			body_box(edge + Vector3.UP * height * .5, Vector3(length, height, .12) if across else Vector3(.12, height, length))
			light(edge - normal * .9 + Vector3.UP * 2.3, Color("cadae0"), 1.7, 8)
		else:
			wall(edge, across, length, 0, height)
	# Paired service pipes follow the span below the ceiling.
	for off in [.44, .69]:
		rod(
			Vector3(x - extent.x * .5 + off, height - .4, z - extent.y * .5),
			Vector3(x - extent.x * .5 + off, height - .4, z + extent.y * .5),
			.075,
			"rail"
		)
	structure(center, extent, height)


## Corner piers, a cornice and ceiling beams break each room into structural bays.
func structure(center: Vector2, extent: Vector2, height: float) -> void:
	var half := Vector3(extent.x * .5, 0, extent.y * .5)
	var c := Vector3(center.x, 0, center.y)
	for sx in [-1., 1.]:
		for sz in [-1., 1.]:
			var corner := c + Vector3(sx * (half.x - .27), height * .5, sz * (half.z - .27))
			box(corner, Vector3(.54, height, .54), style[0], true)
			box(Vector3(corner.x, .09, corner.z), Vector3(.6, .18, .6), "iron")
	for sx in [-1., 1.]:
		box(c + Vector3(sx * (half.x - .17), height - .14, 0), Vector3(.34, .28, extent.y), style[0])
	for sz in [-1., 1.]:
		box(c + Vector3(0, height - .14, sz * (half.z - .17)), Vector3(extent.x, .28, .34), style[0])
	var beams := maxi(1, int(extent.y / 3.4))
	for i in beams:
		var bz := -half.z + extent.y * (i + 1.) / (beams + 1.)
		box(c + Vector3(0, height - .2, bz), Vector3(extent.x, .4, .34), "ceiling")


func wall(p: Vector3, across: bool, length: float, bottom: float, top: float) -> void:
	var s := Vector3(length, top - bottom, .18) if across else Vector3(.18, top - bottom, length)
	box(p + Vector3.UP * (bottom + top) * .5, s, style[0], true)
	if bottom == 0.:
		var trim := minf(float(style[3]), top)
		if trim > 0.:
			box(p + Vector3.UP * trim * .5, Vector3(length, trim, .204) if across else Vector3(.204, trim, length), style[1])
			box(p + Vector3.UP * (trim - .03), Vector3(length, .06, .222) if across else Vector3(.222, .06, length), "rust")
		box(p + Vector3.UP * .09, Vector3(length, .18, .227) if across else Vector3(.227, .18, length), "iron")


func door(id: String, title: String, z: float) -> void:
	var b := body_box(Vector3(0, 1.54, z), Vector3(2.17, 3.08, .16))
	var slab := MeshInstance3D.new()
	slab.mesh = box_mesh
	slab.scale = Vector3(2.17, 3.08, .16)
	slab.material_override = mats["wainscot"]
	b.add_child(slab)
	for j in [-1, 1]:
		var stripe := MeshInstance3D.new()
		stripe.mesh = box_mesh
		stripe.material_override = mats["rust"]
		stripe.scale = Vector3(2.12, .11, .022)
		b.add_child(stripe)
		stripe.position = Vector3(0, -.38, j * .09)
		var slit := MeshInstance3D.new()
		slit.mesh = box_mesh
		slit.material_override = mats["black"]
		slit.scale = Vector3(.66, .20, .023)
		b.add_child(slit)
		slit.position = Vector3(.27, .51, j * .09)
	doors[id] = b
	var lamp := MeshInstance3D.new()
	lamp.mesh = box_mesh
	lamp.scale = Vector3(.2, .085, .05)
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	lamp.material_override = glow
	add_child(lamp)
	lamp.position = Vector3(-.78, 3.2, z + .12)
	door_lamps[id] = lamp
	target(id, title, Vector3(0, 1.45, z + .18))
	plate("door_" + id, Vector3(0, 3.42, z + .1), Vector3.BACK, .3, .012 * sin(z * 3.1))


func set_door(id: String, opened: bool, animate := false) -> void:
	var b: StaticBody3D = doors[id]
	b.collision_layer = 0 if opened else 1
	var x := 2.25 if opened else 0.0
	var glow: StandardMaterial3D = door_lamps[id].material_override
	glow.albedo_color = Color("2d4a32") if opened else Color("8c2a1e")
	glow.emission = Color("3f7a4a") if opened else Color("ff3b24")
	glow.emission_energy_multiplier = .6 if opened else 2.4
	if animate:
		create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(b, "position:x", x, .72)
	else:
		b.position.x = x


func observation() -> void:
	cot(-2.25, 9.1)
	var band := MeshInstance3D.new()
	var loop := CylinderMesh.new()
	loop.top_radius = .083
	loop.bottom_radius = .083
	loop.height = .039
	loop.cap_top = false
	loop.cap_bottom = false
	band.mesh = loop
	var stock: StandardMaterial3D = mats["paper"].duplicate()
	stock.cull_mode = BaseMaterial3D.CULL_DISABLED
	band.material_override = stock
	add_child(band)
	band.position = Vector3(-2.03, .778, 8.72)
	band.scale = Vector3(1., 1., .66)
	box(Vector3(-2.13, .763, 8.735), Vector3(.095, .005, .04), "paper", false, Vector3(0, .16, 0))
	target("band", "Read the band", Vector3(-2.07, .8, 8.72), true)
	# The night's chart hangs from the foot rail.
	clip_board(Vector3(-2.25, .78, 10.25))
	target("chart", "Read the chart at the foot of the bed", Vector3(-2.25, .8, 10.29), true)
	chair(2.7, 7.2, -.32)
	supper(-1.25, 8.45)
	# Left of the door, clear of the leaf as it slides right into its pocket.
	release_panel(Vector3(-1.66, 1.3, 5.115))
	intercom(Vector3(-2.95, 1.42, 5.11))
	fixture(-1., 8.3, 3.72, true)
	stencil("stencil_observation", Vector3(-2.28, 2.3, 5.1), Vector3.BACK, 1.5)
	door("ward_door", "Observation release", 5)
	# Someone pulled a sheet over the orderly in the hall; his badge is still clipped on.
	target("rook", "Lift the corner of the sheet", Vector3(-2.4, .42, -3.4), true)
	fire_point(Vector3(-1.85, 1.35, -4.885))
	plate("way_residence", Vector3(-2.68, 2.55, -4.9), Vector3.BACK, .26, .01)
	plate("way_records", Vector3(2.7, 2.55, -4.9), Vector3.BACK, .26, -.006)
	fixture(1.5, .8, 4.7, false, true)
	cabinet(3.9, -3.85, 2)
	chair(-3.4, 3.8, .24)
	chair(-2.5, 3.9, .04)
	table(2.85, 3.7)
	recorder(2.85, 3.7)
	target("station", "Record a personal checkpoint", Vector3(2.85, 1.13, 3.7))


## A bedside table with the supper nobody ate. The spoon is the first thing Paloma can carry.
func supper(x: float, z: float) -> void:
	box(Vector3(x, .3, z), Vector3(.48, .6, .42), "wood", true)
	box(Vector3(x, .612, z), Vector3(.42, .018, .3), "enamel")
	var bowl := CylinderMesh.new()
	bowl.top_radius = .075
	bowl.bottom_radius = .048
	bowl.height = .05
	piece(self, bowl, mats["enamel"], Vector3(x - .07, .646, z + .02))
	var broth := CylinderMesh.new()
	broth.top_radius = .066
	broth.bottom_radius = .066
	broth.height = .004
	piece(self, broth, mats["broth"], Vector3(x - .07, .662, z + .02))
	var cup := CylinderMesh.new()
	cup.top_radius = .036
	cup.bottom_radius = .031
	cup.height = .085
	piece(self, cup, mats["enamel"], Vector3(x + .12, .664, z - .07))
	# A folded napkin under the spoon, so the steel stands out against the rusty tray.
	piece(self, box_mesh, mats["linen"], Vector3(x + .07, .623, z + .07), Vector3(.25, .004, .11), Vector3(0, .5, 0))
	keepsake("spoon", Vector3(x + .07, .624, z + .07), .5)
	target("spoon", "Take the spoon", Vector3(x + .07, .64, z + .07))


## The manual release beside the observation door: a screwed cover over a red pull handle.
func release_panel(p: Vector3) -> void:
	box(p, Vector3(.36, .46, .05), "iron")
	release_cover = Node3D.new()
	add_child(release_cover)
	release_cover.position = p + Vector3(0, 0, .033)
	piece(release_cover, box_mesh, mats["signal"], Vector3.ZERO, Vector3(.32, .42, .016))
	var screw := CylinderMesh.new()
	screw.top_radius = .011
	screw.bottom_radius = .011
	screw.height = .008
	for corner in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
		piece(release_cover, screw, mats["steel"], Vector3(corner.x * .13, corner.y * .17, .01), Vector3.ONE, Vector3(PI / 2, 0, 0))
	var words := sign3("EMERGENCY\nRELEASE", Vector3(0, .08, .009), 0., .0011, Color("f4e7cf"))
	words.reparent(release_cover, false)
	words.position = Vector3(0, .07, .009)
	release_handle = Node3D.new()
	add_child(release_handle)
	release_handle.position = p + Vector3(0, -.12, .03)
	piece(release_handle, box_mesh, mats["signal"], Vector3(0, .09, 0), Vector3(.045, .18, .04))
	piece(release_handle, box_mesh, mats["signal"], Vector3(0, .18, .0), Vector3(.15, .035, .045))
	release_handle.visible = false
	target("release_panel", "Open the release panel", p + Vector3(0, 0, .06))


## A wall intercom to the night desk: a speaker grille, a call button and a lamp that blinks while it rings.
func intercom(p: Vector3) -> void:
	box(p, Vector3(.22, .3, .045), "enamel")
	for i in 6:
		box(p + Vector3(0, .07 - i * .022, .025), Vector3(.15, .008, .01), "black")
	box(p + Vector3(0, -.1, .025), Vector3(.05, .035, .015), "signal")
	intercom_lamp = StandardMaterial3D.new()
	intercom_lamp.albedo_color = Color("3d2a1c")
	intercom_lamp.emission = Color("ffb347")
	piece(self, SphereMesh.new(), intercom_lamp, p + Vector3(.075, -.1, .025), Vector3.ONE * .022)
	target("intercom", "Press the intercom", p + Vector3(0, 0, .05))


## Rings the intercom while someone is calling: the lamp blinks twice with each buzz.
func ring(on: bool, buzz := Callable()) -> void:
	if intercom_blink:
		intercom_blink.kill()
	intercom_lamp.emission_enabled = on
	targets["intercom"].name = "Answer the intercom" if on else "Press the intercom"
	if not on:
		return
	intercom_blink = create_tween().set_loops()
	if buzz.is_valid():
		intercom_blink.tween_callback(buzz)
	for blink in 2:
		intercom_blink.tween_property(intercom_lamp, "emission_energy_multiplier", 3., .05)
		intercom_blink.tween_interval(.4)
		intercom_blink.tween_property(intercom_lamp, "emission_energy_multiplier", 0., .05)
		intercom_blink.tween_interval(.2)
	intercom_blink.tween_interval(2.2)


## June Bell's night desk: a glazed booth in the corner of Records. She has barricaded
## herself inside. The player only ever sees her shadow, thrown onto the frosted glass by
## the lamp on her desk.
func night_desk() -> void:
	var west := 12.25
	var north := 1.45
	var east := 15.1
	var south := 4.9
	var hatch := Vector2(2.85, 3.35)
	var door := Vector2(13.2, 14.1)
	frost_wall(Vector3(west, 0, north), Vector3(west, 0, hatch.x))
	frost_wall(Vector3(west, 0, hatch.y), Vector3(west, 0, south))
	frost_wall(Vector3(west, 0, north), Vector3(door.x, 0, north))
	frost_wall(Vector3(door.y, 0, north), Vector3(east, 0, north))
	# The booth door stands open a crack: it swings in a hand's width and stops dead against
	# the filing cabinet Bell pushed across it, whose cream drawers show through the gap.
	var leaf_x := (door.x + door.y) * .5
	var leaf := door.y - door.x
	var swing := .55
	var hinge := Vector3(door.x, 0, north)
	var along := Vector3(cos(swing), 0, sin(swing))
	var outward := Vector3(sin(swing), 0, -cos(swing))
	var turn := Vector3(0, -swing, 0)
	box(hinge + along * leaf * .5 + Vector3.UP * 1.05, Vector3(leaf, 2.1, .05), "wainscot", true, turn)
	box(hinge + along * leaf * .5 + outward * .03 + Vector3.UP * 1.45, Vector3(.32, .4, .01), "pane", false, turn)
	box(hinge + along * (leaf - .1) + outward * .05 + Vector3.UP * 1.0, Vector3(.04, .12, .04), "rail", false, turn)
	box(Vector3(leaf_x, 2.3, north), Vector3(leaf, .4, .06), "frosted")
	box(Vector3(leaf_x, 2.1, north), Vector3(leaf + .06, .06, .1), "iron")
	var edge := hinge + along * leaf
	var stop := Vector3(edge.x + .16, 0, edge.z + .345)
	box(stop + Vector3.UP * .78, Vector3(.6, 1.56, .68), "enamel", true)
	for i in 3:
		var y := .27 + i * .5
		box(stop + Vector3(0, y, -.355), Vector3(.52, .44, .03), "rail")
		box(stop + Vector3(0, y + .05, -.38), Vector3(.18, .05, .025), "black")
		box(stop + Vector3(0, y + .14, -.375), Vector3(.2, .06, .02), "paper")
	# Spill from the desk lamp catches the cabinet's face in the gap.
	var spill := light(stop + Vector3(-.2, 1.7, -.75), Color("ffbf7a"), .55, 1.6, false)
	spill.distance_fade_enabled = false
	target("night_door", "Try the night office door", hinge + along * (leaf - .12) + outward * .14 + Vector3.UP * 1.05)
	# The hatch: a sliding pane over a steel counter, open only at the tray slot.
	var mid := (hatch.x + hatch.y) * .5
	var width := hatch.y - hatch.x
	box(Vector3(west, .5, mid), Vector3(.1, 1., width), "wainscot", true)
	box(Vector3(west, 1.79, mid), Vector3(.06, 1.42, width), "frosted")
	body_box(Vector3(west, 1.75, mid), Vector3(.1, 1.5, width))
	for z in [hatch.x, hatch.y]:
		box(Vector3(west, 1.75, z), Vector3(.12, 1.5, .04), "iron")
	box(Vector3(west, 1.08, mid), Vector3(.12, .03, width), "iron")
	box(Vector3(west - .14, .99, mid), Vector3(.26, .03, width + .06), "steel", true)
	box(Vector3(west + .05, 1.02, mid), Vector3(.2, .02, width - .1), "steel")
	sign3("NIGHT DESK", Vector3(west - .07, 2.3, mid), -PI / 2, .0034, Color("e6dcc4"))
	target("hatch", "Talk to Bell through the hatch", Vector3(west - .12, 1.25, mid))
	# Inside: her desk under the window, a chair, and the lamp she has kept burning.
	box(Vector3(14.65, .74, 3.2), Vector3(.75, .05, 2.4), "wood", true)
	box(Vector3(14.65, .37, 3.2), Vector3(.65, .7, 2.3), "wainscot")
	box(Vector3(13.85, .44, mid), Vector3(.48, .05, .46), "wood")
	box(Vector3(13.85, .22, mid), Vector3(.06, .44, .06), "iron")
	box(Vector3(13.5, .25, mid + .55), Vector3(.4, .5, .4), "wainscot")
	var lamp := light(Vector3(14.75, 1.12, mid + .2), Color("ffbf7a"), 1.6, 5., true)
	lamp.light_volumetric_fog_energy = .4
	lamp.distance_fade_enabled = false
	# Bell herself, sitting with her bad leg up on a box: a dark figure, never seen clearly.
	var shade := StandardMaterial3D.new()
	shade.albedo_color = Color("141716")
	shade.roughness = 1.
	bell_figure = prop(load("res://assets/models/casualties/casualty_seated.glb"), Vector3(13.95, .46, mid), -PI / 2)
	for part: MeshInstance3D in bell_figure.find_children("*", "MeshInstance3D", true, false):
		part.material_override = shade
	var breath := create_tween().set_loops()
	breath.tween_property(bell_figure, "rotation:z", .035, 2.1).set_trans(Tween.TRANS_SINE)
	breath.tween_property(bell_figure, "rotation:z", -.01, 2.4).set_trans(Tween.TRANS_SINE)


## A straight run of booth partition from a to b: a solid panel to waist height, then frosted glass.
func frost_wall(a: Vector3, b: Vector3) -> void:
	var mid := (a + b) * .5
	var along_x := absf(b.x - a.x) > absf(b.z - a.z)
	var length := a.distance_to(b)
	var size := Vector3(length, 0, .1) if along_x else Vector3(.1, 0, length)
	box(mid + Vector3.UP * .5, size + Vector3.UP, "wainscot", true)
	box(mid + Vector3.UP * 1.75, size + Vector3.UP * 1.5 - (Vector3(0, 0, .04) if along_x else Vector3(.04, 0, 0)), "frosted")
	body_box(mid + Vector3.UP * 1.75, size + Vector3.UP * 1.5)
	box(mid + Vector3.UP * 2.53, size + Vector3(0, .06, .04) if along_x else size + Vector3(.04, .06, 0), "iron")
	box(mid + Vector3.UP * 1.02, size + Vector3(0, .04, .04) if along_x else size + Vector3(.04, .04, 0), "iron")


## Shows the release as found, unscrewed, or pulled.
func set_release(opened: bool, pulled: bool) -> void:
	release_cover.visible = not opened
	release_handle.visible = opened
	release_handle.rotation.x = .9 if pulled else 0.
	targets["release_panel"].name = "Pull the red handle" if opened else "Open the release panel"


func records_and_residence() -> void:
	# Four beds, numbered on cards at their feet. Only Mara's, by the window, was slept in.
	for bed in [["06", -12.8, -2.8], ["07", -7.4, -2.8], ["08", -7.4, 2.75], ["09", -12.8, 2.75]]:
		cot(bed[1], bed[2], bed[0] == "06")
		bed_card(bed[0], Vector3(bed[1], .84, bed[2] + 1.1))
	target("mara_bed", "Look at bed 06", Vector3(-12.8, .85, -2.25), true)
	target("inez_bed", "Look at bed 09", Vector3(-12.8, .85, 3.25), true)
	# Mara drew the people she knew on the ward and pinned them over her bed. Inez left a
	# drawing of herself with a fern on her blanket, beside a real one pressed flat.
	var drawn := ["june", "tom", "paloma", "mara", "okafor"]
	for i in drawn.size():
		pinned(load("res://assets/art/drawings/%s.png" % drawn[i]), Vector3(-13.76 + i * .48, 1.45 + (i % 2) * .08, -4.87), .44)
	target("drawings", "Look at the drawings over bed 06", Vector3(-12.8, 1.5, -4.7), true)
	laid(load("res://assets/art/drawings/inez.png"), Vector3(-12.7, .8, 3.0), .34, .25)
	var frond := prop(preload("res://assets/models/fern_02.glb"), Vector3(-12.95, .775, 3.5), -.4, Vector3(.32, .03, .32))
	frond.rotation.x = .02
	fixture(-9.7, -.1, 3.87, true)
	table(-10.35, -3.9)
	recorder(-10.55, -3.9)
	target("surf", "Play Mara's room tone", Vector3(-10.52, 1.12, -3.55))
	table(-10.1, 3.85)
	sheet(-10.45, 3.85, -.16)
	target("transfer", "Examine the transfer slip", Vector3(-10.45, 1.0, 3.8), true)
	sheet(-9.34, 3.8, .11, preload("res://assets/art/house-drawing.png"))
	target("drawing", "Unfold the drawing", Vector3(-9.32, 1, 3.8), true)
	stencil("stencil_residence", Vector3(-10, 2.45, -4.9), Vector3.BACK, 1.8)
	for i in 5:
		cabinet(6.8 + i * 1.43, -4.35, 4 if i % 2 == 0 else 3)
	table(10, 1.05, 2.6)
	sheet(9.75, 1.05, .12, preload("res://assets/art/records/shutter.jpg"))
	target("shutter", "Read the shutter roll", Vector3(9.75, 1.01, 1.05), true)
	sheet(10.85, 1.2, -.14, preload("res://assets/art/breakfast.png"))
	target("photo", "Turn over the photograph", Vector3(10.85, 1, 1.2), true)
	night_desk()
	chair(11.6, 1.5, .7)
	extinguisher(Vector3(7.2, .42, 4.785))
	fixture(10, .5, 4.18)
	stencil("stencil_records", Vector3(10, 2.95, -4.9), Vector3.BACK, 1.9)
	door("relay_door", "Coastal relay", -5)


func relay_and_gallery() -> void:
	for x in [-2.8, -1.15]:
		rack(x, -13.95)
	fuse_board(Vector3(-1.15, 1.3, -13.53))
	generator(Vector3(3.25, 0, -13.75))
	drying_cabinet(Vector3(4.36, 0, -7.9))
	dryer_isolator(Vector3(4.67, 1.3, -9.15))
	table(-2.6, -7.05)
	var note := PlaneMesh.new()
	note.size = Vector2(.2, .27)
	piece(self, note, mats["paper"], Vector3(-2.55, .977, -7.0), Vector3.ONE, Vector3(0, .2, 0))
	target("price_note", "Read the note on the table", Vector3(-2.55, 1, -7.0), true)
	target("price", "Kneel beside the man on the floor", Vector3(2.4, .35, -9.55))
	plate("distribution", Vector3(-2.45, 2.93, -14.9), Vector3.BACK, .3, -.008)
	plate("hazard_voltage", Vector3(-3.75, 2.25, -14.9), Vector3.BACK, .26, .02)
	relay_fixture(Vector3(-.7, 4.46, -10))
	door("gallery_door", "Walking gallery", -15)
	terminal(3.55, -16.48)
	table(-3.65, -16.65)
	sheet(-3.68, -16.65, 0., preload("res://assets/art/records/index.jpg"))
	target("index", "Read the notice", Vector3(-3.65, 1, -16.62), true)
	table(4.65, -21.4, 1.6)
	for x in [-.4, 0, .4]:
		box(Vector3(-1 + x, .013, -25), Vector3(.075, .025, .85), "iron")
	target("okafor", "Kneel beside the man by the wall", Vector3(4.35, .35, -24.7))
	card_reader(Vector3(1.6, 1.3, -26.885))
	fixture(0, -21, 7.0)
	exposure_lamp = light(Vector3(0, 3.65, -20), Color("ff6943"), 2.4, 12)
	prop(preload("res://assets/models/security_camera_01.glb"), Vector3(.32, 7.97, -17.52), .12).rotation.x = -.58
	box(Vector3(0, 8.58, -17.4), Vector3(.62, .43, .66), "black")
	door("archive_door", "Accession archive", -27)


func archive() -> void:
	fixture(-1.2, -32, 4.35, true, true)
	for x in [-3.9, -2.7]:
		cabinet(x, -34.2)
	drawer_bank(Vector3(3.8, 0, -34.2))
	target("lund", "Kneel beside the woman by the wall", Vector3(-3.95, .75, -32.55))
	table(-2.8, -30.2)
	sheet(-2.8, -30.18, 0., preload("res://assets/art/records/reel.jpg"))
	target("reel", "Read the edit sheet", Vector3(-2.8, 1, -30.2), true)
	table(2.35, -32.9)
	recorder(2.36, -32.87)
	target("recorder", "Accession recorder", Vector3(2.36, 1.18, -32.55))
	table(3.3, -28.35)
	var boat := PrismMesh.new()
	boat.size = Vector3(.24, .085, .12)
	var folded := MeshInstance3D.new()
	folded.mesh = boat
	folded.material_override = mats["paper"]
	add_child(folded)
	folded.position = Vector3(3.3, 1.01, -28.32)
	folded.rotation.z = PI
	target("note", "Unfold the paper boat", Vector3(3.3, 1, -28.32), true)
	chair(.65, -32.5, -.5)
	stencil("stencil_archive", Vector3(-4.7, 2.6, -31), Vector3.RIGHT, 2.3)


func set_dressing() -> void:
	poster(preload("res://assets/art/listen-plate.png"), Vector3(2.42, 2.0, 5.124), Vector2(.83, 1.09))
	poster(preload("res://assets/art/line-plate.png"), Vector3(2.35, 2.45, -14.87), Vector2(.87, 1.14))
	poster(preload("res://assets/art/walk-plate.png"), Vector3(-4.4, 2.33, -26.86), Vector2(1.16, 1.52))
	trolley(-3.15, 6.32)
	trolley(3.82, -7.35)
	vent(Vector3(-2.8, 3.23, 5.14))
	vent(Vector3(3.05, 3.35, -4.87))
	clip_board(Vector3(1.63, 1.65, -4.86))
	clip_board(Vector3(-6.55, 1.64, -4.87))
	for j in 5:
		binders(6.45 + 1.43 * j, -4.28, 2.10 if j % 2 == 0 else 1.58, 5)
	for i in 6:
		box(Vector3(-2.84, .018, 7.8 + i * .34), Vector3(.84, .025, .015), "rail")
	for i in 3:
		rod(Vector3(-3.6 + i * .12, .4, 5.3), Vector3(-3.6 + i * .12, 3.82, 5.3), .026, "iron")
	# A rail of privacy curtain cloth hangs clear of the walking route.
	rod(Vector3(-3.78, 3.15, 7.68), Vector3(-1.37, 3.15, 7.68), .027, "rail")
	for i in 7:
		var x: float = -3.64 + i * .13
		var z: float = 7.68 + .043 * sin(i * 1.55)
		rod(Vector3(x, 3.16, z), Vector3(x, 2.97, z), .014, "iron")
		box(Vector3(x, 2.08, z), Vector3(.142, 1.80, .035), "cloth", false, Vector3(0, sin(i * 2.) * .38, 0))
	for z in [-3.6, -2.7, 2.6, 3.5]:
		rod(Vector3(-4.47, .33, z), Vector3(-4.47, 3.6, z), .05, "rail")
		box(Vector3(-4.47, 1.55, z), Vector3(.16, .13, .16), "iron")
	cable(Vector3(-3.9, 3.8, 8.2), Vector3(1.4, 3.82, 5.25), .61)
	cable(Vector3(-4.55, 4.9, 3.54), Vector3(4.5, 4.88, -2.8), 1.05)
	cable(Vector3(-5.9, 8.1, -18), Vector3(5.9, 8.1, -24), 1.8)
	cable(Vector3(-5.9, 8.22, -17.8), Vector3(5.9, 8.3, -23.4), 1.3)
	# The listening pipe runs down to the water on the exterior of the gallery.
	for z in [-18.5, -22.5, -25.4]:
		rod(Vector3(-7.15, -2.8, z), Vector3(-7.15, 3.0, z), .29, "rust")
		rod(Vector3(-7.15, 3, z), Vector3(-5.95, 3, z), .29, "iron")
		for h in [-.2, 1.8, 2.8]:
			rod(Vector3(-7.15, h, z), Vector3(-7.15, h + .1, z), .34, "rail")
	for x in [-3.45, 3.45]:
		rod(Vector3(x, 6.80, -26.8), Vector3(x, 7.45, -26.8), .035, "rail")
	box(Vector3(0, 6.85, -26.25), Vector3(10.9, .23, 1.22), "iron")
	for x in range(-5, 6):
		rod(Vector3(x, 6.95, -25.7), Vector3(x, 7.69, -25.7), .029, "rail")
	rod(Vector3(-5, 7.69, -25.7), Vector3(5, 7.69, -25.7), .032, "rail")
	for x in [-3.35, 3.35]:
		box(Vector3(x, 1.65, -27.16), Vector3(.42, 3.3, .82), "iron")
	for i in range(8):
		var z: float = -26 + i * 1.34
		box(Vector3(5.58, .05, z), Vector3(.18, .1, .75), "black")
	for id in doors:
		var d: StaticBody3D = doors[id]
		for j in [-1, 1]:
			door_detail(d, Vector3(-.69, 0, j * .12), Vector3(.13, .65, .08), "iron")
			door_detail(d, Vector3(-.60, -.08, j * .18), Vector3(.22, .052, .079), "rail")
			door_detail(d, Vector3(.28, .49, j * .115), Vector3(.63, .13, .016), "screen")
			for k in 6:
				door_detail(d, Vector3(.03 + k * .096, .49, j * .135), Vector3(.013, .14, .018), "iron")
			for k in 3:
				door_detail(d, Vector3(.89, -1.2 + k * 1.12, j * .12), Vector3(.15, .13, .051), "rail")


func door_detail(parent: Node3D, p: Vector3, s: Vector3, id: String) -> void:
	var n := MeshInstance3D.new()
	n.mesh = box_mesh
	n.material_override = mats[id]
	parent.add_child(n)
	n.position = p
	n.scale = s


func build_exposure_head() -> void:
	add_child(exposure_head)
	exposure_head.position = Vector3(4.95, 5.7, -20.4)
	door_detail(exposure_head, Vector3.ZERO, Vector3(1.16, .42, .64), "iron")
	door_detail(exposure_head, Vector3(0, -.23, 0), Vector3(.82, .055, .27), "red")
	rod(Vector3(4.95, 5.9, -20.4), Vector3(4.95, 8.85, -20.4), .10, "rail")
	exposure_head.add_child(scan_light)
	scan_light.rotation.x = -PI / 2
	scan_light.position.y = -.26
	scan_light.light_color = Color("df774b")
	scan_light.spot_range = 11.
	scan_light.spot_angle = 26.
	scan_light.light_energy = 4.8
	add_child(arrest_grille)
	arrest_grille.position = Vector3(0, 4.9, -15.65)
	for i in 5:
		door_detail(arrest_grille, Vector3(0, -i * .145, 0), Vector3(10.5, .096, .13), "rail")
	for x in [-5, 0, 5]:
		door_detail(arrest_grille, Vector3(x, -.31, 0), Vector3(.105, .85, .17), "iron")


func sampler_frame(t: float, phase_name: String) -> void:
	exposure_head.rotation.z = sin(t * TAU / 12.) * .52
	scan_light.visible = phase_name != "idle"


func shutter_strike() -> void:
	var close := create_tween().set_trans(Tween.TRANS_QUAD)
	close.tween_property(arrest_grille, "position:y", 1.55, .34).set_ease(Tween.EASE_IN)
	close.tween_interval(.50)
	close.tween_property(arrest_grille, "position:y", 4.9, 1.15).set_ease(Tween.EASE_OUT)
