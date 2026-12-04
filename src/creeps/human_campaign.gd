extends RefCounted

const Race = CreepCategory.enm
const Size = CreepSize.enm
const Armor = ArmorType.enm

# IDs from data/wave_special_properties.csv. These use the same buffs and
# tooltips as the original spawner, including their HP adjustments.
enum Trait { SPEED = 0, GREATER_SPEED = 1, STRONG = 5, RICH = 6, ARMORED = 9, HEAVY_ARMOR = 10, EVASION = 12, SPELL_RESISTANCE = 15, REGENERATION = 23, MANA_SHIELD = 34 }

const CHAPTERS = [
	["边境烽火", "Border Fires"],
	["碎斧战团", "The Shattered Axe"],
	["荆棘荒原", "The Briar March"],
	["白骨军团", "The Bone Legion"],
	["裂隙之门", "The Rift Gate"],
	["王庭禁军", "The Royal Guard"],
	["荒海突围", "The Black Coast"],
	["冬堡铁骑", "The Frost Keep"],
	["永夜军团", "The Dread Host"],
	["圣域试炼", "The Sacred March"],
	["神殿之门", "The Temple Gates"],
	["女神降临", "The Goddess Descends"],
]

# Each pack is [size, count]. The order is the actual marching order,
# so the rear guard can shelter behind the shield line or lead a charge.
const WAVES = [
	{ "title": ["边境斥候", "Border Scouts"], "race": Race.ORC, "armor": Armor.ZOD, "packs": [[Size.NORMAL, 6]] },
	{ "title": ["豺狼人群", "Gnoll Pack"], "race": Race.NATURE, "armor": Armor.LUA, "packs": [[Size.MASS, 14]] },
	{ "title": ["劫掠步兵", "Foot Raiders"], "race": Race.HUMANOID, "armor": Armor.HEL, "packs": [[Size.NORMAL, 8]] },
	{ "title": ["携金小队", "Gold Runners"], "race": Race.HUMANOID, "armor": Armor.SOL, "packs": [[Size.MASS, 5], [Size.NORMAL, 4], [Size.MASS, 5]], "trait": Trait.RICH },
	{ "title": ["碎斧百夫长", "Axe Centurion"], "race": Race.ORC, "armor": Armor.ZOD, "packs": [[Size.NORMAL, 3], [Size.BOSS, 1]] },

	{ "title": ["疾行狼骑", "Wolf Riders"], "race": Race.ORC, "armor": Armor.LUA, "packs": [[Size.NORMAL, 9]], "trait": Trait.SPEED },
	{ "title": ["风骑巡逻队", "Windrider Patrol"], "race": Race.ORC, "armor": Armor.MYT, "packs": [[Size.AIR, 5]] },
	{ "title": ["铁盾步阵", "Ironshield Line"], "race": Race.ORC, "armor": Armor.SOL, "packs": [[Size.NORMAL, 4], [Size.CHAMPION, 1], [Size.NORMAL, 4]], "trait": Trait.ARMORED },
	{ "title": ["掠宝先锋", "Vault Raiders"], "race": Race.HUMANOID, "armor": Armor.HEL, "packs": [[Size.MASS, 8], [Size.CHAMPION, 1], [Size.MASS, 8]], "trait": Trait.RICH },
	{ "title": ["铁牙督军", "Ironfang Warlord"], "race": Race.ORC, "armor": Armor.ZOD, "packs": [[Size.BOSS, 1]], "trait": Trait.ARMORED },

	{ "title": ["荆棘虫群", "Briar Swarm"], "race": Race.NATURE, "armor": Armor.LUA, "packs": [[Size.MASS, 20]] },
	{ "title": ["风蛇群", "Wind Serpents"], "race": Race.NATURE, "armor": Armor.HEL, "packs": [[Size.AIR, 6]], "trait": Trait.SPEED },
	{ "title": ["树皮护卫", "Bark Wardens"], "race": Race.NATURE, "armor": Armor.SOL, "packs": [[Size.CHAMPION, 1], [Size.NORMAL, 7], [Size.CHAMPION, 1]], "trait": Trait.SPELL_RESISTANCE },
	{ "title": ["地穴伏兵", "Burrow Ambush"], "race": Race.NATURE, "armor": Armor.MYT, "packs": [[Size.MASS, 10], [Size.NORMAL, 4], [Size.MASS, 5]] },
	{ "title": ["荒林兽王", "Briar Beastlord"], "race": Race.NATURE, "armor": Armor.ZOD, "packs": [[Size.MASS, 8], [Size.BOSS, 1]] },

	{ "title": ["骸骨步卒", "Bone Infantry"], "race": Race.UNDEAD, "armor": Armor.SOL, "packs": [[Size.NORMAL, 10]], "trait": Trait.STRONG },
	{ "title": ["瘟疫蝠群", "Plague Bats"], "race": Race.UNDEAD, "armor": Armor.MYT, "packs": [[Size.AIR, 7]], "trait": Trait.EVASION },
	{ "title": ["尸潮", "Ghoul Tide"], "race": Race.UNDEAD, "armor": Armor.LUA, "packs": [[Size.MASS, 12], [Size.CHAMPION, 1], [Size.MASS, 10]], "trait": Trait.GREATER_SPEED },
	{ "title": ["黑甲骑兵", "Blackguard Riders"], "race": Race.UNDEAD, "armor": Armor.HEL, "packs": [[Size.CHAMPION, 2], [Size.NORMAL, 8]], "trait": Trait.HEAVY_ARMOR },
	{ "title": ["埋骨领主", "Barrow Lord"], "race": Race.UNDEAD, "armor": Armor.ZOD, "packs": [[Size.BOSS, 1]], "trait": Trait.REGENERATION },

	{ "title": ["虚空碎灵", "Rift Shards"], "race": Race.MAGIC, "armor": Armor.MYT, "packs": [[Size.MASS, 22]], "trait": Trait.SPELL_RESISTANCE },
	{ "title": ["裂隙飞翼", "Riftwing Flight"], "race": Race.MAGIC, "armor": Armor.HEL, "packs": [[Size.AIR, 7]], "trait": Trait.GREATER_SPEED },
	{ "title": ["符甲守卫", "Rune Wardens"], "race": Race.MAGIC, "armor": Armor.SOL, "packs": [[Size.NORMAL, 4], [Size.CHAMPION, 2], [Size.NORMAL, 4]], "trait": Trait.HEAVY_ARMOR },
	{ "title": ["裂隙先驱", "Rift Heralds"], "race": Race.MAGIC, "armor": Armor.LUA, "packs": [[Size.MASS, 10], [Size.CHAMPION, 2], [Size.MASS, 10]], "trait": Trait.RICH },
	{ "title": ["守门巨像", "Gate Colossus"], "race": Race.MAGIC, "armor": Armor.ZOD, "packs": [[Size.NORMAL, 4], [Size.BOSS, 1]], "trait": Trait.SPELL_RESISTANCE },

	{ "title": ["破城先登", "Wallbreakers"], "race": Race.ORC, "armor": Armor.HEL, "packs": [[Size.CHAMPION, 2], [Size.NORMAL, 9]], "trait": Trait.GREATER_SPEED },
	{ "title": ["黑翼卫队", "Blackwing Guard"], "race": Race.UNDEAD, "armor": Armor.MYT, "packs": [[Size.AIR, 8]], "trait": Trait.REGENERATION },
	{ "title": ["护盾法团", "Aegis Conclave"], "race": Race.MAGIC, "armor": Armor.SOL, "packs": [[Size.NORMAL, 6], [Size.CHAMPION, 2], [Size.NORMAL, 4]], "trait": Trait.MANA_SHIELD },
	{ "title": ["王庭禁卫", "Throne Guard"], "race": Race.HUMANOID, "armor": Armor.LUA, "packs": [[Size.MASS, 10], [Size.CHAMPION, 3], [Size.MASS, 10]], "trait": Trait.HEAVY_ARMOR },
	{ "title": ["末日统帅", "Doom Marshal"], "race": Race.MAGIC, "armor": Armor.ZOD, "packs": [[Size.BOSS, 1]], "trait": Trait.ARMORED },

	{ "title": ["潮汐斥候", "Tide Scouts"], "race": Race.HUMANOID, "armor": Armor.LUA, "packs": [[Size.MASS, 10], [Size.NORMAL, 6], [Size.MASS, 10]], "trait": Trait.SPEED },
	{ "title": ["礁堡守卫", "Reef Guards"], "race": Race.NATURE, "armor": Armor.SOL, "packs": [[Size.CHAMPION, 2], [Size.NORMAL, 10]], "trait": Trait.HEAVY_ARMOR },
	{ "title": ["狮鹫信使", "Gryphon Couriers"], "race": Race.HUMANOID, "armor": Armor.MYT, "packs": [[Size.AIR, 9]], "trait": Trait.RICH },
	{ "title": ["洪潮突袭", "Flood Tide"], "race": Race.MAGIC, "armor": Armor.HEL, "packs": [[Size.MASS, 12], [Size.NORMAL, 6], [Size.MASS, 12]], "trait": Trait.MANA_SHIELD },
	{ "title": ["深渊领主", "Lord of the Deep"], "race": Race.MAGIC, "armor": Armor.ZOD, "packs": [[Size.NORMAL, 5], [Size.BOSS, 1]], "trait": Trait.REGENERATION },
	{ "title": ["霜原骑兵", "Frost Riders"], "race": Race.HUMANOID, "armor": Armor.HEL, "packs": [[Size.NORMAL, 12]], "trait": Trait.GREATER_SPEED },
	{ "title": ["冰颚幼龙", "Frostfang Brood"], "race": Race.NATURE, "armor": Armor.MYT, "packs": [[Size.AIR, 8]], "trait": Trait.SPELL_RESISTANCE },
	{ "title": ["冰墙卫队", "Glacial Bulwark"], "race": Race.ORC, "armor": Armor.SOL, "packs": [[Size.CHAMPION, 2], [Size.NORMAL, 12]], "trait": Trait.HEAVY_ARMOR },
	{ "title": ["霜狼围猎", "Winter Hunt"], "race": Race.NATURE, "armor": Armor.LUA, "packs": [[Size.MASS, 16], [Size.NORMAL, 4], [Size.MASS, 10]], "trait": Trait.SPEED },
	{ "title": ["寒冬王座", "Winter King"], "race": Race.UNDEAD, "armor": Armor.ZOD, "packs": [[Size.BOSS, 1]], "trait": Trait.ARMORED },
	{ "title": ["幽魂先锋", "Spectral Vanguard"], "race": Race.UNDEAD, "armor": Armor.MYT, "packs": [[Size.NORMAL, 8], [Size.CHAMPION, 2], [Size.NORMAL, 5]], "trait": Trait.SPELL_RESISTANCE },
	{ "title": ["石像鬼群", "Gargoyle Flight"], "race": Race.UNDEAD, "armor": Armor.HEL, "packs": [[Size.AIR, 10]], "trait": Trait.GREATER_SPEED },
	{ "title": ["冥河征税官", "Stygian Tollkeepers"], "race": Race.HUMANOID, "armor": Armor.SOL, "packs": [[Size.CHAMPION, 2], [Size.NORMAL, 12]], "trait": Trait.RICH },
	{ "title": ["骸骨海潮", "Bone Tide"], "race": Race.UNDEAD, "armor": Armor.LUA, "packs": [[Size.MASS, 14], [Size.CHAMPION, 2], [Size.MASS, 14]], "trait": Trait.ARMORED },
	{ "title": ["长夜骑士", "Knight of Night"], "race": Race.UNDEAD, "armor": Armor.ZOD, "packs": [[Size.NORMAL, 5], [Size.BOSS, 1]], "trait": Trait.REGENERATION },
	{ "title": ["曙光使徒", "Dawn Acolytes"], "race": Race.HUMANOID, "armor": Armor.HEL, "packs": [[Size.NORMAL, 10], [Size.CHAMPION, 2], [Size.NORMAL, 4]], "trait": Trait.MANA_SHIELD },
	{ "title": ["神殿鹰卫", "Aerie Guard"], "race": Race.NATURE, "armor": Armor.LUA, "packs": [[Size.AIR, 10]], "trait": Trait.SPEED },
	{ "title": ["青铜方阵", "Bronze Phalanx"], "race": Race.HUMANOID, "armor": Armor.SOL, "packs": [[Size.CHAMPION, 3], [Size.NORMAL, 10]], "trait": Trait.HEAVY_ARMOR },
	{ "title": ["群星试炼", "Trial of Stars"], "race": Race.MAGIC, "armor": Armor.MYT, "packs": [[Size.MASS, 16], [Size.NORMAL, 8], [Size.MASS, 10]], "trait": Trait.SPELL_RESISTANCE },
	{ "title": ["圣盾执政官", "Aegis Archon"], "race": Race.HUMANOID, "armor": Armor.ZOD, "packs": [[Size.BOSS, 1]], "trait": Trait.HEAVY_ARMOR },
	{ "title": ["圣火巡礼", "Sacred Flame"], "race": Race.MAGIC, "armor": Armor.HEL, "packs": [[Size.NORMAL, 10], [Size.CHAMPION, 3], [Size.NORMAL, 5]], "trait": Trait.REGENERATION },
	{ "title": ["银翼战群", "Silverwing Host"], "race": Race.NATURE, "armor": Armor.MYT, "packs": [[Size.AIR, 12]], "trait": Trait.GREATER_SPEED },
	{ "title": ["狮盾卫士", "Lion Shields"], "race": Race.HUMANOID, "armor": Armor.SOL, "packs": [[Size.CHAMPION, 3], [Size.NORMAL, 12]], "trait": Trait.HEAVY_ARMOR },
	{ "title": ["神域疾行军", "Celestial March"], "race": Race.MAGIC, "armor": Armor.LUA, "packs": [[Size.MASS, 18], [Size.NORMAL, 6], [Size.MASS, 12]], "trait": Trait.SPEED },
	{ "title": ["神殿守门人", "Temple Castellan"], "race": Race.HUMANOID, "armor": Armor.ZOD, "packs": [[Size.NORMAL, 5], [Size.BOSS, 1]], "trait": Trait.ARMORED },
	{ "title": ["雅典娜", "Athena"], "race": Race.MAGIC, "armor": Armor.ZOD, "packs": [[Size.BOSS, 1]], "trait": Trait.ARMORED },
]

static func localized(names: Array) -> String:
	return names[0] if TranslationServer.get_locale().begins_with("zh") else names[1]


static func chapter_name(level: int) -> String:
	return localized(CHAPTERS[(level - 1) / 5])


static func wave_name(level: int) -> String:
	return localized(WAVES[level - 1].title)
