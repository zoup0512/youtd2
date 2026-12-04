extends RefCounted

# One collection per defender, held by the team for the duration of this match.
# A separate seeded stream keeps item rolls independent of attack/crit rolls.
const Mod = ModificationType.enm
const ALL_PIECES: int = 0b111
const FIRST_DROP_WAVE: int = 4
const WAVES_PER_PIECE: int = 6
const SETS = {
	5: {"name": "追猎者", "pieces": ["兽牙坠饰", "巡林护腕", "猎王战角"], "aura": "围猎光环：全塔对普通敌人伤害 +20%。", "stat": Mod.MOD_DMG_TO_NORMAL, "amount": 0.20},
	14: {"name": "符文剑士", "pieces": ["碎星剑格", "霜纹剑鞘", "炎心宝石"], "aura": "符刃光环：全塔法术伤害 +20%。", "stat": Mod.MOD_SPELL_DAMAGE_DEALT, "amount": 0.20},
	8: {"name": "夜行者", "pieces": ["暗巷斗篷", "无声短靴", "影刃指环"], "aura": "刺杀光环：全塔对首领伤害 +25%。", "stat": Mod.MOD_DMG_TO_BOSS, "amount": 0.25},
	1: {"name": "先祖战甲", "pieces": ["狼骨束带", "战吼面甲", "先祖护肩"], "aura": "战吼光环：全塔普通攻击暴击率 +8 个百分点。", "stat": Mod.MOD_ATK_CRIT_CHANCE, "amount": 0.08},
	2: {"name": "逐风者", "pieces": ["鹰羽箭囊", "风纹披肩", "银叶指环"], "aura": "鹰眼光环：全塔对空中敌人伤害 +30%。", "stat": Mod.MOD_DMG_TO_AIR, "amount": 0.30},
	10: {"name": "噬魂者", "pieces": ["骨纹护符", "通灵法冠", "摄魂颅骨"], "aura": "噬魂光环：全塔对密集型敌人伤害 +25%。", "stat": Mod.MOD_DMG_TO_MASS, "amount": 0.25},
}

var _collections: Dictionary = {}
var _rng: RandomNumberGenerator


func mask_for(player: Player) -> int:
	return _collections.get(player.get_id(), 0)


func piece_count(mask: int) -> int:
	return (mask & 1) + ((mask >> 1) & 1) + ((mask >> 2) & 1)


func progress_tooltip(player: Player) -> String:
	var role: int = player.get_builder().get_id()
	var relic_set: Dictionary = SETS[role]
	var mask: int = mask_for(player)
	var lines := PackedStringArray(["%s套装" % relic_set.name])
	for i in range(3):
		var item: String = relic_set.pieces[i]
		if i == 0:
			item += "（全塔击杀经验 +10%）"
		lines.append("%s  %s" % ["✓" if mask & (1 << i) else "·", item])
	lines.append(relic_set.aura)
	lines.append("第4波起击杀有机会掉落，每隔6波开放下一件。首领必掉当前可收集的部件，自动分给同队守卫。")
	return "\n".join(lines)


func apply_to_tower(tower: Tower, previous_mask: int = 0):
	var owner: Player = tower.get_player()
	var mask: int = mask_for(owner)
	if (mask & 1) != 0 && (previous_mask & 1) == 0:
		tower.modify_property(Mod.MOD_EXP_RECEIVED, 0.10)
	if mask == ALL_PIECES && previous_mask != ALL_PIECES:
		var relic_set: Dictionary = SETS[owner.get_builder().get_id()]
		tower.modify_property(relic_set.stat, relic_set.amount)


func on_creep_killed(creep: Creep, killer: Player):
	var level: int = creep.get_spawn_level()
	if level < FIRST_DROP_WAVE:
		return
	var team: Team = killer.get_team()
	var unlocked_count: int = mini(3, 1 + (level - FIRST_DROP_WAVE) / WAVES_PER_PIECE)
	var available: int = (1 << unlocked_count) - 1
	var candidates: Array[Player] = []
	var least_pieces: int = 4
	for ally in team.get_players():
		if !ally.has_selected_builder() || !SETS.has(ally.get_builder().get_id()):
			continue
		var mask: int = mask_for(ally)
		if (mask & available) == available:
			continue
		var count: int = piece_count(mask)
		if count < least_pieces:
			least_pieces = count
			candidates.clear()
		if count == least_pieces:
			candidates.append(ally)
	if candidates.is_empty():
		return

	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = Globals.get_origin_seed() ^ (team.get_id() + 0x5E771)
	var size: CreepSize.enm = creep.get_size()
	var chance: float = 0.09 if size == CreepSize.enm.CHAMPION else 0.025
	if size != CreepSize.enm.BOSS && _rng.randf() >= chance:
		return

	var recipient: Player = candidates[_rng.randi_range(0, candidates.size() - 1)]
	var previous: int = mask_for(recipient)
	var missing: Array[int] = []
	for i in range(unlocked_count):
		if (previous & (1 << i)) == 0:
			missing.append(i)
	var piece: int = missing[_rng.randi_range(0, missing.size() - 1)]
	var updated: int = previous | (1 << piece)
	_collections[recipient.get_id()] = updated
	var relic_set: Dictionary = SETS[recipient.get_builder().get_id()]
	var part_name: String = relic_set.pieces[piece]
	var finder: String = killer.get_player_name_with_color()
	var receiver: String = recipient.get_player_name_with_color()
	var notice := "%s 获得 [color=GOLD]%s[/color]" % [receiver, part_name]
	if recipient != killer:
		notice = "%s 打出 [color=GOLD]%s[/color]，已交给 %s" % [finder, part_name, receiver]
	notice += "（%s %d/3）。" % [relic_set.name, piece_count(updated)]
	for tower in Utils.get_tower_list():
		if tower.get_player() == recipient:
			apply_to_tower(tower, previous)
	if updated == ALL_PIECES:
		notice += " " + relic_set.aura
	for ally in team.get_players():
		Messages.add_normal(ally, notice)
	recipient.display_floating_text(part_name, creep, Color.GOLD)
