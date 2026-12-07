extends Node3D

const CONCRETE = preload("res://shaders/concrete.gdshader")
const LETTERS = preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
var mats := {}
var cubes := {}
var rods := {}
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


func surface_maps(folder: String, tint: Color, meters: float, normal_strength: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var path := "res://assets/coast/" + folder + "/"
	m.albedo_color = tint
	m.albedo_texture = load(path + "Diffuse.jpg")
	m.normal_enabled = true
	m.normal_texture = load(path + "nor_gl.jpg")
	m.normal_scale = normal_strength
	m.roughness_texture = load(path + "Rough.jpg")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.roughness = roughness
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / meters
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func prop(scene: PackedScene, p: Vector3, yaw := 0., s := Vector3.ONE) -> Node3D:
	var n: Node3D = scene.instantiate()
	add_child(n)
	n.position = p
	n.rotation.y = yaw
	n.scale = s
	return n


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
	mats["concrete"] = surface_maps("peeling_painted_wall", Color("b1b9af"), 2.65, .84, .88)
	mats["wainscot"] = surface_maps("peeling_painted_wall", Color("647b73"), 2.65, .65, .78)
	mats["floor"] = surface_maps("worn_tile_floor", Color("88928c"), 2.1, .92, .44)
	mats["iron"] = surface_maps("rusty_metal_02", Color("62706b"), 1.85, .58, .78)
	mats["iron"].metallic = .47
	mats["wood"] = surface_maps("dark_wooden_planks", Color("b6ac92"), 1.85, .65, .68)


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
	store_instance(cubes, mat, transform3)
	if solid:
		body_box(p, s).rotation = rot


func store_instance(groups: Dictionary, mat: String, placement: Transform3D) -> void:
	var sector := Vector2i(floori(placement.origin.x / 12.), floori(placement.origin.z / 12.))
	if not groups.has(sector):
		groups[sector] = {}
	var materials: Dictionary = groups[sector]
	if not materials.has(mat):
		materials[mat] = []
	materials[mat].append(placement)


func bake_geometry(groups: Dictionary, mesh: Mesh) -> void:
	for materials: Dictionary in groups.values():
		for mat in materials:
			var instances: Array = materials[mat]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = instances.size()
			for i in instances.size():
				mm.set_instance_transform(i, instances[i])
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			node.material_override = mats[mat]
			add_child(node)
	groups.clear()


func rod(a: Vector3, b: Vector3, r: float, mat: String) -> void:
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.UP).normalized()
	var basis := Basis(side * r * 2, axis * a.distance_to(b) * 0.5, side.cross(axis) * r * 2)
	store_instance(rods, mat, Transform3D(basis, (a + b) * .5))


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
