class_name Builder extends Node


# Base class for builder instances. Defines functions which
# should be overriden in subclasses. Some of these functions
# will be called once after builder is selected. Other
# functions will be called multiple times during gameplay,
# as callbacks.


var _id: int
var _tower_buff: BuffType
var _creep_buff: BuffType
var _tower_modifier: Modifier
var _creep_modifier: Modifier
var _human_control: BuffType

var _allow_adjacent_towers: bool = true
var _tower_lvl_bonus: int = 0
var _range_bonus: float = 0.0
var _item_slots_bonus: int = 0
var _adds_extra_recipes: bool = false


#########################
###     Built-in      ###
#########################

func _ready():
	_tower_buff = _get_tower_buff()
	_creep_buff = _get_creep_buff()
	_tower_modifier = _get_tower_modifier()
	_creep_modifier = _get_creep_modifier()
	
	var builder_name: String = BuilderProperties.get_display_name(_id)

	if _tower_buff != null:
		_tower_buff.set_buff_tooltip("DEBUG Buff from builder %s" % builder_name)
		_tower_buff.set_hidden()
	
	if _creep_buff != null:
		_creep_buff.set_buff_tooltip("DEBUG Buff from builder %s" % builder_name)
		_creep_buff.set_hidden()


#########################
###       Public      ###
#########################

func get_id() -> int:
	return _id


func get_display_name() -> String:
	var display_name: String = BuilderProperties.get_display_name(_id)

	return display_name


func get_allow_adjacent_towers() -> bool:
	return _allow_adjacent_towers


func get_tower_lvl_bonus() -> int:
	return _tower_lvl_bonus


func get_range_bonus() -> float:
	return _range_bonus


func get_item_slots_bonus() -> int:
	return _item_slots_bonus


func get_adds_extra_recipes() -> bool:
	return _adds_extra_recipes


func apply_effects(unit: Unit):
	var buff: BuffType
	var modifier: Modifier

	if unit is Tower:
		buff = _tower_buff
		modifier = _tower_modifier
	elif unit is Creep:
		buff = _creep_buff
		modifier = _creep_modifier
	else:
		buff = null
		modifier = null

	if buff != null:
		buff.apply_to_unit_permanent(unit, unit, unit.get_level())

	if modifier != null:
		unit.add_modifier(modifier)


#########################
###  Override methods ###
#########################

func apply_to_player(_player: Player):
	pass


func apply_wave_finished_effect(_player: Player):
	pass


func _get_tower_buff() -> BuffType:
	if !HumanDefense.active() || _id not in [1, 2, 5, 10, 14]:
		return null
	if _id == 1:
		_human_control = CbStun.new("heavy_strike", 0.7, 0.0, false, self)
	elif _id == 10:
		_human_control = BuffType.new("frostfire_slow", 2.0, 0.0, false, self)
		var slow := Modifier.new()
		slow.add_modification(ModificationType.enm.MOD_MOVESPEED, -0.20, 0.0)
		_human_control.set_buff_modifier(slow)
		_human_control.set_buff_icon("res://resources/icons/generic_icons/foot_trip.tres")
		_human_control.set_buff_tooltip("霜火使移动速度降低 20%。")
	var passive := BuffType.new("human_profession_%d" % _id, 0, 0, true, self)
	passive.add_event_on_attack(_on_profession_attack)
	return passive


func _on_profession_attack(event: Event):
	var buff: Buff = event.get_buff()
	var tower: Tower = buff.get_buffed_unit() as Tower
	var primary: Unit = event.get_target()
	if !Utils.unit_is_valid(primary):
		return
	if _id == 1:
		if tower.calc_chance(0.15):
			_human_control.apply_only_timed(tower, primary, 0.7)
		return

	# Counters belong to individual towers. All peers advance them from the
	# same attack event; extra hits below never trigger another attack event.
	buff.user_int += 1
	if _id in [2, 10] && buff.user_int % 3 != 0:
		return
	var center: Vector2 = primary.get_position_wc3_2d()
	var origin: Vector2 = tower.get_position_wc3_2d()
	var aim: Vector2 = origin.direction_to(center)
	var search_center: Vector2 = origin if _id == 5 else center
	var radius: float = origin.distance_to(center) + 100.0 if _id == 5 else 320.0
	if _id == 10:
		radius = 195.0
		_human_control.apply_only_timed(tower, primary, 2.0)
		Effect.create_simple_at_unit("res://src/effects/frost_bolt_missile.tscn", primary)
	elif _id == 14:
		Effect.create_simple_at_unit("res://src/effects/holy_bolt.tscn", primary)

	var targets: Array[Unit] = Utils.get_units_in_range(tower, TargetType.new(TargetType.CREEPS), search_center, radius)
	var hits: int = 0
	for enemy in targets:
		if enemy == primary || !Utils.unit_is_valid(enemy):
			continue
		var point: Vector2 = enemy.get_position_wc3_2d()
		match _id:
			5: # Pierce a fan in front of the hunter, up to the main target.
				var offset := point - origin
				if aim.dot(offset.normalized()) < 0.82 || offset.length() > radius:
					continue
				tower.do_attack_damage(enemy, tower.get_current_attack_damage_with_bonus() * 0.45, 1.0)
			14: # Sword energy only reaches enemies *behind* the main target.
				var offset := point - center
				if offset.dot(aim) <= 0.0 || absf(offset.cross(aim)) > 140.0:
					continue
				tower.do_spell_damage(enemy, tower.get_current_attack_damage_with_bonus() * 0.70, tower.calc_spell_crit_no_bonus())
			2:
				tower.do_attack_damage(enemy, tower.get_current_attack_damage_with_bonus() * 0.65, 1.0)
			10:
				_human_control.apply_only_timed(tower, enemy, 2.0)
				tower.do_spell_damage(enemy, tower.get_current_attack_damage_with_bonus() * 0.65, tower.calc_spell_crit_no_bonus())
		hits += 1
		if hits >= (3 if _id == 5 else 4):
			break


func _get_creep_buff() -> BuffType:
	return null


# NOTE: if your builder needs to modify unit stats, use
# modifiers instead of buffs. This way, modifiers will be
# affected by unit leveling up. Modifiers applied via buffs
# will NOT be affected by level ups.
func _get_tower_modifier() -> Modifier:
	return null


func _get_creep_modifier() -> Modifier:
	return null


#########################
###       Static      ###
#########################


static func create_instance(id: int) -> Builder:
	var script_path: String = BuilderProperties.get_script_path(id)
	var builder_script = load(script_path)
	var builder_instance: Builder = builder_script.new()
	builder_instance._id = id

	return builder_instance
