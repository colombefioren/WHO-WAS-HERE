extends Node3D
## Joint poses are applied to the fitted, weighted mesh in its authored rest space.
const FIGURE = preload("res://assets/models/paloma.glb")
var rig: Skeleton3D
var bones: Dictionary = {}
var pelvis_rest: Vector3
var phase := 0.
var elapsed := 0.
var stride := 0.
var lowering := 0.


func _ready() -> void:
	var figure := FIGURE.instantiate()
	add_child(figure)
	for mesh: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		mesh.set_layer_mask_value(2, true)
	# Soft bounced light keeps the eyes readable in the unbaked interiors.
	var bounce := OmniLight3D.new()
	bounce.light_cull_mask = 2
	bounce.light_color = Color("e5e1d2")
	bounce.light_energy = .86
	bounce.light_specular = .34
	bounce.omni_range = 4.1
	bounce.omni_attenuation = .72
	bounce.position = Vector3(.95, 2.6, -1.72)
	add_child(bounce)
	rig = figure.find_children("*", "Skeleton3D", true, false)[0]
	for i in rig.get_bone_count():
		bones[rig.get_bone_name(i)] = i
	pelvis_rest = rig.get_bone_rest(bones["root"]).origin
	pose(1., 0., false, true)


func rotate_joint(id: String, angles: Vector3) -> void:
	rig.set_bone_pose_rotation(bones[id], Quaternion.from_euler(angles))


func pose(dt: float, speed: float, crouch: bool, quiet: bool) -> void:
	elapsed += dt
	stride = lerpf(stride, minf(speed / 2.38, 1.35), 1. - exp(-dt * 10.))
	lowering = lerpf(lowering, 1. if crouch else 0., 1. - exp(-dt * 9.))
	phase += dt * speed * 3.65
	var breath := sin(elapsed * 1.75)
	var swing := sin(phase) * stride
	var lift := (absf(cos(phase)) * .016 * stride + .003 * breath) if not quiet else 0.
	rig.set_bone_pose_position(bones["root"], pelvis_rest + Vector3(.011 * swing, lift - .31 * lowering, 0))
	rotate_joint("spine04", Vector3(-.13 * lowering, -swing * .052, 0))
	rotate_joint("spine02", Vector3(-.07 * lowering + breath * .007, swing * .095, -swing * .023))
	rotate_joint("head", Vector3(.05 + .13 * lowering, -swing * .037, .008 * breath))
	for side in [1., -1.]:
		var suffix: String = "_L" if side > 0 else "_R"
		var leg: float = side * swing
		rotate_joint("upperarm01" + suffix, Vector3(-.055 - leg * .47, .018 * side, -.04 * side))
		rotate_joint("lowerarm01" + suffix, Vector3(.09 + .19 * maxf(0., -leg) + .20 * lowering, 0, .015 * side))
		rotate_joint("upperleg01" + suffix, Vector3(.95 * lowering + .58 * leg, 0, -.025 * side * lowering))
		var bend := .07 + .72 * maxf(0., -side * cos(phase)) * stride
		rotate_joint("lowerleg01" + suffix, Vector3(-bend - 1.62 * lowering, 0, 0))
		rotate_joint("foot" + suffix, Vector3(.6 * lowering + .39 * bend - .27 * leg, 0, .025 * side * lowering))
