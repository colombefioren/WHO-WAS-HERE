extends RefCounted
## Picks what Paloma is pointing at: the thing within reach that the centre of the view rests
## on, or passes close to, with nothing solid in the way. A target counts when the line of
## sight meets any surface near it, so a door or a desk answers wherever on it she looks,
## not only at one exact point. Both the ward and the island chapters choose this way.

## How far from her eyes Paloma can reach to handle something.
const REACH := 2.7
## How near a target the line of sight must land on a surface for the target to count.
const NEAR := .6


static func pick(player: Node3D, targets: Dictionary, skip := Callable(), previous := "") -> String:
	var lens: Camera3D = player.camera
	var from := lens.global_position
	var aim := -lens.global_basis.z
	var eye: Vector3 = player.global_position + Vector3.UP * (1.12 if player.crouched else 1.42)
	var space := player.get_world_3d().direct_space_state
	# Where the line of sight first meets something solid, within her reach.
	var sight := space.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, from + aim * (from.distance_to(eye) + REACH + NEAR), 1, [player.get_rid()])
	)
	var chosen := ""
	var best := INF
	for id in targets:
		if skip.is_valid() and skip.call(id):
			continue
		var pos: Vector3 = targets[id].pos
		if eye.distance_to(pos) > REACH:
			continue
		var to := pos - from
		var along := to.dot(aim)
		if along <= .05:
			continue
		# How far the line of sight passes from the object, as an angle, with some give.
		var off := (to - aim * along).length()
		var score := off / along
		var landed := INF if sight.is_empty() else (sight.position as Vector3).distance_to(pos)
		if landed < NEAR:
			# The eye rests on the surface the object sits on, or on the object itself.
			score = minf(score, landed / along * .5)
		elif off > clampf(.18 + along * .1, .24, .5):
			continue
		# She must be able to reach it: nothing solid between her eyes and the object.
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, pos, 1, [player.get_rid()]))
		if not hit.is_empty() and hit.position.distance_to(pos) > .45:
			continue
		if id == previous:
			score *= .85
		if score < best:
			chosen = id
			best = score
	return chosen
