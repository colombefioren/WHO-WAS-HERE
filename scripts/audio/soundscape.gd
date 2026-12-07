extends Node
const TRACKS = {
	"survey_a": preload("res://assets/audio/survey_a.ogg"),
	"survey_b": preload("res://assets/audio/survey_b.ogg"),
	"survey_c": preload("res://assets/audio/survey_c.ogg"),
	"duct": preload("res://assets/audio/duct.ogg"),
	"recall": preload("res://assets/audio/recall.ogg"),
	"sea": preload("res://assets/audio/sea.ogg"),
	"rain": preload("res://assets/audio/rain.ogg"),
	"vent": preload("res://assets/audio/vent.ogg"),
	"step": preload("res://assets/audio/step.ogg"),
	"relay": preload("res://assets/audio/relay.ogg"),
	"shutter": preload("res://assets/audio/shutter.ogg"),
	"breath": preload("res://assets/audio/breath.ogg"),
	"room_tone": preload("res://assets/audio/room_tone.ogg"),
	"coda": preload("res://assets/audio/coda.ogg")
}


func _ready() -> void:
	for bus in ["Ambient", "Effects", "Dialogue", "Music"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)


func mix(settings: Dictionary) -> void:
	for key in ["master", "ambient", "effects", "dialogue", "music"]:
		var index := AudioServer.get_bus_index(key.capitalize())
		var gain := float(settings[key])
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(.0001, gain)))
		AudioServer.set_bus_mute(index, gain < .001)


func located(id: String, p: Vector3, bus: String, db: float, loop := false) -> AudioStreamPlayer3D:
	var s := AudioStreamPlayer3D.new()
	var stream: AudioStreamOggVorbis = TRACKS[id].duplicate()
	stream.loop = loop
	s.stream = stream
	s.bus = bus
	s.volume_db = db
	s.unit_size = 5
	s.max_distance = 40
	add_child(s)
	s.position = p
	if not loop:
		s.finished.connect(s.queue_free)
	s.play()
	return s


func play(id: String, bus: String, db: float) -> void:
	var s := AudioStreamPlayer.new()
	s.stream = TRACKS[id]
	s.bus = bus
	s.volume_db = db
	add_child(s)
	s.finished.connect(s.queue_free)
	s.play()


func populate() -> void:
	located("rain", Vector3(5, 2, 9), "Ambient", -9, true)
	located("sea", Vector3(-15, 1, -1), "Ambient", -4, true)
	located("vent", Vector3(0, 3, -11), "Ambient", -12, true)
	located("sea", Vector3(8, 2, -23), "Ambient", -7, true)
	located("rain", Vector3(-5, 4, -43), "Ambient", -7, true)
