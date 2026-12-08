extends "res://scripts/player/paloma_model.gd"
## The daughter crosses the last step to the seated observer and folds her arms around her.
var bones: Skeleton3D
var start: Vector3
var chair: Vector3
var finish: Vector3
var previous := 0.0


func reach_for(seat: Vector3) -> void:
	bones = find_children("*", "Skeleton3D", true, false)[0]
	start = position
	chair = Vector3(seat.x, start.y, seat.z)
	if start.distance_squared_to(chair) < .001:
		chair.z += .12
	look_at(chair, Vector3.UP)
	var towards := start.direction_to(chair)
	finish = chair - towards * .38 + Vector3.UP.cross(towards) * .16
	(
		create_tween()
		. tween_method(move_into_embrace, 0., 1., 1.55)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_IN_OUT)
	)


func move_into_embrace(t: float) -> void:
	var travel := smoothstep(0., .85, t)
	var before := position
	position = start.lerp(finish, travel)
	var dt := maxf(.0001, (t - previous) * 1.55)
	previous = t
	pose(dt, minf(2.1, before.distance_to(position) / dt), false, true)
	var reach := smoothstep(.18, .94, t)
	for side in ["L", "R"]:
		var sign_side := -1. if side == "L" else 1.
		var sideways := global_basis.x * sign_side
		var shoulder := chair + Vector3.UP * 1.18 + sideways * .26
		aim_bone(
			"Bip01 " + side + " UpperArm",
			"Bip01 " + side + " Forearm",
			shoulder + sideways * .16,
			reach
		)
		aim_bone(
			"Bip01 " + side + " Forearm",
			"Bip01 " + side + " Hand",
			shoulder + global_basis.z * -.11,
			reach
		)


func aim_bone(parent_name: String, child_name: String, target: Vector3, weight: float) -> void:
	var joint := bones.find_bone(parent_name)
	var child := bones.find_bone(child_name)
	var frame := bones.get_bone_global_pose(joint)
	var current := frame.origin.direction_to(bones.get_bone_global_pose(child).origin)
	var desired := frame.origin.direction_to(bones.to_local(target))
	if desired.length_squared() < .5:
		return
	var rotation := Quaternion(current, desired) * frame.basis.get_rotation_quaternion()
	var parent := (
		bones.get_bone_global_pose(bones.get_bone_parent(joint)).basis.get_rotation_quaternion()
	)
	var local := bones.get_bone_pose_rotation(joint)
	bones.set_bone_pose_rotation(joint, local.slerp(parent.inverse() * rotation, weight))
