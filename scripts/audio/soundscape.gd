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
	"coda": preload("res://assets/audio/coda.ogg"),
	"undertone": preload("res://assets/audio/undertone.ogg"),
	"drips": preload("res://assets/audio/drips.ogg"),
	"groan": preload("res://assets/audio/groan.ogg"),
	"knocks": preload("res://assets/audio/knocks.ogg"),
	"hinge": preload("res://assets/audio/hinge.ogg"),
	"flies": preload("res://assets/audio/flies.ogg"),
	"pickup": preload("res://assets/audio/pickup.ogg"),
	"unscrew": preload("res://assets/audio/unscrew.ogg"),
	"latch": preload("res://assets/audio/latch.ogg"),
	"smash": preload("res://assets/audio/smash.ogg"),
	"pry": preload("res://assets/audio/pry.ogg"),
	"buzz": preload("res://assets/audio/buzz.ogg"),
	"squelch": preload("res://assets/audio/squelch.ogg"),
	"generator": preload("res://assets/audio/generator.ogg"),
	"spark": preload("res://assets/audio/spark.ogg"),
	"beep": preload("res://assets/audio/beep.ogg"),
	"drawer": preload("res://assets/audio/drawer.ogg"),
	"memory": preload("res://assets/audio/memory.ogg"),
	"alarm": preload("res://assets/audio/alarm.ogg")
}
# Sounds the building makes somewhere out of sight, and how loud each one may get.
const UNSEEN := {"groan": -9., "knocks": -12., "hinge": -14.}
var unseen_clock: Timer
var rng := RandomNumberGenerator.new()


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


func populate(dead: Array[Vector3] = []) -> void:
	for spot in dead:
		var swarm := located("flies", spot, "Ambient", -15, true)
		swarm.unit_size = 1.6
		swarm.max_distance = 9
	located("rain", Vector3(5, 2, 9), "Ambient", -9, true)
	located("sea", Vector3(-15, 1, -1), "Ambient", -4, true)
	located("vent", Vector3(0, 3, -11), "Ambient", -12, true)
	located("sea", Vector3(8, 2, -23), "Ambient", -7, true)
	located("rain", Vector3(-5, 4, -43), "Ambient", -7, true)
	located("drips", Vector3(.9, .2, -1.2), "Ambient", -14, true)
	located("drips", Vector3(-3.3, .3, -10.6), "Ambient", -11, true)
	located("drips", Vector3(-3.6, .2, -22.4), "Ambient", -13, true)
	var under := AudioStreamPlayer.new()
	var tone: AudioStreamOggVorbis = TRACKS.undertone.duplicate()
	tone.loop = true
	under.stream = tone
	under.bus = "Ambient"
	under.volume_db = -19
	add_child(under)
	under.play()
	rng.randomize()
	unseen_clock = Timer.new()
	unseen_clock.one_shot = true
	add_child(unseen_clock)
	unseen_clock.timeout.connect(unseen)
	unseen_clock.start(rng.randf_range(20, 40))


## Somewhere a room or two away, the building shifts. Never close, never explained.
func unseen() -> void:
	var lens := get_viewport().get_camera_3d()
	if is_instance_valid(lens):
		var id: String = UNSEEN.keys()[rng.randi() % UNSEEN.size()]
		var angle := rng.randf() * TAU
		var away := Vector3(cos(angle), 0, sin(angle)) * rng.randf_range(11, 17)
		var source := located(id, lens.global_position + away + Vector3.UP * rng.randf_range(1, 3), "Ambient", UNSEEN[id])
		source.unit_size = 6
		source.attenuation_filter_cutoff_hz = 2200
	unseen_clock.start(rng.randf_range(35, 80))
