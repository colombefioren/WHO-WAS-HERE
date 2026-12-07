extends Node3D
## A lamp hanging on its cable, pushed about by the draught from the broken windows.

var clock := randf() * 10.


func _process(dt: float) -> void:
	clock += dt
	rotation.x = .075 * sin(clock * 1.37) + .025 * sin(clock * .53 + 1.)
	rotation.z = .05 * sin(clock * 1.09 + 2.) + .02 * sin(clock * .31)
