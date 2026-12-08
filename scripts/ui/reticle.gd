extends Control
## The aiming point at the centre of the screen. Over nothing it is a faint dot; over
## something Paloma can reach and handle it opens into a ring with the E key under it. It
## never names the thing, so finding what matters in a room is left to the player.

const DOT := Color(0.94, 0.91, 0.86, 0.55)
const LIT := Color(1.0, 0.81, 0.54, 0.95)

var font: Font
## 0 over nothing, 1 over something that can be handled, eased between the two.
var open := 0.
var target := 0.


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(80, 80)


func point(active: bool) -> void:
	target = 1. if active else 0.


func _process(dt: float) -> void:
	var was := open
	open = move_toward(open, target, dt * 7.)
	if not is_equal_approx(was, open):
		queue_redraw()


func _draw() -> void:
	var c := size * .5
	var ease := open * open * (3. - 2. * open)
	draw_circle(c, lerpf(2.2, 2.6, ease), DOT.lerp(LIT, ease))
	if ease <= .01:
		return
	var ring := Color(LIT, LIT.a * ease)
	draw_arc(c, lerpf(4., 13., ease), 0., TAU, 48, ring, 2., true)
	if font:
		var key := "E"
		var at := c + Vector2(0, 32)
		var w := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var cap := Rect2(at - Vector2(11, 14), Vector2(22, 20))
		draw_rect(cap, Color(0.04, 0.06, 0.06, 0.78 * ease))
		draw_rect(cap, Color(0.94, 0.91, 0.86, 0.35 * ease), false, 1.)
		draw_string(font, at - Vector2(w * .5, -1), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.94, 0.91, 0.86, ease))
