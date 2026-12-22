extends "res://scripts/game.gd"

var island: Node


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_IN and is_instance_valid(island) and island.playing:
		island.player.capture_pointer()


func _ready() -> void:
	# The original UI has not been set up or parented its drawing surface yet.
	ui.surface.free()
	ui.free()
	ui = preload("res://scripts/island/ward_interface.gd").new()
	super._ready()


func apply_settings() -> void:
	super.apply_settings()
	if is_instance_valid(island) and is_instance_valid(island.player):
		island.apply_preferences()


func crossing_settings() -> void:
	island.ui.hide()
	ui.show()
	ui.origin = "crossing"
	ui.settings()


func begin(resume: bool) -> void:
	var crossing: Dictionary = (
		file.read_save().get("stages", {}).get("crossing", {}) if resume else {}
	)
	if not crossing.is_empty() and not crossing.get("in_ward"):
		if file.restore():
			open_coast(true)
			return
	super.begin(resume)
	if resume and crossing.get("in_ward") and is_instance_valid(player):
		ui.play()


func return_to_glasshouse() -> void:
	island.state.in_ward = true
	if not file.save_at(Vector3(.45, .08, -49.2), PI):
		island.state.in_ward = false
		island.ui.message("Checkpoint", "The recorder could not write the crossing.")
		return
	remove_child(island)
	island.queue_free()
	island = null
	ui.show()
	begin(true)


func open_coast(resume := false) -> void:
	if is_instance_valid(island):
		remove_child(island)
		island.queue_free()
	ui.clear("island")
	ui.hide()
	unload_ward()
	island = preload("res://scripts/island/crossing.gd").new()
	add_child(island)
	island.start(self, resume)


func return_to_title() -> void:
	island.save()
	remove_child(island)
	island.queue_free()
	island = null
	ui.show()
	ui.title()


func _input(event: InputEvent) -> void:
	if is_instance_valid(island) and not ui.visible:
		island.handle(event)
	else:
		super._input(event)


func quit_game() -> void:
	if is_instance_valid(island):
		island.save()
	await super.quit_game()
