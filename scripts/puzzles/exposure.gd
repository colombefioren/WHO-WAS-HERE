extends RefCounted
## Mechanical motion sampler. A warning always precedes an exposure.
var time := 0.
var seen := 0.
var active := false
var phase := "idle"


func reset() -> void:
	time = 0
	seen = 0
	phase = "idle"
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


func display(crouch_key := "C") -> String:
	match phase:
		"open":
			return "RED    /    Freeze, or crouch with " + crouch_key
		"warning":
			return "AMBER    /    Red in a moment"
	return "DARK    /    Safe to walk"
