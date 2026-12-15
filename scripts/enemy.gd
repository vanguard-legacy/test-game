extends Node3D
class_name DefenseEnemy

signal reached_exit(enemy: DefenseEnemy)
signal defeated(enemy: DefenseEnemy)

const GameBalance := preload("res://scripts/game_balance.gd")
const Kit := preload("res://scripts/miniatures.gd")
const EnemyDefinition := preload("res://scripts/enemy_definition.gd")
const DamageNumber := preload("res://scripts/damage_number.gd")
const Materials := preload("res://scripts/materials.gd")

# Enemy movement/combat actor. Spawn setup copies an EnemyDefinition so each
# instance can be damaged, slowed, and freed without mutating shared balance.

const BASE_SPEED: float = 1.75
const HEALTH_BAR_WIDTH: float = 0.76
const HEALTH_BAR_Y: float = 1.14
const TURN_SPEED: float = 10.0

var path_points: Array[Vector3] = []
var choke_points := PackedByteArray()
var stride := 0.0
var target_index: int = 1
var enemy_id: String = "gobbelin"
var enemy_type_name: String = "Gobbelin"
var max_health: float = 2.0
var health: float = 2.0
var speed: float = BASE_SPEED
var gold_reward: int = 10
var score_reward: int = 10
var xp_reward: int = 6
var is_finished: bool = false
var slow_multiplier: float = 1.0
var slow_timer: float = 0.0
var health_bar_root: Node3D
var health_bar_fill: MeshInstance3D

@onready var body: MeshInstance3D = $Body
@onready var head: MeshInstance3D = $Head
@onready var hat: MeshInstance3D = $Hat
@onready var left_ear: MeshInstance3D = $LeftEar
@onready var right_ear: MeshInstance3D = $RightEar


func _physics_process(delta: float) -> void:
	if is_finished or path_points.size() < 2:
		return

	var remaining := delta
	while remaining > 0.0 and not is_finished:
		var velocity := speed * slow_multiplier
		if target_index < choke_points.size() and choke_points[target_index]:
			velocity *= GameBalance.CHOKE_SPEED
		var to_target := path_points[target_index] - global_position
		var travel_time := to_target.length() / velocity
		var step := minf(remaining, travel_time)
		if slow_timer > 0.0:
			step = minf(step, slow_timer)
		_face_direction(to_target, step)
		global_position += to_target.normalized() * velocity * step
		stride += step * velocity * 8.0
		remaining -= step
		_update_slow(step)
		if step >= travel_time:
			global_position = path_points[target_index]
			target_index += 1
			if target_index >= path_points.size():
				is_finished = true
				reached_exit.emit(self)
				return
	body.rotation.z = .13 * sin(stride)
	hat.position.y = .78 + .065 * absf(sin(stride))
	_update_health_bar()


func setup(points: Array[Vector3], wave: int, definition: EnemyDefinition) -> void:
	path_points = points
	target_index = 1
	enemy_id = definition.id
	enemy_type_name = definition.display_name
	max_health = definition.health_for_wave(wave)
	if enemy_id != GameBalance.ENEMY_GKNIANT:
		max_health *= 1.0 + maxi(wave - 4, 0) * GameBalance.ELITE_HEALTH_STEP
	health = max_health
	speed = definition.speed_for_wave(wave) * GameBalance.SEASON_SPEED[GameBalance.season_for_wave(wave)]
	gold_reward = definition.gold_reward
	score_reward = definition.score_reward
	xp_reward = definition.xp_reward
	if path_points.is_empty():
		return

	global_position = path_points[0]
	_apply_enemy_visuals(definition)
	_build_health_bar()
	_update_health_bar()
	if path_points.size() > 1:
		_face_direction((path_points[1] - path_points[0]).normalized(), 1.0)


func take_damage(amount: float) -> void:
	if is_finished:
		return

	health -= amount
	_spawn_damage_number(amount)
	_update_health_bar()
	if health <= 0.0:
		is_finished = true
		defeated.emit(self)


func apply_slow(multiplier: float, duration: float) -> void:
	if enemy_id == GameBalance.ENEMY_GKNIANT:
		multiplier = maxf(multiplier, GameBalance.BOSS_MIN_SPEED)
	slow_multiplier = minf(slow_multiplier, multiplier)
	slow_timer = maxf(slow_timer, duration)


func _apply_enemy_visuals(definition: EnemyDefinition) -> void:
	name = enemy_type_name
	scale = Vector3.ONE * definition.visual_scale
	body.material_override = Materials.standard(definition.hat_color.darkened(.22))
	head.material_override = Materials.standard(definition.body_color)
	body.position.y = .24
	body.scale.y = .67
	left_ear.scale.x = 2.2
	right_ear.scale.x = 2.2
	var gear := Kit.new()
	gear.add(Kit.Shape.PILLAR, Vector3(0,.26,0), Vector3(.49,.1,.49), Color("452533"))
	for side in [-1,1]:
		gear.add(Kit.Shape.ROCK,Vector3(.14*side,.066,-.05),Vector3(.23,.18,.29), Color("492d29"))
		if enemy_id in [GameBalance.ENEMY_GNOGRE, GameBalance.ENEMY_GKNIANT]:
			gear.add(Kit.Shape.PINE,Vector3(.23*side,.78,0),Vector3(.19,.39,.19), Color("ffdb81"),0,.47*side)
			gear.add(Kit.Shape.ROCK,Vector3(.25*side,.33,0),Vector3(.27,.26,.32),Color("515363"))
	if enemy_id == GameBalance.ENEMY_GKNIANT:
		gear.add(Kit.Shape.PILLAR, Vector3(0,.72,0), Vector3(.6,.14,.6),Color("ffb51a"))
		for i in 6:
			gear.add(Kit.Shape.PINE,Vector3(0,.88,.24).rotated(Vector3.UP,i*TAU/6),Vector3(.19,.34,.19),Color("ffe355"))
	gear.bake(self)
	hat.material_override = Materials.standard(definition.hat_color)
	left_ear.material_override = Materials.standard(definition.ear_color)
	right_ear.material_override = left_ear.material_override


func _build_health_bar() -> void:
	if health_bar_root != null:
		health_bar_root.queue_free()

	health_bar_root = Node3D.new()
	health_bar_root.name = "HealthBar"
	health_bar_root.position = Vector3(0.0, HEALTH_BAR_Y, 0.0)
	add_child(health_bar_root)

	var background := MeshInstance3D.new()
	background.name = "Background"
	background.mesh = _make_bar_mesh(HEALTH_BAR_WIDTH, 0.09)
	background.material_override = Materials.unshaded(Color(0.05, 0.03, 0.025, 0.92))
	health_bar_root.add_child(background)

	health_bar_fill = MeshInstance3D.new()
	health_bar_fill.name = "Fill"
	health_bar_fill.position.z = .012
	health_bar_fill.mesh = _make_bar_mesh(HEALTH_BAR_WIDTH, 0.052)
	health_bar_fill.material_override = Materials.unshaded(Color(0.86, 0.16, 0.10, 0.98))
	health_bar_root.add_child(health_bar_fill)


func _make_bar_mesh(width: float, height: float) -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(width, height)
	return mesh


func _update_health_bar() -> void:
	if health_bar_root == null or health_bar_fill == null:
		return

	var camera := get_viewport().get_camera_3d()
	if camera != null:
		health_bar_root.global_basis = camera.global_basis * scale.x

	health_bar_root.visible = health < max_health or slow_timer > 0 or enemy_id == GameBalance.ENEMY_GKNIANT
	health_bar_fill.material_override.albedo_color = Color("51eaff") if slow_timer > 0 else Color("ff4336")
	var ratio := clampf(health / maxf(max_health, 0.01), 0.0, 1.0)
	health_bar_fill.scale.x = ratio
	health_bar_fill.position.x = -(HEALTH_BAR_WIDTH * (1.0 - ratio)) * 0.5


func _spawn_damage_number(amount: float) -> void:
	var damage_number := DamageNumber.new()
	get_parent().add_child(damage_number)
	damage_number.setup(amount, Color("80faff") if slow_timer > 0 else Color("ffda67"))
	damage_number.global_position += global_position + Vector3.UP * (scale.y - 1.0)


func _face_direction(direction: Vector3, delta: float) -> void:
	var flat_direction := Vector3(direction.x, 0.0, direction.z)
	if flat_direction.length_squared() < 0.001:
		return

	# Yaw interpolation preserves the enemy's visual scale; basis slerp requires
	# a normalized basis and scaled enemy archetypes deliberately use node scale.
	var target_yaw := atan2(-flat_direction.x, -flat_direction.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * TURN_SPEED, 0.0, 1.0))


func _update_slow(delta: float) -> void:
	if slow_timer <= 0.0:
		slow_multiplier = 1.0
		return

	slow_timer -= delta
	if slow_timer <= 0.0:
		slow_multiplier = 1.0
