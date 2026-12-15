extends CanvasLayer
class_name DefenseHud

const GameBalance := preload("res://scripts/game_balance.gd")
const HudViewModel := preload("res://scripts/hud_view_model.gd")
const RewardDefinition := preload("res://scripts/reward_definition.gd")
const TowerDefinition := preload("res://scripts/tower_definition.gd")
const TooltipData := preload("res://scripts/tooltip_data.gd")
const Tower := preload("res://scripts/tower.gd")
const UiTheme := preload("res://scripts/ui_theme.gd")
const TOOLTIP_OFFSET: Vector2 = Vector2(18.0, 18.0)

# Presentation-only HUD. Gameplay state arrives as typed view models and
# definitions; this script formats controls, emits user intent, and owns tooltip
# placement without changing run state directly.

signal sound_toggled(muted: bool)
signal nova_requested
signal priority_requested
signal build_tower_requested(tower_id: String)
signal cancel_build_requested
signal start_wave_requested
signal upgrade_tower_requested
signal sell_tower_requested
signal reward_choice_selected(choice_index: int)
signal menu_requested
signal resume_requested
signal new_game_requested(seed_text: String)
signal restart_requested
signal quit_requested
signal game_speed_requested(speed: float)
signal auto_start_toggled(is_enabled: bool)

@onready var sound_button: Button = $Root/MenuOverlay/MenuPanel/Margin/Stack/Sound
@onready var forecast: Label = $Root/Layout/Forecast
@onready var record_label: Label = $Root/MenuOverlay/MenuPanel/Margin/Stack/Record
@onready var nova_button: Button = $Root/Layout/BottomRow/Orders/Nova
@onready var priority_button: Button = $Root/Layout/BottomRow/UpgradePanel/Margin/Stack/Actions/Priority
@onready var top_bar: PanelContainer = $Root/Layout/TopBar
@onready var build_panel: PanelContainer = $Root/Layout/BottomRow/BuildPanel
@onready var upgrade_panel: PanelContainer = $Root/Layout/BottomRow/UpgradePanel
@onready var message_panel: PanelContainer = $Root/Layout/BottomRow/MessagePanel
@onready var title_label: Label = $Root/Layout/TopBar/Margin/StatsRow/Title
@onready var wave_value: Label = $Root/Layout/TopBar/Margin/StatsRow/WaveStat/Value
@onready var lives_value: Label = $Root/Layout/TopBar/Margin/StatsRow/LivesStat/Value
@onready var gold_value: Label = $Root/Layout/TopBar/Margin/StatsRow/GoldStat/Value
@onready var xp_value: Label = $Root/Layout/TopBar/Margin/StatsRow/XPStat/Value
@onready var score_value: Label = $Root/Layout/TopBar/Margin/StatsRow/ScoreStat/Value
@onready var towers_value: Label = $Root/Layout/TopBar/Margin/StatsRow/TowersStat/Value
@onready var incoming_value: Label = $Root/Layout/TopBar/Margin/StatsRow/IncomingStat/Value
@onready var speed_1x_button: Button = $Root/Layout/TopBar/Margin/StatsRow/SpeedControls/Speed1xButton
@onready var speed_2x_button: Button = $Root/Layout/TopBar/Margin/StatsRow/SpeedControls/Speed2xButton
@onready var speed_4x_button: Button = $Root/Layout/TopBar/Margin/StatsRow/SpeedControls/Speed4xButton
@onready var speed_8x_button: Button = $Root/Layout/TopBar/Margin/StatsRow/SpeedControls/Speed8xButton
@onready var speed_16x_button: Button = $Root/Layout/TopBar/Margin/StatsRow/SpeedControls/Speed16xButton
@onready var speed_32x_button: Button = $Root/Layout/TopBar/Margin/StatsRow/SpeedControls/Speed32xButton
@onready var auto_start_button: Button = $Root/Layout/TopBar/Margin/StatsRow/AutoStartButton
@onready var menu_button: Button = $Root/Layout/TopBar/Margin/StatsRow/MenuButton
@onready var build_title: Label = $Root/Layout/BottomRow/BuildPanel/Margin/Stack/BuildTitle
@onready var upgrade_title: Label = $Root/Layout/BottomRow/UpgradePanel/Margin/Stack/UpgradeTitle
@onready var selected_tower_label: Label = $Root/Layout/BottomRow/UpgradePanel/Margin/Stack/SelectedTowerLabel
@onready var tower_stats_label: Label = $Root/Layout/BottomRow/UpgradePanel/Margin/Stack/TowerStatsLabel
@onready var message_title: Label = $Root/Layout/BottomRow/MessagePanel/Margin/Stack/MessageTitle
@onready var message_scroll: ScrollContainer = $Root/Layout/BottomRow/MessagePanel/Margin/Stack/MessageScroll
@onready var message_label: Label = $Root/Layout/BottomRow/MessagePanel/Margin/Stack/MessageScroll/MessageLabel
@onready var build_tower_button: Button = $Root/Layout/BottomRow/BuildPanel/Margin/Stack/Slots/BuildTowerButton
@onready var build_tower_button_2: Button = $Root/Layout/BottomRow/BuildPanel/Margin/Stack/Slots/BuildTowerButton2
@onready var build_tower_button_3: Button = $Root/Layout/BottomRow/BuildPanel/Margin/Stack/Slots/BuildTowerButton3
@onready var cancel_build_button: Button = $Root/Layout/BottomRow/Orders/CancelBuildButton
@onready var start_wave_button: Button = $Root/Layout/BottomRow/Orders/StartWaveButton
@onready var upgrade_tower_button: Button = $Root/Layout/BottomRow/UpgradePanel/Margin/Stack/Actions/UpgradeTowerButton
@onready var sell_tower_button: Button = $Root/Layout/BottomRow/UpgradePanel/Margin/Stack/Actions/SellTowerButton
@onready var menu_overlay: Control = $Root/MenuOverlay
@onready var menu_panel: PanelContainer = $Root/MenuOverlay/MenuPanel
@onready var menu_title: Label = $Root/MenuOverlay/MenuPanel/Margin/Stack/MenuTitle
@onready var resume_button: Button = $Root/MenuOverlay/MenuPanel/Margin/Stack/ResumeButton
@onready var new_game_button: Button = $Root/MenuOverlay/MenuPanel/Margin/Stack/NewGameButton
@onready var restart_button: Button = $Root/MenuOverlay/MenuPanel/Margin/Stack/RestartButton
@onready var quit_button: Button = $Root/MenuOverlay/MenuPanel/Margin/Stack/QuitButton
@onready var reward_overlay: Control = $Root/RewardOverlay
@onready var reward_panel: PanelContainer = $Root/RewardOverlay/RewardPanel
@onready var reward_title: Label = $Root/RewardOverlay/RewardPanel/Margin/Stack/RewardTitle
@onready var reward_choice_1_button: Button = $Root/RewardOverlay/RewardPanel/Margin/Stack/RewardChoices/RewardChoice1Button
@onready var reward_choice_2_button: Button = $Root/RewardOverlay/RewardPanel/Margin/Stack/RewardChoices/RewardChoice2Button
@onready var reward_choice_3_button: Button = $Root/RewardOverlay/RewardPanel/Margin/Stack/RewardChoices/RewardChoice3Button
@onready var tower_tooltip: PanelContainer = $Root/TowerTooltip
@onready var tower_tooltip_title: Label = $Root/TowerTooltip/Margin/Stack/TooltipTitle
@onready var tower_tooltip_body: Label = $Root/TowerTooltip/Margin/Stack/TooltipBody

var last_loadout: Array[String] = []
var slot_costs: Array[int] = []
var tower_slot_buttons: Array[Button] = []
var tower_slot_ids: Array[String] = []
var tower_slot_tooltips: Array[TooltipData] = []
var reward_choice_buttons: Array[Button] = []
var speed_buttons: Array[Button] = []
var tower_tooltip_source: String = ""
var command_log: Array[String] = []
var seed_input: LineEdit
var current_seed_label: Label
var loading_label: Label
var loading_progress: ProgressBar


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_menu_seed_controls()
	_cache_button_groups()
	_apply_styles()
	_connect_button_signals()
	sound_button.toggled.connect(_on_sound_toggled)
	nova_button.pressed.connect(nova_requested.emit)
	priority_button.pressed.connect(priority_requested.emit)
	nova_button.tooltip_text = "Once per wave, click a group for 4 damage and a deep chill.\nNon-frost towers deal 60% more direct damage to chilled enemies."
	priority_button.tooltip_text = "Cycle target priority [T]"
	start_wave_button.tooltip_text = "Start the next wave [Space]"
	upgrade_tower_button.tooltip_text = "Upgrade the selected tower [U]"
	build_title.text = "BUILD    /    1   2   3"
	message_title.text = "FIELD LOG"
	upgrade_title.hide()
	menu_overlay.z_index = 30
	for item in tower_tooltip.find_children("*", "Control"):
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selected_tower_label.custom_minimum_size.y = 22
	set_build_mode(false)
	update_selected_tower(null, 0)


func _build_menu_seed_controls() -> void:
	var stack := menu_title.get_parent()
	current_seed_label = Label.new()
	current_seed_label.name = "CurrentSeedLabel"
	current_seed_label.text = "Current seed: none"
	current_seed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(current_seed_label)
	stack.move_child(current_seed_label, menu_title.get_index() + 1)

	seed_input = LineEdit.new()
	seed_input.name = "SeedInput"
	seed_input.placeholder_text = "Map seed   ·   optional"
	seed_input.custom_minimum_size = Vector2(0.0, 42.0)
	stack.add_child(seed_input)
	stack.move_child(seed_input, current_seed_label.get_index() + 1)

	loading_label = Label.new()
	loading_label.name = "LoadingLabel"
	loading_label.text = "Terrain ready."
	loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(loading_label)
	stack.move_child(loading_label, seed_input.get_index() + 1)

	loading_progress = ProgressBar.new()
	loading_progress.name = "LoadingProgress"
	loading_progress.min_value = 0.0
	loading_progress.max_value = 100.0
	loading_progress.value = 0.0
	loading_progress.custom_minimum_size = Vector2(0.0, 18.0)
	stack.add_child(loading_progress)
	stack.move_child(loading_progress, loading_label.get_index() + 1)


func _cache_button_groups() -> void:
	tower_slot_buttons = [build_tower_button, build_tower_button_2, build_tower_button_3]
	reward_choice_buttons = [reward_choice_1_button, reward_choice_2_button, reward_choice_3_button]
	speed_buttons = [speed_1x_button, speed_2x_button, speed_4x_button, speed_8x_button, speed_16x_button, speed_32x_button]


func _connect_button_signals() -> void:
	for index in range(tower_slot_buttons.size()):
		tower_slot_buttons[index].pressed.connect(_on_tower_slot_button_pressed.bind(index))
		tower_slot_buttons[index].mouse_entered.connect(_on_tower_slot_mouse_entered.bind(index))
		tower_slot_buttons[index].mouse_exited.connect(_on_tower_slot_mouse_exited)

	for index in range(reward_choice_buttons.size()):
		reward_choice_buttons[index].pressed.connect(_on_reward_choice_button_pressed.bind(index))

	speed_1x_button.pressed.connect(_on_speed_button_pressed.bind(1.0))
	speed_2x_button.pressed.connect(_on_speed_button_pressed.bind(2.0))
	speed_4x_button.pressed.connect(_on_speed_button_pressed.bind(4.0))
	speed_8x_button.pressed.connect(_on_speed_button_pressed.bind(8.0))
	speed_16x_button.pressed.connect(_on_speed_button_pressed.bind(16.0))
	speed_32x_button.pressed.connect(_on_speed_button_pressed.bind(32.0))
	auto_start_button.pressed.connect(_on_auto_start_button_pressed)
	cancel_build_button.pressed.connect(_on_cancel_build_button_pressed)
	start_wave_button.pressed.connect(_on_start_wave_button_pressed)
	upgrade_tower_button.pressed.connect(_on_upgrade_tower_button_pressed)
	sell_tower_button.pressed.connect(_on_sell_tower_button_pressed)
	menu_button.pressed.connect(_on_menu_button_pressed)
	resume_button.pressed.connect(_on_resume_button_pressed)
	new_game_button.pressed.connect(_on_new_game_button_pressed)
	restart_button.pressed.connect(_on_restart_button_pressed)
	quit_button.pressed.connect(_on_quit_button_pressed)
	seed_input.text_submitted.connect(_on_seed_text_submitted)


func _unhandled_key_input(event: InputEvent) -> void:
	if not menu_overlay.visible or seed_input.has_focus():
		return
	if event.is_action_pressed("ui_cancel") and resume_button.visible:
		resume_requested.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept") and menu_title.text == "Defeat":
		restart_requested.emit()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if menu_overlay.visible:
		menu_panel.position.y = (menu_overlay.size.y - menu_panel.size.y)*.5
	if tower_tooltip.visible:
		_position_tower_tooltip()


func update_from_view_model(view_model: HudViewModel) -> void:
	_update_stats(view_model)
	_update_build_options(view_model)
	_update_speed_controls(view_model.game_speed)
	auto_start_button.button_pressed = view_model.auto_start_next_wave
	auto_start_button.modulate.a = 1.0 if view_model.auto_start_next_wave else 0.74
	start_wave_button.disabled = not view_model.can_start_wave
	start_wave_button.text = "Wave %d\n%d remaining" % [view_model.wave,view_model.incoming] if view_model.wave_active else "Start wave %d\n[Space]" % view_model.wave
	nova_button.disabled = not view_model.nova_ready
	nova_button.text = "Cancel aim\n[F]" if view_model.aiming_nova else "Frost Nova\n%s" % ("Spent" if view_model.wave_active and not view_model.nova_ready else "[F]")
	title_label.text = "✦  " + GameBalance.SEASONS[view_model.season]
	forecast.text = "Gkniant   ·   Stop the crowned giant or lose the keep" if view_model.wave == GameBalance.SIEGE_WAVE else GameBalance.FORECAST[view_model.season]


func set_message(message: String) -> void:
	if message.is_empty():
		return

	command_log.append(message)
	if command_log.size() > 120:
		command_log.pop_front()
	message_label.text = "\n".join(command_log)
	_scroll_command_log_to_bottom.call_deferred()


func clear_message_log() -> void:
	command_log.clear()
	message_label.text = ""
	message_scroll.scroll_vertical = 0


func set_build_mode(is_building: bool) -> void:
	cancel_build_button.visible = is_building
	nova_button.visible = not is_building
	cancel_build_button.disabled = not is_building
	cancel_build_button.mouse_filter = Control.MOUSE_FILTER_STOP if is_building else Control.MOUSE_FILTER_IGNORE
	if is_building:
		for button in tower_slot_buttons:
			button.disabled = true


func _update_stats(view_model: HudViewModel) -> void:
	wave_value.text = "%d / %d" % [view_model.wave, GameBalance.SIEGE_WAVE] if view_model.wave <= GameBalance.SIEGE_WAVE else str(view_model.wave)
	lives_value.text = str(view_model.lives)
	gold_value.text = str(view_model.gold)
	xp_value.text = "Max" if view_model.xp < 0 else "%d/%d" % [view_model.xp, view_model.xp_to_next]
	score_value.text = str(view_model.score)
	towers_value.text = str(view_model.tower_count)
	incoming_value.text = str(view_model.incoming)


func _update_build_options(view_model: HudViewModel) -> void:
	if last_loadout != view_model.owned_tower_ids:
		_set_loadout(view_model.owned_tower_ids)
	for i in range(last_loadout.size()):
		var button := tower_slot_buttons[i]
		button.disabled = view_model.is_building or not view_model.can_build or view_model.gold < slot_costs[i]
		button.modulate.a = 1.0 if last_loadout[i] == view_model.active_tower_id else .88


func _set_loadout(ids: Array[String]) -> void:
	last_loadout = ids.duplicate()
	slot_costs.clear()
	tower_slot_ids.clear()
	tower_slot_tooltips.clear()
	for slot_index in range(tower_slot_buttons.size()):
		var button := tower_slot_buttons[slot_index]
		if slot_index >= ids.size():
			tower_slot_ids.append("")
			tower_slot_tooltips.append(TooltipData.new("Locked Tower Slot", "Choose tower unlock rewards to add more build options."))
			button.text = "Locked\nDraft at XP"
			button.icon = null
			button.tooltip_text = ""
			button.disabled = true
			continue

		var tower_id := ids[slot_index]
		var tower_definition := GameBalance.get_tower_definition(tower_id)
		tower_slot_ids.append(tower_id)
		tower_slot_tooltips.append(_get_build_slot_tooltip(tower_definition))
		button.text = "%s\n%d gold" % [tower_definition.short_name, tower_definition.cost]
		button.icon = preload("res://assets/ui/icons/tower.svg")
		button.add_theme_color_override("icon_normal_color", tower_definition.crystal_color.lightened(.35))
		button.tooltip_text = ""
		slot_costs.append(tower_definition.cost)


func _update_speed_controls(game_speed: float) -> void:
	for button in speed_buttons:
		var button_speed := float(button.get_meta("speed", 1.0))
		button.button_pressed = is_equal_approx(button_speed, game_speed)
		button.modulate.a = 1.0 if button.button_pressed else 0.72


func update_selected_tower(tower: Tower, gold: int) -> void:
	upgrade_panel.visible = is_instance_valid(tower)
	message_panel.visible = not upgrade_panel.visible
	if not upgrade_panel.visible:
		return
	selected_tower_label.text = tower.get_display_name() + "    ·    " + tower.terrain_bonus.label
	tower_stats_label.text = "%.1f damage    /    %.1f m range    /    %.2f s interval" % [tower.damage,tower.attack_range,tower.fire_rate]
	upgrade_tower_button.text = "Upgrade %d" % tower.get_upgrade_cost() if tower.can_upgrade() else "Max level"
	upgrade_tower_button.disabled = not tower.can_upgrade() or gold < tower.get_upgrade_cost()
	sell_tower_button.text = "Sell %d" % tower.get_sell_value()
	upgrade_tower_button.tooltip_text = "Level 3   ·   " + GameBalance.mastery(tower.tower_id)
	priority_button.text = "Aim   " + Tower.PRIORITIES[tower.target_mode]


func show_main_menu(title: String, can_resume: bool, can_restart: bool = false) -> void:
	menu_title.text = "Raising the keep" if title == "Generating Map" else title
	menu_title.add_theme_font_size_override("font_size", 36 if title == "Generating Map" else 58)
	$Root/Layout.hide()
	menu_overlay.visible = true
	resume_button.visible = can_resume
	resume_button.text = "Continue endless" if title == "Victory" else "Resume"
	restart_button.visible = can_restart
	current_seed_label.visible = can_restart
	record_label.visible = title != "Generating Map"
	seed_input.release_focus()
	seed_input.visible = record_label.visible
	new_game_button.visible = record_label.visible
	quit_button.visible = record_label.visible
	sound_button.visible = record_label.visible
	menu_panel.reset_size()
	resume_button.disabled = not can_resume
	restart_button.disabled = not can_restart


func show_record(best: int, score: int = -1) -> void:
	record_label.text = "Hold the keep for eight waves.\nDefeat the Gkniant before winter ends."
	if score >= 0:
		record_label.text = "Score   %d    ·    Best   %d" % [score, best]
	elif best > 0:
		record_label.text += "\nBest score    %d" % best


func set_current_seed(seed: int) -> void:
	current_seed_label.text = "Current seed: %s" % ("none" if seed == 0 else str(seed))


func set_seed_input(seed_text: String) -> void:
	seed_input.text = seed_text


func show_loading_progress(progress: float, message: String) -> void:
	loading_label.visible = progress < 1.0
	loading_progress.visible = progress < 1.0
	loading_label.text = message
	loading_progress.value = clampf(progress, 0.0, 1.0) * 100.0
	new_game_button.disabled = progress < 1.0
	restart_button.disabled = progress < 1.0 or current_seed_label.text.ends_with("none")


func hide_menu() -> void:
	$Root/Layout.show()
	menu_overlay.visible = false


func show_reward_choices(choices: Array[RewardDefinition]) -> void:
	reward_overlay.visible = true
	reward_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward_title.text = "✦    Choose a reward    ✦"
	for index in range(reward_choice_buttons.size()):
		var button := reward_choice_buttons[index]
		button.visible = index < choices.size()
		if index >= choices.size():
			button.text = "No Reward"
			button.disabled = true
			continue

		var reward := choices[index]
		button.text = "%s\n%s" % [reward.title, reward.description]
		button.disabled = false


func hide_reward_choices() -> void:
	reward_overlay.visible = false


func show_tower_tooltip(title: String, body: String, source: String = "world") -> void:
	tower_tooltip_source = source
	tower_tooltip_title.text = title
	tower_tooltip_body.text = body
	tower_tooltip.visible = true
	tower_tooltip.reset_size()
	_position_tower_tooltip()


func hide_tower_tooltip() -> void:
	tower_tooltip.visible = false
	tower_tooltip_source = ""


func hide_world_tower_tooltip() -> void:
	if tower_tooltip_source == "world" or tower_tooltip_source == "placement" or tower_tooltip_source == "spawn":
		hide_tower_tooltip()


func _on_tower_slot_button_pressed(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= tower_slot_ids.size():
		return

	var tower_id := tower_slot_ids[slot_index]
	if tower_id.is_empty():
		return

	build_tower_requested.emit(tower_id)


func _on_tower_slot_mouse_entered(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= tower_slot_tooltips.size():
		return

	var tooltip := tower_slot_tooltips[slot_index]
	show_tower_tooltip(tooltip.title, tooltip.body, "ui")


func _on_tower_slot_mouse_exited() -> void:
	if tower_tooltip_source == "ui":
		hide_tower_tooltip()


func _on_cancel_build_button_pressed() -> void:
	cancel_build_requested.emit()


func _on_start_wave_button_pressed() -> void:
	start_wave_requested.emit()


func _on_upgrade_tower_button_pressed() -> void:
	upgrade_tower_requested.emit()


func _on_sell_tower_button_pressed() -> void:
	sell_tower_requested.emit()


func _on_reward_choice_button_pressed(choice_index: int) -> void:
	reward_choice_selected.emit(choice_index)


func _on_speed_button_pressed(speed: float) -> void:
	game_speed_requested.emit(speed)


func _on_sound_toggled(muted: bool) -> void:
	sound_button.text = "Sound   ·   Off" if muted else "Sound   ·   On"
	sound_toggled.emit(muted)


func _on_auto_start_button_pressed() -> void:
	auto_start_toggled.emit(auto_start_button.button_pressed)


func _on_menu_button_pressed() -> void:
	menu_requested.emit()


func _on_resume_button_pressed() -> void:
	resume_requested.emit()


func _on_new_game_button_pressed() -> void:
	new_game_requested.emit(seed_input.text.strip_edges())


func _on_restart_button_pressed() -> void:
	restart_requested.emit()


func _on_seed_text_submitted(_submitted_text: String) -> void:
	_on_new_game_button_pressed()


func _on_quit_button_pressed() -> void:
	quit_requested.emit()


func _apply_styles() -> void:
	for panel in [top_bar, build_panel, upgrade_panel, message_panel, menu_panel, reward_panel, tower_tooltip]:
		panel.add_theme_stylebox_override("panel", UiTheme.panel_style())

	for button in [sound_button, nova_button, priority_button, cancel_build_button, start_wave_button, upgrade_tower_button, sell_tower_button, menu_button, auto_start_button, resume_button, new_game_button, restart_button, quit_button]:
		_style_button(button)

	for button in tower_slot_buttons:
		_style_button(button)

	for button in reward_choice_buttons:
		_style_button(button)

	for index in range(speed_buttons.size()):
		var button := speed_buttons[index]
		button.toggle_mode = true
		button.set_meta("speed", [1.0, 2.0, 4.0, 8.0, 16.0, 32.0][index])
		_style_button(button)

	auto_start_button.toggle_mode = true

	title_label.add_theme_color_override("font_color", UiTheme.TEXT_COLOR)
	title_label.add_theme_font_size_override("font_size", 20)
	build_title.add_theme_color_override("font_color", UiTheme.TEXT_COLOR)
	build_title.add_theme_font_size_override("font_size", 18)
	upgrade_title.add_theme_color_override("font_color", UiTheme.TEXT_COLOR)
	upgrade_title.add_theme_font_size_override("font_size", 18)
	selected_tower_label.add_theme_color_override("font_color", UiTheme.TEXT_COLOR)
	tower_stats_label.add_theme_color_override("font_color", UiTheme.MUTED_TEXT_COLOR)
	message_title.add_theme_color_override("font_color", UiTheme.TEXT_COLOR)
	message_title.add_theme_font_size_override("font_size", 18)
	message_label.add_theme_color_override("font_color", UiTheme.TEXT_COLOR)
	message_label.add_theme_font_size_override("font_size", 15)
	menu_title.add_theme_color_override("font_color", UiTheme.TEXT_COLOR)
	menu_title.add_theme_font_size_override("font_size", 58)
	menu_title.add_theme_font_override("font", UiTheme.display_font())
	menu_title.add_theme_color_override("font_shadow_color",Color("061622"))
	menu_title.add_theme_constant_override("shadow_offset_y", 5)
	title_label.add_theme_font_override("font",UiTheme.display_font())
	title_label.add_theme_color_override("font_color", UiTheme.VALUE_TEXT_COLOR)
	menu_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	seed_input.add_theme_stylebox_override("normal",UiTheme.button_style(Color("0a1b28cf")))
	seed_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for heading in [message_title,build_title]:
		heading.add_theme_font_size_override("font_size",13)
		heading.add_theme_color_override("font_color",UiTheme.VALUE_TEXT_COLOR)
	for button in [new_game_button,resume_button,start_wave_button]:
		button.add_theme_stylebox_override("normal",UiTheme.button_style(Color("efae46")))
		button.add_theme_stylebox_override("hover",UiTheme.button_style(Color("ffd175")))
		button.add_theme_color_override("font_color",Color("251f24"))
		button.add_theme_color_override("font_hover_color",Color("251f24"))
		button.add_theme_font_size_override("font_size",17)
		button.add_theme_font_override("font",UiTheme.display_font())
	nova_button.add_theme_stylebox_override("normal",UiTheme.button_style(Color("12668a")))
	for button in [start_wave_button,upgrade_tower_button,sell_tower_button,cancel_build_button]:
		button.icon = null
	for button in reward_choice_buttons:
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_theme_font_size_override("font_size",14)
	current_seed_label.add_theme_color_override("font_color", UiTheme.MUTED_TEXT_COLOR)
	loading_label.add_theme_color_override("font_color", UiTheme.MUTED_TEXT_COLOR)
	seed_input.add_theme_color_override("font_color", UiTheme.TEXT_COLOR)
	seed_input.add_theme_color_override("font_placeholder_color", UiTheme.MUTED_TEXT_COLOR)
	reward_title.add_theme_color_override("font_color", UiTheme.TEXT_COLOR)
	reward_title.add_theme_font_size_override("font_size", 17)
	tower_tooltip_title.add_theme_color_override("font_color", UiTheme.VALUE_TEXT_COLOR)
	tower_tooltip_title.add_theme_font_size_override("font_size", 17)
	tower_tooltip_body.add_theme_color_override("font_color", UiTheme.TEXT_COLOR)
	tower_tooltip_body.add_theme_font_size_override("font_size", 14)
	_style_stat_labels()


func _style_stat_labels() -> void:
	var stat_nodes: Array[Node] = [
		wave_value.get_parent(),
		lives_value.get_parent(),
		gold_value.get_parent(),
		xp_value.get_parent(),
		score_value.get_parent(),
		towers_value.get_parent(),
		incoming_value.get_parent(),
	]

	for stat_node in stat_nodes:
		for child in stat_node.get_children():
			var label := child as Label
			if label == null:
				continue

			if label.name == "Value":
				label.add_theme_color_override("font_color", UiTheme.VALUE_TEXT_COLOR)
				label.add_theme_font_size_override("font_size", 20)
			else:
				label.add_theme_color_override("font_color", UiTheme.MUTED_TEXT_COLOR)
				label.add_theme_font_size_override("font_size", 12)


func _style_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", UiTheme.button_style(UiTheme.BUTTON_COLOR))
	button.add_theme_stylebox_override("hover", UiTheme.button_style(UiTheme.BUTTON_HOVER_COLOR))
	button.add_theme_stylebox_override("pressed", UiTheme.button_style(Color("8e6030")))
	button.add_theme_stylebox_override("disabled", UiTheme.button_style(UiTheme.BUTTON_DISABLED_COLOR))
	button.add_theme_color_override("font_color", UiTheme.TEXT_COLOR)
	button.add_theme_color_override("font_disabled_color", UiTheme.MUTED_TEXT_COLOR)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_constant_override("icon_max_width", 30)
	button.add_theme_font_size_override("font_size",14)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _get_build_slot_tooltip(tower_definition: TowerDefinition) -> TooltipData:
	return TooltipData.new(tower_definition.display_name, tower_definition.get_build_tooltip_body())


func _position_tower_tooltip() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var tooltip_size := tower_tooltip.size
	if tooltip_size == Vector2.ZERO:
		tooltip_size = tower_tooltip.custom_minimum_size

	var target_position := get_viewport().get_mouse_position() + TOOLTIP_OFFSET
	target_position.x = minf(target_position.x, viewport_size.x - tooltip_size.x - 12.0)
	target_position.y = minf(target_position.y, viewport_size.y - tooltip_size.y - 12.0)
	tower_tooltip.position = target_position.max(Vector2(12.0, 12.0))


func _scroll_command_log_to_bottom() -> void:
	var vertical_bar := message_scroll.get_v_scroll_bar()
	if vertical_bar == null:
		return

	message_scroll.scroll_vertical = int(vertical_bar.max_value)
