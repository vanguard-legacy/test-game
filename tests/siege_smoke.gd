extends SceneTree

# A complete fixed-seed run with the same budget, placement checks, physics
# ticks and drafts as a player. Each site is used only when affordable.
const Balance := preload("res://scripts/game_balance.gd")
const MAIN := preload("res://scenes/main.tscn")
const SITES: Array[Vector2] = [
	Vector2(-6, -3), Vector2(1.11, -.63), Vector2(-3, 1.4), Vector2(5.96, .04),
	Vector2(-2.5, -4), Vector2(2.37, 1.09), Vector2(8, 3)
]
var game: Node
var casts := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = MAIN.instantiate()
	root.add_child(game)
	await game._on_new_game_requested("20260522")
	var original_path: Array[Vector3] = game.level_map.get_enemy_path().duplicate()
	assert(original_path.size() > 2 and game.level_map.choke_points.has(1))
	game._on_game_speed_requested(8.0)
	for wave in range(1, Balance.SIEGE_WAVE + 1):
		_prepare_defense()
		assert(game.run_state.season() == Balance.season_for_wave(wave))
		assert(game.towers[0].weather_range == (Balance.MIST_RANGE if wave in [5, 6] else 0.0))
		game._on_start_wave_requested()
		assert(game.run_state.nova_ready)
		var furthest := 0
		while game.run_state.wave_active:
			if not game.active_reward_choices.is_empty():
				game._on_reward_choice_selected(1 if game.run_state.reward_level == 0 else 0)
			for enemy in game.enemies:
				furthest = maxi(furthest, enemy.target_index)
			if game.run_state.nova_ready and game.enemies.size() >= 8:
				game._toggle_nova()
				game._cast_nova(Vector3(80, 0, 80))
				assert(game.run_state.nova_ready)
				game._cast_nova(game.enemies[3].global_position)
				assert(not game.run_state.nova_ready and not game.aiming_nova)
				casts += 1
			await physics_frame
		print("SIEGE_WAVE ", wave, " lives=", game.run_state.lives, " furthest=", furthest, "/", original_path.size())
		assert(not game.run_state.game_over)
	assert(casts > 0 and game.run_state.siege_won and paused)
	game._on_resume_requested()
	assert(not paused and game.run_state.forecast_wave() == 9 and game.run_state.season() == 0)
	game._on_start_wave_requested()
	assert(game.run_state.wave == 9)
	game._open_pause_menu()
	await game._on_restart_requested()
	assert(not paused and game.run_state.gold == Balance.STARTING_GOLD and game.towers.is_empty())
	assert(game.level_map.get_enemy_path() == original_path and not game.run_state.nova_ready)
	game._spawn_enemy(Balance.ENEMY_GKNIANT)
	game.enemies[0]._physics_process(100.0)
	assert(game.run_state.game_over and game.run_state.lives == 0 and paused)
	print("SIEGE_SMOKE_OK")
	quit()


func _prepare_defense() -> void:
	while game.towers.size() < SITES.size():
		var index: int = game.towers.size()
		var id := Balance.TOWER_FROST if index == 2 else Balance.TOWER_GWIZARD
		if id not in game.run_state.owned_tower_ids or game.run_state.gold < Balance.get_tower_cost(id):
			break
		var site := SITES[index]
		assert(game.level_map._get_blocked_reason(site, game._get_tower_positions()).is_empty())
		game._on_build_tower_requested(id)
		game._on_tower_placement_confirmed(game.level_map._world_from_ground(site, game.level_map.TOWER_ORIGIN_OFFSET))
	for tower in game.towers:
		if tower.can_upgrade() and game.run_state.gold >= tower.get_upgrade_cost():
			game._select_tower(tower)
			game._on_upgrade_tower_requested()
