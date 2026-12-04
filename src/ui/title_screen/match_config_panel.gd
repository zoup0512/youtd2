class_name MatchConfigPanel extends GridContainer


@export var _difficulty_combo: OptionButton


func set_difficulty(difficulty: Difficulty.enm):
	_difficulty_combo.select(difficulty)


func get_difficulty() -> Difficulty.enm:
	return _difficulty_combo.selected as Difficulty.enm


func get_match_config() -> MatchConfig:
	return MatchConfig.new(GameMode.enm.BUILD, get_difficulty(), Constants.WAVE_COUNT_HUMAN, TeamMode.enm.HUMAN_ALLIANCE)
