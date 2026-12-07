extends Node
## Drives an unstable light: a failing tube stutters, an emergency beacon pulses.

var lamp: Light3D
## Optional emissive tube, hidden whenever the lamp drops out.
var glass: Node3D
var pulse := false
var base := -1.
var clock := 0.
var hold := 0.
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	if is_instance_valid(lamp):
		base = lamp.light_energy


func _process(dt: float) -> void:
	if not is_instance_valid(lamp):
		return
	clock += dt
	if pulse:
		lamp.light_energy = base * (.25 + .75 * pow(.5 + .5 * sin(clock * 2.4), 3.))
		return
	hold -= dt
	if hold > 0:
		return
	# Mostly steady, with bursts of stutter and short blackouts.
	if rng.randf() < .08:
		lamp.light_energy = 0.
		hold = rng.randf_range(.05, .5)
	else:
		lamp.light_energy = base * rng.randf_range(.75, 1.) if rng.randf() < .3 else base
		hold = rng.randf_range(.03, .9)
	if is_instance_valid(glass):
		glass.visible = lamp.light_energy > base * .3
