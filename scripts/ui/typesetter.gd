extends CanvasLayer
const DISPLAY = preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
# Old institutional print for headings and prose, a worn typewriter for records and prompts.
const SERIF = preload("res://assets/fonts/IMFellEnglish-Regular.ttf")
const MONO = preload("res://assets/fonts/SpecialElite-Regular.ttf")
const ITALIC = preload("res://assets/fonts/IMFellEnglish-Italic.ttf")
const VEIL = preload("res://shaders/veil.gdshader")
const Graphic = preload("res://scripts/ui/print_graphic.gd")
const BONE := Color("e8e4d5")
const PALE := Color("b3bcb1")
const GOLD := Color("d2af83")
const RED := Color("bf7661")
const DIM := Color("7d857c")
const RUST := Color("6b3a30")
const INK := Color("1e2929")
const PAPER := Color("d7d2bd")
var surface := Control.new()
var screen: Control
var page: VBoxContainer
var content: VBoxContainer
var mode := ""
var game


func setup(host) -> void:
	game = host
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE


func clear(next: String) -> void:
	if mode in ["comparator", "splicer"] and next != mode:
		game.stop_audition()
	if is_instance_valid(screen):
		surface.remove_child(screen)
		screen.queue_free()
	mode = next
	screen = Control.new()
	surface.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = (Control.MOUSE_FILTER_IGNORE if mode == "play" else Control.MOUSE_FILTER_STOP)
	game.set_playing(mode == "play")


func fill(parent: Control, color: Color) -> ColorRect:
	var n := ColorRect.new()
	n.color = color
	parent.add_child(n)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return n


func label(parent: Control, value: String, font: Font, size_px: int, tint := BONE, wrap := false) -> Label:
	var n := Label.new()
	n.text = value
	n.add_theme_font_override("font", font)
	n.add_theme_font_size_override("font_size", size_px)
	n.add_theme_color_override("font_color", tint)
	if wrap:
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(n)
	return n


func stack(parent: Control, spacing := 12) -> VBoxContainer:
	var n := VBoxContainer.new()
	parent.add_child(n)
	n.add_theme_constant_override("separation", spacing)
	return n


func row(parent: Control, spacing := 12) -> HBoxContainer:
	var n := HBoxContainer.new()
	parent.add_child(n)
	n.add_theme_constant_override("separation", spacing)
	return n


func rule(parent: Control, tint := Color("66726b")) -> void:
	var n := ColorRect.new()
	n.color = tint
	n.custom_minimum_size.y = 1
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(n)


func space(parent: Control, amount: int) -> void:
	var n := Control.new()
	n.custom_minimum_size.y = amount
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(n)


func style(bg: Color, edge: Color, left := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.border_width_left = left
	s.content_margin_left = 15
	s.content_margin_right = 16
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	return s


## A line of text that can be chosen. Off paper it rests dim and, when chosen,
## brightens behind a thin rust mark, like a lamp finding it in the dark.
func button(parent: Control, value: String, fn: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = value
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size.y = 40
	var on_paper := mode == "notebook"
	var tone := Color("453626") if on_paper else (GOLD if primary else Color("c9c6b6"))
	var lit := Color("1f170e") if on_paper else BONE
	b.add_theme_font_override("font", SERIF)
	b.add_theme_font_size_override("font_size", 25)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var active: bool = state in ["hover", "pressed", "focus"]
		var bg := Color("57492c20") if on_paper else Color("8a2d2112")
		var box := style(bg if active else Color.TRANSPARENT, Color("9c4a3a") if not on_paper else tone)
		box.content_margin_left = 14
		box.content_margin_right = 10
		box.content_margin_top = 2
		box.content_margin_bottom = 2
		box.border_width_left = 2 if active else 0
		if not active:
			box.content_margin_left = 16
		b.add_theme_stylebox_override(state, box)
	b.add_theme_color_override("font_color", tone)
	for state in ["font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(state, lit)
	b.mouse_entered.connect(func(): b.grab_focus())
	parent.add_child(b)
	b.pressed.connect(fn)
	return b


func graphic(parent: Control, id: String, height: float, tint: Color) -> void:
	var n := Graphic.new()
	n.motif = id
	n.ink = tint
	n.custom_minimum_size.y = height
	parent.add_child(n)


func bounds(n: Control, l: float, t: float, r: float, b: float) -> void:
	n.anchor_left = l
	n.anchor_top = t
	n.anchor_right = r
	n.anchor_bottom = b


## The world dimmed and blurred behind a screen.
func veil(parent: Control, depth := .72) -> ColorRect:
	var n := fill(parent, Color.WHITE)
	var shade := ShaderMaterial.new()
	shade.shader = VEIL
	shade.set_shader_parameter("depth", depth)
	n.material = shade
	return n


func frame(id: String, kicker: String, title: String, back: Callable) -> void:
	clear(id)
	veil(screen)
	var panel := PanelContainer.new()
	screen.add_child(panel)
	bounds(panel, .1, .07, .9, .93)
	var bg := style(Color.TRANSPARENT, Color.TRANSPARENT)
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		bg.set_content_margin(side, 24)
	bg.content_margin_top = 18
	bg.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", bg)
	page = stack(panel, 8)
	if not kicker.is_empty():
		var tag := label(page, kicker.replace("    ", "  "), MONO, 14, DIM)
		tag.add_theme_constant_override("outline_size", 0)
	var top := row(page)
	var k := label(top, title, SERIF, 46, BONE, true)
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if id in ["calls", "evidence", "balance", "rinse", "contact", "comparator", "splicer", "compare", "destinations", "circuit"]:
		button(top, "Hint  [H]", func(): game.ui.hint())
	button(top, "Return  [Esc]", back)
	rule(page, RUST)
	var scroll := ScrollContainer.new()
	page.add_child(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content = stack(scroll, 12)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL


const FORM_KEYS := ["transfer", "shutter", "diagram", "index", "surf", "echo", "second_donor", "reel"]


func paper_entry(parent: Control, id: String) -> void:
	var data: Array = game.chapter.entries[id]
	if id in FORM_KEYS:
		var form := TextureRect.new()
		form.texture = load("res://assets/art/records/%s.jpg" % id)
		form.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		form.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		form.custom_minimum_size.y = 255
		parent.add_child(form)
		var transcript := label(parent, data[2], MONO, 18, BONE, true)
		transcript.hide()
		var toggle := button(parent, "Read transcript", func(): transcript.visible = not transcript.visible)
		transcript.visibility_changed.connect(func(): toggle.text = "Close transcript" if transcript.visible else "Read transcript")
	else:
		var panel := PanelContainer.new()
		parent.add_child(panel)
		panel.add_theme_stylebox_override("panel", style(PAPER, Color("af9c82"), 2))
		var col := stack(panel, 8)
		if id in ["photo", "drawing"]:
			var picture := TextureRect.new()
			picture.texture = (
				preload("res://assets/art/breakfast.png") if id == "photo" else preload("res://assets/art/house-drawing.png")
			)
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.custom_minimum_size.y = 167
			col.add_child(picture)
		label(col, data[2], ITALIC if id in ["note", "envelope"] else MONO, 22, INK, true)
	label(parent, "“" + data[3] + "”", ITALIC, 23, Color("c8cebe"), true)
