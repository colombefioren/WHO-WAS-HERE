extends Control
## Both impressions use one botanical plate. Damage and orientation carry the evidence.
var sheet := 0
var reversed := false
var specimen := false
const GRAIN = preload("res://assets/art/concrete.png")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func point(p: Vector2) -> Vector2:
	var scale_factor := minf(size.x / 195., size.y / 195.)
	return size * .5 + Vector2(-p.x if reversed else p.x, p.y) * scale_factor


func spine(y: float) -> Vector2:
	return Vector2(6. * sin((y + 11.) * .021) - .05 * y, y)


func _draw() -> void:
	var ink := Color("e6e4d4") if not specimen else Color("4a492d")
	var sheet_rect := Rect2(Vector2.ZERO, size)
	draw_rect(sheet_rect, Color("cebea0"))
	var bed := sheet_rect.grow(-7.)
	draw_rect(bed, Color("254758") if not specimen else Color("c3b59a"))
	draw_texture_rect(GRAIN, bed, false, Color(1, 1, 1, .13))
	var rachis := PackedVector2Array()
	for i in 34:
		rachis.append(point(spine(86. - 5. * i)))
	draw_polyline(rachis, ink, 1.8, true)
	for tier in 8:
		for side in [-1, 1]:
			var y := 50. - tier * 16.9 + float(side) * 1.7
			var missing := 5 if specimen or sheet != 2 else 3
			if tier == missing and side == -1:
				continue
			var width: float = (59. - tier * 5. + 2.7 * sin(tier + side)) * side
			var short_side := 1 if specimen or sheet != 0 else -1
			var length_ratio := .34 if tier == 1 and side == short_side else 1.
			var base := spine(y)
			var branch := PackedVector2Array()
			for j in 16:
				var u := length_ratio * j / 15.
				branch.append(point(base + Vector2(width * u, -19. * u - 4. * sin(PI * u))))
			draw_polyline(branch, ink, 1.3, true)
			for j in 11:
				var u := (j + .3) / 11.
				if u > length_ratio:
					break
				var attach := base + Vector2(width * u, -19. * u - 4. * sin(PI * u))
				for edge in [-1., 1.]:
					var reach := (1. - u * .77) * (1. - tier * .045)
					var tip := Vector2(float(side) * (9. + 2. * sin(j + tier)), edge * 8. - 2.) * reach
					var belly := Vector2(-tip.y, tip.x).normalized() * (1.7 + .7 * sin(j)) * reach
					var leaf := PackedVector2Array(
						[
							point(attach),
							point(attach + tip * .33 + belly),
							point(attach + tip * .73 + belly * .47),
							point(attach + tip),
							point(attach + tip * .51 - belly * .7)
						]
					)
					draw_colored_polygon(leaf, ink.lightened(.06 * (j % 3)) if specimen else ink)
	var pin := point(Vector2(-66, -67))
	draw_circle(pin, 3.4, Color("a48c6e"))
	draw_circle(pin, 1.9, Color("423d35") if specimen else ink)
