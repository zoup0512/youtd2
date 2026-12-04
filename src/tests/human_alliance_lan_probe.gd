extends Node

# The launcher supplies -- host|client win|loss party_size and distinct saves.
# Network actions (join, start, class selection, building) run unchanged.
# The encounter fixture jumps to the final wave and to each lane exit.
var _host: bool
var _expect_win: bool
var _party_size: int
var _deadline: int
var _wins: int = 0
var _losses: int = 0
var _checks_passed: bool = false
var _peers_passed: Dictionary = {}
var _relic_masks: Array[int] = []
var _failed: bool = false


func _ready():
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 || args[0] not in ["host", "client"] || args[1] not in ["win", "loss"] || args[2] not in ["2", "3", "4"]:
		_fail("Expected -- host|client win|loss 2|3|4")
		return
	_host = args[0] == "host"
	_expect_win = args[1] == "win"
	_party_size = args[2].to_int()
	_deadline = Time.get_ticks_msec() + 90000
	_run.call_deferred()


func _process(_delta):
	if !_failed && Time.get_ticks_msec() > _deadline:
		_fail("Timed out")


func _run():
	Settings.set_setting(Settings.ENABLE_SFX, false)
	var title: TitleScreen = load("res://src/ui/title_screen/title_screen.tscn").instantiate()
	get_tree().root.add_child(title)
	get_tree().current_scene = title
	var multiplayer_button: Button = title.find_child("MultiplayerButton", true, false)
	multiplayer_button.pressed.emit()
	if title._tab_container.current_tab != TitleScreen.Tab.LAN_CONNECT_MENU:
		_fail("Multiplayer button did not open the LAN menu")
		return
	var lobby: SetupLanGame = title.get_node("SetupLanGame")
	if _host:
		var enter_create: Button = lobby._lan_connect_menu.find_child("CreateButton", true, false)
		enter_create.pressed.emit()
		if !lobby._create_lan_match_menu.is_visible_in_tree():
			_fail("Create room button did not open its settings")
			return
		lobby._create_lan_match_menu.create_pressed.emit()
		if !multiplayer.multiplayer_peer is ENetMultiplayerPeer:
			_fail("Host could not open LAN room")
			return
		print("ALLIANCE_LAN_ROOM_READY")
		while lobby._peer_id_to_player_name_map.size() != _party_size:
			await get_tree().process_frame
		lobby._lan_lobby_menu.start_pressed.emit()
	else:
		lobby._lan_connect_menu._address_edit.text = "127.0.0.1"
		lobby._lan_connect_menu.join_pressed.emit()
	while !(get_tree().current_scene is GameScene):
		await get_tree().process_frame
	var game: GameScene = get_tree().current_scene
	var players := PlayerManager.get_player_list()
	if players.size() != _party_size || !players.all(func(p: Player): return p.get_team() == players[0].get_team()):
		_fail("The room did not put every player on one team")
		return
	if Globals.get_team_mode() != TeamMode.enm.HUMAN_ALLIANCE || Globals.get_wave_count() != 56:
		_fail("Lobby defaults did not start the human campaign")
		return

	var local := PlayerManager.get_local_player()
	var partner: Player = players[(local.get_id() + 1) % _party_size]
	var team := local.get_team()
	team.game_win.connect(func(): _wins += 1)
	team.game_lose.connect(func(): _losses += 1)
	while !game._game_client._received_any_timeslots:
		await get_tree().process_frame
	const ROLE_IDS := [5, 14, 8, 1]
	game._game_client.add_action(ActionSelectBuilder.make(ROLE_IDS[local.get_id()]))
	while !players.all(func(p: Player): return p.has_selected_builder() && p.get_builder().get_id() == ROLE_IDS[p.get_id()]):
		await get_tree().process_frame

	# Build on the other player's land to exercise shared placement.
	var found_position := false
	for cell in game._map.get_buildable_cells(partner):
		var top_down := (Vector2(cell) * Constants.TILE_SIZE_PIXELS_HALF).rotated(PI / 4)
		var pos := VectorUtils.top_down_to_canvas(top_down)
		if game._build_space.can_build_at_pos(local, pos):
			var starting_tower: int = HumanDefense.starting_towers(ROLE_IDS[local.get_id()])[0]
			game._game_client.add_action(ActionBuildTower.make(starting_tower, pos))
			found_position = true
			break
	if !found_position:
		_fail("Could not build in the partner's defense area")
		return
	while Utils.get_tower_list().size() != _party_size:
		await get_tree().process_frame
	_run_final_encounter(team, game)


func _run_final_encounter(team: Team, game: GameScene):
	var towers := Utils.get_tower_list()
	if !PlayerManager.get_player_list().all(func(p: Player): return towers.any(func(t: Tower): return t.get_player() == p)):
		_fail("Each defender must own a purchased tower")
		return
	if !_check_leak_costs(team):
		return
	team._level = Globals.get_wave_count()
	game._start_game()
	var bosses := Utils.get_creep_list()
	if bosses.size() != _party_size:
		_fail("Expected one final boss from each lane")
		return
	var initial_lives := team.get_lives_remaining()
	if initial_lives != 50 || team.get_lives_string() != "50 / 50":
		_fail("Expected a shared 50-point city")
		return
	for boss in bosses:
		var original_lane := boss.get_player().get_id()
		var wounded_hp := boss.get_health() * 0.6
		boss.set_health(wounded_hp)
		for step in range(1, _party_size):
			_cross_exit(boss)
			var next_lane: WavePath = boss.get_move_path()
			if next_lane.player_id != (original_lane + step) % _party_size || !is_equal_approx(boss.get_health(), wounded_hp):
				_fail("Relay lost the boss's destination or health")
				return
			if !boss.get_position_wc3_2d().is_equal_approx(Utils.get_path_point_wc3(next_lane, 0)):
				_fail("Relay did not place the boss at the ally's entrance")
				return
	if team.get_lives_remaining() != initial_lives || !team.get_wave_is_in_progress():
		_fail("First exit deducted lives or finished the wave")
		return
	# Athena survives a full circuit, damages the city once, and starts
	# another defense circuit at the original gate with her wounds intact.
	var athena := bosses[0]
	var before_escape := athena.get_health()
	_cross_exit(athena)
	if team.finished_the_game() || _wins != 0 || !athena.is_inside_tree() || team.get_lives_remaining() != initial_lives - 5:
		_fail("A full circuit should cost five lives and keep the battle running")
		return
	if !is_equal_approx(athena.get_health(), before_escape) || athena.get_move_path() != Utils.find_creep_path(athena.get_player(), false):
		_fail("Athena did not return wounded to her own gate")
		return
	if _expect_win:
		for boss in bosses:
			for tower in towers:
				if tower.get_player() != boss.get_player():
					tower.do_attack_damage(boss, boss.get_overall_health() * 1000, 1.0)
					break
			if boss != bosses.back() && team.finished_the_game():
				_fail("Team won while the other lane still held a boss")
				return
		if _wins != 1 || _losses != 0 || team.get_lives_remaining() != initial_lives - 5:
			_fail("Clearing all lanes did not award one shared victory")
			return
	else:
		for circuit in range(9):
			for lane in range(_party_size):
				_cross_exit(athena)
			if team.get_lives_remaining() != 40 - 5 * circuit:
				_fail("Repeated escapes must cost exactly five lives per completed circuit")
				return
		if _wins != 0 || _losses != 1 || team.get_lives_remaining() != 0:
			_fail("Exhausting all fifty shared lives did not end the defense")
			return
	if !team.finished_the_game() || !Utils.get_creep_list().is_empty():
		_fail("Expected an empty battlefield at the end")
		return

	var expected_pieces := 1 if _expect_win else 0
	for defender in team.get_players():
		var mask: int = team.profession_relics.mask_for(defender)
		if team.profession_relics.piece_count(mask) != expected_pieces:
			_fail("Expected each defender to own exactly one boss drop on victory, none on a leak")
			return
		_relic_masks.append(mask)
	_checks_passed = true
	_peer_passed.rpc(_relic_masks)
	_finish_if_all_passed()


func _check_leak_costs(team: Team) -> bool:
	var defender := team.get_players()[0]
	var route := Utils.find_creep_path(defender, false)
	for kind in [CreepSize.enm.NORMAL, CreepSize.enm.CHAMPION]:
		var raider: Creep = Preloads.creep_scenes["OrcNormal"].instantiate()
		raider.set_properties(route, defender, kind, ArmorType.enm.HEL, CreepCategory.enm.ORC, 50, 0, 1)
		Utils.add_object_to_world(raider)
		raider.set_health(10)
		var before := team.get_lives_remaining()
		var expected_damage := 1 if kind == CreepSize.enm.NORMAL else 3
		for lane in range(_party_size):
			_cross_exit(raider)
		if raider.is_inside_tree() || team.get_lives_remaining() != before - expected_damage:
			_fail("Escaped ordinary/elite units must leave play and cost 1/3 shared lives")
			return false
	team.modify_lives(4)
	return true


func _cross_exit(boss: Creep):
	boss._current_path_index = boss.get_move_path().curve.point_count
	boss._move(1.0 / 30)


@rpc("any_peer", "reliable")
func _peer_passed(masks: Array[int]):
	_peers_passed[multiplayer.get_remote_sender_id()] = masks
	_finish_if_all_passed()


func _finish_if_all_passed():
	if _checks_passed && _peers_passed.size() == _party_size - 1:
		for masks in _peers_passed.values():
			if masks != _relic_masks:
				_fail("Party relic collections diverged between peers")
				return
		if _host:
			await get_tree().create_timer(0.35).timeout
			var game: GameScene = get_tree().current_scene
			game._on_game_menu_quit_pressed()
		while !(get_tree().current_scene is TitleScreen):
			await get_tree().process_frame
		print("ALLIANCE_LAN_PASS ", "host" if _host else "client", " ", "win" if _expect_win else "loss")
		get_tree().quit()


func _fail(reason: String):
	_failed = true
	printerr("ALLIANCE_LAN_FAIL ", reason)
	get_tree().quit(1)
