extends Node3D


func rain_fields() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6472
	var mesh := QuadMesh.new()
	mesh.size = Vector2(.014, .27)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/rain.gdshader")
	for side in [-1, 1]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = 520
		for i in mm.instance_count:
			var p := Vector3(side * rng.randf_range(7., 24.), rng.randf_range(1., 9.), rng.randf_range(-45., 19.))
			if absf(p.z) < 6.2:
				p.x = side * (16. + absf(p.x) * .52)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)), p))
			mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf()))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = mat
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
