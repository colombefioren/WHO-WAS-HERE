extends "res://scripts/world/salt_house.gd"
## The ward's signage as physical things: enamel plates screwed to the walls and
## stencilled paint flaking off the concrete. Textures come from tools/make_signs.py.

const SIGNS := "res://assets/art/signs/"


## Axes for something laid flat on a wall: reading direction, up, and out of the wall.
func wall_basis(facing: Vector3) -> Basis:
	var out := facing.normalized()
	return Basis((-out).cross(Vector3.UP).normalized(), Vector3.UP, out)


## An enamel plate on the wall surface at p, facing out along facing, height in metres.
func plate(id: String, p: Vector3, facing: Vector3, height: float, roll := 0.) -> Node3D:
	var face_map: Texture2D = load(SIGNS + id + ".png")
	var width := height * face_map.get_width() / face_map.get_height()
	var holder := Node3D.new()
	add_child(holder)
	holder.position = p
	holder.basis = wall_basis(facing)
	holder.rotate_object_local(Vector3.BACK, roll)
	var back := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(width - .03, height - .03, .012)
	back.mesh = slab
	back.material_override = mats["iron"]
	holder.add_child(back)
	back.position.z = .006
	var face := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	face.mesh = quad
	var enamel := StandardMaterial3D.new()
	enamel.albedo_texture = face_map
	enamel.roughness_texture = load(SIGNS + id + "_rough.png")
	enamel.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	enamel.alpha_scissor_threshold = .5
	face.material_override = enamel
	holder.add_child(face)
	face.position.z = .0125
	return holder


## Stencilled paint projected onto the wall at p, facing out along facing.
func stencil(id: String, p: Vector3, facing: Vector3, width: float, strength := .9) -> Decal:
	var paint: Texture2D = load(SIGNS + id + ".png")
	var d := Decal.new()
	d.texture_albedo = paint
	d.texture_orm = load(SIGNS + id + "_orm.png")
	d.size = Vector3(width, .3, width * paint.get_height() / paint.get_width())
	d.modulate = Color(1, 1, 1, strength)
	d.cull_mask = 1
	d.normal_fade = .45
	add_child(d)
	d.position = p
	# Decals project along their local -Y: lay +Y along the wall normal and +Z down the wall.
	var flat := wall_basis(facing)
	d.basis = Basis(flat.x, flat.z, Vector3.DOWN)
	return d
