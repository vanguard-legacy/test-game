extends Node3D
class_name DefenseTower

const Kit := preload("res://scripts/miniatures.gd")
const GameBalance := preload("res://scripts/game_balance.gd")
const TowerDefinition := preload("res://scripts/tower_definition.gd")
const TowerModifiers := preload("res://scripts/tower_modifiers.gd")
const TowerTerrainBonus := preload("res://scripts/tower_terrain_bonus.gd")
const Enemy := preload("res://scripts/enemy.gd")
const Materials := preload("res://scripts/materials.gd")
const TowerProjectile := preload("res://scripts/tower_projectile.gd")

# Tower combat actor. Definitions provide base identity and visuals; local level
# and run-wide modifiers combine into the live combat stats recalculated here.

signal struck(point: Vector3, radius: float, tint: Color)

var weather_range := 0.0
var target_mode := 0
const PRIORITIES := ["First", "Strongest", "Nearest"]
var targets: Array[Enemy] = []
var cooldown: float = 0.0
var tower_id: String = GameBalance.TOWER_GWIZARD
var tower_type_name: String = "G'wizard Tower"
var build_cost: int = GameBalance.TOWER_COST
var level: int = 1
var base_range: float = GameBalance.TOWER_BASE_RANGE
var base_damage: float = GameBalance.TOWER_BASE_DAMAGE
var base_fire_rate: float = GameBalance.TOWER_BASE_FIRE_RATE
var attack_range: float = GameBalance.TOWER_BASE_RANGE
var damage: float = GameBalance.TOWER_BASE_DAMAGE
var fire_rate: float = GameBalance.TOWER_BASE_FIRE_RATE
var effect: String = GameBalance.TOWER_EFFECT_BOLT
var beam_color: Color = Color(0.85, 0.95, 1.0)
var slow_multiplier: float = 1.0
var slow_duration: float = 0.0
var splash_radius: float = 0.0
var global_modifiers: TowerModifiers = GameBalance.get_default_tower_modifiers()
var terrain_bonus: TowerTerrainBonus = GameBalance.get_tower_terrain_bonus(0.0)
var is_selected: bool = false
var projectile_rng := RandomNumberGenerator.new()
@onready var focus_crystal: MeshInstance3D = $FocusCrystal
@onready var tower_range: MeshInstance3D = $TowerRange
@onready var roof: MeshInstance3D = $Roof
@onready var banner: MeshInstance3D = $Banner
@onready var beam: MeshInstance3D = $AttackBeam


func _physics_process(delta: float) -> void:
	cooldown -= delta
	if cooldown > 0.0:
		return

	var target := _find_target()
	if target == null:
		return

	var beam_end := target.global_position + Vector3(0.0, 0.35, 0.0)
	var attack_origin := focus_crystal.global_position
	_show_projectile(attack_origin, beam_end, target)
	cooldown = fire_rate


func setup(new_tower_id: String, modifiers: TowerModifiers) -> void:
	tower_id = new_tower_id
	build_cost = GameBalance.get_tower_cost(tower_id)
	global_modifiers = modifiers.duplicate_modifiers()
	_apply_tower_definition(GameBalance.get_tower_definition(tower_id))
	_add_details()


func set_targets(new_targets: Array[Enemy]) -> void:
	targets = new_targets


func apply_global_modifiers(modifiers: TowerModifiers) -> void:
	global_modifiers = modifiers.duplicate_modifiers()
	_recalculate_stats()
	_update_upgrade_visuals()


func apply_terrain_bonus(new_terrain_bonus: TowerTerrainBonus) -> void:
	terrain_bonus = new_terrain_bonus
	_recalculate_stats()
	_update_upgrade_visuals()


func set_selected(new_is_selected: bool) -> void:
	is_selected = new_is_selected


func _find_target() -> Enemy:
	var best: Enemy
	var highest := -INF
	for target in targets:
		if not is_instance_valid(target) or target.is_finished:
			continue
		var offset := target.global_position - global_position
		var distance := Vector2(offset.x, offset.z).length()
		if distance > attack_range:
			continue
		var priority := float(target.target_index) - target.global_position.distance_to(target.path_points[target.target_index])
		if target_mode == 1:
			priority = target.health
		elif target_mode == 2:
			priority = -distance
		if priority > highest:
			highest = priority
			best = target
	return best


func can_upgrade() -> bool:
	return level < GameBalance.TOWER_MAX_LEVEL


func get_upgrade_cost() -> int:
	if not can_upgrade():
		return 0

	return GameBalance.get_tower_upgrade_cost(level)


func upgrade() -> void:
	if not can_upgrade():
		return

	level += 1
	_recalculate_stats()
	_update_upgrade_visuals()


func get_display_name() -> String:
	return "%s Lv. %d" % [tower_type_name, level]


func get_upgrade_summary() -> String:
	if not can_upgrade():
		return GameBalance.mastery(tower_id)

	return "Upgrade: %d gold\nLv. 3  %s" % [get_upgrade_cost(), GameBalance.mastery(tower_id)]


func get_sell_value() -> int:
	return int(floor(float(build_cost) * 0.5))


func get_hover_description() -> String:
	return "Damage %.1f  Range %.1f\nFires every %.2fs\n%s\n%s\n%s\nSell refund: %d gold" % [damage, attack_range, fire_rate, _get_effect_summary(), terrain_bonus.get_summary(), get_upgrade_summary(), get_sell_value()]


func _ready() -> void:
	projectile_rng.randomize()
	tower_range.visible = false
	beam.visible = false
	_apply_tower_definition(GameBalance.get_tower_definition(tower_id))
	_update_upgrade_visuals()


func _attack(target: Enemy) -> void:
	var hit := damage
	if target.slow_timer > 0 and effect != GameBalance.TOWER_EFFECT_FROST:
		hit *= GameBalance.SHATTER_BONUS
	var mastered := level == GameBalance.TOWER_MAX_LEVEL
	var center := target.global_position
	var radius := .32
	match effect:
		GameBalance.TOWER_EFFECT_FROST:
			if mastered:
				radius = GameBalance.FREEZE_RADIUS
				for nearby in targets:
					if nearby.global_position.distance_to(center) <= radius:
						nearby.apply_slow(slow_multiplier, slow_duration)
			target.take_damage(hit)
			if is_instance_valid(target):
				target.apply_slow(slow_multiplier, slow_duration)
		GameBalance.TOWER_EFFECT_SPLASH:
			radius = splash_radius + (GameBalance.BLAST_BONUS if mastered else 0.0)
			target.take_damage(hit)
			for nearby_target in targets.duplicate():
				if not is_instance_valid(nearby_target) or nearby_target == target:
					continue

				if nearby_target.global_position.distance_to(center) <= radius:
					nearby_target.take_damage(damage * GameBalance.SPLASH_DAMAGE)
		GameBalance.TOWER_EFFECT_BOLT:
			if mastered and tower_id == GameBalance.TOWER_LONGBOW and target.health < target.max_health * GameBalance.EXECUTE_HEALTH:
				hit *= GameBalance.EXECUTE_DAMAGE
			target.take_damage(hit)
			if mastered and tower_id == GameBalance.TOWER_GWIZARD:
				for nearby in targets:
					if nearby != target and nearby.global_position.distance_to(center) <= GameBalance.CHAIN_REACH:
						nearby.take_damage(hit * GameBalance.CHAIN_DAMAGE)
						break
	struck.emit(center, radius, beam_color)


func _get_effect_summary() -> String:
	match effect:
		GameBalance.TOWER_EFFECT_FROST:
			return "Slows enemies while dealing steady damage."
		GameBalance.TOWER_EFFECT_SPLASH:
			return "Deals splash damage around the target."
		_:
			return "Single-target magic."


func _apply_tower_definition(definition: TowerDefinition) -> void:
	tower_type_name = definition.display_name
	base_damage = definition.base_damage
	base_range = definition.base_range
	base_fire_rate = definition.base_fire_rate
	effect = definition.effect
	beam_color = definition.beam_color
	slow_multiplier = definition.slow_multiplier
	slow_duration = definition.slow_duration
	splash_radius = definition.splash_radius
	roof.material_override = Materials.standard(definition.roof_color)
	banner.material_override = Materials.standard(definition.banner_color)
	focus_crystal.material_override = Materials.transparent(definition.crystal_color)
	beam.material_override = Materials.unshaded(beam_color)
	_recalculate_stats()
	_update_upgrade_visuals()


func _recalculate_stats() -> void:
	damage = (base_damage + float(level - 1) * GameBalance.TOWER_DAMAGE_STEP) * global_modifiers.damage_multiplier * terrain_bonus.damage_multiplier
	attack_range = base_range + weather_range + float(level - 1) * GameBalance.TOWER_RANGE_STEP + global_modifiers.range_bonus + terrain_bonus.range_bonus
	fire_rate = maxf(GameBalance.TOWER_MIN_FIRE_RATE, (base_fire_rate - float(level - 1) * GameBalance.TOWER_FIRE_RATE_STEP) * global_modifiers.fire_rate_multiplier)


func _update_upgrade_visuals() -> void:
	if level == GameBalance.TOWER_MAX_LEVEL and not has_node("Crown"):
		var crown := Node3D.new()
		crown.name = "Crown"
		add_child(crown)
		var jewels := Kit.new()
		for i in 8:
			var offset := Vector3(0,.84,.6).rotated(Vector3.UP, i*TAU/8)
			jewels.add(Kit.Shape.PINE, offset, Vector3(.17,.56,.17),Color("ffcd50"))
		jewels.bake(crown)
	var crystal_scale := 0.85 + float(level - 1) * 0.18
	focus_crystal.scale = Vector3(crystal_scale, 1.3 + float(level - 1) * 0.18, crystal_scale)
	focus_crystal.position.y = 1.53 + (level-1)*.1
	roof.scale = Vector3(1.15,1.25,1.15) if tower_id != GameBalance.TOWER_LONGBOW else Vector3(1.05,.4,1.05)


func _add_details() -> void:
	var trim := Kit.new()
	var gold := Color("ffc346")
	var stone := Color("dad0bb")
	var wood := Color("593028")
	trim.add(Kit.Shape.PILLAR,Vector3(0,-.55,0),Vector3(1.18,.45,1.18),Color("737082"))
	trim.add(Kit.Shape.PILLAR,Vector3(0,.26,0),Vector3(1.02,.15,1.02),wood)
	trim.add(Kit.Shape.PILLAR,Vector3(0,.61,0),Vector3(1.33,.09,1.33),gold)
	for i in 8:
		var angle := i*TAU/8
		var radial := Vector3.BACK.rotated(Vector3.UP,angle)
		trim.add(Kit.Shape.BLOCK,radial*.44+Vector3.UP*.44,Vector3(.07,.38,.08),wood,angle)
		trim.add(Kit.Shape.BLOCK,radial*.446-Vector3.UP*.03,Vector3(.1,.25,.05),Color("ffd66a"),angle)
		if tower_id == GameBalance.TOWER_LONGBOW:
			trim.add(Kit.Shape.BLOCK,radial*.51+Vector3.UP*.84,Vector3(.24,.42,.19),stone,angle)
		elif i%2 == 0 and tower_id != GameBalance.TOWER_GWIZARD:
			trim.add(Kit.Shape.GEM,radial*.46+Vector3.UP*1.07,Vector3(.24,.89,.24),beam_color,angle)
	if tower_id != GameBalance.TOWER_LONGBOW:
		for i in 3:
			var width := 1.37 - i*.35
			trim.add(Kit.Shape.PILLAR,Vector3(0,.65+i*.195,0),Vector3(width,.047,width), wood if i == 1 else gold)
	trim.bake(self)
	focus_crystal.material_override = Materials.unshaded(beam_color * 2.2)
	var orbit := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = .32
	ring.outer_radius = .36
	ring.rings = 32
	ring.ring_segments = 6
	orbit.mesh = ring
	orbit.rotation.z = .46
	orbit.material_override = Materials.standard(gold)
	focus_crystal.add_child(orbit)


func _show_projectile(from_position: Vector3, to_position: Vector3, target: Enemy) -> void:
	var projectile := TowerProjectile.new()
	get_parent().add_child(projectile)
	projectile.follow = target
	projectile.impact.connect(_on_projectile_impact.bind(target))
	projectile.setup(from_position, to_position, _get_projectile_color())


func _on_projectile_impact(target: Variant) -> void:
	if not is_instance_valid(target):
		return

	var enemy := target as Enemy
	if enemy == null or enemy.is_finished:
		return

	_attack(enemy)


func _get_projectile_color() -> Color:
	var hue_shift := projectile_rng.randf_range(-0.08, 0.08)
	var saturation := projectile_rng.randf_range(0.72, 1.0)
	var value := projectile_rng.randf_range(0.92, 1.18)
	var color := Color.from_hsv(fposmod(beam_color.h + hue_shift, 1.0), saturation, value)
	color.a = 1.0
	return color
