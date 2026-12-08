extends Node3D

const CONCRETE = preload("res://shaders/concrete.gdshader")
const WEATHERED = preload("res://shaders/weathered.gdshader")
const AXES: Array[Vector3] = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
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


## A scanned surface projected in world space and aged by shaders/weathered.gdshader.
func surface_maps(
	folder: String,
	tint: Color,
	meters: float,
	normal_strength: float,
	roughness: float,
	root := "res://assets/coast/",
	metal := 0.,
	grime := 1.,
	damp := 1.
) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WEATHERED
	var path := root + folder + "/"
	m.set_shader_parameter("albedo_map", load(path + "Diffuse.jpg"))
	m.set_shader_parameter("normal_map", load(path + "nor_gl.jpg"))
	m.set_shader_parameter("rough_map", load(path + "Rough.jpg"))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("metres", meters)
	m.set_shader_parameter("normal_strength", normal_strength)
	m.set_shader_parameter("roughness", roughness)
	m.set_shader_parameter("metallic", metal)
	m.set_shader_parameter("grime", grime)
	m.set_shader_parameter("damp", damp)
	return m


## A scanned Poly Haven surface from assets/surfaces, projected in world space.
func surface(id: String, folder: String, tint: String, meters: float, normal_strength := .8, roughness := .85) -> void:
	mats[id] = surface_maps(folder, Color(tint), meters, normal_strength, roughness, "res://assets/surfaces/")


## Painted or bare steel: the rust scan under a tint, with less grime than walls.
func metal(id: String, tint: String, meters: float, metal_amount: float, roughness := .8) -> void:
	mats[id] = surface_maps("rusty_metal_02", Color(tint), meters, .5, roughness, "res://assets/coast/", metal_amount, .5, .4)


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
		["wood", "725b47", 0],
		["cloth", "a8aa99", 0],
		["linen", "d3d0b9", 0],
		["paper", "e0d3ae", 0],
		["brick", "64453a", 0]
	]:
		material(d[0], d[1], d[2])
	material("steel", "b9bdb7", .85)
	# Cutlery is polished, so it catches the light on a dull tray.
	material("polished", "e2e6e2", .55)
	mats["polished"].roughness = .2
	# Safety red paint on the releases and their handles.
	metal("signal", "a2301f", 1.2, .3, .62)
	material("broth", "6b5a3c")
	# The generator's old green engine paint.
	metal("engine", "56705a", 1.2, .45, .66)
	material("lamp", "f1c99b", 0, 1.9)
	material("tube", "c3d8ce", 0, 2.0)
	# Rack indicator lamps, lit only while the generator runs.
	material("indicator", "f1c99b", 0, 1.9)
	# A card reader's lamp: red while it refuses, green once a card has opened its door.
	material("stop", "e0442f", 0, 2.2)
	material("go", "62d17b", 0, 2.2)
	material("red", "ac4a34", 0, 1.15)
	material("screen", "7d9e88", 0, 0.65)
	mats["concrete"] = surface_maps("peeling_painted_wall", Color("b1b9af"), 2.65, .84, .88)
	mats["wainscot"] = surface_maps("peeling_painted_wall", Color("647b73"), 2.65, .65, .78)
	mats["floor"] = surface_maps("worn_tile_floor", Color("88928c"), 2.1, .92, .44)
	metal("iron", "62706b", 1.85, .47, .78)
	# Rails and frames read as old green-grey paint, rust as rust, enamel as chipped cream.
	metal("rail", "9aa49c", 1.1, .5, .66)
	metal("rust", "b0644a", 1.3, .25, .86)
	metal("enamel", "d0cfbd", 1.4, .2, .7)
	metal("black", "2c3232", 1.2, .3, .7)
	mats["wood"] = surface_maps("dark_wooden_planks", Color("b6ac92"), 1.85, .65, .68)
	# Each wing was finished differently: clinical tile, dormitory paper, office plaster, service concrete.
	surface("clinic_tile", "long_white_tiles", "b9bdb4", 1.4, .7, .38)
	surface("clinic_wall", "white_plaster_rough_01", "b8beb6", 2.4, .7, .9)
	surface("hall_wall", "worn_plaster_wall", "a8aca4", 2.8, .8, .88)
	surface("hall_floor", "terrazzo_tiles", "8c8f8a", 1.6, .5, .42)
	surface("dorm_wall", "decrepit_wallpaper", "b3a796", 2.2, .8, .9)
	surface("dorm_floor", "old_wood_floor", "9c9184", 2.2, .9, .7)
	surface("office_wall", "painted_plaster_wall", "8f9c92", 2.6, .7, .86)
	surface("office_floor", "old_linoleum_flooring_01", "6c6d66", 1.8, .6, .5)
	surface("service_wall", "concrete_wall_006", "a3a49e", 3.2, .9, .9)
	surface("service_floor", "concrete_floor_damaged_01", "9a9b95", 3.0, 1., .6)
	surface("gallery_wall", "precast_concrete_wall", "9c9d97", 3.4, 1., .92)
	surface("ceiling", "concrete_wall_006", "6e706c", 3.6, .8, .95)
	surface("debris", "concrete_debris", "8d8c86", 1.4, 1., .95)
	# Wired window glass, dulled by salt.
	material("pane", "4d5a59")
	var pane: StandardMaterial3D = mats["pane"]
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.albedo_color = Color(.33, .39, .39, .3)
	pane.roughness = .34
	pane.metallic = .2
	# Frosted office glass: a lamp behind it shows through, and so does the shadow of
	# anyone sitting between the lamp and the glass.
	material("frosted", "c9d0cc")
	var frosted: StandardMaterial3D = mats["frosted"]
	frosted.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	frosted.albedo_color = Color(.5, .54, .52, .86)
	frosted.roughness = .9
	frosted.backlight_enabled = true
	frosted.backlight = Color(.85, .72, .55)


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


## Bakes every stored box as real geometry with chamfered edges, merged per sector and
## material. Each chamfer takes its neighbouring faces' normals, so edges catch the light
## like worn, rounded concrete and steel instead of meeting in razor lines.
func bake_boxes(groups: Dictionary) -> void:
	for materials: Dictionary in groups.values():
		for mat in materials:
			var verts := PackedVector3Array()
			var norms := PackedVector3Array()
			var index := PackedInt32Array()
			for placement: Transform3D in materials[mat]:
				slab(placement, verts, norms, index)
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_NORMAL] = norms
			var uvs := PackedVector2Array()
			uvs.resize(verts.size())
			for i in verts.size():
				var v := verts[i]
				uvs[i] = Vector2(v.x, v.z) if absf(norms[i].y) > .5 else Vector2(v.x + v.z, -v.y)
			arrays[Mesh.ARRAY_TEX_UV] = uvs
			arrays[Mesh.ARRAY_INDEX] = index
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.material_override = mats[mat]
			# Light passes through frosted glass, so it must not cast a shadow of its own.
			if mat == "frosted":
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
	groups.clear()


func slab(placement: Transform3D, verts: PackedVector3Array, norms: PackedVector3Array, index: PackedInt32Array) -> void:
	var size := placement.basis.get_scale()
	var turn := placement.basis.orthonormalized()
	var h := size * .5
	var bevel := clampf(minf(size.x, minf(size.y, size.z)) * .2, 0., .022)
	if bevel < .002:
		bevel = 0.
	var inner := h - Vector3.ONE * bevel
	for axis in 3:
		var j := (axis + 1) % 3
		var k := (axis + 2) % 3
		for side: float in [-1., 1.]:
			var n := AXES[axis] * side
			var c := n * h[axis]
			var a := AXES[j] * inner[j]
			var b := AXES[k] * inner[k]
			facet(placement, turn, [c - a - b, c + a - b, c + a + b, c - a + b], [n, n, n, n], verts, norms, index)
	if bevel == 0.:
		return
	for a in 3:
		var b := (a + 1) % 3
		var k := (a + 2) % 3
		var run := AXES[k] * inner[k]
		for sa: float in [-1., 1.]:
			for sb: float in [-1., 1.]:
				var na := AXES[a] * sa
				var nb := AXES[b] * sb
				var pa := na * h[a] + nb * inner[b]
				var pb := nb * h[b] + na * inner[a]
				facet(placement, turn, [pa - run, pa + run, pb + run, pb - run], [na, na, nb, nb], verts, norms, index)
	for sx: float in [-1., 1.]:
		for sy: float in [-1., 1.]:
			for sz: float in [-1., 1.]:
				var points := [
					Vector3(sx * h.x, sy * inner.y, sz * inner.z),
					Vector3(sx * inner.x, sy * h.y, sz * inner.z),
					Vector3(sx * inner.x, sy * inner.y, sz * h.z)
				]
				facet(placement, turn, points, [Vector3(sx, 0, 0), Vector3(0, sy, 0), Vector3(0, 0, sz)], verts, norms, index)


## Appends a triangle or quad in box space, wound clockwise as Godot expects for front faces.
func facet(
	placement: Transform3D, turn: Basis, points: Array, normals: Array, verts: PackedVector3Array, norms: PackedVector3Array, index: PackedInt32Array
) -> void:
	var start := verts.size()
	var facing := Vector3.ZERO
	for i in points.size():
		verts.append(placement.origin + turn * (points[i] as Vector3))
		norms.append(turn * (normals[i] as Vector3))
		facing += normals[i]
	var first: Vector3 = points[0]
	var cross: Vector3 = ((points[1] as Vector3) - first).cross((points[2] as Vector3) - first)
	var flip: bool = cross.dot(facing) > 0.
	for t in points.size() - 2:
		index.append(start)
		index.append(start + t + (2 if flip else 1))
		index.append(start + t + (1 if flip else 2))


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
			# Light passes through frosted glass, so it must not cast a shadow of its own.
			if mat == "frosted":
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	# Painted and stamped labels take the room's light; nothing glows in the dark.
	l.shaded = true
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
	# The fittings are long tubes, not points: a point's hard glint on glass and wet floor gives it away.
	l.light_specular = .16
	l.shadow_enabled = shadow
	l.distance_fade_enabled = true
	l.distance_fade_begin = 16.0
	l.distance_fade_length = 5.0
	l.distance_fade_shadow = 11.0
	add_child(l)
	l.position = p
	return l
