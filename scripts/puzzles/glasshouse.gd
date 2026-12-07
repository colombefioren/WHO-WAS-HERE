extends RefCounted
## Six ceramic elbows feed a serial rinse rack. Turns are clockwise from north/east.
const START := [0, 0, 1, 2, 1, 3]
const STEP := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const LETTERS := ["A", "B", "C", "D", "E", "F"]


static func trace(turns: Array) -> Dictionary:
	var visited := []
	var cell := Vector2i.ZERO
	var incoming := 3
	while cell.x >= 0 and cell.x < 3 and cell.y >= 0 and cell.y < 2:
		var index := cell.y * 3 + cell.x
		var first := int(turns[index])
		var second := (first + 1) % 4
		if index in visited or incoming not in [first, second]:
			break
		visited.append(index)
		var outgoing := second if incoming == first else first
		cell += Vector2i(STEP[outgoing])
		incoming = (outgoing + 2) % 4
	return {"wet": visited, "drains": cell == Vector2i(3, 1) and visited.size() == 6}


## For equal empty sleeves, comparing equal-sized pans leaves exactly the
## candidates on the heavier side, or those off the beam when the pans balance.
static func compare(pans: Array, candidates: Array, master: int) -> Array:
	var side := int(pans[master])
	return candidates.filter(func(candidate): return int(pans[int(candidate)]) == side)
