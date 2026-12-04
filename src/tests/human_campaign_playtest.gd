extends Node

# Run once per role in an isolated game copy with its own user data.
# --headless --fixed-fps 30 res://src/tests/human_campaign_playtest.tscn -- --role=5
var game: GameScene
var player: Player
var role_id: int = HumanDefense.DEFAULT_ROLE
var routes: Array
var spots: Array[Vector2] = []
var spent: int = 0
var builds: int = 0
var upgrades: int = 0
var last_wave: int = 0
var failures: int = 0
var finished: bool = false
var buying: bool = false


func _ready():
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--role="):
			role_id = argument.get_slice("=", 1).to_int()
	if !HumanDefense.ROLES.has(role_id):
		printerr("Invalid test role: ", role_id)
		get_tree().quit(2)
		return
	_start.call_deferred()


func _start():
	Settings.set_setting(Settings.ENABLE_SFX, false)
	Globals._player_mode = PlayerMode.enm.SINGLEPLAYER
	Globals._wave_count = Constants.WAVE_COUNT_HUMAN
	Globals._team_mode = TeamMode.enm.HUMAN_ALLIANCE
	Globals._difficulty = Difficulty.enm.EASY
	Globals._game_mode = GameMode.enm.BUILD
	Globals._game_peer_id_list = [multiplayer.get_unique_id()]
	Globals._origin_seed = 41075

	game = Preloads.game_scene_scene.instantiate()
	get_tree().root.add_child(game)
	player = PlayerManager.get_local_player()
	var team: Team = player.get_team()
	routes = HumanDefense.starting_towers(role_id)
	var space: BuildSpace = game._build_space
	spots = _rank_positions(space)
	if spots.is_empty():
		printerr("No legal placements on this map")
		get_tree().quit(2)
		return
	_expect(player.get_gold() == HumanDefense.STARTING_GOLD, "starting gold")
	_expect(player.get_tower_stash().get_towers().is_empty(), "empty starting roster")
	ActionSelectBuilder.execute(ActionSelectBuilder.make(-999).serialize(), player)
	_expect(!player.has_selected_builder(), "unknown profession rejected")
	_expect(!ActionBuildTower.verify(player, space, routes[0], spots[0]), "no construction before selection")
	ActionSelectBuilder.execute(ActionSelectBuilder.make(role_id).serialize(), player)
	var other_id: int = 14 if role_id == 5 else 5
	ActionSelectBuilder.execute(ActionSelectBuilder.make(other_id).serialize(), player)
	_expect(player.get_builder().get_id() == role_id, "cannot reselect")
	_expect(player.get_tower_stash().get_towers().keys() == routes, "only three job routes")
	var foreign_route: int = HumanDefense.starting_towers(other_id)[0]
	_expect(!ActionBuildTower.verify(player, space, foreign_route, spots[0]), "foreign route rejected")
	_expect(!ActionBuildTower.verify(player, space, routes[2], spots[0]), "elite route locked on wave one")
	_expect(!ActionRollTowers.verify(player), "cannot bypass roster by drawing towers")
	_expect(!ActionResearchElement.verify(player, Element.enm.FIRE), "no elemental research")
	_build(routes[0], spots[0])
	_expect(!ActionBuildTower.verify(player, space, routes[0], spots[0]), "occupied cell rejected")
	var first: Tower = Utils.get_tower_at_canvas_pos(spots[0])
	if first == null:
		printerr("Construction did not place the first tower")
		get_tree().quit(2)
		return
	_expect(!ActionUpgradeTower.verify(player, first), "tier two locked on wave one")
	if "--transactions" in OS.get_cmdline_user_args():
		var gold_before_sale: float = player.get_gold()
		var refund: int = floori(TowerProperties.get_cost(first.get_id()) * 0.8)
		ActionSellTower.execute(ActionSellTower.make(first.get_uid()).serialize(), player, space)
		_expect(is_equal_approx(player.get_gold(), gold_before_sale + refund), "sale refunds 80%")
		_expect(space.can_build_at_pos(player, spots[0]), "sale frees tile")
		_build(routes[0], spots[0])
		print("TRANSACTIONS role=%d refund=%d errors=%d" % [role_id, refund, failures])
		get_tree().quit(0 if failures == 0 else 1)
		return
	_buy_for_wave()
	if failures > 0:
		get_tree().quit(1)
		return
	team.game_win.connect(_finish.bind(true))
	team.game_lose.connect(_finish.bind(false))
	player.wave_finished.connect(_wave_finished)
	team.level_changed.connect(_team_advanced)
	team.set_autospawn_time(1.0)
	Globals.set_update_ticks_per_physics_tick(16)
	player.vote_ready()


func _expect(value: bool, label: String):
	if !value:
		failures += 1
		printerr("PLAYTEST FAIL role=%d wave=%d: %s" % [role_id, last_wave, label])


# Score only real buildable sites by distance along both real paths in range.
# Spacing and occupancy remain governed by the game's BuildSpace implementation.
func _rank_positions(space: BuildSpace) -> Array[Vector2]:
	var points: Array[Vector2] = []
	for air in [false, true]:
		var path: Path2D = Utils.find_creep_path(player, air)
		for index in range(path.curve.point_count - 1):
			var a: Vector2 = Utils.get_path_point_wc3(path, index)
			var b: Vector2 = Utils.get_path_point_wc3(path, index + 1)
			var samples: int = maxi(1, ceili(a.distance_to(b) / 100.0))
			for sample in range(samples):
				points.append(a.lerp(b, float(sample) / samples))
	var ranked: Array = []
	for cell in Globals.get_map().get_buildable_cells(player):
		var rotated: Vector2 = Vector2(cell) * Constants.TILE_SIZE_PIXELS_HALF
		var canvas: Vector2 = VectorUtils.top_down_to_canvas(rotated.rotated(PI / 4.0))
		if !space.can_build_at_pos(player, canvas):
			continue
		var world: Vector2 = VectorUtils.canvas_to_wc3_2d(canvas + Vector2(0, Constants.TILE_SIZE.y))
		var coverage: float = 0.0
		for point in points:
			coverage += clampf(1.0 - world.distance_to(point) / 850.0, 0.0, 1.0)
		ranked.append([coverage, canvas])
	ranked.sort_custom(func(a, b): return a[0] > b[0])
	var positions: Array[Vector2] = []
	for entry in ranked:
		positions.append(entry[1])
	return positions


func _build(id: int, pos: Vector2):
	var gold_before: float = player.get_gold()
	var cost: int = TowerProperties.get_cost(id)
	ActionBuildTower.execute(ActionBuildTower.make(id, pos).serialize(), player, game._build_space)
	var tower: Tower = Utils.get_tower_at_canvas_pos(pos)
	_expect(tower != null && tower.get_id() == id, "real build action placed requested unit")
	_expect(is_equal_approx(player.get_gold(), gold_before - cost), "build charged full listed cost")
	spent += cost
	builds += 1


func _upgrade(tower: Tower, new_id: int):
	var gold_before: float = player.get_gold()
	var diff: int = TowerProperties.get_cost(new_id) - TowerProperties.get_cost(tower.get_id())
	ActionUpgradeTower.execute(ActionUpgradeTower.make(tower.get_uid()).serialize(), player, game._select_unit)
	_expect(is_equal_approx(player.get_gold(), gold_before - diff), "upgrade charged only the price difference")
	spent += diff
	upgrades += 1


func _buy_for_wave():
	if buying || finished:
		return
	buying = true
	for purchase in range(14):
		if !_buy_once():
			break
	buying = false


func _buy_once() -> bool:
	var team_level: int = player.get_team().get_level()
	var roster: Array[Tower] = []
	var by_family: Dictionary = {}
	for node in get_tree().get_nodes_in_group("towers"):
		var tower: Tower = node as Tower
		if tower == null || tower.is_queued_for_deletion() || tower.get_player() != player:
			continue
		roster.append(tower)
		by_family[tower.get_family()] = by_family.get(tower.get_family(), 0) + 1

	# Fill positions around the bend first, then invest in the existing defense.
	var desired_count: int = mini(9, 3 + team_level / 3)
	var site := Vector2.INF
	for position in spots:
		if game._build_space.can_build_at_pos(player, position):
			site = position
			break
	var wanted: int = -1
	var least: int = 100
	for route in routes:
		if !TowerProperties.requirements_are_satisfied(route, player):
			continue
		if !BuildTower.enough_resources_for_tower(route, player):
			continue
		var count: int = by_family.get(route, 0)
		if count < least:
			least = count
			wanted = route
	if site != Vector2.INF && wanted != -1 && (roster.size() < desired_count || least == 0):
		_build(wanted, site)
		return true

	var best: Tower = null
	var best_id: int = -1
	var best_value: float = 0.0
	for tower in roster:
		var next: int = TowerProperties.get_upgrade_id_for_tower(tower.get_id())
		if next == -1 || !TowerProperties.requirements_are_satisfied(next, player):
			continue
		var delta: int = TowerProperties.get_cost(next) - TowerProperties.get_cost(tower.get_id())
		if !player.enough_gold_for_tower(next, tower.get_id()) || !tower.get_transform_is_allowed():
			continue
		var dps_gain: float = TowerProperties.get_dps(next) - TowerProperties.get_dps(tower.get_id())
		var value: float = dps_gain / maxi(1, delta)
		if value > best_value:
			best = tower
			best_id = next
			best_value = value
	if best == null:
		return false
	_upgrade(best, best_id)
	return true


func _wave_finished(level: int):
	last_wave = level
	_buy_for_wave.call_deferred()
	if level % 5 == 0:
		print("PLAYTEST role=%d wave=%d lives=%.1f spent=%d" % [role_id, level, player.get_team().get_lives_remaining(), spent])


func _team_advanced():
	_buy_for_wave.call_deferred()


func _finish(won: bool):
	if finished:
		return
	finished = true
	_expect(won && player.get_team().get_level() == Constants.WAVE_COUNT_HUMAN, "won the final wave")
	_expect(player.get_total_damage() > 0 && upgrades > 0 && builds > 1, "combat and paid upgrades occurred")
	print("PLAYTEST RESULT role=%d won=%s reached=%d lives=%.1f builds=%d upgrades=%d spent=%d damage=%.1f errors=%d" % [
		role_id, won, player.get_team().get_level(), player.get_team().get_lives_remaining(),
		builds, upgrades, spent, player.get_total_damage(), failures])
	game._select_unit.set_selected_unit(null)
	get_tree().quit(0 if failures == 0 else 1)
