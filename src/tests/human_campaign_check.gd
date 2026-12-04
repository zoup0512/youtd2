extends Node

# Launch human_campaign_check.tscn headlessly in the imported project.
var problems: PackedStringArray = []


func _ready():
	var names_seen: Dictionary = {}
	Globals._game_mode = GameMode.enm.BUILD
	Globals._wave_count = Constants.WAVE_COUNT_HUMAN
	check(!Wave.is_human_campaign_level(0), "Wave zero must remain out of bounds")
	check(!Wave.is_human_campaign_level(Globals._wave_count + 1), "No wave after the finale")
	for level in range(1, Globals._wave_count + 1):
		check(Wave.is_human_campaign_level(level), "Missing campaign wave %d" % level)
		var title: String = Wave.get_campaign_wave_name(level)
		check(!title.is_empty() && !names_seen.has(title), "Duplicate or empty wave title: %s" % title)
		names_seen[title] = true
		var previous_hp: float = 0.0
		for difficulty in Difficulty.enm.values():
			var rng_before: int = Globals.synced_rng.state
			var wave: Wave = Wave.new(level, difficulty)
			check(Globals.synced_rng.state == rng_before, "Wave composition depends on draw order at %d" % level)
			var units: Array[CreepSize.enm] = wave.get_creep_combination()
			check(!units.is_empty(), "Empty spawn at %d" % level)
			check(units.has(CreepSize.enm.BOSS) == (level % 5 == 0 || level == Globals._wave_count), "Wrong boss schedule at %d" % level)
			if level == 1:
				check(units.count(CreepSize.enm.NORMAL) == 6 && wave.get_specials().is_empty(), "First wave needs six unmodified scouts")
			if level == Globals._wave_count:
				check(units == [CreepSize.enm.BOSS] && wave.get_used_scene_list() == ["Athena"], "Final wave must spawn Athena")
			for scene_name in wave.get_used_scene_list():
				check(Preloads.creep_scenes.has(scene_name), "Missing creep scene '%s'" % scene_name)
			for trait_id in wave.get_specials():
				check(WaveSpecialProperties.get_enabled(trait_id), "Disabled trait at %d" % level)
				check(level >= WaveSpecialProperties.get_required_wave_level(trait_id), "Early trait at %d" % level)
				check(WaveSpecialProperties.get_applicable_sizes(trait_id).has(wave.get_creep_size()), "Trait incompatible with wave %d" % level)
			var hp: float = CreepSpawner.get_creep_health(wave, wave.get_creep_size())
			check(hp > previous_hp, "Difficulty does not increase health on wave %d" % level)
			previous_hp = hp
			wave.free()

	Globals._game_mode = GameMode.enm.RANDOM_WITH_UPGRADES
	check(!Wave.is_human_campaign_level(1), "Random game unexpectedly selects the campaign")
	for problem in problems:
		push_error(problem)
	if problems.is_empty():
		print("Human campaign: all %d waves passed on all five difficulties." % Globals._wave_count)
	get_tree().quit(0 if problems.is_empty() else 1)


func check(condition: bool, message: String):
	if !condition:
		problems.append(message)
