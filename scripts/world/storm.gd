extends Node
## The storm overhead: the cloud sky, and lightning now and then. A strike lights the cloud
## around it and throws the scene's moonlight up for a double flicker, and its thunder
## follows a few seconds later, the further away the longer. At dawn the storm has passed.

const SKY = preload("res://shaders/storm_sky.gdshader")
const THUNDER = preload("res://assets/audio/thunder.ogg")

var material := ShaderMaterial.new()
var light: DirectionalLight3D
var base_energy := 0.
var rng := RandomNumberGenerator.new()
var clock := 0.
var strike := -1.
var thunder_in := -1.
var distance := 0.
var dawn := false


## Puts the storm sky on an environment and takes over its moonlight for the flashes.
func setup(environment: Environment, moonlight: DirectionalLight3D, at_dawn := false) -> void:
	dawn = at_dawn
	material.shader = SKY
	material.set_shader_parameter("dawn", 1. if dawn else 0.)
	material.set_shader_parameter("cover", .6 if dawn else .84)
	var sky := Sky.new()
	sky.sky_material = material
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.background_energy_multiplier = 1.
	light = moonlight
	base_energy = light.light_energy
	rng.randomize()
	clock = rng.randf_range(6., 14.)


func _process(dt: float) -> void:
	if dawn or not is_instance_valid(light):
		return
	clock -= dt
	if clock <= 0.:
		begin_strike()
	var glow := 0.
	if strike >= 0.:
		strike += dt
		# Two quick pulses, the second brighter, then a fading afterglow.
		glow = pulse(strike, .0, .06) * .7 + pulse(strike, .14, .09) * 1.4 + pulse(strike, .3, .5) * .35
		if strike > 1.:
			strike = -1.
	material.set_shader_parameter("flash", glow * (1.6 - distance))
	light.light_energy = base_energy + glow * (2.2 - distance * 1.4)
	if thunder_in >= 0.:
		thunder_in -= dt
		if thunder_in < 0.:
			var rumble := AudioStreamPlayer.new()
			rumble.stream = THUNDER
			rumble.bus = "Ambient"
			rumble.volume_db = lerpf(-3., -15., distance)
			rumble.pitch_scale = lerpf(1.05, .8, distance)
			add_child(rumble)
			rumble.finished.connect(rumble.queue_free)
			rumble.play()


func pulse(t: float, start: float, length: float) -> float:
	var k := (t - start) / length
	return 0. if k < 0. or k > 1. else (1. - k) * (1. - k)


func begin_strike() -> void:
	strike = 0.
	distance = rng.randf_range(.1, 1.)
	var yaw := rng.randf_range(-PI, PI)
	material.set_shader_parameter("flash_dir", Vector3(sin(yaw), rng.randf_range(.12, .4), cos(yaw)).normalized())
	thunder_in = .6 + distance * 4.5
	clock = rng.randf_range(14., 38.)


## The open sea out to the horizon, beyond the near water's moving waves: a flat, glossy
## plane far wider than the near water, so the sea never ends in an edge before the sky.
static func far_sea(parent: Node3D, height: float) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(6000, 6000)
	var sea := MeshInstance3D.new()
	sea.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("0b1416")
	mat.roughness = .18
	mat.metallic_specular = .6
	sea.material_override = mat
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Below the deepest trough of the near waves, so it only shows past their edge.
	sea.position.y = height - 1.4
	parent.add_child(sea)
