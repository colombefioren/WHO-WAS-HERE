extends Control
## A tide rubbing, a moving counterweight gauge, or the three pens of the fault recorder.
const FACE = preload("res://assets/fonts/SpecialElite-Regular.ttf")
const PAPER := Color("cec8b4")
const INK := Color("3b4541")
const BLUE := Color("385e69")
var kind := ""
var weights: Array = []


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	if kind == "trace":
		draw_trace()
	else:
		draw_wells()


func draw_wells() -> void:
	var top := 34.
	var bottom := size.y - 28.
	var unit := (bottom - top) / 3.
	for i in 3:
		var x := size.x * (i + .55) / 3.
		draw_line(Vector2(x, top - 7), Vector2(x, bottom + 6), INK, 2, true)
		for h in 4:
			draw_line(
				Vector2(x - 9, bottom - unit * h), Vector2(x + 8, bottom - unit * h), INK, 1.4, true
			)
		if kind == "rubbing" and i == 1:
			continue
		var y := bottom - unit * int(weights[i])
		draw_circle(Vector2(x, y), 7., BLUE, true, -1, true)
		draw_string(
			FACE,
			Vector2(x - 29, 21.),
			["House", "Pier", "Sea"][i],
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			16,
			INK
		)
		draw_string(
			FACE, Vector2(x + 15, y + 6), str(weights[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, BLUE
		)


func draw_trace() -> void:
	var left := 92.
	var usable := size.x - left - 18.
	for tick in 17:
		var x := left + usable * tick / 16.
		draw_line(Vector2(x, 10), Vector2(x, size.y - 12), Color("adae99"), 1)
	for i in 3:
		var baseline := 27. + i * 41.
		draw_string(
			FACE,
			Vector2(9, baseline + 5),
			["Chair", "Bed 04", "Return"][i],
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			15,
			INK
		)
		var pen := PackedVector2Array()
		for n in 221:
			var t := n / 220.
			var active := t < .43 if i < 2 else t > .71
			var pulse := absf(sin((t * 17. + i * .19) * TAU)) ** 13 * 12. if active else 0.
			pen.append(Vector2(left + t * usable, baseline - pulse))
		draw_polyline(pen, BLUE if i == 2 else INK, 1.7, true)
	if not weights.is_empty():
		var cursor: float = left + usable * [.23, .43, .76][int(weights[0])]
		draw_line(Vector2(cursor, 8), Vector2(cursor, size.y - 8), Color("914d30"), 2, true)
