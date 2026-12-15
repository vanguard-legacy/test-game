class_name DefenseGameBalance
extends RefCounted

const TowerDefinition := preload("res://scripts/tower_definition.gd")
const EnemyDefinition := preload("res://scripts/enemy_definition.gd")
const RewardDefinition := preload("res://scripts/reward_definition.gd")
const TowerTerrainBonus := preload("res://scripts/tower_terrain_bonus.gd")
const WaveDefinition := preload("res://scripts/wave_definition.gd")
const TowerModifiers := preload("res://scripts/tower_modifiers.gd")

# Central balance catalogue. Keep numbers here, convert them into
# typed definitions here, and keep gameplay scripts free of dictionary keys.

const SIEGE_WAVE := 8
const ENEMY_GKNIANT := "gkniant"
const BOSS_BREACH := 10
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
const FORECAST := ["Clear skies   ·   Narrow roads slow foes 25%", "Tailwind   ·   Enemies run 20% faster", "Mist   ·   Towers lose 1 m of range", "Snow   ·   Enemies move 18% slower"]
const SEASON_SPEED := [1.0, 1.2, 1.0, .82]
const MIST_RANGE := -1.0
const CHOKE_SPEED := .75
const NOVA_RADIUS := 2.8
const NOVA_DAMAGE := 4.0
const NOVA_SLOW := .28
const NOVA_DURATION := 2.8
const SHATTER_BONUS := 1.6
const PERFECT_GOLD := 14
const PERFECT_SCORE := 100
const BOSS_MIN_SPEED := .68
const ELITE_HEALTH_STEP := .21
const CHAIN_REACH := 2.2
const CHAIN_DAMAGE := .52
const EXECUTE_HEALTH := .35
const EXECUTE_DAMAGE := 2.0
const FREEZE_RADIUS := 1.3
const BLAST_BONUS := .95
const SPLASH_DAMAGE := .55

const STARTING_LIVES: int = 10
const STARTING_GOLD: int = 110
const TOWER_COST: int = 50
const MAX_TOWER_LOADOUT: int = 3
const WAVE_CLEAR_XP: int = 12

const TOWER_BASE_RANGE: float = 5.5
const TOWER_BASE_DAMAGE: float = 1.0
const TOWER_BASE_FIRE_RATE: float = 0.45
const TOWER_MAX_LEVEL: int = 3
const TOWER_UPGRADE_BASE_COST: int = 60
const TOWER_UPGRADE_COST_STEP: int = 45
const TOWER_DAMAGE_STEP: float = 0.6
const TOWER_RANGE_STEP: float = 0.75
const TOWER_FIRE_RATE_STEP: float = 0.05
const TOWER_MIN_FIRE_RATE: float = 0.22
const TOWER_HEIGHT_DAMAGE_PER_METER: float = 0.12
const TOWER_HEIGHT_RANGE_PER_METER: float = 0.55
const TOWER_MIN_HEIGHT_DAMAGE_MULTIPLIER: float = 0.92
const TOWER_MAX_HEIGHT_DAMAGE_MULTIPLIER: float = 1.25
const TOWER_MIN_HEIGHT_RANGE_BONUS: float = -0.35
const TOWER_MAX_HEIGHT_RANGE_BONUS: float = 1.6

const TOWER_GWIZARD: String = "gwizard"
const TOWER_LONGBOW: String = "longbow_keep"
const TOWER_FROST: String = "frost_spire"
const TOWER_MORTAR: String = "rune_mortar"

const TOWER_EFFECT_BOLT: String = "bolt"
const TOWER_EFFECT_FROST: String = "frost"
const TOWER_EFFECT_SPLASH: String = "splash"

const ENEMY_GOBBELIN: String = "gobbelin"
const ENEMY_GNURUK: String = "gnuruk"
const ENEMY_GNOGRE: String = "gnogre"


static func season_for_wave(wave: int) -> int:
	return ((maxi(wave, 1) - 1) >> 1) % SEASONS.size()


static func get_starting_tower_ids() -> Array[String]:
	return [TOWER_GWIZARD]


static func get_default_tower_modifiers() -> TowerModifiers:
	return TowerModifiers.new()


static func get_tower_definition(tower_id: String) -> TowerDefinition:
	match tower_id:
		TOWER_LONGBOW:
			return TowerDefinition.new({
				"id": TOWER_LONGBOW,
				"name": "Longbow Keep",
				"short_name": "Longbow",
				"description": "Long range and quick shots.",
				"cost": 65,
				"damage": 0.85,
				"range": 8.0,
				"fire_rate": 0.32,
				"effect": TOWER_EFFECT_BOLT,
				"beam_color": Color(1.0, 0.82, 0.34),
				"roof_color": Color(0.34, 0.20, 0.10),
				"banner_color": Color(0.78, 0.48, 0.22),
				"crystal_color": Color(1.0, 0.78, 0.28),
			})
		TOWER_FROST:
			return TowerDefinition.new({
				"id": TOWER_FROST,
				"name": "Frost Spire",
				"short_name": "Frost",
				"description": "Chill foes for +60% damage from allies.",
				"cost": 70,
				"damage": 0.65,
				"range": 5.4,
				"fire_rate": 0.68,
				"effect": TOWER_EFFECT_FROST,
				"slow_multiplier": 0.55,
				"slow_duration": 1.2,
				"beam_color": Color(0.55, 0.90, 1.0),
				"roof_color": Color(0.13, 0.32, 0.48),
				"banner_color": Color(0.52, 0.82, 0.96),
				"crystal_color": Color(0.54, 0.92, 1.0),
			})
		TOWER_MORTAR:
			return TowerDefinition.new({
				"id": TOWER_MORTAR,
				"name": "Rune Mortar",
				"short_name": "Mortar",
				"description": "Slow splash blasts for clustered lanes.",
				"cost": 85,
				"damage": 1.8,
				"range": 6.4,
				"fire_rate": 1.15,
				"effect": TOWER_EFFECT_SPLASH,
				"splash_radius": 1.55,
				"beam_color": Color(1.0, 0.42, 0.24),
				"roof_color": Color(0.46, 0.13, 0.08),
				"banner_color": Color(0.90, 0.35, 0.18),
				"crystal_color": Color(1.0, 0.34, 0.18),
			})
		_:
			return TowerDefinition.new({
				"id": TOWER_GWIZARD,
				"name": "G'wizard Tower",
				"short_name": "G'wizard",
				"description": "Reliable single-target magic.",
				"cost": TOWER_COST,
				"damage": TOWER_BASE_DAMAGE,
				"range": TOWER_BASE_RANGE,
				"fire_rate": TOWER_BASE_FIRE_RATE,
				"effect": TOWER_EFFECT_BOLT,
				"beam_color": Color(0.85, 0.95, 1.0),
				"roof_color": Color(0.35, 0.13, 0.45),
				"banner_color": Color(0.88, 0.72, 0.28),
				"crystal_color": Color(0.38, 0.86, 1.0),
			})


static func mastery(tower_id: String) -> String:
	match tower_id:
		TOWER_LONGBOW:
			return "Execute · double damage below 35% health"
		TOWER_FROST:
			return "Blizzard · chill nearby enemies"
		TOWER_MORTAR:
			return "Aftershock · wider blasts"
		_:
			return "Arc · bolts jump to a second enemy"


static func get_tower_cost(tower_id: String) -> int:
	return get_tower_definition(tower_id).cost


static func get_tower_terrain_bonus(terrain_height: float) -> TowerTerrainBonus:
	var damage_multiplier := clampf(
		1.0 + terrain_height * TOWER_HEIGHT_DAMAGE_PER_METER,
		TOWER_MIN_HEIGHT_DAMAGE_MULTIPLIER,
		TOWER_MAX_HEIGHT_DAMAGE_MULTIPLIER
	)
	var range_bonus := clampf(
		terrain_height * TOWER_HEIGHT_RANGE_PER_METER,
		TOWER_MIN_HEIGHT_RANGE_BONUS,
		TOWER_MAX_HEIGHT_RANGE_BONUS
	)
	return TowerTerrainBonus.new(terrain_height, damage_multiplier, range_bonus, _get_height_bonus_label(terrain_height))


static func get_xp_required_for_level(level: int) -> int:
	return 42 + max(0, level - 1) * 51


static func get_reward_choices(owned_tower_ids: Array[String], chosen_reward_ids: Array[String], reward_level: int) -> Array[RewardDefinition]:
	var candidates: Array[RewardDefinition] = []
	if owned_tower_ids.size() < MAX_TOWER_LOADOUT:
		for tower_id in [TOWER_LONGBOW, TOWER_FROST, TOWER_MORTAR]:
			if not owned_tower_ids.has(tower_id):
				candidates.append(_make_unlock_reward(tower_id))

	for reward in _get_upgrade_rewards():
		if not chosen_reward_ids.has(reward.id):
			candidates.append(reward)

	return _pick_reward_choices(candidates, reward_level)


static func get_enemy_definition(enemy_id: String) -> EnemyDefinition:
	match enemy_id:
		ENEMY_GKNIANT:
			return EnemyDefinition.new({
				"id": ENEMY_GKNIANT, "name": "Gkniant", "health": 415.0,
				"speed": 1.3, "gold": 80, "score": 1000, "xp": 40, "scale": 2.2,
				"body_color": Color("923150"), "ear_color": Color("fd9d4b"), "hat_color": Color("ffb21c"),
			})
		ENEMY_GNURUK:
			return EnemyDefinition.new({
				"id": ENEMY_GNURUK,
				"name": "Gnuruk",
				"health": 1.35,
				"health_scale": 0.41,
				"speed": 2.35,
				"speed_scale": 0.07,
				"gold": 2,
				"score": 14,
				"xp": 8,
				"scale": 0.88,
				"body_color": Color(0.28, 0.56, 0.66),
				"ear_color": Color(0.18, 0.38, 0.48),
				"hat_color": Color(0.12, 0.18, 0.23),
			})
		ENEMY_GNOGRE:
			return EnemyDefinition.new({
				"id": ENEMY_GNOGRE,
				"name": "Gnogre",
				"health": 5.2,
				"health_scale": 1.65,
				"speed": 1.05,
				"speed_scale": 0.025,
				"gold": 6,
				"score": 35,
				"xp": 18,
				"scale": 1.45,
				"body_color": Color(0.62, 0.36, 0.24),
				"ear_color": Color(0.42, 0.23, 0.18),
				"hat_color": Color(0.24, 0.16, 0.13),
			})
		_:
			return EnemyDefinition.new({
				"id": ENEMY_GOBBELIN,
				"name": "Gobbelin",
				"health": 2.0,
				"health_scale": 0.57,
				"speed": 1.75,
				"speed_scale": 0.05,
				"gold": 3,
				"score": 10,
				"xp": 6,
				"scale": 1.0,
				"body_color": Color(0.30, 0.72, 0.25),
				"ear_color": Color(0.19, 0.46, 0.18),
				"hat_color": Color("db2828"),
			})


static func get_wave_definition(wave: int) -> WaveDefinition:
	var scripted_waves := _get_scripted_waves()
	if wave <= scripted_waves.size():
		return scripted_waves[wave - 1]

	return _make_scaling_wave(wave)


static func get_tower_upgrade_cost(level: int) -> int:
	if level >= TOWER_MAX_LEVEL:
		return 0

	return TOWER_UPGRADE_BASE_COST + (level - 1) * TOWER_UPGRADE_COST_STEP


static func _get_scripted_waves() -> Array[WaveDefinition]:
	return [
		WaveDefinition.from_values("Wave 1: gobbelins on the road.", _repeat_enemy(ENEMY_GOBBELIN, 12), 0.62),
		WaveDefinition.from_values("Wave 2: a wider gobbelin push.", _repeat_enemy(ENEMY_GOBBELIN, 18), 0.55),
		WaveDefinition.from_values(
			"Wave 3: gnuruks join the sprint.",
			_repeat_pattern([
				ENEMY_GOBBELIN,
				ENEMY_GOBBELIN,
				ENEMY_GNURUK,
				ENEMY_GOBBELIN,
				ENEMY_GOBBELIN,
				ENEMY_GNURUK,
			], 3),
			0.50
		),
		WaveDefinition.from_values(
			"Wave 4: fast feet and shielded heads.",
			_repeat_pattern([
				ENEMY_GOBBELIN,
				ENEMY_GNURUK,
				ENEMY_GOBBELIN,
				ENEMY_GNURUK,
				ENEMY_GOBBELIN,
				ENEMY_GOBBELIN,
				ENEMY_GNURUK,
				ENEMY_GOBBELIN,
			], 3),
			0.46
		),
		WaveDefinition.from_values(
			"Wave 5: the first gnogre lumbers in.",
			_repeat_pattern([
				ENEMY_GOBBELIN,
				ENEMY_GNURUK,
				ENEMY_GOBBELIN,
				ENEMY_GNOGRE,
				ENEMY_GOBBELIN,
				ENEMY_GOBBELIN,
				ENEMY_GNURUK,
				ENEMY_GOBBELIN,
				ENEMY_GNOGRE,
			], 3),
			0.42
		),
	]


static func _make_scaling_wave(wave: int) -> WaveDefinition:
	var enemy_ids: Array[String] = []
	var count := 12 + wave * 3
	for index in range(count):
		if index % 6 == 5:
			enemy_ids.append(ENEMY_GNOGRE)
		elif index % 3 == 2:
			enemy_ids.append(ENEMY_GNURUK)
		else:
			enemy_ids.append(ENEMY_GOBBELIN)

	if wave == SIEGE_WAVE:
		enemy_ids.insert(8, ENEMY_GKNIANT)
		return WaveDefinition.from_values("The Gkniant marches! One breach will fell the keep.", enemy_ids, 0.4)

	return WaveDefinition.from_values(
		"Wave %d: mixed raiders." % wave,
		enemy_ids,
		maxf(0.26, 0.46 - float(wave - 5) * 0.025)
	)


static func _repeat_enemy(enemy_id: String, count: int) -> Array[String]:
	var enemy_ids: Array[String] = []
	for _index in range(count):
		enemy_ids.append(enemy_id)

	return enemy_ids


static func _repeat_pattern(pattern: Array[String], times: int) -> Array[String]:
	var enemy_ids: Array[String] = []
	for _repeat_index in range(times):
		enemy_ids.append_array(pattern)

	return enemy_ids


static func _get_upgrade_rewards() -> Array[RewardDefinition]:
	return [
		RewardDefinition.new({
			"id": "sharper_runes",
			"type": RewardDefinition.TYPE_MODIFIER,
			"title": "Sharper Runes",
			"description": "+20% tower damage.",
			"damage_multiplier": 0.20,
		}),
		RewardDefinition.new({
			"id": "focus_lenses",
			"type": RewardDefinition.TYPE_MODIFIER,
			"title": "Focus Lenses",
			"description": "+0.8 tower range.",
			"range_bonus": 0.8,
		}),
		RewardDefinition.new({
			"id": "quick_chanting",
			"type": RewardDefinition.TYPE_MODIFIER,
			"title": "Quick Chanting",
			"description": "Towers fire 12% faster.",
			"fire_rate_multiplier": 0.88,
		}),
		RewardDefinition.new({
			"id": "battle_scribes",
			"type": RewardDefinition.TYPE_MODIFIER,
			"title": "Battle Scribes",
			"description": "+15% damage and +0.4 range.",
			"damage_multiplier": 0.15,
			"range_bonus": 0.4,
		}),
		RewardDefinition.new({
			"id": "haste_runes",
			"type": RewardDefinition.TYPE_MODIFIER,
			"title": "Haste Runes",
			"description": "Towers fire 10% faster.",
			"fire_rate_multiplier": 0.90,
		}),
	]


static func _make_unlock_reward(tower_id: String) -> RewardDefinition:
	var tower_definition := get_tower_definition(tower_id)
	return RewardDefinition.new({
		"id": "unlock_%s" % tower_id,
		"type": RewardDefinition.TYPE_UNLOCK_TOWER,
		"title": "Unlock %s" % tower_definition.short_name,
		"description": tower_definition.description,
		"tower_id": tower_id,
	})


static func _get_height_bonus_label(terrain_height: float) -> String:
	if terrain_height >= 0.9:
		return "High ground advantage"

	if terrain_height <= -0.25:
		return "Low ground penalty"

	return "Level ground"


static func _pick_reward_choices(candidates: Array[RewardDefinition], reward_level: int) -> Array[RewardDefinition]:
	var choices: Array[RewardDefinition] = []
	if not candidates.is_empty():
		var start_index := reward_level % candidates.size()
		for offset in range(candidates.size()):
			choices.append(candidates[(start_index + offset) % candidates.size()])
			if choices.size() >= 3:
				break

	return choices
