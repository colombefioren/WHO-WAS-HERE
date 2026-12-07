extends Node3D

const FIGURE = preload("res://assets/models/paloma.glb")
# Ward-issue tunic and trousers painted over the source avatar's casual clothes.
const WARD_ISSUE = preload("res://assets/models/paloma_ward_issue.jpg")
const WARD_ISSUE_NORMAL = preload("res://assets/models/paloma_ward_issue_normal.jpg")
# Worn black lace-ups fitted in model space by tools/fit_shoes.py.
const SHOES = preload("res://assets/models/ward_shoes.glb")
# Atlas islands of the source avatar's flat slippers: two U bands sharing one V band.
const SLIPPER_U := [Vector2(.165, .335), Vector2(.665, .835)]
const SLIPPER_V := Vector2(.11, .285)
# Below this height the old slipper is cut away; above it the collar stays as a sock.
const SOCK_LINE := .075
# Metres per second measured from the source clips before removing root travel.
# Playback scales with ground speed so the feet stay planted at the faster default walk.
const CADENCE := {"Walk": 1.295, "Run": 3.157, "Sneak": .887}
# Spring hem: joint radius, stiffness and drag, then the thigh capsule's radius,
# length and centre along the thigh bone. Lengths are in the skeleton's centimetres.
const HEM_RADIUS := 1.
const HEM_STIFFNESS := .9
const HEM_DRAG := .3
const THIGH_CAPSULE := Vector3(8.5, 46, 24)
var motion: AnimationPlayer
var hem: SpringBoneSimulator3D


func _ready() -> void:
	var figure := FIGURE.instantiate() as Node3D
	add_child(figure)
	figure.rotation.y = PI
	figure.scale = Vector3.ONE * .97
	for mesh: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		# Layer 2 only: her bounce light reaches her, the floor decals do not.
		mesh.layers = 2
		unshoe(mesh)
		dress(mesh)
	shoe(figure)
	hang_hem(figure.find_children("*", "Skeleton3D", true, false)[0])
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


## Cuts the source avatar's flat slippers out of the body; their rubber soles go entirely.
func unshoe(mesh: MeshInstance3D) -> void:
	var source := mesh.mesh as ArrayMesh
	if source == null or source.get_blend_shape_count() > 0:
		return
	var rebuilt := ArrayMesh.new()
	for s in source.get_surface_count():
		var material := source.surface_get_material(s)
		var id := material.resource_name if material else ""
		if id == "Vulcanized rubber":
			continue
		var arrays := source.surface_get_arrays(s)
		if id == "f008_body":
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var kept := PackedInt32Array()
			for t in range(0, index.size(), 3):
				var a := index[t]
				var b := index[t + 1]
				var c := index[t + 2]
				if not (slipper(points[a], uvs[a]) and slipper(points[b], uvs[b]) and slipper(points[c], uvs[c])):
					kept.append(a)
					kept.append(b)
					kept.append(c)
			arrays[Mesh.ARRAY_INDEX] = kept
		var flags := source.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		rebuilt.add_surface_from_arrays(source.surface_get_primitive_type(s), arrays, [], {}, flags)
		rebuilt.surface_set_material(rebuilt.get_surface_count() - 1, material)
	mesh.mesh = rebuilt


func slipper(point: Vector3, uv: Vector2) -> bool:
	if point.y >= SOCK_LINE or uv.y < SLIPPER_V.x or uv.y > SLIPPER_V.y:
		return false
	for band: Vector2 in SLIPPER_U:
		if uv.x >= band.x and uv.x <= band.y:
			return true
	return false


## Hangs each shoe from its foot bone. They were fitted in model space, so each is
## carried into its bone's rest frame once and then simply follows the bone.
func shoe(figure: Node3D) -> void:
	var skeleton := figure.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var to_skeleton := chain(skeleton, figure).affine_inverse()
	var pair := SHOES.instantiate() as Node3D
	for side in ["L", "R"]:
		var piece := pair.find_child("shoe_" + side, true, false) as MeshInstance3D
		var placed := chain(piece, pair)
		var bone := "Bip01 %s Foot" % side
		var hold := BoneAttachment3D.new()
		hold.bone_name = bone
		skeleton.add_child(hold)
		piece.get_parent().remove_child(piece)
		hold.add_child(piece)
		piece.transform = skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse() * to_skeleton * placed
		piece.layers = 2
	pair.free()


## Lets the tunic's hem swing on the spring chains rigged by tools/fit_observation.py.
## A capsule along each thigh keeps the cotton outside her legs as they swing.
func hang_hem(skeleton: Skeleton3D) -> void:
	hem = SpringBoneSimulator3D.new()
	skeleton.add_child(hem)
	var chains: Array[String] = []
	for bone in skeleton.get_bone_count():
		var id := skeleton.get_bone_name(bone)
		if id.begins_with("Hem ") and id.ends_with(" Upper"):
			chains.append(id.trim_suffix(" Upper"))
	hem.setting_count = chains.size()
	for i in chains.size():
		var lower := skeleton.find_bone(chains[i] + " Lower")
		hem.set_root_bone_name(i, chains[i] + " Upper")
		hem.set_end_bone_name(i, chains[i] + " Lower")
		hem.set_extend_end_bone(i, true)
		hem.set_end_bone_direction(i, SpringBoneSimulator3D.BONE_DIRECTION_FROM_PARENT)
		hem.set_end_bone_length(i, skeleton.get_bone_rest(lower).origin.length())
		hem.set_radius(i, HEM_RADIUS)
		hem.set_stiffness(i, HEM_STIFFNESS)
		hem.set_drag(i, HEM_DRAG)
		# Simulate in her own frame: walking speed alone must not stream the hem
		# out behind her, only the sway and bounce of her hips.
		hem.set_center_from(i, SpringBoneSimulator3D.CENTER_FROM_NODE)
		hem.set_center_node(i, hem.get_path_to(self))
	for side in ["L", "R"]:
		var thigh := SpringBoneCollisionCapsule3D.new()
		hem.add_child(thigh)
		thigh.bone_name = "Bip01 %s Thigh" % side
		# Biped bones run along +X; the capsule's axis is its local Y.
		thigh.rotation_offset = Quaternion(Vector3.BACK, -PI / 2)
		thigh.position_offset = Vector3(THIGH_CAPSULE.z, 0, 0)
		thigh.radius = THIGH_CAPSULE.x
		thigh.height = THIGH_CAPSULE.y


## The transform of node relative to its ancestor top.
func chain(node: Node3D, top: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	while node != top:
		t = node.transform * t
		node = node.get_parent() as Node3D
	return t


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
	motion.speed_scale = clampf(speed / (.97 * float(CADENCE[clip])), .45, 2.05) if CADENCE.has(clip) else 1.
	motion.advance(dt)
