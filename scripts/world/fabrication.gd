extends Node3D

const CONCRETE = preload("res://shaders/concrete.gdshader")
const LETTERS = preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
var mats := {}
var cubes := {}
var round_mesh := CylinderMesh.new()
var box_mesh := BoxMesh.new()


func material(id: String, color: String, metal := 0.0, glow := 0.0) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color)
	m.metallic = metal
	m.roughness = 0.52 if metal > 0 else 0.82
	if glow > 0:
		m.emission_enabled = true
		m.emission = Color(color)
		m.emission_energy_multiplier = glow
	mats[id] = m


func concrete(id: String, color: String, wet: float, tile := false) -> void:
	var m := ShaderMaterial.new()
	m.shader = CONCRETE
	m.set_shader_parameter("patina", preload("res://assets/art/concrete.png"))
	m.set_shader_parameter("pigment", Color(color))
	m.set_shader_parameter("wetness", wet)
	m.set_shader_parameter("floor_tiles", tile)
	mats[id] = m


func palette() -> void:
	round_mesh.radial_segments = 16
	round_mesh.rings = 1
	concrete("concrete", "636b69", 0.3)
	concrete("wainscot", "414e4b", 0.5)
	concrete("floor", "505956", 0.92, true)
	concrete("outside", "374345", 0.6)
	for d in [
		["iron", "303d3d", 0.55],
		["rust", "874b3c", 0.35],
		["rail", "87918a", 0.65],
		["wood", "725b47", 0],
		["cloth", "a8aa99", 0],
		["linen", "d3d0b9", 0],
		["paper", "e0d3ae", 0],
		["black", "1a2324", 0.2],
		["enamel", "b3b4a0", 0.3],
		["brick", "64453a", 0]
	]:
		material(d[0], d[1], d[2])
	material("lamp", "f1c99b", 0, 1.9)
	material("tube", "c3d8ce", 0, 2.0)
	material("red", "ac4a34", 0, 1.15)
	material("screen", "7d9e88", 0, 0.65)


func body_box(p: Vector3, s: Vector3, parent: Node3D = self) -> StaticBody3D:
	var b := StaticBody3D.new()
	parent.add_child(b)
	b.position = p
	var c := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = s
	c.shape = shape
	b.add_child(c)
	return b


func box(p: Vector3, s: Vector3, mat: String, solid := false, rot := Vector3.ZERO) -> void:
	var transform3 := Transform3D(Basis.from_euler(rot).scaled_local(s), p)
	if not cubes.has(mat):
		cubes[mat] = []
	cubes[mat].append(transform3)
	if solid:
		body_box(p, s).rotation = rot


func bake_boxes() -> void:
	for mat in cubes:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = box_mesh
		mm.instance_count = cubes[mat].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, cubes[mat][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = mats[mat]
		add_child(node)
	cubes.clear()


func rod(a: Vector3, b: Vector3, r: float, mat: String) -> void:
	var m := MeshInstance3D.new()
	m.mesh = round_mesh
	m.material_override = mats[mat]
	add_child(m)
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.UP).normalized()
	m.transform = Transform3D(Basis(side * r * 2, axis * a.distance_to(b) * 0.5, side.cross(axis) * r * 2), (a + b) * 0.5)


func sign3(value: String, p: Vector3, angle := 0.0, size := 0.007, color := Color("d8d3b9")) -> Label3D:
	var l := Label3D.new()
	l.text = value
	l.font = LETTERS
	l.font_size = 50
	l.pixel_size = size
	l.modulate = color
	l.outline_size = 0
	l.double_sided = false
	l.shaded = false
	add_child(l)
	l.position = p
	l.rotation.y = angle
	return l


func light(p: Vector3, tint: Color, energy: float, radius: float, shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = tint
	l.light_energy = energy
	l.omni_range = radius
	l.omni_attenuation = 1.15
	l.shadow_enabled = shadow
	l.distance_fade_enabled = true
	l.distance_fade_begin = 16.0
	l.distance_fade_length = 5.0
	l.distance_fade_shadow = 11.0
	add_child(l)
	l.position = p
	return l
