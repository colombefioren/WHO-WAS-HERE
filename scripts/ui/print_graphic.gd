extends Control
## Ink diagrams for the accession files and tape monitor.
var motif := "wave"
var ink := Color("bfae8e")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var mid := h * .5
	if motif in ["wave", "surf", "reel", "echo"]:
		draw_line(Vector2(0, mid), Vector2(w, mid), Color(ink, .34), 1)
		var seed_value := motif.hash() % 11
		for i in int(w / 4):
			var u := i * 4.0 / w
			var envelope := .14 + .72 * pow(absf(sin(u * 7.8 + seed_value) * cos(u * 2.4)), 2)
			var amp := h * .42 * envelope * (.13 + .87 * absf(sin(i * 1.38) * cos(i * .43)))
			draw_line(Vector2(i * 4, mid - amp), Vector2(i * 4, mid + amp), ink, 1.45)
	elif motif in ["index", "diagram", "drawing", "note"]:
		for j in 6:
			draw_line(Vector2(0, j * h / 6), Vector2(w, j * h / 6), Color(ink, .17), 1.)
		var ps := PackedVector2Array(
			[
				Vector2(.03 * w, .69 * h),
				Vector2(.22 * w, .69 * h),
				Vector2(.22 * w, .25 * h),
				Vector2(.52 * w, .25 * h),
				Vector2(.52 * w, .74 * h),
				Vector2(.83 * w, .74 * h),
				Vector2(.83 * w, .42 * h),
				Vector2(.98 * w, .42 * h)
			]
		)
		draw_polyline(ps, ink, 2, true)
		for j in [1, 3, 5]:
			draw_circle(ps[j], 4, ink)
	elif motif == "photo":
		for i in 6:
			var p := Vector2(w * (.09 + i * .157), mid + sin(i * 2.) * 5)
			draw_circle(p - Vector2(0, 7), 7, ink)
			draw_arc(p + Vector2(0, 13), 14, PI, TAU, 16, ink, 2, true)
	else:
		for i in int(w / 6):
			var ht: float = h * (.47 if i % 5 == 0 else .2)
			draw_line(Vector2(i * 6, mid), Vector2(i * 6, mid + ht), ink, 1)
		var pts := PackedVector2Array()
		for i in int(w / 3):
			var y := mid - h * .12
			if motif == "shutter" and i > int(w / 8):
				y -= h * .2
			pts.append(Vector2(i * 3, y + sin(i * .86) * 1.2))
		if pts.size() > 1:
			draw_polyline(pts, ink, 1.5, true)
