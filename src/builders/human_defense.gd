class_name HumanDefense
extends RefCounted

# Each role has its own attack passive and tower roster. The three
# tower IDs are first-tier entries from distinct, existing tower families.
const DEFAULT_ROLE: int = 5
const STARTING_GOLD: int = 180
const ELITE_WAVE: int = 8
const RANK_WAVES: Array[int] = [1, 5, 11, 22, 38, 48]
const ELITE_RANK_WAVES: Array[int] = [8, 18, 33, 48]
const ROLES: Dictionary = {
	5: {
		"name": "猎人", "specialty": "陷阱与战兽",
		"description": "每次普攻向前散射，额外命中前方最多三敌。全塔射程 +75，可用猎夹困住敌群。",
		"towers": [325, 242, 338],
	},
	14: {
		"name": "魔剑士", "specialty": "剑气穿阵",
		"description": "短程普攻打击敌人，剑气穿过目标，对后方直线敌人造成法术伤害。雷刃和炎刃兼修物理与元素。",
		"towers": [272, 482, 84],
	},
	8: {
		"name": "小偷", "specialty": "夺金与斩首",
		"description": "对首领与精英有额外伤害，对普通敌群较弱。用窃金补经济，再让狙击手处理硬目标。",
		"towers": [108, 254, 662],
	},
	1: {
		"name": "野蛮人", "specialty": "重击与暴击",
		"description": "普通攻击有 15% 概率击晕敌人 0.7 秒。全塔获得额外暴击率与暴击伤害。",
		"towers": [515, 235, 192],
	},
	2: {
		"name": "游侠", "specialty": "远程与截击",
		"description": "每第三次普攻射出一轮散箭，对目标周围最多四敌追加伤害。全塔攻速 +10%，擅长截击空军。",
		"towers": [312, 5, 601],
	},
	10: {
		"name": "术士", "specialty": "霜火与诅咒",
		"description": "每第三次普攻以霜火溅射并减速一小群敌人。魔法学徒兼修烈焰，配合风暴与诅咒可以支援队友。",
		"towers": [59, 231, 527],
	},
}

# Family ID equals first-tier ID for all of the selected routes. Names are
# local to this ruleset. Active abilities and upgrade families come from the
# original tower database.
const ROUTES: Dictionary = {
	325: ["捕兽夹", "铁齿陷阱", "重型陷阱", "禁锢陷阱", "猎王陷阱"],
	242: ["猎犬", "巡林猎犬", "雷牙战犬", "风暴战犬", "猎王战兽"],
	338: ["女猎手", "影月猎手", "星刃猎王"],
	272: ["见习剑士", "雷刃剑士", "御雷魔剑士", "雷鸣剑圣", "天雷剑皇"],
	482: ["炎刃剑手", "赤焰剑士", "熔火剑豪", "焚魔剑圣", "红莲剑皇"],
	84: ["圣光剑士", "破晓剑圣", "光辉魔剑神"],
	108: ["小偷", "窃贼", "神偷", "盗宝大师", "盗王"],
	254: ["淬毒学徒", "毒刃盗贼", "毒刃刺客", "剧毒大师", "毒影之主"],
	662: ["暗巷狙击手", "赏金猎手", "影杀者", "刺客之王"],
	515: ["小混混", "蛮族斗士", "破甲勇士", "猛女", "蛮族战神"],
	235: ["掷矛手", "冰矛勇士", "碎骨投手", "裂地战将", "霜矛之王"],
	192: ["狂热斗士", "血怒战士", "浴血战将", "狂战之王"],
	312: ["风语哨兵", "逐风者", "风缚游侠", "旋风守望者", "风暴领主"],
	5: ["骷髅射手", "骷髅箭手", "白骨神射手", "骸骨守望者"],
	601: ["林地弓手", "缚根神射手", "森林游侠王"],
	59: ["魔法学徒", "元素术士", "大魔导师", "魔神"],
	231: ["风暴术士", "引雷术士", "闪电先知", "天罚导师", "风暴之王"],
	527: ["骷髅术士", "诅咒祭司", "亡灵贤者", "诅咒之王"],
}


# Reuse human unit portraits and matching map sprites at each rank.
const UNIT_ART: Dictionary = {
	272: [39, 39, 666, 667, 40],
	482: [666, 666, 667, 40, 40],
	84: [84, 85, 86],
	231: [328, 326, 326, 327, 416],
	515: [83, 83, 140, 633, 140],
	59: [427, 160, 61, 132],
}

# These three families fight from the front rank; their original project
# scenes are ranged towers. The UI and attack AI both read this radius.
const SWORD_RANGE: Dictionary = {272: 520.0, 482: 500.0, 84: 620.0}


static func active() -> bool:
	return Globals.get_game_mode() == GameMode.enm.BUILD


static func starting_towers(builder_id: int) -> Array:
	if !ROLES.has(builder_id):
		return []
	return ROLES[builder_id].towers.duplicate()


static func tower_name(family: int, tier: int) -> String:
	if !ROUTES.has(family) || tier < 1 || tier > ROUTES[family].size():
		return ""
	return ROUTES[family][tier - 1]


static func unlock_wave(family: int, tier: int) -> int:
	if !ROUTES.has(family) || tier < 1 || tier > ROUTES[family].size():
		return 0
	for role in ROLES.values():
		var route_index: int = role.towers.find(family)
		if route_index == 2 && ROUTES[family].size() == 3:
			return [ELITE_WAVE, 24, 45][tier - 1]
		if route_index == 2:
			return ELITE_RANK_WAVES[tier - 1]
		if route_index != -1:
			return RANK_WAVES[tier - 1]
	return 0


static func allows(builder_id: int, family: int, tier: int, wave: int) -> bool:
	if !ROLES.has(builder_id) || !ROLES[builder_id].towers.has(family):
		return false
	if tier < 1 || tier > ROUTES[family].size():
		return false
	return wave >= unlock_wave(family, tier)
