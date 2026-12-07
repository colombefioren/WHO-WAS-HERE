extends RefCounted

# Version 2 carries objects by id; version 1 files belong to the earlier ward and are not offered.
const VERSION := 2
var path := "user://ward.save"
var evidence: Array = []
var stages: Dictionary = {}
var settings := {
	"sensitivity": 1.0,
	"walking_speed": 100.0,
	"invert": false,
	"brightness": 1.0,
	"motion": true,
	"shake": true,
	"assist": true,
	"subtitles": true,
	"quality": true,
	"master": 0.8,
	"ambient": 0.8,
	"effects": 0.85,
	"music": 0.65,
	"dialogue": 1.0
}
var position := Vector3(.65, .08, 10.4)
var yaw := .30
var hints: Dictionary = {}
var circuits := [false, false, true]
var links: Array = []
var inventory: Array = []


func fresh() -> void:
	evidence.clear()
	stages.clear()
	hints.clear()
	links.clear()
	inventory.clear()
	circuits = [false, false, true]
	position = Vector3(.65, .08, 10.4)
	yaw = .30


func carry(id: String) -> void:
	if id not in inventory:
		inventory.append(id)
	stages["took_" + id] = true


func use_up(id: String) -> void:
	inventory.erase(id)


func carries(id: String) -> bool:
	return id in inventory


func add_evidence(id: String) -> bool:
	if id in evidence:
		return false
	evidence.append(id)
	return true


func record() -> Dictionary:
	return {
		"version": VERSION,
		"evidence": evidence,
		"stages": stages,
		"position": [position.x, position.y, position.z],
		"yaw": yaw,
		"hints": hints,
		"circuits": circuits,
		"links": links,
		"inventory": inventory
	}


func save_at(pos: Vector3, angle: float) -> bool:
	position = pos
	yaw = angle
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify(record()))
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if not ok:
		return false
	return DirAccess.rename_absolute(tmp, path) == OK


func read_save() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var raw = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(raw) != TYPE_DICTIONARY or raw.get("version") != VERSION:
		return {}
	for k in ["position", "evidence", "circuits", "inventory", "links"]:
		if typeof(raw.get(k)) != TYPE_ARRAY:
			return {}
	for k in ["stages", "hints"]:
		if typeof(raw.get(k)) != TYPE_DICTIONARY:
			return {}
	if raw.position.size() != 3 or raw.circuits.size() != 3:
		return {}
	for n in raw.position:
		if typeof(n) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(n) or absf(n) > 80:
			return {}
	return raw


func restore() -> bool:
	var d := read_save()
	if d.is_empty():
		return false
	evidence = d.evidence
	stages = d.stages
	position = Vector3(d.position[0], d.position[1], d.position[2])
	yaw = float(d.get("yaw", 0))
	circuits = d.circuits
	hints = d.hints
	links = d.links
	inventory = d.inventory
	return true


func preferences(write: bool) -> void:
	var cfg := ConfigFile.new()
	if write:
		for k in settings:
			cfg.set_value("play", k, settings[k])
		cfg.save("user://preferences.cfg")
	elif cfg.load("user://preferences.cfg") == OK:
		for k in settings:
			settings[k] = cfg.get_value("play", k, settings[k])
