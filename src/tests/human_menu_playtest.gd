extends "res://src/tests/human_campaign_playtest.gd"

# The parent buys legal towers with earned gold. This variant enters via
# the production menu, chooses an actual profession button and sends the
# first construction and ready vote through the single-player host.
var saw_commander_death: bool = false
var cleared: Array[int] = []


func _start():
	# A fixed-FPS headless run can finish the campaign before real-time
	# sound playback drains. Use the game's normal mute setting in tests.
	Settings.set_setting(Settings.ENABLE_SFX, false)
	# Release templates can launch this probe using an override.cfg main scene.
	var title: TitleScreen = Preloads.title_screen_scene.instantiate()
	get_tree().root.add_child(title)
	get_tree().current_scene = title
	var solo: Button = title.find_child("SingleplayerButton", true, false)
	solo.pressed.emit()
	var setup: ConfigureSinglePlayerMenu = title._configure_singleplayer_menu
	_expect(setup.is_visible_in_tree(), "solo button opened setup")
	var selected_difficulty: Difficulty.enm = setup.get_difficulty()
	var start: Button = setup.find_child("StartButton", true, false)
	seed(41075)
	start.pressed.emit()
	await get_tree().scene_changed
	game = get_tree().current_scene as GameScene
	if game == null:
		printerr("Main menu did not open a game.")
		get_tree().quit(1)
		return
	_expect(Globals.get_game_mode() == GameMode.enm.BUILD && Globals.get_wave_count() == Constants.WAVE_COUNT_HUMAN, "main menu launched the full campaign")
	_expect(Globals.get_team_mode() == TeamMode.enm.HUMAN_ALLIANCE && Globals.get_difficulty() == selected_difficulty, "menu difficulty and alliance rules")
	player = PlayerManager.get_local_player()
	var team: Team = player.get_team()
	if game._shadow_above_builder_menu.visible:
		await game._game_client.received_first_timeslot
	var role_button: Button
	for candidate in game._builder_menu.find_children("*", "Button", true, false):
		if candidate.visible && candidate.text.begins_with(HumanDefense.ROLES[role_id].name + "\n"):
			role_button = candidate
			break
	if role_button == null:
		printerr("Profession button missing for ", role_id)
		get_tree().quit(1)
		return
	role_button.pressed.emit()
	await _wait_for_turns(20)
	if !player.has_selected_builder() || player.get_builder().get_id() != role_id:
		printerr("Selected profession did not reach the simulation.")
		get_tree().quit(1)
		return

	routes = HumanDefense.starting_towers(role_id)
	spots = _rank_positions(game._build_space)
	var starting_gold: float = player.get_gold()
	game._game_client.add_action(ActionBuildTower.make(routes[0], spots[0]))
	await _wait_for_turns(20)
	var built: Tower = Utils.get_tower_at_canvas_pos(spots[0])
	if built == null:
		printerr("Host failed to place first tower.")
		get_tree().quit(1)
		return
	spent = TowerProperties.get_cost(routes[0])
	builds = 1
	_expect(player.get_gold() == starting_gold - spent, "host charged listed price")
	_buy_for_wave()
	team.game_win.connect(_finish.bind(true))
	team.game_lose.connect(_finish.bind(false))
	player.wave_finished.connect(_wave_finished)
	team.level_changed.connect(_team_advanced)
	get_tree().node_added.connect(_on_node_added)
	Globals.set_update_ticks_per_physics_tick(16)
	var ready_button: Button = game.find_child("StartGameButton", true, false)
	ready_button.pressed.emit()
	print("MENU PLAYTEST role=%d difficulty=%d starting_gold=%d" % [role_id, selected_difficulty, starting_gold])


func _wait_for_turns(count: int):
	for step in range(count):
		await get_tree().physics_frame


func _wave_finished(level: int):
	cleared.append(level)
	super(level)


func _on_node_added(node: Node):
	if node is Creep && node.get_spawn_level() == Constants.WAVE_COUNT_HUMAN && node.get_size() == CreepSize.enm.BOSS:
		node.death.connect(func(_event): saw_commander_death = true)


func _finish(won: bool):
	# Team victory is signalled from Player.wave_finished; depending on
	# connection order, our own listener receives the finale later that frame.
	call_deferred("_finish_after_signals", won)


func _finish_after_signals(won: bool):
	var expected: Array = range(1, Constants.WAVE_COUNT_HUMAN + 1)
	_expect(cleared == expected, "all campaign waves cleared in order")
	_expect(saw_commander_death, "a real tower killed the finale commander")
	print("MENU CAMPAIGN waves=%d final_boss_killed=%s" % [cleared.size(), saw_commander_death])
	super._finish(won)
