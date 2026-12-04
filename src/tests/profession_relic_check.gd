extends Node

# Deterministic three-defender fixture. One defender deals every killing
# blow; two defenders have the same profession and one has a different set.
var failures: Array[String] = []


func _ready():
	call_deferred("_run")


func _run():
	Settings.set_setting(Settings.ENABLE_SFX, false)
	Globals._player_mode = PlayerMode.enm.MULTIPLAYER
	Globals._game_mode = GameMode.enm.BUILD
	Globals._team_mode = TeamMode.enm.HUMAN_ALLIANCE
	Globals._wave_count = Constants.WAVE_COUNT_HUMAN
	Globals._origin_seed = 41075
	Globals._game_peer_id_list = [1, 2, 3]
	Globals._enet_peer_id_to_player_name = {1: "A", 2: "B", 3: "C"}
	var game: GameScene = Preloads.game_scene_scene.instantiate()
	get_tree().root.add_child(game)
	var players: Array[Player] = PlayerManager.get_player_list()
	var team: Team = players[0].get_team()
	var towers: Array[Tower] = []
	var before: Array[float] = []
	var starting_xp: Array[float] = []
	for index in range(3):
		var defender: Player = players[index]
		var role: int = 14 if index < 2 else 1
		ActionSelectBuilder.execute(ActionSelectBuilder.make(role).serialize(), defender)
		var tower: Tower = Tower.make(HumanDefense.starting_towers(role)[0], defender)
		Utils.add_object_to_world(tower)
		towers.append(tower)
		before.append(_aura_value(tower))
		starting_xp.append(tower.get_prop_exp_received())

	_defeat_boss(towers[0], 3)
	for player in players:
		_expect(team.profession_relics.mask_for(player) == 0, "early kill yielded a part")
	for stage in range(3):
		var level: int = 5 + 6 * stage
		for drop in range(3):
			_defeat_boss(towers[0], level)
		# A fourth boss cannot grant the same piece or reapply the aura.
		_defeat_boss(towers[0], level)
		for index in range(3):
			var mask: int = team.profession_relics.mask_for(players[index])
			_expect(mask == ((1 << (stage + 1)) - 1), "parts did not reach all three defenders")
			_expect(towers[index].get_prop_exp_received() > starting_xp[index], "single piece has no effect")
			if stage < 2:
				_expect(is_equal_approx(_aura_value(towers[index]), before[index]), "aura activated too early")
			else:
				var gain: float = 0.20 if index < 2 else 0.08
				_expect(is_equal_approx(_aura_value(towers[index]), before[index] + gain), "wrong or duplicated aura on an existing tower")

	var first_route: int = HumanDefense.starting_towers(14)[0]
	var new_tower: Tower = Tower.make(first_route, players[1])
	Utils.add_object_to_world(new_tower)
	_expect(is_equal_approx(_aura_value(new_tower), _aura_value(towers[1])), "new tower did not inherit full set")
	var improved: Tower = Tower.make(TowerProperties.get_upgrade_id_for_tower(first_route), players[1], new_tower)
	Utils.add_object_to_world(improved)
	new_tower.remove_from_game()
	_expect(is_equal_approx(_aura_value(improved), _aura_value(towers[1])), "upgraded tower lost or doubled its set")
	for problem in failures:
		push_error(problem)
	if failures.is_empty():
		print("PROFESSION RELICS: real kill, cross-lane and duplicate-class gifts, first part, three-piece aura, new and upgraded towers passed.")
	get_tree().quit(0 if failures.is_empty() else 1)


func _aura_value(tower: Tower) -> float:
	if tower.get_player().get_builder().get_id() == 14:
		return tower.get_prop_spell_damage_dealt()
	return tower.get_prop_atk_crit_chance()


func _defeat_boss(killer: Tower, level: int):
	var creep: Creep = Preloads.creep_scenes.OrcBoss.instantiate()
	var lane: Player = PlayerManager.get_player_list()[1]
	creep.set_properties(Utils.find_creep_path(lane, false), lane, CreepSize.enm.BOSS, ArmorType.enm.ZOD, CreepCategory.enm.ORC, 100, 0, level)
	Utils.add_object_to_world(creep)
	killer.kill_instantly(creep)


func _expect(ok: bool, message: String):
	if !ok:
		failures.append(message)
