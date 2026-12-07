extends SceneTree
## Bakes Rocketbox's brisk walking capture into an in-place clip on Paloma's rig.
##
## godot --headless --script tools/bake_brisk_walk.gd -- PATH/f_walk_fast_02.max.fbx
##
## The capture is f_walk_fast_02 from the Microsoft Rocketbox library (MIT), folder
## Assets/Animations/all_animations_max_motextr_xy. Its biped has Paloma's bone
## lengths and axes, so local rotations carry over unchanged. Only the root differs:
## the capture drives a Bip01 bone above the pelvis, while Paloma's Bip01 is a fixed
## node, so the two are folded into her pelvis track and the forward travel removed.
## Fingers and face are not captured; they follow her relaxed walk at the same phase.

const FIGURE := "res://assets/models/paloma.glb"
const OUT := "res://assets/models/paloma_brisk_walk.res"
const CAPTURED := ["Bip01 Spine", "Bip01 Spine1", "Bip01 Spine2", "Bip01 Neck", "Bip01 Head",
	"Bip01 L Thigh", "Bip01 L Calf", "Bip01 L Foot", "Bip01 L Toe0",
	"Bip01 R Thigh", "Bip01 R Calf", "Bip01 R Foot", "Bip01 R Toe0",
	"Bip01 L Clavicle", "Bip01 L UpperArm", "Bip01 L Forearm", "Bip01 L Hand",
	"Bip01 R Clavicle", "Bip01 R UpperArm", "Bip01 R Forearm", "Bip01 R Hand"]


func _initialize() -> void:
	var fbx := FBXDocument.new()
	var state := FBXState.new()
	if fbx.append_from_file(OS.get_cmdline_user_args()[0], state) != OK:
		push_error("Cannot read the capture")
		quit(1)
		return
	var capture := fbx.generate_scene(state)
	var player: AnimationPlayer = capture.find_children("*", "AnimationPlayer", true, false)[0]
	var source := player.get_animation(player.get_animation_list()[0])
	var figure := (load(FIGURE) as PackedScene).instantiate() as Node3D
	var walk := (figure.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation("Walk")
	var hip := (figure.get_node("Bip01") as Node3D).transform.affine_inverse()

	var clip := Animation.new()
	clip.length = source.length
	clip.loop_mode = Animation.LOOP_LINEAR
	clip.step = 1. / 30.
	var frames := roundi(source.length * 30.)
	var root_position := track(source, "Bip01", Animation.TYPE_POSITION_3D)
	var root_rotation := track(source, "Bip01", Animation.TYPE_ROTATION_3D)
	var pelvis_rotation := track(source, "Bip01 Pelvis", Animation.TYPE_ROTATION_3D)
	var travel := source.position_track_interpolate(root_position, source.length) - source.position_track_interpolate(root_position, 0.)
	travel.y = 0.
	var position := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(position, "Bip01/Skeleton3D:Bip01 Pelvis")
	var rotation := clip.add_track(Animation.TYPE_ROTATION_3D)
	clip.track_set_path(rotation, "Bip01/Skeleton3D:Bip01 Pelvis")
	for i in frames + 1:
		var t := source.length * i / frames
		var root := Transform3D(Basis(source.rotation_track_interpolate(root_rotation, t)),
			source.position_track_interpolate(root_position, t) - travel * t / source.length)
		var pelvis := hip * root * Transform3D(Basis(source.rotation_track_interpolate(pelvis_rotation, t)))
		clip.position_track_insert_key(position, t, pelvis.origin)
		clip.rotation_track_insert_key(rotation, t, pelvis.basis.orthonormalized().get_rotation_quaternion())

	for walked in walk.get_track_count():
		if walk.track_get_type(walked) != Animation.TYPE_ROTATION_3D:
			continue
		var path := walk.track_get_path(walked)
		var bone := String(path).get_slice(":", 1)
		if bone == "Bip01 Pelvis":
			continue
		var baked := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(baked, path)
		var captured := track(source, bone, Animation.TYPE_ROTATION_3D) if bone in CAPTURED else -1
		for i in frames + 1:
			var t := source.length * i / frames
			var turn: Quaternion
			if captured >= 0:
				turn = source.rotation_track_interpolate(captured, t)
			else:
				turn = walk.rotation_track_interpolate(walked, fmod(t / source.length * walk.length, walk.length))
			clip.rotation_track_insert_key(baked, t, turn)
	var saved := ResourceSaver.save(clip, OUT)
	print("Baked %s: %d tracks, %.4f s, %.3f m per cycle" % [OUT, clip.get_track_count(), clip.length, travel.length()])
	capture.free()
	figure.free()
	quit(saved)


func track(clip: Animation, bone: String, type: int) -> int:
	for t in clip.get_track_count():
		if clip.track_get_type(t) == type and String(clip.track_get_path(t)).get_slice(":", 1) == bone:
			return t
	return -1
