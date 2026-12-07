extends Node3D

const FIGURE = preload("res://assets/models/paloma.glb")
# Ward-issue tunic and trousers painted over the source avatar's casual clothes.
const WARD_ISSUE = preload("res://assets/models/paloma_ward_issue.jpg")
const WARD_ISSUE_NORMAL = preload("res://assets/models/paloma_ward_issue_normal.jpg")
# Metres per second measured from the source clips before removing root travel.
# Playback scales with ground speed so the feet stay planted at the faster default walk.
const CADENCE := {"Walk": 1.295, "Run": 3.157, "Sneak": .887}
var motion: AnimationPlayer


func _ready() -> void:
	var figure := FIGURE.instantiate() as Node3D
	add_child(figure)
	figure.rotation.y = PI
	figure.scale = Vector3.ONE * .97
	for mesh: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		# Layer 2 only: her bounce light reaches her, the floor decals do not.
		mesh.layers = 2
		dress(mesh)
	var bounce := OmniLight3D.new()
	bounce.light_cull_mask = 2
	bounce.light_color = Color("e5e1d2")
	bounce.light_energy = .72
	bounce.light_specular = .32
	bounce.omni_range = 3.5
	bounce.position = Vector3(.95, 2.55, -1.72)
	add_child(bounce)
	motion = figure.find_children("*", "AnimationPlayer", true, false)[0]
	motion.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for id in motion.get_animation_list():
		motion.get_animation(id).loop_mode = Animation.LOOP_LINEAR
	pose(0., 0., false, true)


func dress(mesh: MeshInstance3D) -> void:
	for i in mesh.get_surface_override_material_count():
		var source := mesh.get_active_material(i) as StandardMaterial3D
		if source and source.resource_name == "f008_body":
			var issue := source.duplicate() as StandardMaterial3D
			issue.albedo_texture = WARD_ISSUE
			issue.normal_texture = WARD_ISSUE_NORMAL
			mesh.set_surface_override_material(i, issue)


func pose(dt: float, speed: float, crouch: bool, _quiet: bool) -> void:
	var clip := "Idle"
	if crouch:
		clip = "Crouch" if speed < .11 else "Sneak"
	elif speed >= 2.55:
		clip = "Run"
	elif speed >= .11:
		clip = "Walk"
	if motion.current_animation != clip:
		motion.play(clip, .18)
	motion.speed_scale = clampf(speed / (.97 * float(CADENCE[clip])), .45, 1.75) if CADENCE.has(clip) else 1.
	motion.advance(dt)
