extends "res://scripts/ui/casebook.gd"
## The objects Paloma carries: choosing one to use on a fitting, and reading about each.
const Story = preload("res://scripts/investigation/ward_script.gd")
var fitting := ""
## What happened the last time two carried objects were tried together.
var carried_note := ""


## Lists everything Paloma carries so the player can choose what to try on a fitting.
func use_on(id: String, note := "") -> void:
	fitting = id
	var rule: Dictionary = Story.FITTINGS[id]
	frame("use", "CARRIED    /    USE AN OBJECT", "Use what on the " + rule.name + "?", play)
	label(content, rule.need, ITALIC, 24, PALE, true)
	for item in game.file.inventory:
		var entry: Array = Story.ITEMS[item]
		var choice := button(content, entry[0] + "    ·    " + entry[1], func(): game.actions.apply(item, id), true)
		choice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		choice.accessibility_name = "Use " + entry[0]
	if not note.is_empty():
		label(content, note, ITALIC, 23, GOLD, true)
	button(content, "Nothing yet  [Esc]", play)


## The notebook's facing pages for carried objects: a list on the left, the chosen one on the right.
func carried_pages(left: VBoxContainer, right: VBoxContainer) -> void:
	var carried: Array = game.file.inventory
	if open_item not in carried:
		open_item = "" if carried.is_empty() else carried.back()
	for item in carried:
		var entry := button(
			left,
			Story.ITEMS[item][0],
			func():
				open_item = item
				carried_note = ""
				notebook()
		)
		if item == open_item:
			entry.add_theme_font_override("font", ITALIC)
	if carried.is_empty():
		label(left, "My pockets are empty.", ITALIC, 23, INK, true)
	if not open_item.is_empty():
		label(right, "Carried", ITALIC, 20, Color("70513c"))
		label(right, Story.ITEMS[open_item][0], SERIF, 33, INK, true)
		label(right, Story.ITEMS[open_item][1], SERIF, 23, INK, true)
		var others: Array = carried.filter(func(other): return other != open_item)
		if not others.is_empty():
			label(right, "Try it with…", ITALIC, 20, Color("70513c"))
		for other in others:
			var first: String = open_item
			button(right, "Use it with: " + Story.ITEMS[other][0], func(): game.actions.combine(first, other))
		if not carried_note.is_empty():
			label(right, carried_note, ITALIC, 22, Color("60452e"), true)
	else:
		label(right, "Anything I pick up goes here. When something needs a tool, I try what I carry on it.", ITALIC, 23, INK, true)
	rule(right, Color("76664f88"))
	button(right, "Hint  [H]", func(): game.ui.hint())
	button(right, "Close notebook", play)
