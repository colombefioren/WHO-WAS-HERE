extends "res://scripts/ui/interface.gd"


func back_origin() -> void:
	if origin == "crossing" and is_instance_valid(game.island):
		hide()
		game.island.ui.show()
		game.island.ui.pause()
	else:
		super.back_origin()


func glass_ending() -> void:
	super.glass_ending()
	var onward := button(
		content, "Follow the sea wall to the sounding house", func(): game.open_coast(), true
	)
	content.move_child(onward, content.get_child_count() - 2)
	onward.grab_focus()
