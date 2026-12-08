extends Control
## The ward's fire evacuation plan, laid out to read, with Paloma's own pencil ring where she
## stands and a tick for the way she faces. The sheet maps the ward as
## tools/make_ward_plan.py drew it: pixel = MARGIN + (x - WEST, z - NORTH) * SCALE.

const SHEET = preload("res://assets/art/ward_plan.png")
const SCALE := 24.
const WEST := -15.6
const NORTH := -53.6
const MARGIN := Vector2(120, 210)
const PENCIL := Color(.18, .17, .16, .85)

## Where Paloma stands, in the ward's x and z, and the way she faces.
var at := Vector2.ZERO
var yaw := 0.


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var sheet_size := Vector2(SHEET.get_size())
	var fit := minf(size.x / sheet_size.x, size.y / sheet_size.y)
	var drawn := sheet_size * fit
	var corner := (size - drawn) * .5
	draw_rect(Rect2(corner + Vector2(8, 10), drawn), Color(0, 0, 0, .35))
	draw_texture_rect(SHEET, Rect2(corner, drawn), false)
	var spot := corner + (MARGIN + (at - Vector2(WEST, NORTH)) * SCALE) * fit
	# A hand-drawn ring, a little uneven, and a short stroke for where she is looking.
	var points := PackedVector2Array()
	for i in 25:
		var t := TAU * i / 24.
		points.append(spot + Vector2(cos(t), sin(t)) * (11. + sin(t * 3.) * 1.2) * maxf(fit * 1.6, .8))
	draw_polyline(points, PENCIL, 2.2, true)
	var facing := Vector2(-sin(yaw), -cos(yaw))
	draw_line(spot + facing * 14 * maxf(fit * 1.6, .8), spot + facing * 26 * maxf(fit * 1.6, .8), PENCIL, 2.4, true)
