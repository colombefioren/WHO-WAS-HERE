extends "res://scripts/world/signage.gd"
## The night of the catastrophe, left where it fell: staff who did not get out,
## dried blood, standing water, a failed ceiling and the institution's clutter.

const DECALS := "res://assets/art/decals/"
const PROPS := "res://assets/props/"
const Flicker = preload("res://scripts/world/flicker.gd")
const Sway = preload("res://scripts/world/sway.gd")
var rng := RandomNumberGenerator.new()
## Where the dead lie, for the soundscape's flies.
var casualty_spots: Array[Vector3] = []
## The relay's red alarm beacon, which only turns once the generator is running.
var alarm_beacon: OmniLight3D


func aftermath(relay_shutter: Node3D) -> void:
	rng.seed = 1806
	material("page", "8e897a")
	material("rebar", "3d3330", .6)
	casualties(relay_shutter)
	hall_damage()
	observation_details()
	dormitory()
	records_disorder()
	relay_collapse()
	gallery_traces()
	archive_traces()


## A projected decal. The projection runs against the surface normal.
func decal(id: String, p: Vector3, size: Vector2, normal := Vector3.UP, spin := 0., tint := Color.WHITE, depth := .5) -> Decal:
	var d := Decal.new()
	d.texture_albedo = load(DECALS + id + ".png")
	d.texture_orm = load(DECALS + id + "_orm.png")
	d.size = Vector3(size.x, depth, size.y)
	d.modulate = tint
	d.cull_mask = 1
	d.upper_fade = .15
	d.lower_fade = .15
	d.distance_fade_enabled = true
	d.distance_fade_begin = 22.
	d.distance_fade_length = 6.
	add_child(d)
	d.position = p
	if not normal.is_equal_approx(Vector3.UP):
		d.basis = Basis(Quaternion(Vector3.UP, normal.normalized()))
	d.rotate_object_local(Vector3.UP, spin)
	return d


## Instances a scanned prop and gives it a box collider fitted to its meshes.
func scan(id: String, p: Vector3, yaw := 0., s := 1., solid := true, tilt := Vector3.ZERO) -> Node3D:
	var n := prop(load(PROPS + id + "/" + id + ".gltf"), p, yaw, Vector3.ONE * s)
	if tilt != Vector3.ZERO:
		n.rotation = Vector3(tilt.x, yaw, tilt.z)
	if solid:
		fit_collider(n)
	return n


func fit_collider(n: Node3D, max_height := 99.) -> void:
	var bounds := AABB()
	var first := true
	for mesh: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var local := n.global_transform.affine_inverse() * mesh.global_transform
		var piece := local * mesh.get_aabb()
		bounds = piece if first else bounds.merge(piece)
		first = false
	if first:
		return
	bounds.size.y = minf(bounds.size.y, max_height)
	var b := body_box(Vector3.ZERO, bounds.size, n)
	b.position = bounds.get_center()


func casualty(id: String, p: Vector3, yaw: float) -> Node3D:
	var n := prop(load("res://assets/models/casualties/" + id + ".glb"), p, yaw)
	fit_collider(n, .45)
	return n


func casualties(relay_shutter: Node3D) -> void:
	# Hall: someone covered one of them before the power failed.
	casualty("casualty_shrouded", Vector3(-3.0, 0, -3.4), -PI / 2)
	decal("blood_pool", Vector3(-2.35, 0, -3.75), Vector2(1.3, 1.0), Vector3.UP, .6, Color(1, 1, 1, .8), .1)
	decal("blood_pool", Vector3(-3.0, .3, -3.35), Vector2(.55, .45), Vector3.UP, 1.9, Color(1, 1, 1, .55), .7)
	# It soaked through the sheet at the head and the chest.
	decal("blood_soak", Vector3(-2.45, .45, -3.4), Vector2(.46, .4), Vector3.UP, .4, Color(1, 1, 1, .95), .9)
	decal("blood_soak", Vector3(-2.92, .45, -3.45), Vector2(.56, .44), Vector3.UP, 2.6, Color(1, 1, 1, .75), .9)
	mourn(Vector3(-2.5, .35, -3.4))
	hanging_lamp(Vector3(-2.65, 5.05, -3.05), 2.25)
	# Relay: he crawled out of the gallery and got as far as the light.
	casualty("casualty_prone", Vector3(2.55, 0, -10.1), 0.)
	decal("blood_pool", Vector3(2.45, 0, -9.35), Vector2(1.5, 1.2), Vector3.UP, .3, Color.WHITE, .1)
	decal("blood_drag", Vector3(2.6, 0, -12.1), Vector2(.75, 2.2), Vector3.UP, PI, Color(1, 1, 1, .9), .1)
	scan("clipboard", Vector3(1.6, .01, -8.9), 2.2, 1., false)
	decal("blood_soak", Vector3(2.6, .5, -10.0), Vector2(.42, .5), Vector3.UP, .9, Color(1, 1, 1, .8), .9)
	mourn(Vector3(2.55, .3, -9.7))
	# Gallery: the shutter came down at the wrong moment.
	casualty("casualty_supine", Vector3(4.55, 0, -24.7), -PI / 2)
	decal("blood_pool", Vector3(5.2, 0, -24.75), Vector2(1.7, 1.5), Vector3.UP, 1.1, Color.WHITE, .1)
	decal("blood_spatter", Vector3(4.1, 0, -25.4), Vector2(1.8, 1.8), Vector3.UP, 2.2, Color(1, 1, 1, .8), .1)
	decal("blood_soak", Vector3(4.45, .45, -24.72), Vector2(.5, .42), Vector3.UP, 1.4, Color(1, 1, 1, .9), .9)
	mourn(Vector3(4.6, .3, -24.7))
	# Archive: she sat down against the wall to wait and did not get up.
	casualty("casualty_seated", Vector3(-4.3, 0, -32.55), PI / 2)
	decal("blood_spatter", Vector3(-4.79, 1.35, -32.5), Vector2(1.3, 1.5), Vector3.RIGHT, 0., Color(1, 1, 1, .75))
	decal("blood_drag", Vector3(-4.79, 1.0, -32.55), Vector2(.5, 1.6), Vector3.RIGHT, 0., Color(1, 1, 1, .7))
	decal("blood_pool", Vector3(-3.95, 0, -32.5), Vector2(1.1, .9), Vector3.UP, 2.4, Color(1, 1, 1, .85), .1)
	decal("blood_soak", Vector3(-4.2, .72, -32.6), Vector2(.42, .5), Vector3.RIGHT, .3, Color(1, 1, 1, .9), .7)
	mourn(Vector3(-4.2, .7, -32.6))
	# Hands pressed against the relay shutter while it was still closed; they ride up with it.
	for print_spec in [[Vector3(-.42, -.26, .1), .12, 1.], [Vector3(-.2, -.43, .1), -.25, .7]]:
		var hand := decal("blood_hand", Vector3.ZERO, Vector2(.24, .27), Vector3.BACK, print_spec[1], Color(1, 1, 1, print_spec[2]), .12)
		hand.reparent(relay_shutter, false)
		hand.position = print_spec[0]


## Flies over the dead: a handful of specks wandering in the air above the body.
func mourn(p: Vector3) -> void:
	casualty_spots.append(p)
	var swarm := GPUParticles3D.new()
	swarm.amount = 11
	swarm.lifetime = 5.
	swarm.preprocess = 5.
	swarm.visibility_aabb = AABB(Vector3(-1.5, -.5, -1.5), Vector3(3, 2.5, 3))
	var drift := ParticleProcessMaterial.new()
	drift.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	drift.emission_sphere_radius = .35
	drift.gravity = Vector3.ZERO
	drift.direction = Vector3.UP
	drift.spread = 180.
	drift.initial_velocity_min = .15
	drift.initial_velocity_max = .45
	drift.damping_min = .2
	drift.damping_max = .5
	drift.turbulence_enabled = true
	drift.turbulence_noise_strength = 7.
	drift.turbulence_noise_scale = 1.4
	drift.turbulence_noise_speed_random = 1.
	drift.turbulence_influence_min = .55
	drift.turbulence_influence_max = .9
	swarm.process_material = drift
	var speck := QuadMesh.new()
	speck.size = Vector2(.006, .004)
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color(.03, .03, .025)
	ink.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	ink.roughness = .4
	speck.material = ink
	swarm.draw_pass_1 = speck
	add_child(swarm)
	swarm.position = p + Vector3.UP * .25


## A shaded lamp on a long cable, swaying, its light sliding back and forth over the floor.
func hanging_lamp(anchor: Vector3, drop: float) -> void:
	var pivot := Node3D.new()
	pivot.set_script(Sway)
	add_child(pivot)
	pivot.position = anchor
	var cable := MeshInstance3D.new()
	var wire := CylinderMesh.new()
	wire.top_radius = .006
	wire.bottom_radius = .006
	wire.height = drop
	wire.radial_segments = 6
	cable.mesh = wire
	cable.material_override = mats["black"]
	pivot.add_child(cable)
	cable.position.y = -drop * .5
	var shade := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = .045
	cone.bottom_radius = .21
	cone.height = .17
	cone.radial_segments = 20
	shade.mesh = cone
	shade.material_override = mats["enamel"]
	pivot.add_child(shade)
	shade.position.y = -drop - .08
	var bulb := MeshInstance3D.new()
	var glass := SphereMesh.new()
	glass.radius = .04
	glass.height = .08
	bulb.mesh = glass
	bulb.material_override = mats["lamp"]
	pivot.add_child(bulb)
	bulb.position.y = -drop - .15
	var beam := SpotLight3D.new()
	beam.light_color = Color("ffd7a6")
	beam.light_energy = 1.7
	beam.spot_range = 6.5
	beam.spot_angle = 52.
	beam.spot_attenuation = 1.2
	# A softer highlight, so the bulb does not burn a hot spot into the wet floor.
	beam.light_specular = .3
	beam.shadow_enabled = true
	pivot.add_child(beam)
	beam.position.y = -drop - .14
	beam.rotation.x = -PI / 2
	var stutter := Flicker.new()
	stutter.lamp = beam
	stutter.glass = bulb
	add_child(stutter)


func hall_damage() -> void:
	# Four round columns carry the hall's roof slab.
	for x in [-2.2, 2.2]:
		for z in [-2.2, 2.2]:
			rod(Vector3(x, 0, z), Vector3(x, 5.1, z), .27, "hall_wall")
			box(Vector3(x, 4.9, z), Vector3(.72, .4, .72), "hall_wall")
			box(Vector3(x, .14, z), Vector3(.66, .28, .66), "iron")
			body_box(Vector3(x, 2.55, z), Vector3(.56, 5.1, .56))
	# Rain gets in through the failed roof membrane.
	decal("puddle", Vector3(.9, 0, -1.2), Vector2(3.2, 2.6), Vector3.UP, .4)
	decal("puddle", Vector3(-2.6, 0, 1.9), Vector2(1.8, 1.4), Vector3.UP, 2.)
	decal("water_stain", Vector3(-4.77, 3.4, -1.6), Vector2(2.4, 3.6), Vector3.RIGHT, 0.)
	decal("water_stain", Vector3(4.77, 3.2, 2.2), Vector2(2.0, 3.6), Vector3.LEFT, 0.)
	decal("crack", Vector3(-3.4, 2.6, 4.88), Vector2(2.2, 2.2), Vector3.FORWARD, .8)
	decal("crack", Vector3(1.2, 5.0, -1.2), Vector2(3.4, 3.4), Vector3.DOWN, 0.)
	scan("WetFloorSign_01", Vector3(1.9, 0, -.4), .5, 1., false)
	scan("korean_fire_extinguisher_01", Vector3(-1.75, 0, 4.72), 0., 1., false)
	scan("fire_alarm", Vector3(-1.4, 1.55, 4.9), PI, 1., false)
	scan("wall_clock", Vector3(1.9, 3.35, 4.9), PI, 1., false)
	scan("trashbag", Vector3(3.75, 0, 1.0), 1.4, 1., false)
	scan("cardboard_box_01", Vector3(-4.15, 0, -1.7), .2)
	scan("cardboard_box_01", Vector3(-4.05, .42, -1.65), -.3, .9, false)
	papers(Vector3(-1.3, 0, -2.0), 1.6, 14)


func observation_details() -> void:
	scan("medical_box", Vector3(-3.3, .95, 6.25), .4, 1., false)
	scan("vintage_crutches_01", Vector3(3.6, 0, 9.4), -1.2, 1., false, Vector3(.0, 0, .17))
	decal("water_stain", Vector3(1.5, 3.0, 12.88), Vector2(1.8, 2.8), Vector3.FORWARD)
	decal("crack", Vector3(-3.92, 2.9, 11.5), Vector2(1.6, 1.6), Vector3.RIGHT, 1.2)


func dormitory() -> void:
	# The children's beds were stripped in a hurry; nothing here explains where they went.
	scan("SchoolChair_01", Vector3(-6.3, 0, -1.2), .4)
	scan("SchoolChair_01", Vector3(-13.6, .2, .6), 1.2, 1., false, Vector3(1.57, 0, 0))
	scan("SchoolChair_01", Vector3(-8.6, 0, 4.25), 3.1)
	scan("rubber_duck_toy", Vector3(-7.35, .72, 2.45), 2.3, .3, false)
	scan("plastic_crate_01", Vector3(-14.2, 0, -3.9), .2)
	decal("puddle", Vector3(-14.2, 0, 1.4), Vector2(1.8, 2.4), Vector3.UP, 1.)
	decal("water_stain", Vector3(-10.0, 3.1, -4.88), Vector2(3.0, 2.6), Vector3.BACK)
	papers(Vector3(-11.6, 0, .3), 1.2, 8)


func records_disorder() -> void:
	scan("cardboard_box_01", Vector3(6.1, 0, 4.2), .1)
	scan("cardboard_box_01", Vector3(6.6, 0, 3.6), .9, 1., false, Vector3(0, 0, 1.57))
	scan("clipboard", Vector3(8.6, .01, -1.6), 2.6, 1., false)
	papers(Vector3(9.2, 0, -2.2), 2.2, 26)
	decal("crack", Vector3(15.1, 3.2, -3.2), Vector2(2.2, 2.2), Vector3.LEFT, .3)
	decal("water_stain", Vector3(10.0, 3.6, 4.88), Vector2(4.0, 2.4), Vector3.FORWARD)


func relay_collapse() -> void:
	# A section of the service ceiling came down against the west wall.
	var centre := Vector3(-3.3, 0, -10.6)
	for i in 3:
		var slab := Vector3(rng.randf_range(1.1, 1.6), .16, rng.randf_range(.8, 1.3))
		box(centre + Vector3(rng.randf_range(-.6, .6), .22 + i * .12, rng.randf_range(-.8, .8)), slab, "service_wall", true, Vector3(rng.randf_range(-.35, .35), rng.randf(), rng.randf_range(-.3, .3)))
	rubble(centre, 1.5, 70)
	for i in 6:
		var a := centre + Vector3(rng.randf_range(-.8, .8), 4.6, rng.randf_range(-.8, .8))
		rod(a, a + Vector3(rng.randf_range(-.5, .5), -rng.randf_range(.6, 1.6), rng.randf_range(-.4, .4)), .016, "rebar")
	cable(centre + Vector3(-.4, 4.7, -.6), centre + Vector3(.7, 2.1, .3), .4)
	decal("crack", centre + Vector3(0, 4.8, 0), Vector2(3.6, 3.6), Vector3.DOWN, 0., Color(.2, .2, .2, 1))
	decal("puddle", Vector3(-.6, 0, -8.2), Vector2(2.4, 1.9), Vector3.UP, 2.8)
	scan("cardboard_box_01", Vector3(4.0, 0, -12.4), .1)
	scan("cardboard_box_01", Vector3(4.3, 0, -11.8), 1.2, .9)
	scan("plastic_crate_01", Vector3(-3.95, 0, -13.9), .5)
	alarm_beacon = light(Vector3(.6, 3.9, -12.6), Color("ff4a32"), 1.4, 6.5)
	var beacon := Flicker.new()
	beacon.lamp = alarm_beacon
	beacon.pulse = true
	add_child(beacon)


func gallery_traces() -> void:
	decal("puddle", Vector3(-3.6, 0, -22.4), Vector2(2.6, 3.4), Vector3.UP, .2)
	decal("puddle", Vector3(2.2, 0, -17.6), Vector2(1.6, 1.3), Vector3.UP, 1.7)
	decal("water_stain", Vector3(-5.95, 6.0, -20.8), Vector2(4.0, 5.0), Vector3.RIGHT)
	decal("crack", Vector3(5.95, 4.6, -18.4), Vector2(3.0, 3.0), Vector3.LEFT, 2.)
	papers(Vector3(3.8, 0, -23.0), 1.4, 9)


func archive_traces() -> void:
	scan("cardboard_box_01", Vector3(4.25, 0, -32.6), 1.)
	scan("vintage_microscope", Vector3(-3.25, .96, -30.0), 2.0, 1., false)
	scan("chemistry_set", Vector3(1.75, .96, -33.05), -.4, .7, false)
	decal("water_stain", Vector3(1.8, 3.6, -34.88), Vector2(3.0, 2.2), Vector3.BACK)
	papers(Vector3(-1.8, 0, -33.0), 1.5, 12)


## Loose pages spread across the floor from an overturned box or a dropped file.
func papers(centre: Vector3, radius: float, count: int) -> void:
	for i in count:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * radius
		var p := centre + Vector3(cos(a) * r, .004 + i * .0004, sin(a) * r)
		var leaf := rng.randf_range(.8, 1.)
		box(p, Vector3(.21 * leaf, .002, .297 * leaf), "page", false, Vector3(rng.randf_range(-.03, .03), rng.randf() * TAU, rng.randf_range(-.03, .03)))


func rubble(centre: Vector3, radius: float, count: int) -> void:
	for i in count:
		var a := rng.randf() * TAU
		var r := pow(rng.randf(), .7) * radius
		var s := lerpf(.35, .05, r / radius) * rng.randf_range(.5, 1.1)
		var p := centre + Vector3(cos(a) * r, s * .35, sin(a) * r)
		box(p, Vector3(s, s * rng.randf_range(.4, .8), s * rng.randf_range(.6, 1.2)), "debris", false, Vector3(rng.randf(), rng.randf() * TAU, rng.randf()))
