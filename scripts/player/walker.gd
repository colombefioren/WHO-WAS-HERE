extends CharacterBody3D

const Model = preload("res://scripts/player/paloma_model.gd")
# Ground speeds in metres per second.
const WALK_SPEED := 2.35
const SPRINT_SPEED := 3.75
const CROUCH_SPEED := .90
var model := Model.new()
var pivot := Node3D.new()
var arm := SpringArm3D.new()
var camera := Camera3D.new()
var torch := SpotLight3D.new()
## The render layer Paloma's body is drawn on (see paloma_model.gd), kept out of the
## torch's shadows.
const BODY_LAYER := 1 << 1
var enabled := false
var first := false
var crouched := false
var walk_multiplier := 1.0
var sensitivity := 1.
var invert := false
var reduced := false
var pitch := -.13
var yaw := 0.0
var shoulder_offset := .29
signal footfall(speed: float)


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = .25
	var hull := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.68
	capsule.radius = .265
	hull.shape = capsule
	hull.position.y = .845
	add_child(hull)
	add_child(model)
	# Steps sound as her heels land in the animation, whatever her pace.
	model.footfall.connect(func() -> void: footfall.emit(Vector2(velocity.x, velocity.z).length()))
	add_child(pivot)
	pivot.position.y = 1.49
	pivot.add_child(arm)
	arm.spring_length = 2.42
	arm.margin = .14
	arm.collision_mask = 1
	var camera_shape := SphereShape3D.new()
	camera_shape.radius = .135
	arm.shape = camera_shape
	arm.add_excluded_object(get_rid())
	arm.add_child(camera)
	camera.near = .055
	camera.fov = 66
	pivot.add_child(torch)
	torch.position = Vector3(.17, -.16, -.13)
	torch.spot_range = 15
	torch.spot_angle = 32
	torch.spot_attenuation = .75
	torch.light_energy = 3.15
	torch.light_color = Color("eee1c8")
	torch.shadow_enabled = true
	torch.shadow_bias = .05
	torch.shadow_normal_bias = 1.4
	torch.shadow_blur = 1.6
	# The torch is carried at her shoulder, so her own body must not throw a shadow ahead of
	# her: as she breathes and shifts it would set every lit wall twitching. Her meshes sit
	# on their own render layer, which the torch leaves out of its shadows.
	torch.shadow_caster_mask = ~BODY_LAYER
	torch.visible = false


## Ignore the synthetic pointer warp on the frame we capture it.
var capture_frame := -1


func capture_pointer() -> void:
	if not get_window().has_focus() or DisplayServer.get_name() == "headless":
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		capture_frame = Engine.get_process_frames()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func aim(relative: Vector2, seated := false) -> void:
	if (not enabled and not seated) or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if Engine.get_process_frames() - capture_frame <= 1 and relative.length_squared() > 160. * 160.:
		return
	yaw -= relative.x * .0023 * sensitivity
	pitch = clampf(pitch - relative.y * .0023 * sensitivity * (-1 if invert else 1), -1.27, .95)
	update_aim()


func update_aim() -> void:
	pivot.rotation = Vector3(pitch, yaw, 0)
	pivot.position.x = cos(yaw) * shoulder_offset
	pivot.position.z = -sin(yaw) * shoulder_offset


func perspective(inside: bool) -> void:
	var leaving_inspection := first and not inside
	first = inside
	model.visible = not first and (not leaving_inspection or camera.position.z >= .38)
	camera.make_current()
	camera.fov = 60 if first else 66
	if reduced and first:
		shoulder_offset = 0.
		arm.spring_length = .015
		camera.position.z = .015
		update_aim()


func _physics_process(dt: float) -> void:
	if not enabled:
		return
	crouched = Input.is_action_pressed("crouch")
	var input := Input.get_vector("left", "right", "forward", "back")
	var direction := Vector3(input.x, 0, input.y).rotated(Vector3.UP, yaw)
	var rate := CROUCH_SPEED if crouched else (SPRINT_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED * walk_multiplier)
	var target := Vector2(direction.x, direction.z) * rate
	var current := Vector2(velocity.x, velocity.z)
	# Ease through a heel strike, with a quicker stop and reversal in tight rooms.
	var response := 14. if current.dot(target) > 0. and target.length_squared() > current.length_squared() else 19.
	current = current.lerp(target, 1. - exp(-dt * response))
	velocity.x = current.x
	velocity.z = current.y
	velocity.y -= dt * 16.
	if is_on_floor():
		velocity.y = -.25
	move_and_slide()
	var ground_velocity := Vector2(get_real_velocity().x, get_real_velocity().z)
	var speed := ground_velocity.length()
	var turn_rate := 0.
	if speed > .11:
		var angle := atan2(-ground_velocity.x, -ground_velocity.y)
		var facing := lerp_angle(model.rotation.y, angle, 1 - exp(-dt * 9))
		turn_rate = angle_difference(model.rotation.y, facing) / dt
		model.rotation.y = facing
	# Like any walker she leans a little into a turn to keep her balance.
	var lean := clampf(.45 * speed * turn_rate / 9.8, -.09, .09)
	model.rotation.z = lerpf(model.rotation.z, lean, 1 - exp(-dt * 8))
	model.pose(dt, speed, crouched, reduced)
	pivot.position.y = lerpf(pivot.position.y, 1.05 if crouched else 1.51, 1 - exp(-dt * 11))
	var transition := 1. if reduced else 1 - exp(-dt * 22)
	shoulder_offset = lerpf(shoulder_offset, 0. if first else .29, transition)
	update_aim()
	arm.spring_length = lerpf(arm.spring_length, .015 if first else 2.42, transition)
	# The spring arm may be shortened by a wall when leaving inspection view.
	var clearance := .26 if model.visible else .38
	model.visible = not first and camera.position.z >= clearance
