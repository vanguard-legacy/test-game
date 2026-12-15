extends Node3D

const Kit := preload("res://scripts/miniatures.gd")
const Shape := Kit.Shape
const WOOD := Color("70432b")
const STONE := Color("d1bfa2")
const ROOF := Color("315287")
const GOLD := Color("ffb625")

var rng := RandomNumberGenerator.new()
var trees: Array[Vector2] = []
var canopy := ShaderMaterial.new()
var weather := CPUParticles3D.new()


func populate(land: Node3D) -> void:
	name = "Everfall"
	rng.seed = land.generation_seed + 348
	var props := Kit.new()
	var plants := Kit.new()
	_water()
	_gateway(land.get_start_position(), false)
	_gateway(land.get_exit_position(), true)
	for i in range(2000):
		var p := Vector2(rng.randf_range(-24, 24), rng.randf_range(-24, 24))
		var r := p.length()
		if r > 25 or p.distance_to(land.exit_point) < 2.8 or p.distance_to(land.start_point) < 2.1:
			continue
		var info = land._get_road_info(p)
		if info.distance < land._road_half_width(info.progress) + 1.25:
			continue
		if r < 11.7 and (info.distance < 3.4 or land.detail_noise.get_noise_2dv(p) < 0.13):
			continue
		var at: Vector3 = land._world_from_ground(p)
		if at.y < -0.65:
			continue
		var scale_factor := rng.randf_range(0.65, 1.38)
		if r > 17.0:
			scale_factor *= 1.6
		if rng.randf() < 0.24:
			_rock(props, at, scale_factor)
		else:
			_pine(props, plants, at, scale_factor)
		if r < 13:
			trees.append(p)

	for i in range(4800):
		var p := Vector2(rng.randf_range(-14, 14), rng.randf_range(-14, 14))
		var info = land._get_road_info(p)
		var edge: float = info.distance - land._road_half_width(info.progress)
		var at: Vector3 = land._world_from_ground(p)
		if at.y < -0.65:
			continue
		if edge < 0.16:
			if edge > -0.14 or rng.randf() < 0.32:
				var radius := rng.randf_range(0.065, 0.24)
				props.add(Shape.ROCK, at, Vector3(radius, radius * 0.56, radius * 0.76), Color("d59a60").lightened(rng.randf_range(0, 0.42)), rng.randf()*TAU)
		elif rng.randf() < 0.09:
			_rock(props, at, rng.randf_range(.08,.4))
		else:
			var tint := Color("91b83e").lerp(Color("347348"), rng.randf())
			var flower := rng.randf() < .18
			var petals := Color("ffb418") if rng.randf() < .6 else Color("fff2ce")
			for j in range(3):
				var stem := at + Vector3(rng.randf_range(-.14,.14), .065, rng.randf_range(-.14,.14))
				plants.add(Shape.PINE, stem, Vector3(.085,rng.randf_range(.13,.31),.09),tint, rng.randf()*TAU, .34)
				if flower:
					plants.add(Shape.GEM, stem + Vector3.UP*.108, Vector3(.092,.067,.098), petals)
	_roadside(land, props)
	props.bake(self)
	canopy.shader = Shader.new()
	canopy.shader.code = """
shader_type spatial;
uniform int season;
void vertex(){
	VERTEX.x += sin(TIME*1.7 + MODEL_MATRIX[3].x + MODEL_MATRIX[3].z)*max(VERTEX.y,0.)*.045;
}
void fragment(){
	vec3 tint = COLOR.rgb;
	if (season==1) tint *= vec3(1.32,1.,.65);
	if (season==2) tint = mix(tint, vec3(.89,.19,.025),smoothstep(.09,.39,tint.g)*.8);
	if (season==3) tint = mix(tint * vec3(.6,.8,1.2),vec3(.6,.77,1.),smoothstep(.065,.42,tint.g));
	ALBEDO = tint;
	ROUGHNESS = 1.;
}"""
	plants.bake(self, canopy)
	_weather()


func is_wooded(point: Vector2) -> bool:
	for tree in trees:
		if point.distance_squared_to(tree) < 0.96:
			return true
	return false


func _pine(props: Kit, plants: Kit, at: Vector3, size: float) -> void:
	props.add(Shape.PILLAR, at + Vector3.UP*.35*size, Vector3(.2,1.2,.2)*size, WOOD)
	var tint := Color("064548").lerp(Color("539244"), rng.randf())
	if rng.randf() < .125:
		tint = Color("e99a24")
	for i in 3:
		var width := 1.33 - .27*i
		plants.add(Shape.BOUGHS, at + Vector3.UP * (1.04 + i*.54)*size, Vector3(width,1.38,width)*size, tint.lightened(.075*i),rng.randf()*TAU)


func _rock(props: Kit, at: Vector3, size: float) -> void:
	props.add(Shape.ROCK, at, Vector3(1.27,1.05,.94)*size, Color("697075").lightened(rng.randf()*.33), rng.randf()*TAU, rng.randf()*.45)


func _roadside(land: Node3D, props: Kit) -> void:
	for i in range(1,land.road_points.size()-1,2):
		var p: Vector2 = land.road_points[i]
		var axis: Vector2 = (land.road_points[i+1] - land.road_points[i-1]).normalized()
		var info = land._get_road_info(p)
		var side := axis.orthogonal() * (1 if i%4 == 1 else -1)
		var post: Vector2 = p + side * (land._road_half_width(info.progress)+.18)
		if post.distance_to(land.exit_point) < 2.4 or post.distance_to(land.start_point) < 1.9 or land._is_road(post):
			continue
		var at: Vector3 = land._world_from_ground(post)
		if i%4 == 1:
			props.add(Shape.BLOCK, at + Vector3.UP*.39,Vector3(.105,.9,.105),WOOD)
			props.add(Shape.BLOCK, at + Vector3.UP*.86,Vector3(.21,.29,.21),Color("ffdc62"))
			props.add(Shape.PINE, at + Vector3.UP*1.08,Vector3(.39,.22,.39),ROOF)
			var lamp := OmniLight3D.new()
			lamp.position = at + Vector3.UP*.82
			lamp.light_color = GOLD
			lamp.light_energy = 2
			lamp.omni_range = 1.6
			add_child(lamp)
		else:
			for offset in [-.5,0.,.5]:
				var pos: Vector3 = land._world_from_ground(post + axis*offset)
				props.add(Shape.BLOCK,pos + Vector3.UP*.18, Vector3(.1,.53,.1),WOOD)
			for height in [.14,.34]:
				props.add(Shape.BLOCK,at + Vector3.UP*height,Vector3(1.32,.08,.066),Color("ab7039"),-axis.angle())


func _gateway(at: Vector3, keep: bool) -> void:
	var gate := Node3D.new()
	gate.name = "ExitGate" if keep else "StartMarker"
	gate.position = at
	gate.rotation.y = .43 if not keep else 0.0
	add_child(gate)
	var model := Kit.new()
	var wall := STONE if keep else Color("514159")
	for side in [-1,1]:
		var base := Vector3(0,0,.95*side)
		model.add(Shape.PILLAR, base + Vector3.UP*.73,Vector3(.98,2.54,.98),wall)
		for h in [.18,1.48,1.94]:
			model.add(Shape.PILLAR,base + Vector3.UP*h,Vector3(1.08,.15,1.08),wall.darkened(.25))
		model.add(Shape.PINE,base + Vector3.UP*2.52,Vector3(1.41,1.32,1.41),ROOF if keep else Color("a12432"))
		model.add(Shape.PILLAR,base + Vector3.UP*3.18,Vector3(.052,.84,.052),WOOD)
		model.add(Shape.BLOCK,base + Vector3(.27,3.43,0),Vector3(.53,.26,.04),GOLD if keep else Color("fa4b23"))
		for j in 6:
			var slot := Vector3(0,1.72,.49).rotated(Vector3.UP,j*TAU/6)
			model.add(Shape.BLOCK,base + slot,Vector3(.105,.26,.075), Color("ffd454"),j*TAU/6)
	model.add(Shape.BLOCK,Vector3(0,1.56,0),Vector3(.78,.5,1.8),wall)
	for j in 5:
		model.add(Shape.BLOCK,Vector3(0,1.93,(j-2)*.35),Vector3(.75,.26,.21),wall)
	if keep:
		model.add(Shape.BLOCK,Vector3(.85,.42,0),Vector3(1.4,2.4,1.82),wall)
		model.add(Shape.PINE,Vector3(.94,2.21,0),Vector3(2.32,1.75,2.32),ROOF,PI/4)
	for side in [-1,1]:
		for level in 3:
			var half: float = .95*side
			var trim := Vector3(0, 2.03 + level*.31, half)
			var width := 1.43 - level*.315
			model.add(Shape.PILLAR,trim,Vector3(width,.053,width), GOLD if level == 0 else wall.darkened(.4))
		for j in 4:
			var angle := j*PI/2 + PI/4
			var offset := Vector3(0,1.06,.495).rotated(Vector3.UP,angle)
			model.add(Shape.BLOCK, offset + Vector3(0,0,.95*side), Vector3(.13,.4,.055), Color("262031"), angle)
	model.bake(gate)
	var portal := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.height = .1
	disc.top_radius = .9
	disc.bottom_radius = .9
	portal.mesh = disc
	portal.rotation.z = PI*.5
	portal.position.y = .53
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("40dafa") if keep else Color("ff431a")
	glow.emission_enabled = true
	glow.emission = glow.albedo_color
	glow.emission_energy_multiplier = 3.2
	portal.material_override = glow
	gate.add_child(portal)


func _water() -> void:
	var lake := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 180
	lake.mesh = plane
	lake.position.y = -.78
	var surface := ShaderMaterial.new()
	surface.shader = Shader.new()
	surface.shader.code = """
shader_type spatial;
void fragment(){
	vec2 p = UV*1050.;
	float wave = sin(p.x*.5 + TIME)*sin(p.y + sin(p.x*.3+TIME)) + sin(p.y*1.53 - TIME);
	ALBEDO = mix(vec3(.008,.17,.24),vec3(.19,.62,.69),smoothstep(1.37,1.87,wave));
	ROUGHNESS = .38;
}"""
	lake.material_override = surface
	add_child(lake)


func _weather() -> void:
	weather.amount = 480
	weather.lifetime = 6
	weather.preprocess = 4
	weather.position = Vector3.UP*8
	weather.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	weather.emission_box_extents = Vector3(15,2,15)
	weather.gravity = Vector3(.23,-.45,0)
	weather.direction = Vector3.DOWN
	weather.initial_velocity_min = .55
	weather.initial_velocity_max = 1.2
	var flake := BoxMesh.new()
	flake.size = Vector3(.055,.055,.055)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flake.material = paint
	weather.mesh = flake
	add_child(weather)


func set_season(index: int) -> void:
	canopy.set_shader_parameter("season", index)
	weather.visible = index >= 2
	weather.color = Color.WHITE if index == 3 else Color("ffa527")
