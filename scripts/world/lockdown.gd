extends "res://scripts/world/aftermath.gd"
## What Paloma can reach and handle in the ward, and the machinery of the lockdown: the fire
## point in the hall, the extinguisher in Records, and the relay's generator, main fuse board
## and flooded drying cabinet.

var targets := {}
## Objects Paloma can pick up, by item id. Each is hidden once she carries it.
var pickups := {}
var case_glass: Node3D
var case_bar: Node3D
var shards: Node3D
var relay_lamp: OmniLight3D
var relay_tube: StandardMaterial3D
var fuse_carrier: Node3D
var dryer_lever: Node3D
var engine: Node3D
var engine_shake: Tween
var dryer_socket := Vector3(4.68, .3, -8.75)
var reader_lamp: MeshInstance3D
var drawer_04: Node3D
var drawer_rest := 0.


func target(id: String, title: String, p: Vector3, detail := false) -> void:
	targets[id] = {"name": title, "pos": p, "detail": detail}


## A mesh part of a fitting or keepsake, placed in its parent's space.
func piece(parent: Node3D, mesh: Mesh, mat: Material, p: Vector3, s := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	parent.add_child(n)
	n.position = p
	n.scale = s
	n.rotation = rot
	return n


func cylinder(radius: float, height: float, top := -1.) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = radius
	c.top_radius = radius if top < 0 else top
	c.height = height
	return c


## An object that can be picked up, built from simple parts so it can be hidden once taken.
func keepsake(id: String, p: Vector3, yaw := 0.) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = p
	n.rotation.y = yaw
	match id:
		"plan":
			# The printed plan in a thin black frame, hung on the hall wall.
			var sheet := StandardMaterial3D.new()
			sheet.albedo_texture = preload("res://assets/art/ward_plan.png")
			sheet.roughness = .55
			piece(n, box_mesh, mats["black"], Vector3(0, 0, -.008), Vector3(.37, .64, .014))
			var face := piece(n, QuadMesh.new(), sheet, Vector3(0, 0, .001), Vector3(.33, .6, 1))
			face.material_override = sheet
		"spoon":
			# A full-sized tablespoon, big and bright enough to notice on the tray.
			piece(n, box_mesh, mats["polished"], Vector3(-.045, .004, 0), Vector3(.12, .005, .016))
			piece(n, box_mesh, mats["polished"], Vector3(.03, .005, 0), Vector3(.045, .005, .01))
			piece(n, SphereMesh.new(), mats["polished"], Vector3(-.106, .004, 0), Vector3(.032, .006, .027))
			piece(n, SphereMesh.new(), mats["polished"], Vector3(.088, .008, 0), Vector3(.076, .018, .052))
		"extinguisher":
			# Built facing -z, hanging from a bracket on the wall behind it.
			piece(n, cylinder(.08, .5), mats["signal"], Vector3(0, .25, 0))
			piece(n, SphereMesh.new(), mats["signal"], Vector3(0, .5, 0), Vector3(.16, .09, .16))
			piece(n, cylinder(.0815, .15), mats["enamel"], Vector3(0, .27, 0))
			piece(n, box_mesh, mats["steel"], Vector3(0, .57, 0), Vector3(.045, .07, .045))
			piece(n, box_mesh, mats["black"], Vector3(.045, .615, 0), Vector3(.13, .018, .03), Vector3(0, 0, .12))
			piece(n, cylinder(.012, .42, .01), mats["black"], Vector3(-.092, .36, -.03), Vector3.ONE, Vector3(0, 0, -.08))
	pickups[id] = n
	return n


## A fire extinguisher hanging on the south wall of Records.
func extinguisher(p: Vector3) -> void:
	box(p + Vector3(0, .52, .085), Vector3(.1, .14, .03), "iron")
	keepsake("extinguisher", p)
	target("extinguisher", "Take the fire extinguisher", p + Vector3(0, .38, -.12))


## The fire point on the hall wall beside the relay door: a red case with a crowbar behind
## glass. The little hammer that should hang beside it on its chain is gone.
## p is the middle of the case's back, on the wall; the case faces +z.
func fire_point(p: Vector3) -> void:
	var w := .46
	var h := .96
	var d := .14
	box(p + Vector3(0, 0, .008), Vector3(w, h, .016), "signal")
	box(p + Vector3(0, 0, .018), Vector3(w - .06, h - .06, .004), "enamel")
	for side: float in [-1., 1.]:
		box(p + Vector3(side * (w - .03) * .5, 0, d * .5), Vector3(.03, h, d), "signal")
		box(p + Vector3(0, side * (h - .03) * .5, d * .5), Vector3(w, .03, d), "signal")
	case_glass = piece(self, box_mesh, mats["pane"], p + Vector3(0, 0, d - .012), Vector3(w - .05, h - .05, .005))
	case_bar = Node3D.new()
	add_child(case_bar)
	case_bar.position = p + Vector3(0, 0, .055)
	case_bar.rotation.z = .08
	piece(case_bar, box_mesh, mats["black"], Vector3(0, -.03, 0), Vector3(.026, .74, .02))
	piece(case_bar, box_mesh, mats["black"], Vector3(.04, .36, 0), Vector3(.1, .024, .02), Vector3(0, 0, .5))
	piece(case_bar, box_mesh, mats["black"], Vector3(-.012, -.41, 0), Vector3(.045, .05, .018), Vector3(0, 0, -.4))
	# The chain hangs empty where the glass hammer used to be.
	for i in 7:
		piece(self, box_mesh, mats["steel"], p + Vector3(w * .5 + .05, .3 - i * .04, .02), Vector3(.009, .032, .009), Vector3(0, i * 1.2, 0))
	box(p + Vector3(0, h * .5 + .12, .008), Vector3(.44, .2, .014), "signal")
	sign3("FIRE POINT\nBREAK GLASS", p + Vector3(0, h * .5 + .12, .02), 0., .0016, Color("f4e7cf"))
	shards = Node3D.new()
	add_child(shards)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 12:
		var at := p + Vector3(rng.randf_range(-.45, .45), -p.y + .004, rng.randf_range(.25, .8))
		var size := Vector3(rng.randf_range(.03, .09), .004, rng.randf_range(.02, .07))
		piece(shards, box_mesh, mats["pane"], at, size, Vector3(0, rng.randf() * TAU, 0))
	for corner: Vector2 in [Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var jag := p + Vector3(corner.x * .17, corner.y * .39, d - .012)
		piece(shards, PrismMesh.new(), mats["pane"], jag, Vector3(.09, .12, .005), Vector3(0, 0, PI if corner.y > 0 else 0.))
	target("fire_case", "Crowbar behind glass", p + Vector3(0, 0, d + .04))


## Shows the fire point whole, smashed, or smashed and emptied.
func set_fire_point(broken: bool, taken: bool) -> void:
	case_glass.visible = not broken
	shards.visible = broken
	case_bar.visible = not taken
	targets["fire_case"].name = "Empty fire point" if taken else ("Take the crowbar" if broken else "Crowbar behind glass")


## The relay's ceiling light: dead until the generator runs. A probe keeps the sky's
## ambient light out of the windowless room, so without the lamp it is black inside.
func relay_fixture(p: Vector3) -> void:
	box(p, Vector3(1.48, .18, .34), "iron")
	relay_tube = (mats["tube"] as StandardMaterial3D).duplicate()
	piece(self, box_mesh, relay_tube, p + Vector3(0, -.105, 0), Vector3(1.28, .04, .19))
	relay_lamp = light(p + Vector3(0, -.32, 0), Color("c4dcd6"), 2.3, 10.5, true)
	var dark := ReflectionProbe.new()
	dark.size = Vector3(9.4, 4.9, 9.8)
	dark.interior = true
	dark.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	dark.ambient_color = Color.BLACK
	dark.ambient_color_energy = 0.
	dark.intensity = .25
	add_child(dark)
	dark.position = Vector3(0, 2.45, -10)


## The main fuse board on the middle relay rack. Its fuse blew at two in the morning.
func fuse_board(p: Vector3) -> void:
	box(p, Vector3(.46, .52, .05), "enamel")
	box(p + Vector3(0, -.05, .03), Vector3(.14, .2, .02), "black")
	sign3("MAIN FUSE   3 A", p + Vector3(0, .19, .027), 0., .0012, Color("3b403b")).shaded = true
	fuse_carrier = Node3D.new()
	add_child(fuse_carrier)
	fuse_carrier.position = p + Vector3(0, -.05, .055)
	piece(fuse_carrier, cylinder(.022, .12), mats["linen"], Vector3.ZERO)
	for end: float in [-1., 1.]:
		piece(fuse_carrier, cylinder(.025, .025), mats["steel"], Vector3(0, end * .065, 0))
	target("fuse_board", "Main fuse board", p + Vector3(0, 0, .08))


## The drying cabinet against the relay's east wall, with its socket down in the seawater.
## p is the middle of the cabinet's footprint.
func drying_cabinet(p: Vector3) -> void:
	box(p + Vector3(0, .95, 0), Vector3(.7, 1.9, 1.0), "rail", true)
	box(p + Vector3(-.355, 1.0, 0), Vector3(.02, 1.6, .9), "enamel")
	for i in 6:
		box(p + Vector3(-.37, 1.62 - i * .06, 0), Vector3(.012, .022, .5), "black")
	box(p + Vector3(-.38, 1.0, .36), Vector3(.03, .22, .03), "steel")
	sign3("DRYING CABINET", p + Vector3(-.37, 1.78, 0), -PI / 2, .0016, Color("3b403b")).shaded = true
	box(dryer_socket, Vector3(.06, .12, .1), "enamel")
	rod(dryer_socket + Vector3(-.02, .06, 0), p + Vector3(.25, .25, .45), .012, "black")
	decal("puddle", Vector3(4.05, 0, -8.7), Vector2(1.9, 1.6), Vector3.UP, .6)


## The dryer's isolator switch on the wall beside it: lever up is on, lever down is off.
func dryer_isolator(p: Vector3) -> void:
	box(p, Vector3(.08, .32, .22), "rail")
	box(p + Vector3(0, .26, 0), Vector3(.02, .1, .26), "black")
	sign3("DRYER", p + Vector3(-.015, .26, 0), -PI / 2, .0014, Color("e6dcc4")).shaded = true
	sign3("ON", p + Vector3(-.045, .12, .075), -PI / 2, .0011, Color("2c3232")).shaded = true
	sign3("OFF", p + Vector3(-.045, -.12, .075), -PI / 2, .0011, Color("2c3232")).shaded = true
	dryer_lever = Node3D.new()
	add_child(dryer_lever)
	dryer_lever.position = p + Vector3(-.06, 0, -.03)
	piece(dryer_lever, box_mesh, mats["signal"], Vector3(0, .065, 0), Vector3(.03, .13, .03))
	piece(dryer_lever, box_mesh, mats["black"], Vector3(0, .13, 0), Vector3(.05, .04, .05))
	target("dryer_switch", "Dryer switch", p + Vector3(-.1, 0, 0))


## Throws the dryer's isolator lever up for on, or down for off.
func set_dryer(on: bool) -> void:
	dryer_lever.rotation.x = 0. if on else PI
	targets["dryer_switch"].name = "Switch the dryer off" if on else "Dryer switch: OFF"


## The backup generator in the far corner of the relay: an engine on a steel skid, a fuel
## tank above it and a starter cord on the front. p is the middle of the skid on the floor.
func generator(p: Vector3) -> void:
	box(p + Vector3(0, .05, 0), Vector3(2.0, .1, 1.05), "iron")
	body_box(p + Vector3(0, .65, 0), Vector3(1.95, 1.3, 1.0))
	engine = Node3D.new()
	add_child(engine)
	engine.position = p
	var paint: Material = mats["engine"]
	piece(engine, box_mesh, paint, Vector3(-.25, .55, 0), Vector3(1.05, .8, .78))
	piece(engine, box_mesh, paint, Vector3(.6, .5, 0), Vector3(.6, .72, .72))
	piece(engine, cylinder(.3, .1), mats["black"], Vector3(-.82, .55, 0), Vector3.ONE, Vector3(0, 0, PI / 2))
	piece(engine, box_mesh, mats["rail"], Vector3(-.05, 1.08, -.1), Vector3(1.2, .26, .5))
	piece(engine, cylinder(.04, .04), mats["black"], Vector3(.4, 1.23, -.1))
	piece(engine, box_mesh, mats["black"], Vector3(.6, 1.0, .3), Vector3(.5, .3, .1))
	for i in 2:
		piece(engine, cylinder(.055, .01), mats["enamel"], Vector3(.48 + i * .24, 1.0, .355), Vector3.ONE, Vector3(PI / 2, 0, 0))
	piece(engine, box_mesh, mats["black"], Vector3(-.45, .62, .41), Vector3(.14, .14, .04))
	piece(engine, box_mesh, mats["wood"], Vector3(-.45, .62, .465), Vector3(.14, .03, .035))
	rod(p + Vector3(.25, 1.2, -.3), p + Vector3(.25, 4.8, -.3), .05, "black")
	sign3("BACKUP GENERATOR", p + Vector3(-.05, 1.08, .156), 0., .0017, Color("e6dcc4")).shaded = true
	target("generator", "Pull the starter cord", p + Vector3(-.45, .65, .6))


## Lights the relay and keeps the engine trembling while the generator runs.
func set_power(on: bool) -> void:
	relay_lamp.visible = on
	relay_tube.emission_enabled = on
	alarm_beacon.visible = on
	mats["indicator"].emission_enabled = on
	if engine_shake:
		engine_shake.kill()
	engine.position.y = 0.
	if on:
		engine_shake = create_tween().set_loops()
		engine_shake.tween_property(engine, "position:y", .005, .04)
		engine_shake.tween_property(engine, "position:y", 0., .04)


## A short through the flooded socket: a spray of sparks and a flash that dies away.
func spark_burst() -> void:
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(1, .78, .4)
	var grain := BoxMesh.new()
	grain.size = Vector3(.01, .01, .035)
	grain.material = hot
	var burst := CPUParticles3D.new()
	add_child(burst)
	burst.position = dryer_socket + Vector3(-.06, 0, 0)
	burst.mesh = grain
	burst.one_shot = true
	burst.amount = 48
	burst.lifetime = .75
	burst.explosiveness = .9
	burst.direction = Vector3(-1, .7, 0)
	burst.spread = 60
	burst.initial_velocity_min = 1.4
	burst.initial_velocity_max = 3.8
	burst.particle_flag_align_y = true
	burst.emitting = true
	var flash := OmniLight3D.new()
	flash.light_color = Color("ffb05c")
	flash.light_energy = 7.
	flash.omni_range = 5.
	add_child(flash)
	flash.position = burst.position
	var fade := create_tween()
	fade.tween_property(flash, "light_energy", 0., .4)
	fade.tween_callback(flash.queue_free)
	get_tree().create_timer(1.5).timeout.connect(burst.queue_free)
	# The relay light catches for an instant before the breaker throws it out again.
	relay_lamp.visible = true
	relay_tube.emission_enabled = true
	get_tree().create_timer(.22).timeout.connect(
		func():
			relay_lamp.visible = false
			relay_tube.emission_enabled = false
	)


## Shows the fire point, fuse board, dryer and generator as the save file left them.
## The card reader beside the archive door: red until a staff card opens the door.
func card_reader(p: Vector3) -> void:
	piece(self, box_mesh, mats["iron"], p, Vector3(.13, .21, .045))
	piece(self, box_mesh, mats["black"], p + Vector3(0, -.035, .024), Vector3(.09, .012, .004))
	reader_lamp = piece(self, box_mesh, mats["stop"], p + Vector3(0, .055, .024), Vector3(.03, .03, .006))
	sign3("STAFF CARD", p + Vector3(0, .16, .002), 0., .0009, Color("e6dcc4")).shaded = true


func set_reader(open: bool) -> void:
	reader_lamp.material_override = mats["go" if open else "stop"]


## The accession drawers: one locked drawer for each bed, numbered 01 to 12.
func drawer_bank(p: Vector3) -> void:
	box(p + Vector3(0, .95, 0), Vector3(1.0, 1.9, .62), "iron", true)
	for row in 4:
		for col in 3:
			var number := row * 3 + col + 1
			var front := Node3D.new()
			add_child(front)
			front.position = p + Vector3(-.32 + col * .32, 1.62 - row * .42, .325)
			piece(front, box_mesh, mats["wainscot"], Vector3.ZERO, Vector3(.29, .38, .03))
			piece(front, box_mesh, mats["rail"], Vector3(0, -.09, .022), Vector3(.12, .03, .02))
			piece(front, box_mesh, mats["paper"], Vector3(0, .11, .017), Vector3(.12, .055, .004))
			var tag := sign3("%02d" % number, front.position + Vector3(0, .11, .0195), 0., .0009, Color("2b2a24"))
			tag.shaded = true
			tag.reparent(front)
			if number == 4:
				drawer_04 = front
				drawer_rest = front.position.z
				piece(front, box_mesh, mats["iron"], Vector3(0, -.03, -.3), Vector3(.27, .3, .56))
	target("drawers", "Accession drawers, one for each bed", p + Vector3(0, 1.2, .42))


## Drawer 04 slides out once Lund's key has opened it.
func set_drawer(open: bool) -> void:
	drawer_04.position.z = drawer_rest + (.3 if open else 0.)


func set_lockdown(s: Dictionary) -> void:
	set_fire_point(s.get("case_broken", false), s.get("took_crowbar", false))
	fuse_carrier.visible = s.get("fuse_in", false)
	set_dryer(not s.get("dryer_off", false))
	set_power(s.get("power", false))
	set_reader(s.get("gallery", false))
	set_drawer(s.get("drawer_open", false))
