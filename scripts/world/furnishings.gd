extends "res://scripts/world/fabrication.gd"


func table(x: float, z: float, width := 2.0) -> void:
	prop(preload("res://assets/models/painted_wooden_table.glb"), Vector3(x, 0, z), 0, Vector3(width / 2.406, 1., .765))
	body_box(Vector3(x, .91, z), Vector3(width, .1, .87))


func cot(x: float, z: float) -> void:
	prop(preload("res://assets/models/old_bed_frame.glb"), Vector3(x, 0, z), PI, Vector3(1.16, .91, 1.1))
	body_box(Vector3(x, .51, z), Vector3(1.07, .37, 2.10))
	box(Vector3(x, .635, z), Vector3(1.00, .17, 2.06), "linen")
	preload("res://scripts/world/linen.gd").spread(self, mats["cloth"], Vector3(x, 0, z))
	var pillow := MeshInstance3D.new()
	pillow.mesh = SphereMesh.new()
	pillow.material_override = mats["linen"]
	add_child(pillow)
	pillow.position = Vector3(x, .75, z - .73)
	pillow.scale = Vector3(.77, .17, .46)


func recorder(x: float, z: float) -> void:
	var deck := prop(preload("res://assets/models/portable_cassette_player.glb"), Vector3(x, .99, z), -.21, Vector3.ONE * 1.7)
	deck.rotate_object_local(Vector3.RIGHT, -PI * .5)


func cabinet(x: float, z: float, rows := 4) -> void:
	box(Vector3(x, .26 * rows, z), Vector3(1, .52 * rows, .68), "iron", true)
	for i in rows:
		box(Vector3(x, (i + .5) * .50, z + .36), Vector3(.92, .45, .04), "wainscot")
		box(Vector3(x, (i + .55) * .50, z + .395), Vector3(.21, .06, .025), "rail")
		box(Vector3(x, (i + .76) * .50, z + .39), Vector3(.22, .06, .02), "paper")


func chair(x: float, z: float, angle := 0.) -> void:
	prop(preload("res://assets/models/painted_wooden_chair_01.glb"), Vector3(x, 0, z), angle)
	body_box(Vector3(x, .32, z), Vector3(.43, .63, .43)).rotation.y = angle


func rack(x: float, z: float) -> void:
	prop(preload("res://assets/models/worn_metal_rack.glb"), Vector3(x, 0, z), 0., Vector3(1.45, 1.20, 1.1))
	body_box(Vector3(x, 1.14, z), Vector3(1.33, 2.28, .65))
	for i in 5:
		var y := .32 + i * .395
		box(Vector3(x, y, z + .34), Vector3(1.18, .32, .04), "wainscot")
		for j in 4:
			box(Vector3(x - .37 + j * .22, y, z + .375), Vector3(.11, .085, .025), "indicator" if (i + j) % 4 == 0 else "black")
		box(Vector3(x + .44, y, z + .39), Vector3(.035, .19, .04), "rail")


func terminal(x: float, z: float) -> void:
	table(x, z, 1.65)
	prop(preload("res://assets/models/television_02.glb"), Vector3(x, .96, z), PI, Vector3.ONE * 1.52)
	body_box(Vector3(x, 1.25, z), Vector3(.60, .58, .51))


func sheet(x: float, z: float, angle := 0., texture: Texture2D = preload("res://assets/art/records/transfer.jpg")) -> void:
	var print_mesh := MeshInstance3D.new()
	var paper := PlaneMesh.new()
	paper.size = Vector2(.46, .46 * texture.get_height() / texture.get_width())
	var stock := StandardMaterial3D.new()
	stock.albedo_texture = texture
	stock.roughness = .97
	paper.material = stock
	print_mesh.mesh = paper
	add_child(print_mesh)
	print_mesh.position = Vector3(x, .975, z)
	print_mesh.rotation.y = angle


## A ceiling tube. An unstable one is wired to a failing starter and stutters.
func fixture(x: float, z: float, h: float, warm := false, unstable := false) -> void:
	box(Vector3(x, h, z), Vector3(1.48, .18, .34), "iron")
	var lamp := light(Vector3(x, h - .32, z), Color("ffcb95") if warm else Color("c4dcd6"), 1.45, 8.8, true)
	if not unstable:
		box(Vector3(x, h - .105, z), Vector3(1.28, .04, .19), "lamp" if warm else "tube")
		return
	var glass := MeshInstance3D.new()
	glass.mesh = box_mesh
	glass.material_override = mats["lamp" if warm else "tube"]
	glass.scale = Vector3(1.28, .04, .19)
	add_child(glass)
	glass.position = Vector3(x, h - .105, z)
	var starter := preload("res://scripts/world/flicker.gd").new()
	starter.lamp = lamp
	starter.glass = glass
	add_child(starter)


func poster(texture: Texture2D, p: Vector3, s: Vector2, angle := 0.) -> void:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = s
	n.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = texture
	m.roughness = .95
	n.material_override = m
	add_child(n)
	n.position = p
	n.rotation.y = angle


func cable(a: Vector3, b: Vector3, sag: float) -> void:
	var previous := a
	for i in range(1, 9):
		var t := i / 8.0
		var pt := a.lerp(b, t) - Vector3.UP * (4 * t * (1 - t) * sag)
		rod(previous, pt, .023, "black")
		previous = pt


func vent(p: Vector3) -> void:
	box(p, Vector3(1.08, .48, .09), "iron")
	for i in 8:
		box(p + Vector3(0, -.173 + i * .05, .056), Vector3(.93, .018, .025), "rail")


func trolley(x: float, z: float) -> void:
	for y in [.23, .94]:
		box(Vector3(x, y, z), Vector3(.91, .045, .58), "rail", y > .9)
	for a in [-.41, .41]:
		for b in [-.24, .24]:
			rod(Vector3(x + a, .09, z + b), Vector3(x + a, 1.01, z + b), .021, "rail")
			rod(Vector3(x + a - .035, .08, z + b), Vector3(x + a + .035, .08, z + b), .07, "black")
	box(Vector3(x - .12, .99, z), Vector3(.44, .06, .3), "enamel")
	rod(Vector3(x + .25, .965, z - .05), Vector3(x + .25, 1.1, z - .05), .073, "enamel")


func binders(x: float, z: float, base: float, count: int) -> void:
	for i in count:
		var h := .29 + (i % 3) * .02
		box(Vector3(x + i * .09, base + h * .5, z), Vector3(.078, h, .24), "rust" if i % 5 == 0 else "wood")
		box(Vector3(x + i * .09, base + .21, z + .125), Vector3(.058, .053, .009), "paper")


func clip_board(p: Vector3) -> void:
	box(p, Vector3(.37, .48, .038), "wood")
	box(p + Vector3(0, -.006, .03), Vector3(.32, .42, .018), "paper")
	box(p + Vector3(0, .195, .045), Vector3(.14, .029, .025), "rail")
	for i in 7:
		box(p + Vector3(-.017, .128 - i * .034, .046), Vector3(.22, .008, .005), "wainscot")
