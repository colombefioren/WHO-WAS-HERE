extends "res://scripts/world/fabrication.gd"


func table(x: float, z: float, width := 2.0) -> void:
	box(Vector3(x, .91, z), Vector3(width, .10, .87), "wood", true)
	for dx in [-1, 1]:
		for dz in [-1, 1]:
			box(Vector3(x + dx * (width / 2 - .09), .45, z + dz * .34), Vector3(.065, .9, .065), "iron")


func cot(x: float, z: float) -> void:
	box(Vector3(x, .48, z), Vector3(1.12, .12, 2.17), "iron", true)
	box(Vector3(x, .63, z), Vector3(1.06, .18, 2.06), "linen", true)
	box(Vector3(x, .745, z + .38), Vector3(1.08, .06, 1.2), "wainscot")
	box(Vector3(x, .78, z - .70), Vector3(.81, .12, .43), "cloth")
	for dx in [-.52, .52]:
		for dz in [-1.03, 1.03]:
			rod(Vector3(x + dx, .04, z + dz), Vector3(x + dx, 1.0, z + dz), .036, "rail")
	for h in [.81, .98]:
		rod(Vector3(x - .52, h, z - 1.03), Vector3(x + .52, h, z - 1.03), .028, "rail")


func recorder(x: float, z: float) -> void:
	box(Vector3(x, 1.05, z), Vector3(.73, .17, .49), "black")
	for dx in [-.18, .18]:
		rod(Vector3(x + dx, 1.13, z - .04), Vector3(x + dx, 1.18, z - .04), .148, "enamel")
		rod(Vector3(x + dx, 1.17, z - .04), Vector3(x + dx, 1.19, z - .04), .044, "black")
	for i in 5:
		box(Vector3(x - .15 + i * .072, 1.145, z + .17), Vector3(.05, .04, .07), "rust" if i == 0 else "paper")


func cabinet(x: float, z: float, rows := 4) -> void:
	box(Vector3(x, .26 * rows, z), Vector3(1, .52 * rows, .68), "iron", true)
	for i in rows:
		box(Vector3(x, (i + .5) * .50, z + .36), Vector3(.92, .45, .04), "wainscot")
		box(Vector3(x, (i + .55) * .50, z + .395), Vector3(.21, .06, .025), "rail")
		box(Vector3(x, (i + .76) * .50, z + .39), Vector3(.22, .06, .02), "paper")


func chair(x: float, z: float, angle := 0.) -> void:
	var r := Basis(Vector3.UP, angle)
	for dx in [-.21, .21]:
		for dz in [-.2, .2]:
			box(Vector3(x, .23, z) + r * Vector3(dx, 0, dz), Vector3(.045, .46, .05), "iron")
	box(Vector3(x, .48, z), Vector3(.51, .075, .47), "wood", true, Vector3(0, angle, 0))
	box(Vector3(x, .76, z) + r * Vector3(0, 0, .2), Vector3(.50, .48, .06), "wood", false, Vector3(0, angle, 0))


func rack(x: float, z: float) -> void:
	box(Vector3(x, 1.14, z), Vector3(1.33, 2.28, .65), "iron", true)
	for i in 5:
		var y := .32 + i * .395
		box(Vector3(x, y, z + .34), Vector3(1.18, .32, .04), "wainscot")
		for j in 4:
			box(Vector3(x - .37 + j * .22, y, z + .375), Vector3(.11, .085, .025), "lamp" if (i + j) % 4 == 0 else "black")
		box(Vector3(x + .44, y, z + .39), Vector3(.035, .19, .04), "rail")


func terminal(x: float, z: float) -> void:
	table(x, z, 1.65)
	box(Vector3(x, 1.32, z), Vector3(.81, .67, .55), "enamel", true)
	box(Vector3(x, 1.34, z + .29), Vector3(.67, .48, .035), "black")
	box(Vector3(x, 1.35, z + .315), Vector3(.58, .38, .022), "screen")
	for i in 5:
		box(Vector3(x, 1.2 + i * .065, z + .329), Vector3(.53, .01, .007), "wainscot")


func sheet(x: float, z: float, angle := 0.) -> void:
	box(Vector3(x, .978, z), Vector3(.4, .016, .31), "paper", false, Vector3(0, angle, 0))
	for i in 4:
		var offset := Basis(Vector3.UP, angle) * Vector3(-.035, 0, -.09 + i * .042)
		box(Vector3(x, .988, z) + offset, Vector3(.25, .003, .009), "wainscot", false, Vector3(0, angle, 0))


func fixture(x: float, z: float, h: float, warm := false) -> void:
	box(Vector3(x, h, z), Vector3(1.48, .18, .34), "iron")
	box(Vector3(x, h - .105, z), Vector3(1.28, .04, .19), "lamp" if warm else "tube")
	light(Vector3(x, h - .32, z), Color("ffcb95") if warm else Color("c4dcd6"), 1.45, 8.8, true)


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
