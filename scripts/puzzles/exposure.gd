extends RefCounted
## Mechanical motion sampler. A warning always precedes an exposure.
var time := 0.
var seen := 0.
var active := false
var phase := "idle"
var last_plate := -1


func reset() -> void:
	time = 0
	seen = 0
	phase = "idle"
	last_plate = -1
	active = false


func advance(dt: float, walking: bool, crouched: bool) -> bool:
	active = true
	time = fmod(time + dt, 12.)
	phase = "open" if time >= 9.0 else ("warning" if time >= 6.5 else "idle")
	if phase == "open" and walking and not crouched:
		seen += dt
	else:
		seen = 0
	if seen >= 1.05:
		reset()
		return true
	return false


func display() -> String:
	match phase:
		"open":
			return "EXPOSING    /    Stand still or crouch"
		"warning":
			return "AMBER    /    Shutter opening"
	return "STANDBY    /    Motion clear"
