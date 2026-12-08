extends RefCounted
## Picks what Paloma is pointing at: the nearest thing within reach that the centre of the
## view rests on, with a little give for small objects, and nothing solid in the way. Both
## the ward and the island chapters choose their targets this way.

## How far from her eyes Paloma can reach to handle something.
const REACH := 2.4


static func pick(player: Node3D, targets: Dictionary, skip := func(_id): return false) -> String:
	var lens: Camera3D = player.camera
	var from := lens.global_position
	var aim := -lens.global_basis.z
	var eye: Vector3 = player.global_position + Vector3.UP * (1.12 if player.crouched else 1.42)
	var space := player.get_world_3d().direct_space_state
	var chosen := ""
	var best := INF
	for id in targets:
		if skip.call(id):
			continue
		var pos: Vector3 = targets[id].pos
		if eye.distance_to(pos) > REACH:
			continue
		var to := pos - from
		var along := to.dot(aim)
		if along <= .05:
			continue
		# How far the line of sight passes from the object; small things get a little give.
		var off := (to - aim * along).length()
		if off > clampf(.1 + along * .07, .16, .4):
			continue
		# She must be able to reach it: nothing solid between her eyes and the object.
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, pos, 1, [player.get_rid()]))
		if not hit.is_empty() and hit.position.distance_to(pos) > .45:
			continue
		if off / along < best:
			chosen = id
			best = off / along
	return chosen
