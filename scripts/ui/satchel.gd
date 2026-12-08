extends "res://scripts/ui/casebook.gd"
## The objects Paloma carries: choosing one to use on a fitting, and reading about each.
const Story = preload("res://scripts/investigation/ward_script.gd")
var fitting := ""
## What happened the last time two carried objects were tried together.
var carried_note := ""


## The drawing of a carried object, from tools/make_item_pictures.py.
func item_picture(id: String) -> Texture2D:
	return load("res://assets/art/items/%s.png" % id)


## A carried object's drawing at a given size, smoothed when it is drawn small.
func picture(parent: Control, id: String, side: float) -> TextureRect:
	var n := TextureRect.new()
	n.texture = item_picture(id)
	n.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	n.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	n.custom_minimum_size = Vector2(side, side)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(n)
	return n


## A carried object offered as a choice: its drawing, its name and what Paloma knows about it.
## The card sizes itself to its words; a clear button laid over it takes the click.
func item_card(parent: Control, item: String, fn: Callable) -> Button:
	var entry: Array = Story.ITEMS[item]
	var card := PanelContainer.new()
	parent.add_child(card)
	var edge := style(Color("efe9dc0a"), EDGE)
	edge.set_border_width_all(1)
	edge.set_corner_radius_all(8)
	edge.content_margin_left = 16
	edge.content_margin_top = 10
	edge.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", edge)
	var line := row(card, 20)
	picture(line, item, 88)
	var words := stack(line, 2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	label(words, entry[0], SERIF, 29, BONE)
	label(words, entry[1], ITALIC, 21, PALE, true)
	var b := button(card, "", fn, true)
	b.accessibility_name = "Use " + entry[0]
	return b


## Gives a button an object's drawing beside its words.
func show_item(b: Button, id: String, side: int) -> void:
	b.icon = item_picture(id)
	b.expand_icon = true
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.custom_minimum_size.y = side + 8
	b.add_theme_constant_override("icon_max_width", side)
	b.add_theme_constant_override("h_separation", 14)


## Lists everything Paloma carries so the player can choose what to try on a fitting.
func use_on(id: String, note := "") -> void:
	fitting = id
	var rule: Dictionary = Story.FITTINGS[id]
	frame("use", "Carried    /    Use an object", "Use what on the " + rule.name + "?", play)
	label(content, rule.need, ITALIC, 25, PALE, true)
	for item in game.file.inventory:
		item_card(content, item, func(): game.actions.apply(item, id))
	if not note.is_empty():
		label(content, note, ITALIC, 24, GOLD, true)
	button(content, "Nothing yet", play)


## The notebook's pages for carried objects: a list on the left, the chosen one on the right.
func carried_pages(left: VBoxContainer, right: VBoxContainer) -> void:
	var carried: Array = game.file.inventory
	if open_item not in carried:
		open_item = "" if carried.is_empty() else carried.back()
	for item in carried:
		var entry := list_entry(
			left,
			Story.ITEMS[item][0],
			item == open_item,
			func():
				open_item = item
				carried_note = ""
				notebook()
		)
		show_item(entry, item, 44)
	if carried.is_empty():
		label(left, "My pockets are empty.", ITALIC, 22, PALE, true)
	if open_item.is_empty():
		label(right, "Anything I pick up goes here. When something needs a tool, I try what I carry on it.", ITALIC, 24, PALE, true)
		return
	picture(right, open_item, 190)
	kicker(right, "Carried")
	label(right, Story.ITEMS[open_item][0], SERIF, 34, BONE, true)
	label(right, Story.ITEMS[open_item][1], SERIF, 24, BONE, true)
	var others: Array = carried.filter(func(other): return other != open_item)
	if not others.is_empty():
		space(right, 6)
		kicker(right, "Try it with", DIM)
	for other in others:
		var first: String = open_item
		var pair := button(right, "Use it with: " + Story.ITEMS[other][0], func(): game.actions.combine(first, other))
		show_item(pair, other, 34)
	if not carried_note.is_empty():
		label(right, carried_note, ITALIC, 23, GOLD, true)
