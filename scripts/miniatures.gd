extends RefCounted

# Assemble low-poly scenery in local space, with one draw batch per shape.
enum Shape { BLOCK, PINE, ROCK, PILLAR, GEM, BOUGHS }
var transforms: Array[Array] = [[], [], [], [], [], []]
var colors: Array[Array] = [[], [], [], [], [], []]


func add(shape: Shape, at: Vector3, size: Vector3, color: Color, yaw: float = 0.0, roll: float = 0.0) -> void:
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.FORWARD, roll) * Basis.from_scale(size)
	transforms[shape].append(Transform3D(basis, at))
	colors[shape].append(color)


func bake(parent: Node3D, material: Material = null) -> void:
	if material == null:
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.roughness = 0.9
		material = paint
	for shape in range(transforms.size()):
		var count := transforms[shape].size()
		if count == 0:
			continue
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = _mesh(shape)
		batch.instance_count = count
		for i in range(count):
			batch.set_instance_transform(i, transforms[shape][i])
			var paint: Color = colors[shape][i]
			batch.set_instance_color(i, paint.srgb_to_linear())
		var parts := MultiMeshInstance3D.new()
		parts.multimesh = batch
		parts.material_override = material
		parent.add_child(parts)


func _mesh(shape: Shape) -> Mesh:
	if shape == Shape.BOUGHS:
		return _boughs()
	if shape == Shape.BLOCK:
		return BoxMesh.new()
	if shape == Shape.ROCK or shape == Shape.GEM:
		var stone := SphereMesh.new()
		stone.radial_segments = 7 if shape == Shape.ROCK else 4
		stone.rings = 3 if shape == Shape.ROCK else 1
		return stone
	var spire := CylinderMesh.new()
	spire.height = 1.0
	spire.radial_segments = 8
	spire.top_radius = 0.025 if shape == Shape.PINE else 0.5
	return spire


func _boughs() -> Mesh:
	# Alternate long and short branch tips, with a dark folded underside.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var tips: Array[Vector3] = []
	for i in 16:
		var long_tip := i % 2 == 0
		var tip := Vector3(.58, -.5, 0) if long_tip else Vector3(.38, -.36, 0)
		tips.append(tip.rotated(Vector3.UP, TAU * i / 16.0))
	for i in 16:
		var a := tips[i]
		var b := tips[(i+1)%16]
		var apex := Vector3(.03,.54,.02)
		var inner := Vector3(0,-.45,0)
		for point in [apex, b, a, inner, a, b]:
			surface.add_vertex(point)
	surface.generate_normals()
	return surface.commit()
