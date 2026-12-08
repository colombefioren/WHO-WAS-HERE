extends Control
## The aiming point at the centre of the screen. Over nothing it is a small soft dot; over
## something Paloma can reach and handle it widens into a thin ring. It never names the
## thing or the key, so finding what matters in a room is left to the player.

const INK := Color(1, 1, 1)
const SHADOW := Color(0, 0, 0, .45)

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
	open = move_toward(open, target, dt * 6.)
	if not is_equal_approx(was, open):
		queue_redraw()


func _draw() -> void:
	var c := size * .5
	var ease := open * open * (3. - 2. * open)
	# The dot shrinks away as the ring opens around it.
	var dot := lerpf(1.9, 1.2, ease)
	draw_circle(c, dot + 1., Color(SHADOW, SHADOW.a * .8))
	draw_circle(c, dot, Color(INK, lerpf(.62, .85, ease)))
	if ease <= .01:
		return
	var r := lerpf(3., 9., ease)
	draw_arc(c, r, 0., TAU, 40, Color(SHADOW, SHADOW.a * ease), 3., true)
	draw_arc(c, r, 0., TAU, 40, Color(INK, .82 * ease), 1.25, true)
