class_name PlayerResourceDisplay extends PanelContainer


# Displays the amounts of player resources.


@export var _lives_status: ResourceStatusPanel
@export var _tomes_status: ResourceStatusPanel
@export var _gold_status: ResourceStatusPanel
@export var _food_status: ResourceStatusPanel
var _shown_relic_mask: int = -1


#########################
###     Built-in      ###
#########################

func _ready():
	if Wave.is_human_campaign_level(1):
		_tomes_status._icon.texture = preload("res://resources/icons/shields/shield_castle.tres")
		_tomes_status.hide()


func _process(_delta: float):
	var local_player: Player = PlayerManager.get_local_player()

	if local_player == null:
		return
	
	var local_team: Team = local_player.get_team()
	var portal_lives: String = local_team.get_lives_string()
	_lives_status.set_label_text(portal_lives)

	var gold: int = floori(local_player.get_gold())
	var gold_string: String = TowerDetails.int_format(gold)
	_gold_status.set_label_text(gold_string)

	if Wave.is_human_campaign_level(1):
		if local_player.has_selected_builder():
			var mask: int = local_team.profession_relics.mask_for(local_player)
			if mask != _shown_relic_mask:
				_shown_relic_mask = mask
				_tomes_status.set_label_text("%d/3" % local_team.profession_relics.piece_count(mask))
				_tomes_status.tooltip_text = local_team.profession_relics.progress_tooltip(local_player)
				_tomes_status.show()
	else:
		_tomes_status.set_label_text(str(local_player.get_tomes()))

	var food: int = local_player.get_food()
	var food_cap: int = local_player.get_food_cap()
	var food_string: String = "%d/%d" % [food, food_cap]
	_food_status.set_label_text(food_string)
