extends CanvasLayer
## The look every screen shares: typefaces, colours, panels, buttons and key caps.
##
## Words the player reads at length are set in Crimson Text, labels, buttons and prompts in
## Barlow, and the ward's own typed records in Special Elite. Screens sit on worn steel
## plates, records and cards are sheets of paper, and whatever the player points at warms
## to amber.
const SERIF = preload("res://assets/fonts/CrimsonText-Regular.ttf")
const ITALIC = preload("res://assets/fonts/CrimsonText-Italic.ttf")
const SANS = preload("res://assets/fonts/Barlow-Medium.ttf")
const SANS_BOLD = preload("res://assets/fonts/Barlow-SemiBold.ttf")
const DISPLAY = preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const TYPEWRITER = preload("res://assets/fonts/SpecialElite-Regular.ttf")
## The game's name on the title screen, in old institutional print.
const WORDMARK = preload("res://assets/fonts/IMFellEnglish-Regular.ttf")
const VEIL = preload("res://shaders/veil.gdshader")
## The materials screens are made of: worn steel plate, ward paper, masking tape for names,
## and a fade to black.
const PLATE = preload("res://assets/ui/panel.png")
const SHEET = preload("res://assets/ui/paper.png")
const TAPE = preload("res://assets/ui/tape.png")
const SHADE = preload("res://assets/ui/shade.png")
const Graphic = preload("res://scripts/ui/print_graphic.gd")
const BONE := Color("efe9dc")
const PALE := Color("b8c0b8")
const DIM := Color("808b85")
const GOLD := Color("e3a85f")
const RED := Color("d6745e")
const RUST := Color("8c4b3b")
const INK := Color("1f2525")
const PAPER := Color("e6dfcf")
const PANEL := Color("0c1313fb")
const EDGE := Color("2b3b38")
## Screens with a hint for the puzzle on them.
const HINTED := ["testimony", "present", "evidence", "balance", "rinse", "contact", "use"]
var surface := Control.new()
var screen: Control
var page: VBoxContainer
var content: VBoxContainer
var mode := ""
var game
## Small capitals with a little air between them, for the labels over headings.
var kicker_font := tracked(DISPLAY, 2)
## Buttons in condensed capitals' lower case, spaced a little, as game menus are set.
var button_font := tracked(DISPLAY, 1)


static func tracked(font: Font, spacing: int) -> FontVariation:
	var spaced := FontVariation.new()
	spaced.base_font = font
	spaced.spacing_glyph = spacing
	return spaced


func setup(host) -> void:
	game = host
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE


func clear(next: String) -> void:
	if mode == "playback" and next != mode:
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


func text_size(size_px: int) -> int:
	return roundi(size_px * clampf(float(game.file.settings.text_size), 100., 130.) / 100.)


func label(parent: Control, value: String, font: Font, size_px: int, tint := BONE, wrap := false) -> Label:
	var n := Label.new()
	n.text = value
	n.add_theme_font_override("font", font)
	n.add_theme_font_size_override("font_size", text_size(size_px))
	n.add_theme_color_override("font_color", tint)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(n)
	return n


## The small capitals over a heading that say where the player is or what kind of thing it is.
func kicker(parent: Control, words: String, tint := GOLD) -> Label:
	var plain := words.replace("    /    ", "   ·   ").replace("    ", "   ")
	return label(parent, plain.to_upper(), kicker_font, 15, tint)


func stack(parent: Control, spacing := 12) -> VBoxContainer:
	var n := VBoxContainer.new()
	parent.add_child(n)
	n.add_theme_constant_override("separation", spacing)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return n


func row(parent: Control, spacing := 12) -> HBoxContainer:
	var n := HBoxContainer.new()
	parent.add_child(n)
	n.add_theme_constant_override("separation", spacing)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return n


func rule(parent: Control, tint := EDGE) -> void:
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


## A flat box with softly rounded corners and an optional accent along its left edge.
func style(bg: Color, edge: Color, left := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.border_width_left = left
	s.set_corner_radius_all(6)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


## A worn steel plate, the panel a screen sits on. Its edges stay crisp at any size.
func plate(margin := 30) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = PLATE
	s.set_texture_margin_all(24)
	s.set_content_margin_all(margin)
	return s


## A sheet of ward paper, for cards, records and notes. Words on it are set in ink.
func paper_sheet(margin := 18) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = SHEET
	s.set_texture_margin_all(20)
	s.set_content_margin_all(margin)
	return s


## A name written in marker on a strip of masking tape.
func tape_label(parent: Control, words: String, size := 16) -> PanelContainer:
	var strip := PanelContainer.new()
	parent.add_child(strip)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var s := StyleBoxTexture.new()
	s.texture = TAPE
	s.texture_margin_left = 14
	s.texture_margin_right = 14
	s.content_margin_left = 16
	s.content_margin_right = 18
	s.content_margin_top = 2
	s.content_margin_bottom = 3
	strip.add_theme_stylebox_override("panel", s)
	strip.rotation_degrees = randf_range(-1.2, 1.2)
	label(strip, words.to_upper(), tracked(DISPLAY, 2), size, INK)
	return strip


## A line of text that can be chosen. It rests quietly and, under the pointer or the
## keyboard, lights up behind a bar of the accent colour.
func button(parent: Control, value: String, fn: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = value
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size.y = 42
	b.add_theme_font_override("font", button_font)
	b.add_theme_font_size_override("font_size", text_size(21))
	if parent is VBoxContainer:
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Nothing is drawn behind a button: pointed at, its words warm to amber, and the chosen
	# one of a list, such as the open tab, is underlined.
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var box: StyleBox
		if state in ["pressed", "hover_pressed"]:
			var line := StyleBoxFlat.new()
			line.bg_color = Color.TRANSPARENT
			line.border_color = Color(GOLD, .85)
			line.border_width_bottom = 2
			box = line
		else:
			box = StyleBoxEmpty.new()
		box.content_margin_left = 12
		box.content_margin_right = 12
		box.content_margin_top = 4
		box.content_margin_bottom = 4
		b.add_theme_stylebox_override(state, box)
	b.add_theme_color_override("font_color", Color("e9c48f") if primary else Color("c9cdc2"))
	b.add_theme_color_override("font_disabled_color", DIM)
	for state in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, Color("ffcf8a"))
	b.add_theme_color_override("font_pressed_color", BONE)
	b.mouse_entered.connect(func(): b.grab_focus())
	parent.add_child(b)
	b.pressed.connect(fn)
	return b


## A clear button laid over a paper card so the whole card can be chosen. Pointed at, the
## card is ringed in amber, the way a finger would rest on it.
func card_button(card: Control, fn: Callable) -> Button:
	var b := button(card, "", fn)
	var ring := StyleBoxFlat.new()
	ring.bg_color = Color("e3a85f10")
	ring.border_color = Color(GOLD, .7)
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(4)
	for state in ["hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(state, ring)
	return b


## Marks a button as the chosen one of its list, such as the open tab or the record on show.
func select(b: Button, chosen: bool) -> void:
	b.toggle_mode = true
	b.set_pressed_no_signal(chosen)
	b.add_theme_color_override("font_pressed_color", BONE)


## A keyboard key drawn as a small dark cap with a fine light rim.
func keycap(parent: Control, key: String) -> PanelContainer:
	var cap := PanelContainer.new()
	parent.add_child(cap)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.bg_color = Color("0a1010d8")
	s.border_color = Color("efe9dc4a")
	s.set_border_width_all(1)
	s.set_corner_radius_all(4)
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.content_margin_top = 0
	s.content_margin_bottom = 0
	cap.add_theme_stylebox_override("panel", s)
	cap.custom_minimum_size = Vector2(22, 22)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var host = game if game.has_method("display_key") else game.host
	var letter := label(cap, host.display_key(key), tracked(DISPLAY, 1), 14, Color("dcd8cc"))
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return cap


## A row of key caps, each followed by what the key does: [["E", "Examine"], ...].
func key_hints(parent: Control, pairs: Array, tint := PALE) -> HBoxContainer:
	var line := row(parent, 8)
	for i in pairs.size():
		if i > 0:
			var gap := Control.new()
			gap.custom_minimum_size.x = 12
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.add_child(gap)
		keycap(line, pairs[i][0])
		var what := label(line, pairs[i][1], tracked(DISPLAY, 1), 16, tint)
		what.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return line


## A small button at the top of a screen with the key that does the same thing beside it.
func tool_button(parent: Control, key: String, words: String, fn: Callable) -> Button:
	var line := row(parent, 2)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	keycap(line, key)
	var b := button(line, words, fn)
	b.add_theme_font_size_override("font_size", text_size(18))
	b.custom_minimum_size.y = 36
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


## One thing the goal needs: a small box, filled in once it is done, and the words beside it.
func goal_note(parent: Control, words: String, done: bool, size := 20) -> Label:
	var line := row(parent, 11)
	var holder := MarginContainer.new()
	holder.add_theme_constant_override("margin_top", int(size * .36))
	holder.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(holder)
	var box := Panel.new()
	box.custom_minimum_size = Vector2.ONE * roundf(size * .62)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := StyleBoxFlat.new()
	look.set_corner_radius_all(3)
	look.bg_color = Color("8ccbc0") if done else Color.TRANSPARENT
	look.border_color = GOLD
	look.set_border_width_all(0 if done else 2)
	box.add_theme_stylebox_override("panel", look)
	holder.add_child(box)
	var text := label(line, words, SANS, size, DIM if done else PALE, true)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return text


## The goal of the moment and its notes, for the notebook and the pause menu.
func goal_block(parent: Control, title_size := 27, note_size := 19) -> void:
	var now: Dictionary = game.goal()
	label(parent, now.title, SERIF, title_size, BONE, true)
	for note in now.notes:
		goal_note(parent, note[0], note[1], note_size)


## The world dimmed and blurred behind a screen.
func veil(parent: Control, depth := .78) -> ColorRect:
	var n := fill(parent, Color.WHITE)
	var shade := ShaderMaterial.new()
	shade.shader = VEIL
	shade.set_shader_parameter("depth", depth)
	n.material = shade
	return n


## A screen on a solid panel in the middle of the dimmed world: a small label and a title at
## the top, the hint and back keys at the top right, and the rest scrolling beneath.
func frame(id: String, kicker_words: String, title: String, back: Callable) -> void:
	clear(id)
	veil(screen)
	var panel := PanelContainer.new()
	screen.add_child(panel)
	# Centred and only as tall as what it holds, up to most of the screen; longer pages scroll.
	bounds(panel, .18, .5, .82, .5)
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.add_theme_stylebox_override("panel", plate(34))
	page = stack(panel, 14)
	var head := row(page, 18)
	var titles := stack(head, 2)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not kicker_words.is_empty():
		kicker(titles, kicker_words)
	label(titles, title, SERIF, 42, BONE, true)
	var tools := row(head, 14)
	tools.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if id in HINTED:
		tool_button(tools, "H", "Hint", func(): game.ui.hint())
	tool_button(tools, "Esc", "Back", back)
	rule(page)
	var scroll := ScrollContainer.new()
	page.add_child(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	content = stack(scroll, 14)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.resized.connect(fit_page.bind(scroll, head))
	fit_page.call_deferred(scroll, head)


## Gives a page's scrolling body the height of what it holds, so short pages stay compact,
## capped so the whole panel fits on the screen.
func fit_page(scroll: ScrollContainer, head: Control) -> void:
	if not is_instance_valid(scroll) or not is_instance_valid(content) or content.get_parent() != scroll:
		return
	var room := screen.size.y * .86 - head.get_combined_minimum_size().y - 110.
	scroll.custom_minimum_size.y = clampf(content.get_combined_minimum_size().y, 60., maxf(room, 120.))


const FORM_KEYS := ["transfer", "shutter", "index", "surf", "echo", "second_donor", "reel"]
## Records that come with a picture: a photograph, or a child's drawing.
const RECORD_PICTURES := {
	"photo": "res://assets/art/breakfast.png",
	"drawing": "res://assets/art/house-drawing.png",
	"drawings": "res://assets/art/drawings/paloma.png",
	"mara_bed": "res://assets/art/drawings/mara.png",
	"inez_bed": "res://assets/art/drawings/inez.png",
}


## A record as Paloma found it: the printed form or the paper itself, then what she makes of it.
func paper_entry(parent: Control, id: String) -> void:
	var data: Array = game.chapter.entries[id]
	if id in FORM_KEYS:
		var form := TextureRect.new()
		form.texture = load("res://assets/art/records/%s.jpg" % id)
		form.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		form.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		form.custom_minimum_size.y = 270
		parent.add_child(form)
		var typed := PanelContainer.new()
		parent.add_child(typed)
		typed.add_theme_stylebox_override("panel", paper_sheet(24))
		var transcript := label(typed, data[2], TYPEWRITER, 19, INK, true)
		typed.hide()
		var toggle := button(parent, "Read transcript", func(): typed.visible = not typed.visible)
		typed.visibility_changed.connect(func(): toggle.text = "Close transcript" if typed.visible else "Read transcript")
		transcript.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		var panel := PanelContainer.new()
		parent.add_child(panel)
		panel.add_theme_stylebox_override("panel", paper_sheet(26))
		var col := stack(panel, 10)
		if RECORD_PICTURES.has(id):
			var picture := TextureRect.new()
			picture.texture = load(RECORD_PICTURES[id])
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.custom_minimum_size.y = 220
			col.add_child(picture)
		label(col, data[2], ITALIC if id in ["note", "envelope", "price_note"] else TYPEWRITER, 23, INK, true)
	var thought := row(parent, 12)
	var mark := ColorRect.new()
	mark.color = GOLD
	mark.custom_minimum_size.x = 3
	thought.add_child(mark)
	var words := label(thought, data[3], ITALIC, 25, Color("dfe2d6"), true)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
