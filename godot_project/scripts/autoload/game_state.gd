extends Node
## 全局修仙状态与配置库（五行灵根、九大境界破境、5大本命法位与祭炼温养、四大道脉功法、炼丹房、九州灵脉、五大古阵、3槽玉简存档）

signal state_changed

const SEVEN_DAY_REWARDS: Array = [
 {"day": 1, "title": "初入仙途", "stones": 300, "desc": "回春丹×3", "items": {"heal_pill": 3}},
 {"day": 2, "title": "灵草奇缘", "stones": 350, "desc": "九叶灵草×6、妖狼利齿×4", "items": {"spirit_herb": 6, "wolf_fang": 4}},
 {"day": 3, "title": "灵剑赠礼", "stones": 400, "desc": "碧霄灵剑", "items": {"jade_sword": 1}},
 {"day": 4, "title": "悟道破境", "stones": 0, "desc": "悟道残页×4、聚气破境丹×2", "items": {"dao_pages": 4, "qi_pill": 2}},
 {"day": 5, "title": "仙缘护道", "stones": 500, "desc": "天劫护脉丹×2、同心玉佩×2", "items": {"trib_pill": 2, "love_tokens": 2}},
 {"day": 6, "title": "剑修来投", "stones": 600, "desc": "紫品内门剑修", "items": {"purple_guest": 1}},
 {"day": 7, "title": "天骄降临", "stones": 1000, "desc": "金品天骄弟子、悟道残页×6", "items": {"gold_guest": 1, "dao_pages": 6}}
]
var strongholds: Dictionary = {}
var sect_armory_level: int = 0
var checkin_days_claimed: int = 0
var checkin_last_day_key: String = ""


var SAVE_PATH_FMT: String = "user://save_slot_%d.json"

const SPIRIT_ROOTS := [
	{
		"id": "metal", "name": "金系天灵根", "short": "金灵根", "color": "#e0bc75",
		"desc": "锋锐剑鸣：掌门与剑修攻击 +8%，剑道功法威力额外提升。",
		"atk_pct": 0.08, "hp_pct": 0.0, "mana_regen_mult": 1.0, "crit_bonus": 0.02, "def_flat": 0, "speed_bonus": 0.0
	},
	{
		"id": "wood", "name": "木系长生根", "short": "木灵根", "color": "#6ca393",
		"desc": "青木长生：全宗气血上限 +10%，战后重伤弟子抢救率 +15%。",
		"atk_pct": 0.0, "hp_pct": 0.10, "mana_regen_mult": 1.0, "crit_bonus": 0.0, "def_flat": 0, "speed_bonus": 0.0, "heal_bonus": 0.15
	},
	{
		"id": "water", "name": "水系玄灵根", "short": "水灵根", "color": "#749aab",
		"desc": "玄水灵动：战场灵力回复 +20%，大地图御风遁速 +8%。",
		"atk_pct": 0.0, "hp_pct": 0.0, "mana_regen_mult": 1.20, "crit_bonus": 0.0, "def_flat": 0, "speed_bonus": 0.08
	},
	{
		"id": "fire", "name": "火系离火根", "short": "火灵根", "color": "#c9574b",
		"desc": "离火焚天：符箓与雷法伤害 +15%，全军暴击率 +6%。",
		"atk_pct": 0.03, "hp_pct": 0.0, "mana_regen_mult": 1.0, "crit_bonus": 0.06, "def_flat": 0, "speed_bonus": 0.0
	},
	{
		"id": "earth", "name": "土系厚土根", "short": "土灵根", "color": "#bfa989",
		"desc": "厚土载物：掌门防御 +4，全军布阵承伤额外降低 6%。",
		"atk_pct": 0.0, "hp_pct": 0.04, "mana_regen_mult": 1.0, "crit_bonus": 0.0, "def_flat": 4, "speed_bonus": 0.0
	}
]

const DESTINIES := [
	{
		"id": "qingyun", "name": "青云剑脉 剑骨丹心", "origin": "南疆青云峰",
		"desc": "宗门招收弟子灵石消耗 -20%，完成除魔悬赏灵石与声望额外 +20%。",
		"recruit_discount": 0.2, "speed_bonus": 0.0, "heal_bonus": 0.0, "loot_bonus": 0.1,
		"start_stones": 1500, "atk_bonus": 4
	},
	{
		"id": "xuangui", "name": "玄龟体脉 不动如山", "origin": "北溟玄龟崖",
		"desc": "麾下全军气血上限 +12%，玄龟护阵承伤再降 10%，擅打持久阵战。",
		"recruit_discount": 0.0, "speed_bonus": 0.0, "heal_bonus": 0.05, "loot_bonus": 0.0,
		"start_stones": 1350, "atk_bonus": 2
	},
	{
		"id": "yaowang", "name": "药王丹脉 妙手回春", "origin": "百草灵谷",
		"desc": "战后重伤弟子额外 15% 抢救归队，开局自带回春丹与九叶灵草。",
		"recruit_discount": 0.0, "speed_bonus": 0.0, "heal_bonus": 0.15, "loot_bonus": 0.0,
		"start_stones": 1400, "atk_bonus": 1
	},
	{
		"id": "tianshi", "name": "天师符脉 雷火降魔", "origin": "龙虎祖庭",
		"desc": "符箓与神通伤害 +18%，对魔道妖兽破阵效率大幅提升。",
		"recruit_discount": 0.0, "speed_bonus": 0.0, "heal_bonus": 0.0, "loot_bonus": 0.15,
		"start_stones": 1450, "atk_bonus": 5
	},
	{
		"id": "wanbao", "name": "万宝商脉 通天灵契", "origin": "天机水陆坊",
		"desc": "开局多带 500 灵石，战后灵材与灵石缴获 +25%。",
		"recruit_discount": 0.1, "speed_bonus": 0.04, "heal_bonus": 0.0, "loot_bonus": 0.25,
		"start_stones": 1950, "atk_bonus": 2
	},
	{
		"id": "beiming", "name": "北冥寒脉 霜松道骨", "origin": "极北霜松岭",
		"desc": "大地图行军遁速 +8%，战后额外抢救 12% 重伤弟子。",
		"recruit_discount": 0.0, "speed_bonus": 0.08, "heal_bonus": 0.12, "loot_bonus": 0.05,
		"start_stones": 1400, "atk_bonus": 3
	}
]

const REALMS := [
	{"id": 0, "name": "练气初期", "req_qi": 100, "hp": 0, "atk": 0, "def": 0},
	{"id": 1, "name": "练气中期", "req_qi": 150, "hp": 60, "atk": 5, "def": 2},
	{"id": 2, "name": "练气后期", "req_qi": 220, "hp": 130, "atk": 11, "def": 4},
	{"id": 3, "name": "筑基初期", "req_qi": 320, "hp": 240, "atk": 19, "def": 8},
	{"id": 4, "name": "筑基后期", "req_qi": 440, "hp": 360, "atk": 28, "def": 12},
	{"id": 5, "name": "金丹初期", "req_qi": 600, "hp": 520, "atk": 40, "def": 17},
	{"id": 6, "name": "金丹圆满", "req_qi": 800, "hp": 720, "atk": 54, "def": 23},
	{"id": 7, "name": "元婴初成", "req_qi": 1100, "hp": 980, "atk": 72, "def": 30},
	{"id": 8, "name": "化神大能", "req_qi": 9999, "hp": 1320, "atk": 96, "def": 40}
]

const UNIT_DEFS := {
	"outer_disciple": {
		"id": "outer_disciple", "name": "外门弟子", "tier": 1, "role": "melee", "range": 38.0,
		"hp": 145, "atk": 18, "def": 6, "speed": 68.0, "interval": 1.0,
		"next": ["inner_sword", "inner_tank", "inner_talisman"], "promo_cost": 18, "promo_xp": 60,
		"desc": "宗门基石，手持制式铁剑，可向内门剑修、体修或符修晋升。"
	},
	"inner_sword": {
		"id": "inner_sword", "name": "内门剑修", "tier": 2, "role": "sword", "range": 170.0,
		"hp": 190, "atk": 32, "def": 9, "speed": 76.0, "interval": 0.92,
		"next": ["outer_elder", "inner_elder"], "promo_cost": 36, "promo_xp": 120,
		"desc": "御使飞剑破敌百步之外，攻速凌厉，是宗门核心输出。"
	},
	"inner_tank": {
		"id": "inner_tank", "name": "内门体修", "tier": 2, "role": "tank", "range": 36.0,
		"hp": 340, "atk": 22, "def": 18, "speed": 62.0, "interval": 1.1,
		"next": ["outer_elder", "guardian_elder"], "promo_cost": 38, "promo_xp": 120,
		"desc": "炼体成钢、手持玄铁重盾，稳坐前排吸收海量妖兽伤害。"
	},
	"inner_talisman": {
		"id": "inner_talisman", "name": "内门符修", "tier": 2, "role": "talisman", "range": 195.0,
		"hp": 165, "atk": 36, "def": 7, "speed": 68.0, "interval": 1.25,
		"next": ["inner_elder"], "promo_cost": 40, "promo_xp": 120,
		"desc": "催动烈阳火符轰击群体敌军，附带范围爆裂溅射。"
	},
	"outer_elder": {
		"id": "outer_elder", "name": "外门长老", "tier": 3, "role": "sword", "range": 150.0,
		"hp": 320, "atk": 44, "def": 16, "speed": 74.0, "interval": 0.88,
		"next": ["guardian_elder"], "promo_cost": 75, "promo_xp": 220,
		"desc": "统率外门精锐，剑法沉稳老练，兼顾近战格挡与御剑斩击。"
	},
	"inner_elder": {
		"id": "inner_elder", "name": "内门长老", "tier": 3, "role": "talisman", "range": 210.0,
		"hp": 290, "atk": 52, "def": 14, "speed": 70.0, "interval": 1.05,
		"next": ["guardian_elder", "ancestor"], "promo_cost": 85, "promo_xp": 240,
		"desc": "精通五行法术与回春丹道，能同时压制敌阵并稳定道心。"
	},
	"guardian_elder": {
		"id": "guardian_elder", "name": "护法长老", "tier": 4, "role": "tank", "range": 52.0,
		"hp": 560, "atk": 58, "def": 28, "speed": 72.0, "interval": 0.95,
		"next": ["ancestor"], "promo_cost": 140, "promo_xp": 360,
		"desc": "宗门护法柱石，气血如渊、罡气护体，阵前可一人敌十。"
	},
	"ancestor": {
		"id": "ancestor", "name": "宗门老祖", "tier": 5, "role": "sword", "range": 220.0,
		"hp": 880, "atk": 88, "def": 34, "speed": 78.0, "interval": 0.8,
		"next": [], "promo_cost": 0, "promo_xp": 9999,
		"desc": "化神期太上长老坐镇，一念万剑出鞘，震慑四方妖邪敌宗。"
	},
	"beast_wolf": {"id": "beast_wolf", "name": "嗜血妖狼", "tier": 1, "role": "melee", "range": 34.0, "hp": 125, "atk": 20, "def": 4, "speed": 88.0, "interval": 0.85},
	"beast_wyrm": {"id": "beast_wyrm", "name": "黑水玄蛟", "tier": 4, "role": "boss", "range": 62.0, "hp": 1450, "atk": 54, "def": 18, "speed": 56.0, "interval": 1.3},
	"demon": {"id": "demon", "name": "血煞魔修", "tier": 2, "role": "melee", "range": 42.0, "hp": 175, "atk": 27, "def": 8, "speed": 74.0, "interval": 0.98},
	"enemy_sect": {"id": "enemy_sect", "name": "赤阳宗弟子", "tier": 2, "role": "sword", "range": 165.0, "hp": 185, "atk": 29, "def": 10, "speed": 70.0, "interval": 1.02},
	"ancient_golem": {"id": "ancient_golem", "name": "上古剑傀儡", "tier": 3, "role": "tank", "range": 48.0, "hp": 480, "atk": 38, "def": 24, "speed": 54.0, "interval": 1.2},
	"boss_tiger": {"id": "boss_tiger", "name": "赤炎妖虎", "tier": 4, "role": "boss", "range": 58.0, "hp": 1280, "atk": 50, "def": 16, "speed": 64.0, "interval": 1.15}
}

# 四大道脉 12 门分阶功法 (共52级构筑，前置解锁+高阶消耗)
const SPELL_DEFS := [
	{"id": "sword_art", "name": "御剑真诀", "path": "剑道", "tier": 1, "req_path_pts": 0, "max_lv": 5, "stone_cost": 45, "qi_cost": 25, "icon": "sword", "desc": "每重提高剑修与掌门飞剑攻击力 +10%。"},
	{"id": "arrow_rain", "name": "万剑剑意", "path": "剑道", "tier": 2, "req_path_pts": 3, "max_lv": 5, "stone_cost": 75, "qi_cost": 45, "icon": "jade_sword", "desc": "每重强化神通【万剑齐发】威力 +18%，并缩短聚气间隔。"},
	{"id": "sword_crit", "name": "太虚剑域", "path": "剑道", "tier": 3, "req_path_pts": 7, "max_lv": 3, "stone_cost": 140, "qi_cost": 90, "req_pages": 1, "icon": "jade_sword", "desc": "绝学：每重全军剑修与掌门暴击率 +7%、暴击伤害 +18%。"},

	{"id": "body_forge", "name": "淬体金身", "path": "体道", "tier": 1, "req_path_pts": 0, "max_lv": 5, "stone_cost": 45, "qi_cost": 25, "icon": "heart", "desc": "每重提高全宗参战弟子 5% 气血上限，掌门额外 +60 气血。"},
	{"id": "iron_armor", "name": "玄甲护脉", "path": "体道", "tier": 2, "req_path_pts": 3, "max_lv": 5, "stone_cost": 75, "qi_cost": 45, "icon": "shield", "desc": "每重提升全宗弟子防御 +3，体修格挡承伤大幅降低。"},
	{"id": "immortal_body", "name": "不灭金刚", "path": "体道", "tier": 3, "req_path_pts": 7, "max_lv": 3, "stone_cost": 140, "qi_cost": 90, "req_pages": 1, "icon": "shield", "desc": "绝学：开战全军获得 12%×重数 护盾气血，战后伤员抢救率 +10%×重数。"},

	{"id": "talisman_art", "name": "离火天符", "path": "符道", "tier": 1, "req_path_pts": 0, "max_lv": 5, "stone_cost": 45, "qi_cost": 25, "icon": "talisman", "desc": "每重提高符修与雷火法术伤害 +12%，溅射范围扩大 8%。"},
	{"id": "five_elements", "name": "五行天雷", "path": "符道", "tier": 2, "req_path_pts": 3, "max_lv": 5, "stone_cost": 75, "qi_cost": 45, "icon": "array", "desc": "每重强化神通【五行天雷】威力 +20%，并附加破甲震慑。"},
	{"id": "burn_curse", "name": "九霄神火咒", "path": "符道", "tier": 3, "req_path_pts": 7, "max_lv": 3, "stone_cost": 140, "qi_cost": 90, "req_pages": 1, "icon": "talisman", "desc": "绝学：符修与掌门神通附带灼烧破甲，使目标额外承伤 +12%×重数。"},

	{"id": "turtle_array", "name": "玄龟古阵", "path": "阵道", "tier": 1, "req_path_pts": 0, "max_lv": 5, "stone_cost": 45, "qi_cost": 25, "icon": "shield", "desc": "每重使古阵与【玄龟固阵】全军承伤额外降低 6%。"},
	{"id": "vein_master", "name": "灵脉聚气", "path": "阵道", "tier": 2, "req_path_pts": 3, "max_lv": 5, "stone_cost": 75, "qi_cost": 45, "icon": "vein", "desc": "每重战场回灵 +14%、大地图遁速 +6%、战后修为 +12%。"},
	{"id": "grand_array", "name": "周天星斗阵", "path": "阵道", "tier": 3, "req_path_pts": 7, "max_lv": 3, "stone_cost": 140, "qi_cost": 90, "req_pages": 1, "icon": "array", "desc": "绝学：开战初始灵力 +12×重数，阵法全军攻防额外 +6%×重数。"}
]

# 5 大本命法位 (weapon / array / robe / pet / talisman) + 丹药 + 灵材
const ITEM_DEFS := {
	"cloud_tea": {"id": "cloud_tea", "name": "云雾灵茶", "desc": "浮云山门的特产", "slot": "material", "cat": "trade", "price": 100},
	"crimson_ore": {"id": "crimson_ore", "name": "赤阳玄铁", "desc": "落霞灵脉的特产", "slot": "material", "cat": "trade", "price": 120},
	"jade_honey": {"id": "jade_honey", "name": "灵泉百花蜜", "desc": "青云坊市的特产", "slot": "material", "cat": "trade", "price": 90},
	"frost_silk": {"id": "frost_silk", "name": "霜华冰蚕丝", "desc": "霜华仙城的特产", "slot": "material", "cat": "trade", "price": 140},
	"iron_sword": {"id": "iron_sword", "name": "青锋法剑", "slot": "weapon", "cat": "artifact", "rarity": "法宝", "icon": "sword", "atk": 12, "def": 0, "hp": 0, "price": 180, "desc": "下品法器，剑身镌刻聚灵纹，掌门攻击 +12。"},
	"jade_sword": {"id": "jade_sword", "name": "碧霄灵剑", "slot": "weapon", "cat": "artifact", "rarity": "灵宝", "icon": "jade_sword", "atk": 26, "def": 2, "hp": 25, "price": 460, "desc": "中品灵器，御剑如虹，掌门攻击 +26、气血 +25。"},
	"iron_shield": {"id": "iron_shield", "name": "玄龟阵盾", "slot": "array", "cat": "artifact", "rarity": "法宝", "icon": "shield", "atk": 0, "def": 10, "hp": 65, "price": 200, "desc": "护阵盾宝，可抵御妖兽扑杀，防御 +10、气血 +65。"},
	"array_plate": {"id": "array_plate", "name": "八卦阵盘", "slot": "array", "cat": "artifact", "rarity": "灵宝", "icon": "array", "atk": 8, "def": 9, "hp": 55, "price": 340, "desc": "布阵核心法宝，稳固全军阵纹，攻 +8 防 +9 血 +55。"},
	"cloud_robe": {"id": "cloud_robe", "name": "浮云道袍", "slot": "robe", "cat": "artifact", "rarity": "法宝", "icon": "robe", "atk": 0, "def": 8, "hp": 80, "price": 220, "desc": "青玉蚕丝织就的宗门法袍，防御 +8、气血 +80。"},
	"wind_robe": {"id": "wind_robe", "name": "御风仙衣", "slot": "robe", "cat": "artifact", "rarity": "灵宝", "icon": "robe", "atk": 4, "def": 13, "hp": 120, "price": 420, "desc": "轻若流云的仙家法衣，攻 +4 防 +13 血 +120。"},
	"spirit_pet": {"id": "spirit_pet", "name": "青鸾灵雏", "slot": "pet", "cat": "artifact", "rarity": "灵宝", "icon": "heart", "atk": 10, "def": 3, "hp": 55, "price": 420, "desc": "护道灵兽，随掌门征战四方，攻击 +10、气血 +55。"},
	"fire_talisman": {"id": "fire_talisman", "name": "烈阳镇魂符", "slot": "talisman", "cat": "artifact", "rarity": "灵宝", "icon": "talisman", "atk": 16, "def": 3, "hp": 20, "price": 280, "desc": "蕴含离火真元的本命符宝，神通威力与暴击显著提升。"},
	"heal_pill": {"id": "heal_pill", "name": "回春养脉丹", "slot": "consumable", "cat": "pill", "rarity": "丹药", "icon": "pill", "atk": 0, "def": 0, "hp": 0, "price": 45, "desc": "治愈至多 3 名重伤弟子，并稳固宗门道心 +6。"},
	"calm_pill": {"id": "calm_pill", "name": "清心宁神丹", "slot": "consumable", "cat": "pill", "rarity": "丹药", "icon": "pill", "atk": 0, "def": 0, "hp": 0, "price": 60, "desc": "驱散心魔杂念，宗门道心大幅提升 +18。"},
	"qi_pill": {"id": "qi_pill", "name": "聚气破境丹", "slot": "consumable", "cat": "pill", "rarity": "丹药", "icon": "lotus", "atk": 0, "def": 0, "hp": 0, "price": 110, "desc": "服用立增 90 点修为，助掌门早日破境。"},
	"trib_pill": {"id": "trib_pill", "name": "天劫护脉丹", "slot": "consumable", "cat": "pill", "rarity": "丹药", "icon": "tribulation", "atk": 0, "def": 0, "hp": 0, "price": 160, "desc": "大境界渡劫时使用，可护住心脉并提升渡劫成功率 +20%。"},
	"revive_pill": {"id": "revive_pill", "name": "九转还魂丹", "slot": "consumable", "cat": "pill", "rarity": "丹药", "icon": "lotus", "atk": 0, "def": 0, "hp": 0, "price": 190, "desc": "服用可瞬间治愈全宗重伤弟子，并使宗门道心 +15。"},
	"spirit_herb": {"id": "spirit_herb", "name": "九叶灵草", "slot": "material", "cat": "material", "rarity": "灵材", "icon": "herb", "atk": 0, "def": 0, "hp": 0, "price": 28, "desc": "山野灵脉孕育的仙草，炼制回春丹与温养法宝必备。"},
	"wolf_fang": {"id": "wolf_fang", "name": "妖狼利齿", "slot": "material", "cat": "material", "rarity": "灵材", "icon": "sword", "atk": 0, "def": 0, "hp": 0, "price": 32, "desc": "黑风妖狼精魄所凝，可用于祭炼法宝或炼制清心丹。"},
	"blood_core": {"id": "blood_core", "name": "凝煞丹核", "slot": "material", "cat": "material", "rarity": "灵材", "icon": "talisman", "atk": 0, "def": 0, "hp": 0, "price": 75, "desc": "魔修或妖兽首领内丹，炼制聚气破境丹与高阶祭炼之宝。"}
}

const ALCHEMY_RECIPES := [
	{"id": "heal_pill", "name": "回春养脉丹", "mat_id": "spirit_herb", "mat_cnt": 1, "stone_cost": 25, "req_lv": 1, "desc": "治愈伤员 3 名，道心 +6"},
	{"id": "calm_pill", "name": "清心宁神丹", "mat_id": "wolf_fang", "mat_cnt": 1, "stone_cost": 35, "req_lv": 1, "desc": "驱散心魔，道心 +18"},
	{"id": "qi_pill", "name": "聚气破境丹", "mat_id": "blood_core", "mat_cnt": 1, "stone_cost": 60, "req_lv": 1, "desc": "修为 +90，加速破境"},
	{"id": "trib_pill", "name": "天劫护脉丹", "mat_id": "blood_core", "mat_cnt": 1, "stone_cost": 80, "req_lv": 2, "desc": "大境界渡劫成功率 +20%"},
	{"id": "revive_pill", "name": "九转还魂丹", "mat_id": "blood_core", "mat_cnt": 1, "stone_cost": 100, "req_lv": 3, "desc": "治愈全宗伤员，道心 +15"}
]

const SECT_HALL_DEFS := [
	{"id": "spirit_array", "name": "聚灵大阵", "max_lv": 3, "icon": "array", "desc": "第1重起每日产出 35×重数 灵石与 18×重数 修为，战场初始灵力+10×重数；第2/3重额外提供渡劫率+5%/+10%。"},
	{"id": "alchemy_pavilion", "name": "炼丹阁", "max_lv": 3, "icon": "furnace", "desc": "每重降低炼丹灵石消耗 15%；第2重解锁天劫护脉丹，第3重解锁九转还魂丹。"},
	{"id": "preach_hall", "name": "传功堂", "max_lv": 3, "icon": "lotus", "desc": "每重战后弟子历练 +15%；第2重解锁直接招收内门体修与内门符修。"},
	{"id": "sword_tomb", "name": "护山剑冢", "max_lv": 3, "icon": "sword", "desc": "弟子可入冢借剑温养剑意，每重全宗参战攻击 +6%。"}
]

const WORLD_EVENTS := [
	{
		"id": "ev_sword_stele", "title": "上古剑冢残碑",
		"story": "行军途经一处荒废古崖，半截青石剑碑隐隐发出剑鸣，碑面刻有残缺剑意。",
		"choices": [
			{"label": "静心参悟碑中剑意 (修为 +55, 道心 +5)", "req_stones": 0},
			{"label": "以灵石温养碑魂悟道 (耗 60 灵石, 悟道点 +1)", "req_stones": 60},
			{"label": "拾取守墓妖狼遗落的利齿 (妖狼利齿×2)", "req_stones": 0}
		]
	},
	{
		"id": "ev_alchemy_cave", "title": "陨落丹修洞府",
		"story": "山涧石壁后露出一座尘封石室，丹架上尚存数瓶完好灵丹与九叶灵草。",
		"choices": [
			{"label": "收取架上灵草灵丹 (九叶灵草×2, 回春丹×1)", "req_stones": 0},
			{"label": "拜祭前辈遗骸再寻秘藏 (道心 +10, 灵石 +90)", "req_stones": 0}
		]
	},
	{
		"id": "ev_spirit_spring", "title": "灵泉秘眼涌现",
		"story": "林间地脉忽有灵雾喷涌，一泓清澈灵泉汩汩冒出浓郁天地灵气。",
		"choices": [
			{"label": "率弟子打坐汲取灵气 (修为 +70, 治愈全宗伤员)", "req_stones": 0},
			{"label": "采撷泉畔灵草 (九叶灵草×3, 灵石 +60)", "req_stones": 0}
		]
	},
	{
		"id": "ev_rogue_market", "title": "散修黑市奇珍",
		"story": "一名斗笠散修拦路兜售几件来历神秘的灵宝与内丹，开价颇为干脆。",
		"choices": [
			{"label": "购入凝煞丹核与灵草 (耗 90 灵石, 凝煞丹核×1, 九叶灵草×2)", "req_stones": 90},
			{"label": "切磋换取修炼心得 (修为 +45, 弟子历练 +40)", "req_stones": 0}
		]
	},
	{
		"id": "ev_heart_mirror", "title": "心魔古镜试炼",
		"story": "古道旁一面青铜古镜无风自鸣，镜中映出宗门兴衰幻象，考验修士道心。",
		"choices": [
			{"label": "直面心魔稳守本心 (道心 +16, 修为 +35)", "req_stones": 0},
			{"label": "以法剑震碎幻镜 (灵石 +110, 妖狼利齿×1)", "req_stones": 0}
		]
	},
	{
		"id": "ev_young_beast", "title": "灵禽落难择主",
		"story": "一只羽翼带伤的灵禽跌落松枝，似受妖气侵袭，正向宗门队伍发出清鸣。",
		"choices": [
			{"label": "耗费灵石以灵药救治 (耗 50 灵石, 声望 +5, 道心 +12)", "req_stones": 50},
			{"label": "采灵果安抚后放归山林 (修为 +40, 九叶灵草×1)", "req_stones": 0}
		]
	}
]

const ARRAY_DEFS := {
	"xuangui": {"id": "xuangui", "name": "玄龟守元阵", "short": "玄龟阵", "desc": "全军承伤 -18%，体修前排结壁护道"},
	"qinglian": {"id": "qinglian", "name": "青莲剑阵", "short": "青莲阵", "desc": "剑修与掌门攻速 +15%，攻击 +8%"},
	"bagua": {"id": "bagua", "name": "八卦两仪阵", "short": "八卦阵", "desc": "远程剑修符修伤害 +12%，射程 +18"},
	"wuxing": {"id": "wuxing", "name": "五行散灵阵", "short": "五行阵", "desc": "分散站位，范围妖术伤害 -30%"},
	"pojun": {"id": "pojun", "name": "破军锥锋阵", "short": "破军阵", "desc": "全军破甲 +15%，暴击率 +12%"}
}

const SECT_RANK_DEFS := [
	{"rank": 1, "name": "练气宗门", "max_disciples": 3, "req_stones": 0, "req_tower": 0, "req_realm_cnt": 0, "req_realm_idx": 0, "atk_pct": 0.0, "hp_pct": 0.0},
	{"rank": 2, "name": "筑基宗门", "max_disciples": 5, "req_stones": 450, "req_tower": 3, "req_realm_cnt": 1, "req_realm_idx": 2, "atk_pct": 0.08, "hp_pct": 0.08},
	{"rank": 3, "name": "金丹宗门", "max_disciples": 6, "req_stones": 950, "req_tower": 6, "req_realm_cnt": 2, "req_realm_idx": 3, "atk_pct": 0.16, "hp_pct": 0.16},
	{"rank": 4, "name": "元婴圣地", "max_disciples": 8, "req_stones": 1800, "req_tower": 9, "req_realm_cnt": 3, "req_realm_idx": 4, "atk_pct": 0.28, "hp_pct": 0.28}
]

const DISCIPLE_TRAITS := [
	{"id": "sword_bone", "name": "天生剑骨", "desc": "全宗剑修与掌门攻击 +5%", "key": "atk_pct", "val": 0.05},
	{"id": "alchemy_genius", "name": "丹道奇才", "desc": "全宗炼丹灵石消耗 -10%", "key": "alchemy_disc", "val": 0.10},
	{"id": "spirit_pet", "name": "灵脉宠儿", "desc": "战场自然回灵 +8%", "key": "mana_pct", "val": 0.08},
	{"id": "iron_bone", "name": "铜皮铁骨", "desc": "全宗参战弟子防御 +3", "key": "def_flat", "val": 3.0},
	{"id": "star_destiny", "name": "天枢星命", "desc": "全宗战后修为与历练 +12%", "key": "qi_pct", "val": 0.12},
	{"id": "pure_heart", "name": "赤子道心", "desc": "全宗气血上限 +6%", "key": "hp_pct", "val": 0.06}
]

const AD_LIMITS := {"battle_double": 5, "free_five_dice": 2, "tribulation_boost": 3, "tower_reroll": 5, "tower_revive": 2, "supply_gift": 3, "full_heal": 3, "beauty_dual_reset": 2}

const DICE_COST := 60
const DICE_MAX := 5

const RECRUIT_TALENT_TIERS := [
	{"id": "blue", "name": "蓝品 凡骨灵脉", "short": "蓝品", "min_sum": 1, "max_sum": 9, "color_hex": "#6eb5ff", "can_inner": false, "bonus_qi": 0, "bonus_rep": 0, "bonus_pts": 0, "desc": "根骨平稳，可先拜入外门打磨修行"},
	{"id": "purple", "name": "紫品 上乘灵骨", "short": "紫品", "min_sum": 10, "max_sum": 16, "color_hex": "#c586ff", "can_inner": true, "bonus_qi": 15, "bonus_rep": 1, "bonus_pts": 0, "desc": "资质不俗，可直入内门亦可在外门历练"},
	{"id": "gold", "name": "金品 天骄道体", "short": "金品", "min_sum": 17, "max_sum": 22, "color_hex": "#f2c96b", "can_inner": true, "bonus_qi": 45, "bonus_rep": 3, "bonus_pts": 0, "desc": "罕见天骄道体，入宗即赠修为 +45 声望 +3"},
	{"id": "red", "name": "红品 绝世仙姿", "short": "红品", "min_sum": 23, "max_sum": 30, "color_hex": "#ff665c", "can_inner": true, "bonus_qi": 90, "bonus_rep": 6, "bonus_pts": 1, "desc": "万年难遇仙姿，入宗即赠修为 +90 声望 +6 悟道点 +1"}
]

const BEAUTY_DEFS := [
	{
		"id": "su_qingli", "name": "苏清璃", "title": "青云冷月剑仙",
		"portrait": "portrait_su_qingli", "bonded_portrait": "portrait_su_qingli_bonded",
		"meet_story_id": "story_meet_su_qingli", "bond_story_id": "story_bond_su_qingli",
		"unlock_type": "power_stones", "req_power": 2800, "unlock_cost": 160,
		"unlock_desc": "先完成初遇相识剧情，且全宗战力达 2800、备 160 灵石剑礼方可结缘",
		"aura_desc": "剑修与掌门攻击 +10% 暴击率 +5%",
		"skill_name": "冷月霜华剑", "skill_desc": "降下冰魄剑雨对全体敌军造成高额伤害并减速 35%",
		"aura_stats": {"atk_pct": 0.10, "crit_bonus": 0.05, "hp_pct": 0.0, "mana_pct": 0.0}
	},
	{
		"id": "yun_zhi", "name": "云芷", "title": "百草灵谷圣女",
		"portrait": "portrait_yun_zhi", "bonded_portrait": "portrait_yun_zhi_bonded",
		"meet_story_id": "story_meet_yun_zhi", "bond_story_id": "story_bond_yun_zhi",
		"unlock_type": "alchemy_stones", "req_alchemy": 2, "unlock_cost": 420,
		"unlock_desc": "先完成相识剧情，山门炼丹达 2 次并备 420 灵石灵礼方可结缘",
		"aura_desc": "全宗气血上限 +12% 战后伤员抢救 +12%",
		"skill_name": "青木回春雨", "skill_desc": "瞬间治愈全宗友军 22% 气血并提升道心与防线韧性",
		"aura_stats": {"atk_pct": 0.0, "crit_bonus": 0.0, "hp_pct": 0.12, "mana_pct": 0.0, "heal_bonus": 0.12}
	},
	{
		"id": "lin_wanzhao", "name": "林晚照", "title": "天机星阵传人",
		"portrait": "portrait_lin_wanzhao", "bonded_portrait": "portrait_lin_wanzhao_bonded",
		"meet_story_id": "story_meet_lin_wanzhao", "bond_story_id": "story_bond_lin_wanzhao",
		"unlock_type": "tower_stones", "unlock_floor": 4, "unlock_cost": 300,
		"unlock_desc": "先完成相识剧情，通关镇妖古塔第 4 层并备 300 灵石方可结缘",
		"aura_desc": "战场回灵速度 +22% 神通伤害 +12%",
		"skill_name": "周天星锁阵", "skill_desc": "星光锁链定身全体敌军 2.2 秒并立即恢复 35 灵力",
		"aura_stats": {"atk_pct": 0.04, "crit_bonus": 0.0, "hp_pct": 0.0, "mana_pct": 0.22, "spell_pct": 0.12}
	},
	{
		"id": "bai_yaoyao", "name": "白夭夭", "title": "青丘九尾灵狐",
		"portrait": "portrait_bai_yaoyao", "bonded_portrait": "portrait_bai_yaoyao_bonded",
		"meet_story_id": "story_meet_bai_yaoyao", "bond_story_id": "story_bond_bai_yaoyao",
		"unlock_type": "token_realm", "unlock_tokens": 3, "req_realm_idx": 3,
		"unlock_desc": "先完成相识剧情，掌门达筑基初期且备 3 枚同心玉佩方可结缘",
		"aura_desc": "全军攻击 +8% 暴击率 +10% 掉落灵石 +15%",
		"skill_name": "红莲狐火祭", "skill_desc": "召唤青丘狐火焚烧敌阵造成重创并震碎敌军护甲",
		"aura_stats": {"atk_pct": 0.08, "crit_bonus": 0.10, "hp_pct": 0.04, "mana_pct": 0.08}
	}
]

const TOWER_MODIFIERS := {
	"thunder_domain": {"id": "thunder_domain", "name": "天雷劫域", "desc": "每隔 5 秒随机落下九霄劫雷劈击场上目标", "color": "#a88cd6"},
	"frost_mire": {"id": "frost_mire", "name": "玄冰寒潭", "desc": "双方移速降低 20%，我方符箓法术伤害 +25%", "color": "#749aab"},
	"blood_mist": {"id": "blood_mist", "name": "血煞迷雾", "desc": "妖邪攻击附带 15% 吸血，我方击杀可额外回灵", "color": "#c9574b"},
	"sword_echo": {"id": "sword_echo", "name": "剑冢回响", "desc": "剑气激荡，全军剑修与掌门暴击率翻倍", "color": "#e0bc75"},
	"spirit_surge": {"id": "spirit_surge", "name": "灵气潮汐", "desc": "塔内灵力奔涌，战场自然回灵速度翻倍", "color": "#6ca393"},
	"iron_seal": {"id": "iron_seal", "name": "古阵镇压", "desc": "妖邪皮糙肉厚防御 +6，我方破甲伤害额外提升", "color": "#bfa989"}
}

const TOWER_BLESSINGS := [
	{"id": "b_sword_qi", "name": "青锋剑骨", "rarity": "良品", "path": "剑道", "desc": "剑修与掌门攻击 +18%", "key": "sword_atk_pct", "val": 0.18},
	{"id": "b_sword_spd", "name": "御风连斩", "rarity": "珍品", "path": "剑道", "desc": "全军攻击速度 +20%", "key": "atk_spd_pct", "val": 0.20},
	{"id": "b_sword_crit", "name": "太虚剑意", "rarity": "绝品", "path": "剑道", "desc": "暴击率 +18%，暴击伤害 +35%", "key": "crit_pair", "val": 0.18},
	{"id": "b_body_hp", "name": "玄龟真血", "rarity": "良品", "path": "体道", "desc": "全军气血上限 +22%", "key": "hp_pct", "val": 0.22},
	{"id": "b_body_shield", "name": "不动金钟", "rarity": "珍品", "path": "体道", "desc": "开战全军获得 25% 护盾气血", "key": "shield_pct", "val": 0.25},
	{"id": "b_body_thorn", "name": "反震罡气", "rarity": "绝品", "path": "体道", "desc": "全军防御 +10 且受击反弹 25% 伤害", "key": "thorns", "val": 0.25},
	{"id": "b_tal_dmg", "name": "离火焚阵", "rarity": "良品", "path": "符道", "desc": "符修与神通伤害 +24%", "key": "spell_pct", "val": 0.24},
	{"id": "b_tal_blast", "name": "天雷引爆", "rarity": "珍品", "path": "符道", "desc": "施放法旨神通时额外劈落一道天雷", "key": "extra_thunder", "val": 1.0},
	{"id": "b_tal_cost", "name": "道法自然", "rarity": "绝品", "path": "符道", "desc": "法旨灵力消耗降低 30%", "key": "mana_cost_disc", "val": 0.30},
	{"id": "b_arr_mana", "name": "聚灵泉眼", "rarity": "良品", "path": "阵道", "desc": "战场回灵速度 +35%", "key": "mana_pct", "val": 0.35},
	{"id": "b_arr_start", "name": "先声夺人", "rarity": "珍品", "path": "阵道", "desc": "开战初始灵力直接 +40", "key": "start_mana", "val": 40.0},
	{"id": "b_arr_kill", "name": "噬灵古阵", "rarity": "绝品", "path": "阵道", "desc": "每斩杀 1 名敌人恢复 10 点灵力", "key": "kill_mana", "val": 10.0},
	{"id": "b_beauty_cd", "name": "仙侣同心", "rarity": "珍品", "path": "红颜", "desc": "红颜同心援护技冷却缩减 35% 且威力 +30%", "key": "beauty_boost", "val": 0.35},
	{"id": "b_leader_cd", "name": "宗主神威", "rarity": "珍品", "path": "剑道", "desc": "掌门绝学冷却缩减 30% 且伤害 +35%", "key": "leader_boost", "val": 0.30},
	{"id": "b_all_atk", "name": "斗战圣意", "rarity": "良品", "path": "通用", "desc": "全军攻击 +15%", "key": "all_atk_pct", "val": 0.15},
	{"id": "b_all_def", "name": "山河固垒", "rarity": "良品", "path": "通用", "desc": "全军防御 +6", "key": "all_def_flat", "val": 6.0},
	{"id": "b_loot", "name": "天机寻宝", "rarity": "良品", "path": "通用", "desc": "本趟古塔灵石与残页收获 +30%", "key": "tower_loot_pct", "val": 0.30},
	{"id": "b_vamp", "name": "长生汲灵", "rarity": "绝品", "path": "体道", "desc": "全军每次普攻吸取 12% 造成伤害的气血", "key": "lifesteal", "val": 0.12}
]

const TOWER_EVENTS := [
	{
		"id": "tev_stele", "title": "古塔残破剑碑",
		"story": "塔壁一角立着布满剑痕的黑石碑，隐有锋锐剑意透石而出。",
		"choices": [
			{"label": "以神识强行参悟 (获得 1 次天道赐福, 耗 6 点道心)", "type": "blessing_cost_heart"},
			{"label": "取走碑座灵晶 (灵石 +120, 修为 +45)", "type": "stones_qi"}
		]
	},
	{
		"id": "tev_cauldron", "title": "镇妖废丹炉",
		"story": "一尊半倾的青铜丹炉中尚余几缕灵火，炉底似藏有古修遗丹。",
		"choices": [
			{"label": "收服炉心残丹 (治愈全军伤员, 道心 +10)", "type": "heal_heart"},
			{"label": "拆解炉壁阵纹 (悟道残页 +1, 灵石 +80)", "type": "page_stones"}
		]
	},
	{
		"id": "tev_shrine", "title": "红颜灵犀残影",
		"story": "塔内灵气映照出一缕淡淡仙姿灵光，似与宗门红颜有所感应。",
		"choices": [
			{"label": "凝练同心信物 (同心玉佩 +1, 灵石 +60)", "type": "token_stones"},
			{"label": "借灵犀稳固道心 (道心 +15, 修为 +60)", "type": "heart_qi"}
		]
	}
]

const TRADE_LOCATIONS: Dictionary = {
	"fuyun_gate": {"name": "浮云山门", "specialty": "cloud_tea", "scarce": "frost_silk"},
	"qingyun_market": {"name": "青云坊市", "specialty": "jade_honey", "scarce": "cloud_tea"},
	"luoxia_vein": {"name": "落霞灵脉", "specialty": "crimson_ore", "scarce": "jade_honey"},
	"frost_city": {"name": "霜华仙城", "specialty": "frost_silk", "scarce": "crimson_ore"}
}
const FACTIONS: Dictionary = {
	"qingyun_guild": {"name": "青云商会", "loc_id": "qingyun_market", "init": 15},
	"frost_pavilion": {"name": "霜华剑阁", "loc_id": "frost_city", "init": 5},
	"chiyang_sect": {"name": "赤阳宗", "loc_id": "", "init": -25},
	"blood_sect": {"name": "血煞门", "loc_id": "", "init": -45}
}
var faction_relations: Dictionary = {}
var win_streak: int = 0

const TRADE_GOODS: Array = ["cloud_tea", "crimson_ore", "jade_honey", "frost_silk"]
var trade_stocks: Dictionary = {}
var trade_price_factors: Dictionary = {}
var trade_count: int = 0
var claimed_goal_ids: Array = []
var promoted_inner_count: int = 0
var dao_pages: int = 2
var love_tokens: int = 2
var sect_rank: int = 1
var sect_prestige: int = 0
var tower_best_floor: int = 0
var lineage_disciples: Array[Dictionary] = []
var ad_daily_counts: Dictionary = {}
var ad_tribulation_boost: bool = false
var beauties_state: Dictionary = {}
var active_beauty_id: String = "su_qingli"
var active_tower_run: Dictionary = {}
var last_battle_won: bool = true
var seen_stories: Array[String] = []
var alchemy_count: int = 0
var market_prices: Dictionary = {"spirit_herb": 1.0, "wolf_fang": 1.0, "blood_core": 1.0}
var enemy_respawns: Array[Dictionary] = []
var pending_recruit_res: Dictionary = {}
var sect_roster: Array[Dictionary] = []
var _next_roster_id: int = 1

var player_name: String = "清虚道长"
var player_title: String = "浮云宗 少宗主"
var player_gender: String = "male"

var spirit_root: Dictionary = SPIRIT_ROOTS[0]
var destiny: Dictionary = DESTINIES[0]

var spirit_stones: int = 1500
var dao_heart: int = 76
var reputation: int = 5
var realm_idx: int = 0
var cultivation_qi: int = 40
var skill_points: int = 2
var day_minutes: int = 6 * 60 + 30
var day_count: int = 15
var month_count: int = 3
var year_count: int = 618

var chronicle: Array[String] = []
var spell_levels: Dictionary = {}

# 5 大本命法位
var equipped := {
	"weapon": "iron_sword",
	"array": "",
	"robe": "cloud_robe",
	"pet": "",
	"talisman": ""
}
var artifact_refine := {
	"weapon": 0,
	"array": 0,
	"robe": 0,
	"pet": 0,
	"talisman": 0
}
var inventory: Array[Dictionary] = []
var squads: Array[Dictionary] = [] # [{unit_id, count, wounded, xp}]

var world_pos := Vector2(560, 420)
var world_target := Vector2(560, 420)
var world_paused: bool = false
var world_speed: float = 1.0
var camping_minutes: float = 0.0
var world_wave: int = 1

var settlements: Array[Dictionary] = []
var world_enemies: Array[Dictionary] = []
var bounties: Array[Dictionary] = []
var world_caravans: Array = []
var vein_raid_event: Dictionary = {}
var tutorial_done: bool = false
var rumors: Array[String] = []
var controlled_veins: Dictionary = {} # vein_id -> {claimed: bool, stored_stones: int, stored_qi: int}
var sect_halls: Dictionary = {
	"spirit_array": 1,
	"alchemy_pavilion": 1,
	"preach_hall": 1,
	"sword_tomb": 1
}
var tribulation_pity: int = 0

var formation_presets := {
	"auto_reuse": false,
	"slot1": {},
	"slot2": {},
	"last": {}
}

var quests := {
	"recruit_10": true,
	"craft_pill": false,
	"first_win": false,
	"breakthrough": false,
	"finish_bounty": false
}

func _ready() -> void:
	new_game_defaults()

func new_game_defaults() -> void:
	strongholds = {
	 "chiyang_outpost": {"id": "chiyang_outpost", "name": "赤阳前哨", "faction_id": "chiyang_sect", "owner": "enemy", "pos": Vector2(1060, 175), "power": 3200, "daily_stones": 95, "daily_qi": 35, "garrison_id": "", "stored_stones": 0, "stored_qi": 0},
	 "blood_stronghold": {"id": "blood_stronghold", "name": "血煞分舵", "faction_id": "blood_sect", "owner": "enemy", "pos": Vector2(980, 560), "power": 4400, "daily_stones": 140, "daily_qi": 55, "garrison_id": "", "stored_stones": 0, "stored_qi": 0}
	}
	sect_armory_level = 0
	checkin_days_claimed = 0
	checkin_last_day_key = ""
	faction_relations = {}
	for fid in FACTIONS:
		faction_relations[fid] = int(FACTIONS[fid]["init"])
	win_streak = 0
	trade_count = 0
	claimed_goal_ids = []
	promoted_inner_count = 0
	_refresh_trade()
	ad_daily_counts = {}
	ad_tribulation_boost = false
	tutorial_done = false
	spirit_stones = int(destiny.get("start_stones", 1500))
	dao_heart = 76
	reputation = 5
	realm_idx = 0
	cultivation_qi = 45
	skill_points = 3
	dao_pages = 2
	love_tokens = 2
	sect_rank = 1
	sect_prestige = 0
	tower_best_floor = 0
	active_beauty_id = "su_qingli"
	active_tower_run = {}
	last_battle_won = true
	seen_stories = []
	alchemy_count = 0
	enemy_respawns = []
	pending_recruit_res = {}
	refresh_market_prices()

	lineage_disciples = [
		{
			"id": "d_qingyu", "name": "林青羽", "role": "sword", "root_id": "metal",
			"realm_idx": 1, "aptitude": 86, "trait_id": "sword_bone",
			"master_id": "leader", "age": 19, "lifespan": 160
		},
		{
			"id": "d_shuying", "name": "沈疏影", "role": "talisman", "root_id": "fire",
			"realm_idx": 1, "aptitude": 82, "trait_id": "spirit_pet",
			"master_id": "leader", "age": 18, "lifespan": 150
		}
	]
	beauties_state = {
		"su_qingli": {"met": false, "unlocked": false, "affinity": 0, "dual_day": -1, "bonded_story_done": false, "use_bonded_skin": false},
		"yun_zhi": {"met": false, "unlocked": false, "affinity": 0, "dual_day": -1, "bonded_story_done": false, "use_bonded_skin": false},
		"lin_wanzhao": {"met": false, "unlocked": false, "affinity": 0, "dual_day": -1, "bonded_story_done": false, "use_bonded_skin": false},
		"bai_yaoyao": {"met": false, "unlocked": false, "affinity": 0, "dual_day": -1, "bonded_story_done": false, "use_bonded_skin": false}
	}
	day_minutes = 6 * 60 + 30
	day_count = 15
	month_count = 3
	year_count = 618
	camping_minutes = 0.0
	world_wave = 1

	spell_levels.clear()
	for s in SPELL_DEFS:
		spell_levels[s.id] = 0
	spell_levels["sword_art"] = 1

	equipped = {
		"weapon": "iron_sword",
		"array": "",
		"robe": "cloud_robe",
		"pet": "",
		"talisman": ""
	}
	artifact_refine = {"weapon": 0, "array": 0, "robe": 0, "pet": 0, "talisman": 0}
	inventory = [
		{"item_id": "heal_pill", "count": 3},
		{"item_id": "calm_pill", "count": 1},
		{"item_id": "spirit_herb", "count": 3},
		{"item_id": "wolf_fang", "count": 2}
	]
	if destiny.id == "yaowang":
		inventory[0].count += 2
		inventory[2].count += 2

	squads = [
		{"unit_id": "outer_disciple", "count": 6, "wounded": 0, "xp": 0},
		{"unit_id": "inner_sword", "count": 3, "wounded": 0, "xp": 30},
		{"unit_id": "inner_tank", "count": 2, "wounded": 0, "xp": 20}
	]
	sect_roster.clear()
	_next_roster_id = 1
	for i in range(6):
		var t_id := "purple" if i < 2 else "blue"
		sect_roster.append(_make_roster_disciple("outer_disciple", "", t_id))
	for i in range(3):
		sect_roster.append(_make_roster_disciple("inner_sword", "", "purple" if i < 2 else "gold"))
	for i in range(2):
		sect_roster.append(_make_roster_disciple("inner_tank", "", "purple"))
	sync_squads_from_roster()
	quests = {"recruit_10": true, "craft_pill": false, "first_win": false, "breakthrough": false, "finish_bounty": false}
	controlled_veins = {"luoxia_vein": {"claimed": false, "stored_stones": 0, "stored_qi": 0}}
	sect_halls = {"spirit_array": 1, "alchemy_pavilion": 1, "preach_hall": 1, "sword_tomb": 1}
	tribulation_pity = 0
	chronicle = ["[启程] 身怀%s踏出%s，立志重兴浮云宗山门。" % [spirit_root.name, destiny.origin]]

	_init_world()
	init_world_caravans()
	vein_raid_event = {}
	_rotate_daily_bounties()
	state_changed.emit()

func _init_world() -> void:
	world_pos = Vector2(560, 420)
	world_target = world_pos
	world_paused = false
	settlements = [
		{"id": "fuyun", "name": "浮云山门", "type": "sect", "pos": Vector2(560, 420), "desc": "浮云宗祖庭道场，内设收徒堂、炼丹房与护山灵泉。"},
		{"id": "qingyun_market", "name": "青云坊市", "type": "market", "pos": Vector2(960, 260), "desc": "散修云集的山麓坊市，珍宝阁与除魔悬赏榜人声鼎沸。"},
		{"id": "luoxia_vein", "name": "落霞灵脉", "type": "vein", "pos": Vector2(360, 520), "desc": "九州灵气交汇的上古泉眼，清剿附近妖邪后可设阵聚灵。"},
		{"id": "shuanghua", "name": "霜华仙城", "type": "city", "pos": Vector2(1380, 560), "desc": "北境修仙重镇，高阶灵宝与除魔重赏聚集之所。"}
	]
	bounties = [
		{"id": "b1", "title": "清剿黑风岭妖狼", "target_id": "e1", "reward": 180, "rep": 4, "accepted": false, "done": false},
		{"id": "b2", "title": "驱逐血煞门劫修", "target_id": "e2", "reward": 260, "rep": 6, "accepted": false, "done": false},
		{"id": "b3", "title": "讨伐寒潭黑水玄蛟", "target_id": "e4", "reward": 480, "rep": 10, "accepted": false, "done": false}
	]
	rumors = [
		"青云坊市茶客：近来黑风岭妖狼盘踞落霞灵脉外围，清剿后便可设下护脉符阵。",
		"赤阳宗外门频频越界巡山，似乎在抢夺上古八卦阵盘遗迹。",
		"寒潭深处黑水玄蛟现世，若有玄龟守元阵护持，未尝不可一战。"
	]
	spawn_world_enemies()

func spawn_world_enemies() -> void:
	world_enemies.clear()
	for eid in ["e1", "e6", "e2", "e3", "e4", "e5"]:
		_spawn_enemy_from_template(eid, false)

func _world_enemy_templates() -> Array[Dictionary]:
	var wscale: float = 1.0 + float(world_wave - 1) * 0.18
	var extra: int = mini(4, world_wave - 1)
	var templates: Array[Dictionary] = [
		{
			"id": "e1", "tier_scale": 0.85, "respawn_days": 1, "name": "黑风岭妖狼群", "faction": "妖兽", "role_key": "beast_wolf",
			"pos": Vector2(740, 490), "origin": Vector2(740, 490), "wave_scale": wscale,
			"formation_hint": "群狼散扑之势，列稳玄龟守元阵迎击即可逐个击破。",
			"squads": [{"unit_id": "beast_wolf", "count": 7 + extra}], "reward_stones": int(160 * wscale),
			"loot_pool": ["wolf_fang", "spirit_herb"]
		},
		{
			"id": "e2", "tier_scale": 1.05, "respawn_days": 2, "name": "血煞门劫修小队", "faction": "魔道", "role_key": "demon",
			"pos": Vector2(1060, 430), "origin": Vector2(1060, 430), "wave_scale": wscale,
			"formation_hint": "魔道散修嗜杀猛冲，善绕后偷袭符修，建议切结阵固守稳守两翼。",
			"squads": [{"unit_id": "demon", "count": 6 + extra}, {"unit_id": "beast_wolf", "count": 3}], "reward_stones": int(240 * wscale),
			"loot_pool": ["blood_core", "fire_talisman"]
		},
		{
			"id": "e3", "tier_scale": 1.05, "respawn_days": 2, "name": "赤阳宗巡山队", "faction": "敌宗", "role_key": "enemy_sect",
			"pos": Vector2(1220, 220), "origin": Vector2(1220, 220), "wave_scale": wscale,
			"formation_hint": "赤阳宗体修顶前、剑修居中齐射，宜以破军阵切后排再催动万剑齐发。",
			"squads": [{"unit_id": "enemy_sect", "count": 7 + extra}, {"unit_id": "inner_tank", "count": 2}], "reward_stones": int(310 * wscale),
			"loot_pool": ["iron_sword", "spirit_herb"]
		},
		{
			"id": "e4", "tier_scale": 1.28, "respawn_days": 3, "name": "寒潭黑水玄蛟", "faction": "妖兽首领", "role_key": "beast_wyrm",
			"pos": Vector2(760, 190), "origin": Vector2(760, 190), "wave_scale": wscale,
			"formation_hint": "化形妖兽统领狼群，注意其红圈蓄力黑水翻江，及时施放玄龟固阵。",
			"squads": [{"unit_id": "beast_wyrm", "count": 1}, {"unit_id": "beast_wolf", "count": 6 + extra}], "reward_stones": int(520 * wscale),
			"loot_pool": ["blood_core", "array_plate", "wind_robe"]
		},
		{
			"id": "e5", "tier_scale": 1.25, "respawn_days": 3, "name": "上古剑冢傀儡阵", "faction": "古阵遗族", "role_key": "ancient_golem",
			"pos": Vector2(1420, 340), "origin": Vector2(1420, 340), "wave_scale": wscale,
			"formation_hint": "上古青铜剑傀儡皮糙肉厚且善重击震地，宜以破军锥锋阵破甲并施放五行天雷。",
			"squads": [{"unit_id": "ancient_golem", "count": 2 + mini(2, world_wave - 1)}, {"unit_id": "enemy_sect", "count": 4 + extra}], "reward_stones": int(440 * wscale),
			"loot_pool": ["blood_core", "jade_sword", "spirit_pet"]
		},
		{
			"id": "e6", "tier_scale": 0.88, "respawn_days": 1, "name": "青林散修哨", "faction": "散修", "role_key": "enemy_sect",
			"pos": Vector2(260, 220), "origin": Vector2(260, 220), "wave_scale": wscale,
			"formation_hint": "散修哨队人数不多，稳住阵脚即可逐一击破。",
			"squads": [{"unit_id": "enemy_sect", "count": 5 + extra}], "reward_stones": int(170 * wscale),
			"loot_pool": ["spirit_herb", "wolf_fang"]
		}
	]
	return templates

func _enemy_pos_is_safe(pos: Vector2) -> bool:
	for settlement in settlements:
		var settlement_pos: Vector2 = settlement.get("pos", Vector2.ZERO)
		if pos.distance_to(settlement_pos) < 135.0:
			return false
	for enemy in world_enemies:
		var enemy_pos: Vector2 = enemy.get("pos", Vector2.ZERO)
		if pos.distance_to(enemy_pos) < 110.0:
			return false
	return true

func _pick_safe_enemy_pos(anchor: Vector2) -> Vector2:
	for attempt in range(12):
		var candidate: Vector2 = Vector2(clampf(anchor.x + randf_range(-60.0, 60.0), 180.0, 1520.0), clampf(anchor.y + randf_range(-60.0, 60.0), 120.0, 620.0))
		if _enemy_pos_is_safe(candidate):
			return candidate
	# 在整张可用地图上寻找距离锚点最近的安全网格点。
	var nearest: Vector2 = Vector2.INF
	var nearest_dist: float = INF
	for x in range(180, 1521, 5):
		for y in range(120, 621, 5):
			var candidate: Vector2 = Vector2(x, y)
			var distance: float = candidate.distance_squared_to(anchor)
			if distance < nearest_dist and _enemy_pos_is_safe(candidate):
				nearest = candidate
				nearest_dist = distance
	return nearest

func _spawn_enemy_from_template(eid: String, announce: bool) -> bool:
	for template in _world_enemy_templates():
		if str(template.get("id", "")) != eid:
			continue
		var anchor: Vector2 = template.get("origin", Vector2.ZERO)
		var pos: Vector2 = _pick_safe_enemy_pos(anchor)
		if not pos.is_finite():
			return false
		template["pos"] = pos
		template["wave_scale"] = float(template.get("wave_scale", 1.0)) * float(template.get("tier_scale", 1.0))
		world_enemies.append(template)
		if announce:
			chronicle.append("[妖踪] %s 再度现身九州！" % str(template.get("name", "")))
		return true
	return false

func get_realm_info() -> Dictionary:
	return REALMS[clampi(realm_idx, 0, REALMS.size() - 1)]

func can_breakthrough() -> bool:
	if realm_idx >= REALMS.size() - 1:
		return false
	var r: Dictionary = get_realm_info()
	return cultivation_qi >= int(r.req_qi)

func is_major_breakthrough() -> bool:
	return realm_idx in [2, 4, 6, 7]

func get_ad_limit(pid: String) -> int:
	return int(AD_LIMITS.get(pid, 0))

func get_ad_remaining(pid: String) -> int:
	return maxi(0, get_ad_limit(pid) - int(ad_daily_counts.get(pid, 0)))

func can_watch_ad(pid: String) -> bool:
	return get_ad_remaining(pid) > 0

func record_ad_watch(pid: String) -> void:
	ad_daily_counts[pid] = int(ad_daily_counts.get(pid, 0)) + 1
	state_changed.emit()

func claim_ad_supply_gift() -> String:
	spirit_stones += 280
	add_item("qi_pill", 1)
	state_changed.emit()
	return "仙缘赐礼：灵石 +280，聚气破境丹 ×1！"

func claim_ad_full_heal() -> String:
	var healed: int = heal_wounded(999)
	dao_heart = mini(100, dao_heart + 10)
	state_changed.emit()
	return "仙缘疗伤：治愈重伤弟子 %d 人，道心 +10！" % healed

func claim_ad_battle_double(stones: int, gain_qi: int) -> String:
	spirit_stones += stones
	cultivation_qi += gain_qi
	for disciple: Dictionary in sect_roster:
		if not bool(disciple.get("wounded", false)):
			disciple["qi"] = int(disciple.get("qi", 0)) + 25
			disciple["merit"] = int(disciple.get("merit", 0)) + 15
	state_changed.emit()
	return "仙缘战利：灵石 +%d，修为 +%d，未重伤弟子修为 +25、功勋 +15！" % [stones, gain_qi]

func reset_beauty_dual_cooldown(bid: String) -> String:
	if not beauties_state.has(bid):
		return "未找到该红颜，无法重置双修次数。"
	var beauty: Dictionary = beauties_state[bid]
	beauty["dual_day"] = -1
	state_changed.emit()
	return "仙缘续情：双修次数已重置！"

func get_tribulation_options(use_trib_pill: bool = false) -> Array[Dictionary]:
	var base := 62
	var dh_bonus := 8 if dao_heart >= 80 else (0 if dao_heart >= 40 else -10)
	var array_bonus: int = (int(sect_halls.get("spirit_array", 1)) - 1) * 5
	var ref_sum := 0
	for k in artifact_refine:
		ref_sum += int(artifact_refine[k])
	var ref_bonus := mini(12, ref_sum * 2)
	var pill_bonus := 20 if use_trib_pill else 0
	var core_rate: int = base + dh_bonus + array_bonus + ref_bonus + tribulation_pity + pill_bonus
	if ad_tribulation_boost:
		core_rate += 20
	var req_qi: int = int(get_realm_info().req_qi)
	return [
		{
			"id": "human", "name": "人道突破", "rate": clampi(core_rate, 25, 98),
			"stones": 0, "pages": 0, "req_qi": req_qi,
			"pts": 2, "bonus_desc": "悟道点 +2 道心 +10 常规破境"
		},
		{
			"id": "earth", "name": "地道突破", "rate": clampi(core_rate + 12, 30, 99),
			"stones": 160, "pages": 1, "req_qi": req_qi,
			"pts": 3, "bonus_desc": "悟道点 +3 威望 +8 全宗气血上限永久 +4%"
		},
		{
			"id": "heaven", "name": "天道突破", "rate": clampi(core_rate + 25, 40, 100),
			"stones": 360, "pages": 2, "req_qi": req_qi,
			"pts": 5, "bonus_desc": "悟道点 +5 威望 +18 掌门全属性大幅跃升"
		}
	]

func get_tribulation_rate(use_trib_pill: bool = false, tier_id: String = "human") -> int:
	for opt in get_tribulation_options(use_trib_pill):
		if opt.id == tier_id:
			return int(opt.rate)
	return 62

func attempt_tribulation(tier_id: String = "human", use_trib_pill: bool = false) -> Dictionary:
	if realm_idx >= REALMS.size() - 1:
		return {"ok": false, "rate": 100, "roll": 0, "msg": "已证道化神，位列九州绝巅！"}
	var r: Dictionary = get_realm_info()
	var req: int = int(r.req_qi)
	if cultivation_qi < req:
		return {"ok": false, "rate": 0, "roll": 0, "msg": "修为不足（需 %d，当前 %d）" % [req, cultivation_qi]}
	var opt: Dictionary = {}
	for o in get_tribulation_options(use_trib_pill):
		if o.id == tier_id:
			opt = o
			break
	if opt.is_empty():
		opt = get_tribulation_options(use_trib_pill)[0]
	var need_stones: int = int(opt.stones)
	var need_pages: int = int(opt.pages)
	if spirit_stones < need_stones:
		return {"ok": false, "rate": int(opt.rate), "roll": 0, "msg": "灵石不足（%s 需 %d 灵石）" % [opt.name, need_stones]}
	if dao_pages < need_pages:
		return {"ok": false, "rate": int(opt.rate), "roll": 0, "msg": "悟道残页不足（%s 需 %d 页）" % [opt.name, need_pages]}
	if use_trib_pill:
		if not remove_item("trib_pill", 1):
			use_trib_pill = false
	spirit_stones -= need_stones
	dao_pages -= need_pages
	var rate: int = get_tribulation_rate(use_trib_pill, tier_id)
	ad_tribulation_boost = false
	var roll := randi_range(1, 100)
	if roll <= rate:
		cultivation_qi -= req
		realm_idx += 1
		var gain_pts: int = int(opt.pts)
		skill_points += gain_pts
		dao_heart = mini(100, dao_heart + 14)
		if tier_id == "earth":
			sect_prestige += 8
		elif tier_id == "heaven":
			sect_prestige += 18
			reputation += 4
		tribulation_pity = 0
		quests.breakthrough = true
		var nr: Dictionary = get_realm_info()
		var msg: String = "【%s】九霄雷散！成功证入【%s】，悟道点 +%d，道心 +14！" % [opt.name, nr.name, gain_pts]
		chronicle.append("[渡劫] 以%s抗过天劫，证入【%s】！" % [opt.name, nr.name])
		state_changed.emit()
		return {"ok": true, "rate": rate, "roll": roll, "msg": msg}
	else:
		cultivation_qi = int(float(cultivation_qi) * 0.55)
		dao_heart = maxi(15, dao_heart - 8)
		tribulation_pity += 20
		var msg := "【%s】天劫反噬！修为损折部分，道心 -8，劫火淬体护佑（下次渡劫成功率 +20%）。" % opt.name
		chronicle.append("[劫难] 以%s冲击大境界失利，获保底 +20%。" % opt.name)
		state_changed.emit()
		return {"ok": false, "rate": rate, "roll": roll, "msg": msg}

func attempt_breakthrough() -> String:
	if is_major_breakthrough():
		return "大境界瓶颈须通过渡劫突破，请选择渡劫流程。"
	if realm_idx >= REALMS.size() - 1:
		return "已证道化神，位列九州绝巅！"
	var r: Dictionary = get_realm_info()
	var req: int = int(r.req_qi)
	if cultivation_qi < req:
		return "修为不足（需 %d，当前 %d）" % [req, cultivation_qi]
	cultivation_qi -= req
	realm_idx += 1
	skill_points += 2
	dao_heart = mini(100, dao_heart + 10)
	quests.breakthrough = true
	var nr: Dictionary = get_realm_info()
	chronicle.append("[破境] 引天地灵气入体，成功突破至【%s】，获悟道点 +2！" % nr.name)
	state_changed.emit()
	return "轰然破境！成功踏入【%s】，悟道点 +2，道心 +10！" % nr.name

func get_dao_heart_buff() -> Dictionary:
	if dao_heart >= 80:
		return {"label": "道心通明", "color": Color("#76d4b3"), "mana_mult": 1.25, "crit_bonus": 0.10, "stat_mult": 1.05}
	elif dao_heart >= 35:
		return {"label": "澄明无碍", "color": Color("#e4be73"), "mana_mult": 1.0, "crit_bonus": 0.0, "stat_mult": 1.0}
	return {"label": "心魔滋生", "color": Color("#f06e62"), "mana_mult": 0.8, "crit_bonus": 0.0, "stat_mult": 0.88}

func get_leader_combat_stats() -> Dictionary:
	var r: Dictionary = get_realm_info()
	var dh: Dictionary = get_dao_heart_buff()
	var lin: Dictionary = get_lineage_bonuses()
	var bty: Dictionary = get_active_beauty_bonuses()
	var res: Dictionary = get_build_resonances()
	var atk_f: float = 38.0 + float(destiny.get("atk_bonus", 0)) + float(r.atk) + float(spell_levels.get("sword_art", 0)) * 7.0
	var def_v: int = 12 + int(r.def) + int(spirit_root.get("def_flat", 0)) + int(spell_levels.get("iron_armor", 0)) * 3 + int(lin.get("def_flat", 0))
	var hp_f: float = 420.0 + float(r.hp) + float(spell_levels.get("body_forge", 0)) * 60.0
	for slot in equipped:
		var iid: String = equipped[slot]
		if iid != "" and ITEM_DEFS.has(iid):
			var d: Dictionary = ITEM_DEFS[iid]
			var ref_lv: int = int(artifact_refine.get(slot, 0))
			var ref_mult := 1.0 + float(ref_lv) * 0.25
			atk_f += float(d.atk) * ref_mult
			def_v += int(round(float(d.def) * ref_mult))
			hp_f += float(d.hp) * ref_mult
	var atk_pct: float = float(spirit_root.get("atk_pct", 0.0)) + float(lin.get("atk_pct", 0.0)) + float(bty.get("atk_pct", 0.0)) + float(res.get("atk_pct", 0.0))
	var hp_pct: float = float(spirit_root.get("hp_pct", 0.0)) + float(lin.get("hp_pct", 0.0)) + float(bty.get("hp_pct", 0.0)) + float(res.get("hp_pct", 0.0))
	atk_f *= (1.0 + atk_pct) * float(dh.stat_mult)
	hp_f *= (1.0 + hp_pct)
	def_v = int(round(float(def_v) * float(dh.stat_mult)))
	return {"atk": int(round(atk_f)), "def": def_v, "hp": int(round(hp_f))}

func refine_equipped_slot(slot: String) -> String:
	var iid: String = equipped.get(slot, "")
	if iid == "" or not ITEM_DEFS.has(iid):
		return "该法位尚未祭炼法宝"
	var cur_lv: int = int(artifact_refine.get(slot, 0))
	if cur_lv >= 10:
		return "【%s】已温养至十重圆满！" % ITEM_DEFS[iid].name
	var stone_cost := 60 + cur_lv * 55
	var mat_id := "wolf_fang" if cur_lv < 2 else "blood_core"
	var mat_name: String = ITEM_DEFS[mat_id].name
	if spirit_stones < stone_cost:
		return "灵石不足（需 %d 灵石）" % stone_cost
	if not remove_item(mat_id, 1):
		return "灵材不足（需 %s ×1）" % mat_name
	spirit_stones -= stone_cost
	artifact_refine[slot] = cur_lv + 1
	chronicle.append("[祭炼] 温养【%s】至 +%d 重。" % [ITEM_DEFS[iid].name, cur_lv + 1])
	state_changed.emit()
	return "温养成功！【%s】晋升至 +%d 重！" % [ITEM_DEFS[iid].name, cur_lv + 1]

func get_hall_upgrade_cost(hall_id: String) -> Dictionary:
	var lv: int = int(sect_halls.get(hall_id, 1))
	if lv >= 3:
		return {"maxed": true, "stones": 0, "mat_id": "", "mat_cnt": 0}
	var stones := 180 if lv == 1 else 360
	var mat_id := "spirit_herb" if lv == 1 else "blood_core"
	return {"maxed": false, "stones": stones, "mat_id": mat_id, "mat_cnt": 1}

func upgrade_sect_hall(hall_id: String) -> String:
	var cur_lv: int = int(sect_halls.get(hall_id, 1))
	if cur_lv >= 3:
		return "该堂口已扩建至最高三重！"
	var cost: Dictionary = get_hall_upgrade_cost(hall_id)
	var sc: int = int(cost.stones)
	var mid: String = str(cost.mat_id)
	var mname: String = ITEM_DEFS[mid].name
	if spirit_stones < sc:
		return "灵石不足（需 %d 灵石）" % sc
	if not remove_item(mid, 1):
		return "灵材不足（需 %s ×1）" % mname
	spirit_stones -= sc
	sect_halls[hall_id] = cur_lv + 1
	var hname := hall_id
	for hd in SECT_HALL_DEFS:
		if hd.id == hall_id:
			hname = str(hd.name)
			break
	chronicle.append("[宗门] 扩建【%s】至第 %d 重。" % [hname, cur_lv + 1])
	state_changed.emit()
	return "扩建成功！【%s】已升至 %d 级！" % [hname, cur_lv + 1]

func get_alchemy_stone_cost(base_cost: int) -> int:
	var lv: int = int(sect_halls.get("alchemy_pavilion", 1))
	var lin: Dictionary = get_lineage_bonuses()
	var mult: float = 1.0 - float(lv - 1) * 0.15 - float(lin.get("alchemy_disc", 0.0))
	return maxi(10, int(round(float(base_cost) * mult)))

func craft_alchemy(recipe_id: String) -> String:
	var al_lv: int = int(sect_halls.get("alchemy_pavilion", 1))
	for rec in ALCHEMY_RECIPES:
		if rec.id == recipe_id:
			if al_lv < int(rec.get("req_lv", 1)):
				return "需先在山门扩建炼丹阁至 %d 级！" % int(rec.get("req_lv", 1))
			var cost: int = get_alchemy_stone_cost(int(rec.stone_cost))
			var mid: String = str(rec.mat_id)
			var mcnt: int = int(rec.mat_cnt)
			if spirit_stones < cost:
				return "灵石不足（需 %d 灵石）" % cost
			if not remove_item(mid, mcnt):
				return "灵材不足（需 %s ×%d）" % [ITEM_DEFS[mid].name, mcnt]
			spirit_stones -= cost
			add_item(recipe_id, 1)
			alchemy_count += 1
			quests.craft_pill = true
			chronicle.append("[炼丹] 开炉炼成【%s】。" % rec.name)
			state_changed.emit()
			return "丹炉火起，成功炼成【%s】！" % rec.name
	return "未知丹方"

func is_vein_clear() -> bool:
	for e in world_enemies:
		if e.id == "e1":
			return false
	return true

func claim_vein(vein_id: String) -> String:
	if not is_vein_clear():
		return "落霞灵脉尚有黑风岭妖狼盘踞，清剿后方可设阵聚灵！"
	var v: Dictionary = controlled_veins.get(vein_id, {"claimed": false, "stored_stones": 0, "stored_qi": 0})
	if not bool(v.get("claimed", false)):
		if spirit_stones < 80:
			return "设下护脉符阵需 80 灵石！"
		spirit_stones -= 80
		v["claimed"] = true
		v["stored_stones"] = 90
		v["stored_qi"] = 35
		controlled_veins[vein_id] = v
		chronicle.append("[灵脉] 于落霞灵脉布下护脉符阵，每日自动聚灵产出灵石与修为。")
		state_changed.emit()
		return "护脉符阵落成！已初步汲取灵石 +90、修为 +35！"
	var gs: int = int(v.get("stored_stones", 0))
	var gq: int = int(v.get("stored_qi", 0))
	if gs <= 0 and gq <= 0:
		return "灵脉正在缓慢聚灵中，请改日再来收取。"
	spirit_stones += gs
	cultivation_qi += gq
	v["stored_stones"] = 0
	v["stored_qi"] = 0
	controlled_veins[vein_id] = v
	state_changed.emit()
	return "收取落霞灵脉产出：灵石 +%d，修为灵气 +%d！" % [gs, gq]

func estimate_player_power() -> int:
	var ls: Dictionary = get_leader_combat_stats()
	var pwr: float = float(ls.hp) * 0.35 + float(ls.atk) * 6.0 + float(ls.def) * 4.0
	if not sect_roster.is_empty():
		for rd in sect_roster:
			if not bool(rd.get("wounded", false)):
				var stats: Dictionary = get_roster_disciple_stats(rd)
				pwr += float(stats.hp) * 0.25 + float(stats.atk) * 4.0 + float(stats.def) * 3.0
		return int(pwr * (1.0 + 0.08 * sect_armory_level))
	for sq in squads:
		var cnt: int = int(sq.count)
		if cnt <= 0:
			continue
		var d: Dictionary = UNIT_DEFS.get(sq.unit_id, {})
		pwr += float(cnt) * (float(d.get("hp", 100)) * 0.25 + float(d.get("atk", 15)) * 4.5 + float(d.get("def", 5)) * 2.5)
	return int(pwr * (1.0 + 0.08 * sect_armory_level))

func estimate_enemy_power(enemy_group: Dictionary) -> int:
	var ws: float = float(enemy_group.get("wave_scale", 1.0))
	var pwr: float = 0.0
	for esq in enemy_group.get("squads", []):
		var cnt: int = int(esq.get("count", 0))
		var d: Dictionary = UNIT_DEFS.get(esq.get("unit_id", ""), {})
		pwr += float(cnt) * (float(d.get("hp", 100)) * ws * 0.25 + float(d.get("atk", 15)) * ws * 4.5 + float(d.get("def", 5)) * 2.5)
	return int(pwr)

func get_threat_label(enemy_group: Dictionary) -> Dictionary:
	var pp := maxf(1.0, float(estimate_player_power()))
	var ep := float(estimate_enemy_power(enemy_group))
	var ratio := ep / pp
	if ratio < 0.78:
		return {"text": "弱敌", "color": Color("#76d4b3")}
	elif ratio <= 1.15:
		return {"text": "势均", "color": Color("#e4be73")}
	return {"text": "强敌", "color": Color("#f06e62")}

func get_total_disciples() -> int:
	var n := 0
	for s in squads:
		n += int(s.count)
	return n + 1

func get_squad_count(unit_id: String) -> int:
	for s in squads:
		if s.unit_id == unit_id:
			return int(s.count)
	return 0

func get_sect_rank_progress() -> Dictionary:
	if reputation >= 60:
		return {"cur": "太上掌教", "next": "已臻化境", "rep": reputation, "req": 60, "pct": 100.0}
	elif reputation >= 30:
		return {"cur": "掌门", "next": "太上掌教", "rep": reputation, "req": 60, "pct": clampf(float(reputation - 30) / 30.0 * 100.0, 0.0, 100.0)}
	elif reputation >= 15:
		return {"cur": "代理掌门", "next": "掌门", "rep": reputation, "req": 30, "pct": clampf(float(reputation - 15) / 15.0 * 100.0, 0.0, 100.0)}
	return {"cur": "少宗主", "next": "代理掌门", "rep": reputation, "req": 15, "pct": clampf(float(reputation) / 15.0 * 100.0, 0.0, 100.0)}

func get_total_wounded() -> int:
	var w := 0
	for s in squads:
		w += int(s.get("wounded", 0))
	return w

const DISCIPLE_SPELL_IDS: Array[String] = ["sword_art", "body_forge", "talisman_art", "iron_armor", "turtle_array", "vein_master"]

func is_inner_or_above(unit_id: String) -> bool:
	return unit_id != "outer_disciple"

func _normalize_roster_disciple(d: Dictionary) -> Dictionary:
	var defaults: Dictionary = {"mentor_mode": "none", "mentor_id": "", "equip": {"weapon": "", "robe": "", "talisman": ""}, "personal_spells": {}, "pill_counts": {"heal_pill": 0, "calm_pill": 0, "revive_pill": 0}, "pill_bonuses": {"hp": 0, "atk": 0, "def": 0}, "last_auto_log": ""}
	for key in defaults:
		if not d.has(key):
			d[key] = defaults[key]
		elif defaults[key] is Dictionary:
			if not d[key] is Dictionary:
				d[key] = defaults[key]
			else:
				for subkey in defaults[key]:
					if not d[key].has(subkey):
						d[key][subkey] = defaults[key][subkey]
	return d

func _make_roster_disciple(unit_id: String, d_name: String = "", talent_id: String = "", portrait: String = "", trait_name: String = "") -> Dictionary:
	var rid := "r_%d" % _next_roster_id
	_next_roster_id += 1
	var surnames: Array[String] = ["沈", "林", "顾", "陆", "谢", "苏", "叶", "温", "楚", "萧", "墨", "白"]
	var given: Array[String] = ["景行", "清晏", "星河", "知微", "长风", "惊鸿", "青崖", "忘尘", "灵均", "明霜", "玄策", "子瞻"]
	var final_name: String = d_name if d_name != "" else (surnames[randi() % surnames.size()] + given[randi() % given.size()])
	var tid := talent_id
	if tid == "":
		tid = "blue" if unit_id == "outer_disciple" else ("purple" if unit_id in ["inner_sword", "inner_tank", "inner_talisman"] else "gold")
	var pkey := portrait
	if pkey == "":
		pkey = "portrait_taoist" if unit_id in ["outer_elder", "inner_elder", "guardian_elder", "ancestor"] else ("portrait_female" if randi() % 2 == 0 else "portrait_male")
	var tr_n := trait_name
	if tr_n == "":
		tr_n = str(DISCIPLE_TRAITS[randi() % DISCIPLE_TRAITS.size()].name)
	var tier_val: int = int(UNIT_DEFS.get(unit_id, {}).get("tier", 1))
	var init_realm := clampi(tier_val - 1, 0, REALMS.size() - 1)
	return _normalize_roster_disciple({
		"id": rid,
		"name": final_name,
		"portrait": pkey,
		"unit_id": unit_id,
		"talent_id": tid,
		"realm_idx": init_realm,
		"qi": 20 if unit_id != "outer_disciple" else 10,
		"age": randi_range(17, 25) + init_realm * 6,
		"lifespan": 120 + init_realm * 40,
		"merit": 0 if unit_id == "outer_disciple" else 30,
		"total_dmg": 0,
		"battles": 0,
		"trait_name": tr_n,
		"wounded": false
	})

func sync_squads_from_roster() -> void:
	var old_xp: Dictionary = {}
	for s in squads:
		old_xp[str(s.unit_id)] = int(s.get("xp", 0))
	var counts: Dictionary = {}
	var wounds: Dictionary = {}
	for d in sect_roster:
		var uid: String = str(d.get("unit_id", "outer_disciple"))
		if bool(d.get("wounded", false)):
			wounds[uid] = int(wounds.get(uid, 0)) + 1
		else:
			counts[uid] = int(counts.get(uid, 0)) + 1
	var all_uids: Dictionary = {}
	for k in counts: all_uids[k] = true
	for k in wounds: all_uids[k] = true
	squads.clear()
	for uid in all_uids:
		squads.append({
			"unit_id": uid,
			"count": int(counts.get(uid, 0)),
			"wounded": int(wounds.get(uid, 0)),
			"xp": int(old_xp.get(uid, 0))
		})

func get_talent_def(talent_id: String) -> Dictionary:
	for td in RECRUIT_TALENT_TIERS:
		if str(td.id) == talent_id:
			return td
	return RECRUIT_TALENT_TIERS[0]

func get_roster_disciple(rid: String) -> Dictionary:
	for d in sect_roster:
		if str(d.get("id", "")) == rid:
			return d
	return {}

func add_disciple(unit_id: String, delta: int) -> void:
	if delta > 0:
		for _i in range(delta):
			sect_roster.append(_make_roster_disciple(unit_id))
	elif delta < 0:
		var rem := -delta
		for i in range(sect_roster.size() - 1, -1, -1):
			if str(sect_roster[i].unit_id) == unit_id and not bool(sect_roster[i].get("wounded", false)):
				sect_roster.remove_at(i)
				rem -= 1
				if rem <= 0:
					break
	sync_squads_from_roster()
	state_changed.emit()

func add_item(item_id: String, count: int = 1) -> void:
	for entry in inventory:
		if entry.item_id == item_id:
			entry.count += count
			state_changed.emit()
			return
	inventory.append({"item_id": item_id, "count": count})
	state_changed.emit()

func remove_item(item_id: String, count: int = 1) -> bool:
	for i in range(inventory.size()):
		if inventory[i].item_id == item_id:
			if int(inventory[i].count) < count:
				return false
			inventory[i].count -= count
			if inventory[i].count <= 0:
				inventory.remove_at(i)
			state_changed.emit()
			return true
	return false

func equip_or_use(item_id: String) -> String:
	var def: Dictionary = ITEM_DEFS.get(item_id, {})
	if def.is_empty():
		return "未知物品"
	if def.slot == "material":
		return "【%s】为炼丹/祭炼灵材，可在山门炼丹房或法宝祭炼中使用。" % def.name
	if not remove_item(item_id, 1):
		return "乾坤袋中无此物"

	if def.slot == "consumable":
		if item_id == "heal_pill":
			var cured: int = heal_wounded(3)
			dao_heart = mini(100, dao_heart + 6)
			state_changed.emit()
			return "服下%s，治愈 %d 名伤员，道心 +6！" % [def.name, cured]
		elif item_id == "calm_pill":
			dao_heart = mini(100, dao_heart + 18)
			state_changed.emit()
			return "服下%s，杂念尽消，道心 +18！" % def.name
		elif item_id == "qi_pill":
			cultivation_qi += 90
			state_changed.emit()
			return "服下%s，丹海充盈，修为 +90！" % def.name
		elif item_id == "trib_pill":
			add_item("trib_pill", 1)
			return "【天劫护脉丹】请在功法破境台大境界渡劫时使用。"
		elif item_id == "revive_pill":
			var cured_all: int = heal_wounded(999)
			dao_heart = mini(100, dao_heart + 15)
			state_changed.emit()
			return "服下九转还魂丹，治愈全宗 %d 名伤员，道心 +15！" % cured_all

	var slot: String = def.slot
	var prev: String = equipped.get(slot, "")
	equipped[slot] = item_id
	if prev != "":
		add_item(prev, 1)
	state_changed.emit()
	return "已将【%s】祭炼入本命法位！" % def.name

func unequip_slot(slot: String) -> String:
	var cur: String = equipped.get(slot, "")
	if cur == "":
		return ""
	equipped[slot] = ""
	add_item(cur, 1)
	state_changed.emit()
	return "已卸下【%s】收入乾坤袋。" % ITEM_DEFS[cur].name

func upgrade_spell_msg(spell_id: String) -> Dictionary:
	for s in SPELL_DEFS:
		if s.id == spell_id:
			var cur: int = int(spell_levels.get(spell_id, 0))
			if cur >= int(s.max_lv):
				return {"ok": false, "msg": "【%s】已参悟至圆满境界！" % s.name}
			var req_pts: int = int(s.get("req_path_pts", 0))
			var cur_pts: int = get_path_points(str(s.path))
			if cur_pts < req_pts:
				return {"ok": false, "msg": "需先在【%s】累计投入 %d 重功法（当前 %d 重）" % [s.path, req_pts, cur_pts]}
			var cost: Dictionary = get_spell_upgrade_cost(spell_id)
			if skill_points < int(cost.pts):
				return {"ok": false, "msg": "悟道点不足（需 %d 点）" % int(cost.pts)}
			if spirit_stones < int(cost.stones):
				return {"ok": false, "msg": "灵石不足（需 %d 灵石）" % int(cost.stones)}
			if cultivation_qi < int(cost.qi):
				return {"ok": false, "msg": "修为不足（需 %d 修为）" % int(cost.qi)}
			if dao_pages < int(cost.pages):
				return {"ok": false, "msg": "悟道残页不足（需 %d 页）" % int(cost.pages)}
			skill_points -= int(cost.pts)
			spirit_stones -= int(cost.stones)
			cultivation_qi -= int(cost.qi)
			dao_pages -= int(cost.pages)
			spell_levels[spell_id] = cur + 1
			chronicle.append("[参悟] 领悟【%s】至第 %d 重。" % [s.name, cur + 1])
			state_changed.emit()
			return {"ok": true, "msg": "顿悟精进！【%s】升至第 %d 重！" % [s.name, cur + 1]}
	return {"ok": false, "msg": "未知功法"}

func upgrade_spell(spell_id: String) -> bool:
	var res: Dictionary = upgrade_spell_msg(spell_id)
	return bool(res.get("ok", false))

func get_path_points(path_name: String) -> int:
	var total := 0
	for s in SPELL_DEFS:
		if str(s.path) == path_name:
			total += int(spell_levels.get(s.id, 0))
	return total

func get_spell_upgrade_cost(spell_id: String) -> Dictionary:
	for s in SPELL_DEFS:
		if s.id == spell_id:
			var cur: int = int(spell_levels.get(spell_id, 0))
			var tier: int = int(s.get("tier", 1))
			var stones: int = int(s.get("stone_cost", 45)) + cur * (25 * tier)
			var qi: int = int(s.get("qi_cost", 25)) + cur * (15 * tier)
			var pages: int = int(s.get("req_pages", 0)) if tier >= 3 else 0
			return {"pts": 1, "stones": stones, "qi": qi, "pages": pages}
	return {"pts": 1, "stones": 45, "qi": 25, "pages": 0}

func can_upgrade_spell(spell_id: String) -> bool:
	for s in SPELL_DEFS:
		if s.id == spell_id:
			var cur: int = int(spell_levels.get(spell_id, 0))
			if cur >= int(s.max_lv):
				return false
			if get_path_points(str(s.path)) < int(s.get("req_path_pts", 0)):
				return false
			var c: Dictionary = get_spell_upgrade_cost(spell_id)
			return skill_points >= int(c.pts) and spirit_stones >= int(c.stones) and cultivation_qi >= int(c.qi) and dao_pages >= int(c.pages)
	return false

func reset_spells() -> String:
	var refunded := 0
	for s in SPELL_DEFS:
		var lv: int = int(spell_levels.get(s.id, 0))
		if lv > 0:
			refunded += lv
			spell_levels[s.id] = 0
	if refunded <= 0:
		return "当前尚未投入悟道点"
	skill_points += refunded
	chronicle.append("[重修] 散去旧法重修道脉，返还悟道点 %d 点。" % refunded)
	state_changed.emit()
	return "重修洗点完成！返还悟道点 +%d 点，可重新构筑流派！" % refunded

func get_build_resonances() -> Dictionary:
	var sw: int = get_path_points("剑道")
	var bd: int = get_path_points("体道")
	var tl: int = get_path_points("符道")
	var ar: int = get_path_points("阵道")
	var tags: Array[String] = []
	var atk_pct := 0.0
	var hp_pct := 0.0
	var crit_bonus := 0.0
	var spell_pct := 0.0
	var mana_pct := 0.0
	if sw >= 5:
		tags.append("剑道初成 剑修攻击 +8% 暴击率 +4%")
		atk_pct += 0.08
		crit_bonus += 0.04
	if sw >= 9:
		tags.append("万剑归宗 剑修攻击再 +10% 暴击伤害 +20%")
		atk_pct += 0.10
	if bd >= 5:
		tags.append("铜墙铁壁 全军气血 +10%")
		hp_pct += 0.10
	if tl >= 5:
		tags.append("天师雷火 符箓神通 +15%")
		spell_pct += 0.15
	if ar >= 5:
		tags.append("八卦周天 灵力回复 +18% 全军气血 +6%")
		mana_pct += 0.18
		hp_pct += 0.06
	if sw >= 3 and tl >= 3:
		tags.append("剑符双绝 全军攻击 +6% 符箓神通 +10%")
		atk_pct += 0.06
		spell_pct += 0.10
	if bd >= 3 and ar >= 3:
		tags.append("阵盾合一 全军气血 +8%")
		hp_pct += 0.08
	return {"tags": tags, "atk_pct": atk_pct, "hp_pct": hp_pct, "crit_bonus": crit_bonus, "spell_pct": spell_pct, "mana_pct": mana_pct}

func promote_disciple(from_id: String, to_id: String) -> String:
	var target_squad: Dictionary = {}
	for s in squads:
		if s.unit_id == from_id and int(s.count) > 0:
			target_squad = s
			break
	if target_squad.is_empty():
		return "暂无可晋升的弟子"
	var from_def: Dictionary = UNIT_DEFS.get(from_id, {})
	var cost: int = int(from_def.get("promo_cost", 30))
	var req_xp: int = int(from_def.get("promo_xp", 60))
	if spirit_stones < cost:
		return "灵石不足（需 %d 灵石）" % cost
	if int(target_squad.xp) < req_xp:
		return "历练不足（需 %d，当前 %d）" % [req_xp, int(target_squad.xp)]

	spirit_stones -= cost
	target_squad.xp -= req_xp
	var promoted_in_roster := false
	for rd in sect_roster:
		if str(rd.get("unit_id", "")) == from_id and not bool(rd.get("wounded", false)):
			rd["unit_id"] = to_id
			promoted_in_roster = true
			break
	if promoted_in_roster:
		sync_squads_from_roster()
	else:
		target_squad.count -= 1
		if target_squad.count <= 0 and int(target_squad.get("wounded", 0)) <= 0:
			squads.erase(target_squad)
		add_disciple(to_id, 1)
	reputation += 2
	chronicle.append("[晋升] 1 名%s突破境界，晋升为【%s】。" % [from_def.name, UNIT_DEFS[to_id].name])
	state_changed.emit()
	return "成功将 1 名【%s】晋升为【%s】！" % [from_def.name, UNIT_DEFS[to_id].name]

func heal_wounded(heal_count: int = 99) -> int:
	var healed := 0
	for d in sect_roster:
		if bool(d.get("wounded", false)):
			d["wounded"] = false
			healed += 1
			if healed >= heal_count:
				break
	if healed > 0:
		sync_squads_from_roster()
		state_changed.emit()
	return healed

func gain_battle_rewards(won: bool, enemy_group: Dictionary, ally_losses_by_uid: Dictionary, kills: int, ally_roster_dmg: Dictionary = {}, lost_roster_ids: Array = []) -> Dictionary:
	last_battle_won = won
	win_streak = win_streak + 1 if won else 0
	var captives: Array = []
	var enemy_fid: String = str(enemy_group.get("faction_id", ""))
	var enemy_name: String = str(enemy_group.get("name", ""))
	if enemy_fid not in ["chiyang_sect", "blood_sect"]:
		enemy_fid = "chiyang_sect" if "赤阳宗" in enemy_name else ("blood_sect" if "血煞门" in enemy_name else "")
	if won and kills > 0:
		if enemy_fid != "":
			change_faction_relation(enemy_fid, -5, "击败敌宗")
			change_faction_relation("qingyun_guild", 3, "除敌扬名")
			sect_prestige += 5
		for i in range(randi_range(1, 2)):
			var prisoner: Dictionary = _make_roster_disciple("outer_disciple")
			captives.append({"id": str(prisoner.id), "name": str(prisoner.name), "quality": str(prisoner.get("talent_id", "blue")), "role": "outer_disciple", "ransom_stones": 100, "faction_id": enemy_fid})
	var bty: Dictionary = get_active_beauty_bonuses()
	var lin: Dictionary = get_lineage_bonuses()
	var is_tower: bool = bool(enemy_group.get("is_tower", false))
	var rescue_rate: float = 0.28 + float(destiny.get("heal_bonus", 0.0)) + float(spirit_root.get("heal_bonus", 0.0)) + float(spell_levels.get("immortal_body", 0)) * 0.10 + float(bty.get("heal_bonus", 0.0))
	if is_tower:
		rescue_rate = minf(0.95, rescue_rate + 0.45)
	rescue_rate = clampf(rescue_rate, 0.0, 0.95)
	var lost_rid_set: Dictionary = {}
	for lrid in lost_roster_ids:
		var s_id: String = str(lrid)
		if s_id != "":
			lost_rid_set[s_id] = true
	var total_dead := 0
	var total_rescued := 0
	for uid in ally_losses_by_uid:
		var lost: int = int(ally_losses_by_uid[uid])
		if lost <= 0:
			continue
		var rescued := mini(lost, int(round(float(lost) * rescue_rate))) if won else 0
		var dead := lost - rescued
		total_dead += dead
		total_rescued += rescued
		var r_left := rescued
		var d_left := dead
		# 第一轮：优先按战中实际阵亡的 roster_id 结算重伤/阵亡
		if not lost_rid_set.is_empty():
			for i in range(sect_roster.size() - 1, -1, -1):
				var rd: Dictionary = sect_roster[i]
				var rid_str: String = str(rd.get("id", ""))
				if str(rd.unit_id) == uid and not bool(rd.get("wounded", false)) and lost_rid_set.has(rid_str):
					lost_rid_set.erase(rid_str)
					if d_left > 0:
						_cleanup_roster_departure(rd, true)
						sect_roster.remove_at(i)
						d_left -= 1
					elif r_left > 0:
						rd["wounded"] = true
						r_left -= 1
					if d_left <= 0 and r_left <= 0:
						break
		# 第二轮：若有未绑定 roster_id 的兜底补齐
		if d_left > 0 or r_left > 0:
			for i in range(sect_roster.size() - 1, -1, -1):
				var rd: Dictionary = sect_roster[i]
				if str(rd.unit_id) == uid and not bool(rd.get("wounded", false)):
					if d_left > 0:
						_cleanup_roster_departure(rd, true)
						sect_roster.remove_at(i)
						d_left -= 1
					elif r_left > 0:
						rd["wounded"] = true
						r_left -= 1
					if d_left <= 0 and r_left <= 0:
						break
	sync_squads_from_roster()

	var loot_mult: float = 1.0 + float(destiny.get("loot_bonus", 0.0))
	var stones: int = int(float(enemy_group.get("reward_stones", 150)) * loot_mult) if won else 0
	var qi_mult: float = 1.0 + float(spell_levels.get("vein_master", 0)) * 0.12 + float(lin.get("qi_pct", 0.0))
	var gain_qi: int = int(float((55 + kills * 14) if won else 20) * qi_mult)
	var rep := (4 if won else 0) if not is_tower else (2 if won else 0)
	if not is_tower:
		spirit_stones += stones
		cultivation_qi += gain_qi
	reputation += rep

	if reputation >= 60:
		player_title = "浮云宗 太上掌教"
	elif reputation >= 30:
		player_title = "浮云宗 掌门"
	elif reputation >= 15:
		player_title = "浮云宗 代理掌门"
	else:
		player_title = "浮云宗 少宗主"

	var preach_lv: int = int(sect_halls.get("preach_hall", 1))
	var squad_xp: int = int(float(50 + kills * 10) * (1.0 + float(preach_lv - 1) * 0.15))
	for s in squads:
		s.xp = int(s.xp) + squad_xp

	# 个体弟子按战斗输出占比结算修为与功勋（分母与实际获奖的非重伤弟子严格一致）
	var active_dmg_sum := 0.0
	var active_count := 0
	for d in sect_roster:
		if bool(d.get("wounded", false)):
			continue
		active_count += 1
		active_dmg_sum += float(ally_roster_dmg.get(str(d.id), 0))
	var roster_contrib: Array[Dictionary] = []
	for d in sect_roster:
		if bool(d.get("wounded", false)):
			continue
		var rid: String = str(d.id)
		var raw_dmg: float = float(ally_roster_dmg.get(rid, 0))
		var share := (raw_dmg / active_dmg_sum) if active_dmg_sum > 0.0 else (1.0 / maxf(1.0, float(active_count)))
		var d_qi: int = int(round((22.0 + float(kills) * 4.0) * (0.45 + share * 2.8)))
		var d_merit: int = int(round((16.0 + (34.0 if won else 8.0)) * (0.35 + share * 3.2)))
		if str(d.get("mentor_mode", "none")) == "player":
			d_qi = int(round(float(d_qi) * 1.25))
			d_merit = int(round(float(d_merit) * 1.25))
		d["qi"] = int(d.get("qi", 0)) + d_qi
		d["merit"] = int(d.get("merit", 0)) + d_merit
		d["total_dmg"] = int(d.get("total_dmg", 0)) + int(ally_roster_dmg.get(rid, 0))
		d["battles"] = int(d.get("battles", 0)) + 1
		if int(ally_roster_dmg.get(rid, 0)) > 0:
			roster_contrib.append({
				"name": str(d.name), "share_pct": int(round(share * 100.0)),
				"gain_qi": d_qi, "gain_merit": d_merit, "dmg": int(ally_roster_dmg[rid])
			})
	roster_contrib.sort_custom(func(a: Dictionary, b: Dictionary): return int(a.dmg) > int(b.dmg))
	if roster_contrib.size() > 4:
		roster_contrib = roster_contrib.slice(0, 4)

	var dropped_items: Array[String] = []
	if won:
		if str(enemy_group.get("stronghold_id", "")) != "":
			capture_stronghold(str(enemy_group.get("stronghold_id", "")))
		quests.first_win = true
		dao_heart = mini(100, dao_heart + 7)
		# 每个掉落池条目独立以 70% 概率掉落一件。
		for lid in enemy_group.get("loot_pool", []):
			var item_id: String = str(lid)
			if ITEM_DEFS.has(item_id) and randf() < 0.7:
				add_item(item_id, 1)
				dropped_items.append(item_id)
		if get_time_period().night_bonus:
			add_item("spirit_herb", 1)
			dropped_items.append("spirit_herb")
		if is_tower:
			tower_best_floor = maxi(tower_best_floor, int(enemy_group.get("tower_floor", 0)))
			if not active_tower_run.is_empty():
				active_tower_run["loot_stones"] = int(active_tower_run.get("loot_stones", 0)) + stones
				active_tower_run["loot_qi"] = int(active_tower_run.get("loot_qi", 0)) + gain_qi
				var ntype: String = str(enemy_group.get("tower_node_type", "battle"))
				if ntype in ["elite", "boss"]:
					active_tower_run["loot_pages"] = int(active_tower_run.get("loot_pages", 0)) + 1
				active_tower_run["pending_blessing"] = true
				active_tower_run["pending_rare"] = (ntype in ["elite", "boss"])
		else:
			for b in bounties:
				if b.accepted and not b.done and b.target_id == enemy_group.get("id", ""):
					b.done = true
					quests.finish_bounty = true
			chronicle.append("[捷报] 破敌【%s】，斩敌 %d，缴获 %d 灵石，修为 +%d。" % [enemy_group.get("name", ""), kills, stones, gain_qi])
			var eid_str: String = str(enemy_group.get("id", ""))
			world_enemies.erase(enemy_group)
			if eid_str != "" and str(enemy_group.get("stronghold_id", "")) == "":
				enemy_respawns.append({"id": eid_str, "days": int(enemy_group.get("respawn_days", 2))})
			if world_enemies.is_empty() and str(enemy_group.get("stronghold_id", "")) == "":
				world_wave += 1
				enemy_respawns.clear()
				chronicle.append("[灵潮] 九州妖魔扫荡一空，灵潮再起（第 %d 劫）！" % world_wave)
				spawn_world_enemies()
	else:
		dao_heart = maxi(15, dao_heart - 12)
		if not is_tower:
			chronicle.append("[暂退] 与【%s】苦战不敌，收拢弟子暂避。" % enemy_group.get("name", ""))

	state_changed.emit()
	return {
		"stones": stones, "qi": gain_qi, "squad_xp": squad_xp, "rep": rep,
		"dead": total_dead, "rescued": total_rescued, "kills": kills,
		"loot": dropped_items, "roster_contrib": roster_contrib, "captives": captives
	}

func advance_time(minutes_delta: float) -> void:
	for caravan in world_caravans:
		if int(caravan.get("cooldown_days", 0)) > 0:
			continue
		var start: Vector2 = _world_location_pos(str(caravan.get("from_loc", "")))
		var finish: Vector2 = _world_location_pos(str(caravan.get("to_loc", "")))
		var distance: float = maxf(start.distance_to(finish), 1.0)
		var progress: float = clampf(float(caravan.get("progress", 0.0)) + maxf(minutes_delta, 0.0) * float(caravan.get("speed", 40.0)) / (60.0 * distance), 0.0, 1.0)
		caravan["progress"] = progress
		caravan["pos"] = start.lerp(finish, progress)
		if progress >= 1.0 and not bool(caravan.get("escort_active", false)):
			_return_caravan(caravan)
	var prev_hour: int = int(day_minutes / 60)
	day_minutes += int(minutes_delta)
	if camping_minutes > 0.0:
		camping_minutes = maxf(0.0, camping_minutes - minutes_delta)
		if int(camping_minutes) % 60 < int(minutes_delta):
			dao_heart = mini(100, dao_heart + 3)
			cultivation_qi += 8
			heal_wounded(1)
	while day_minutes >= 24 * 60:
		day_minutes -= 24 * 60
		day_count += 1
		for sh_id in strongholds:
			var sh: Dictionary = strongholds[sh_id]
			if str(sh.get("owner", "")) == "player":
				var guard: Dictionary = _stronghold_guard(sh)
				var multiplier: float = 1.3 if not guard.is_empty() else 1.0
				sh["stored_stones"] = int(sh.get("stored_stones", 0)) + int(round(float(sh.get("daily_stones", 0)) * multiplier))
				sh["stored_qi"] = int(sh.get("stored_qi", 0)) + int(round(float(sh.get("daily_qi", 0)) * multiplier))
		ad_daily_counts.clear()
		_rotate_daily_bounties()
		for caravan in world_caravans:
			caravan["cooldown_days"] = maxi(0, int(caravan.get("cooldown_days", 0)) - 1)
		trigger_vein_raid_if_eligible(false)
		_tick_daily_disciple_cultivation()
		# 聚灵大阵每日自动产出
		var arr_lv: int = int(sect_halls.get("spirit_array", 1))
		spirit_stones += arr_lv * 35
		var upkeep: int = 0
		for disciple in sect_roster:
			var unit_id: String = str(disciple.get("unit_id", "outer_disciple"))
			var unit: Dictionary = UNIT_DEFS.get(unit_id, {})
			var tier: int = int(unit.get("tier", 1))
			upkeep += 12 if tier >= 3 else (5 if tier >= 2 else 2)
		if spirit_stones < upkeep:
			spirit_stones = 0
			dao_heart = maxi(0, dao_heart - 2)
			chronicle.append("宗门灵石拮据，弟子道心略微动摇（道心 -2）")
		else:
			spirit_stones -= upkeep
		cultivation_qi += arr_lv * 18
		# 已护持灵脉每日自动聚灵产出
		for vid in controlled_veins:
			var v: Dictionary = controlled_veins[vid]
			if bool(v.get("claimed", false)):
				v["stored_stones"] = int(v.get("stored_stones", 0)) + 45
				v["stored_qi"] = int(v.get("stored_qi", 0)) + 22
				controlled_veins[vid] = v
		if day_count > 30:
			day_count = 1
			month_count += 1
		refresh_market_prices()
		_refresh_trade()
		var rem_respawns: Array[Dictionary] = []
		var respawn_step: int = 2 if world_enemies.size() < 3 else 1
		for rp in enemy_respawns:
			var left_d: int = int(rp.get("days", 1)) - respawn_step
			if left_d <= 0:
				if not _respawn_single_enemy(str(rp.get("id", ""))):
					rem_respawns.append({"id": str(rp.get("id", "")), "days": 0})
			else:
				rem_respawns.append({"id": str(rp.get("id", "")), "days": left_d})
		enemy_respawns = rem_respawns
	if int(day_minutes / 60) != prev_hour:
		state_changed.emit()

func get_time_period() -> Dictionary:
	var h: int = int(day_minutes / 60) % 24
	if h >= 5 and h < 10:
		return {"name": "晨", "tint": Color(1.0, 0.96, 0.88, 0.06), "night_bonus": false}
	elif h >= 10 and h < 17:
		return {"name": "午", "tint": Color(1.0, 1.0, 1.0, 0.0), "night_bonus": false}
	elif h >= 17 and h < 20:
		return {"name": "暮", "tint": Color(0.95, 0.65, 0.40, 0.10), "night_bonus": false}
	return {"name": "夜", "tint": Color(0.16, 0.24, 0.38, 0.16), "night_bonus": true}

func resolve_world_event(event_id: String, choice_idx: int) -> String:
	var msg := "虚惊一场，继续御风前行。"
	match event_id:
		"ev_sword_stele":
			if choice_idx == 0:
				cultivation_qi += 55; dao_heart = mini(100, dao_heart + 5)
				msg = "参悟剑碑古意，修为 +55，道心 +5！"
			elif choice_idx == 1 and spirit_stones >= 60:
				spirit_stones -= 60; skill_points += 1
				msg = "灵石温养碑魂，顿悟得悟道点 +1！"
			else:
				add_item("wolf_fang", 2)
				msg = "收得碑下残剑灵材：妖狼利齿 ×2！"
		"ev_alchemy_cave":
			if choice_idx == 0:
				add_item("spirit_herb", 2); add_item("heal_pill", 1)
				msg = "寻得九叶灵草 ×2、回春养脉丹 ×1！"
			else:
				dao_heart = mini(100, dao_heart + 10); spirit_stones += 90
				msg = "拜祭前辈获赠遗宝：道心 +10，灵石 +90！"
		"ev_spirit_spring":
			if choice_idx == 0:
				cultivation_qi += 70; var c: int = heal_wounded(999)
				msg = "灵泉吐纳修为 +70，治愈重伤弟子 %d 名！" % c
			else:
				add_item("spirit_herb", 3); spirit_stones += 60
				msg = "采撷九叶灵草 ×3，拾得灵石 +60！"
		"ev_rogue_market":
			if choice_idx == 0 and spirit_stones >= 90:
				spirit_stones -= 90; add_item("blood_core", 1); add_item("spirit_herb", 2)
				msg = "购入凝煞丹核 ×1、九叶灵草 ×2！"
			else:
				cultivation_qi += 45
				for sq in squads:
					sq.xp = int(sq.xp) + 40
				msg = "与散修切磋印证，修为 +45，全宗弟子历练 +40！"
		"ev_heart_mirror":
			if choice_idx == 0:
				dao_heart = mini(100, dao_heart + 16); cultivation_qi += 35
				msg = "直面心魔澄明如镜，道心 +16，修为 +35！"
			else:
				spirit_stones += 110; add_item("wolf_fang", 1)
				msg = "震碎幻镜获灵石 +110，妖狼利齿 ×1！"
		"ev_young_beast":
			if choice_idx == 0 and spirit_stones >= 50:
				spirit_stones -= 50; reputation += 5; dao_heart = mini(100, dao_heart + 12)
				msg = "救治灵禽声望远扬，声望 +5，道心 +12！"
			else:
				cultivation_qi += 40; add_item("spirit_herb", 1)
				msg = "灵禽衔草相谢，修为 +40，九叶灵草 ×1！"
	chronicle.append("[奇遇] " + msg)
	state_changed.emit()
	return msg

func format_calendar() -> String:
	var h: int = int(day_minutes / 60) % 24
	var m: int = int(day_minutes) % 60
	return "修真历 %d年%d月%d日 %02d:%02d" % [year_count, month_count, day_count, h, m]

func save_to_slot(slot: int) -> bool:
	var save_dict := {
		"player_name": player_name, "player_title": player_title, "player_gender": player_gender,
		"spirit_root_id": spirit_root.id, "destiny_id": destiny.id,
		"spirit_stones": spirit_stones, "dao_heart": dao_heart, "reputation": reputation,
		"faction_relations": faction_relations, "win_streak": win_streak,
		"strongholds": _encode_strongholds(), "sect_armory_level": sect_armory_level, "checkin_days_claimed": checkin_days_claimed, "checkin_last_day_key": checkin_last_day_key,
		"realm_idx": realm_idx, "cultivation_qi": cultivation_qi, "skill_points": skill_points,
		"dao_pages": dao_pages, "love_tokens": love_tokens, "sect_rank": sect_rank,
		"sect_prestige": sect_prestige, "tower_best_floor": tower_best_floor,
		"lineage_disciples": lineage_disciples, "beauties_state": beauties_state,
		"active_beauty_id": active_beauty_id, "active_tower_run": active_tower_run,
		"seen_stories": seen_stories, "alchemy_count": alchemy_count,
		"market_prices": market_prices, "enemy_respawns": enemy_respawns,
		"trade_stocks": trade_stocks, "trade_price_factors": trade_price_factors, "trade_count": trade_count, "claimed_goal_ids": claimed_goal_ids, "promoted_inner_count": promoted_inner_count,
		"day_minutes": day_minutes, "day_count": day_count, "month_count": month_count, "year_count": year_count,
		"chronicle": chronicle, "spell_levels": spell_levels,
		"equipped": equipped, "artifact_refine": artifact_refine,
		"inventory": inventory, "squads": squads, "sect_roster": sect_roster, "next_roster_id": _next_roster_id,
		"world_pos": [world_pos.x, world_pos.y], "world_wave": world_wave,
		"tutorial_done": tutorial_done, "quests": quests, "bounties": bounties, "controlled_veins": controlled_veins,
		"world_caravans": _encode_world_caravans(), "vein_raid_event": _encode_raid_event(),
		"sect_halls": sect_halls, "tribulation_pity": tribulation_pity,
		"ad_daily_counts": ad_daily_counts, "ad_tribulation_boost": ad_tribulation_boost
	}
	var f := FileAccess.open(SAVE_PATH_FMT % slot, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(save_dict))
	f.close()
	return true

func has_save_slot(slot: int) -> bool:
	return FileAccess.file_exists(SAVE_PATH_FMT % slot)

func get_save_summary(slot: int) -> String:
	if not has_save_slot(slot):
		return "空玉简 尚无修行印记"
	var f := FileAccess.open(SAVE_PATH_FMT % slot, FileAccess.READ)
	if f == null:
		return "玉简受损"
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return "玉简受损"
	var d: Dictionary = parsed
	var r_idx: int = clampi(int(d.get("realm_idx", 0)), 0, REALMS.size() - 1)
	return "%s %s 灵石 %d 修真历%d年%d月%d日" % [
		str(d.get("player_name", "修士")), REALMS[r_idx].name,
		int(d.get("spirit_stones", 0)), int(d.get("year_count", 618)),
		int(d.get("month_count", 3)), int(d.get("day_count", 15))
	]

func load_from_slot(slot: int) -> bool:
	if not has_save_slot(slot):
		return false
	var f := FileAccess.open(SAVE_PATH_FMT % slot, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	new_game_defaults()
	var saved_strongholds: Variant = d.get("strongholds", {})
	if saved_strongholds is Dictionary:
		for sid in saved_strongholds:
			if strongholds.has(sid) and saved_strongholds[sid] is Dictionary:
				var saved_sh: Dictionary = saved_strongholds[sid]
				var default_pos: Vector2 = strongholds[sid]["pos"]
				strongholds[sid].merge(saved_sh, true)
				var pos_data: Variant = saved_sh.get("pos", [default_pos.x, default_pos.y])
				strongholds[sid]["pos"] = _decode_position(pos_data)
	sect_armory_level = clampi(int(d.get("sect_armory_level", 0)), 0, 3)
	checkin_days_claimed = clampi(int(d.get("checkin_days_claimed", 0)), 0, 7)
	checkin_last_day_key = str(d.get("checkin_last_day_key", ""))
	var saved_relations: Variant = d.get("faction_relations", {})
	if saved_relations is Dictionary:
		for fid in FACTIONS:
			if saved_relations.has(fid):
				faction_relations[fid] = clampi(int(saved_relations[fid]), -100, 100)
	win_streak = maxi(0, int(d.get("win_streak", 0)))
	trade_stocks = d.get("trade_stocks", trade_stocks)
	trade_price_factors = d.get("trade_price_factors", trade_price_factors)
	trade_count = int(d.get("trade_count", 0))
	claimed_goal_ids = d.get("claimed_goal_ids", [])
	promoted_inner_count = int(d.get("promoted_inner_count", 0))
	var saved_ad_counts: Variant = d.get("ad_daily_counts", {})
	if saved_ad_counts is Dictionary:
		ad_daily_counts = saved_ad_counts
	ad_tribulation_boost = bool(d.get("ad_tribulation_boost", false))
	player_name = str(d.get("player_name", "清虚道长"))
	player_title = str(d.get("player_title", "浮云宗 少宗主"))
	player_gender = str(d.get("player_gender", "male"))
	for sr in SPIRIT_ROOTS:
		if sr.id == str(d.get("spirit_root_id", "metal")):
			spirit_root = sr
			break
	for dest in DESTINIES:
		if dest.id == str(d.get("destiny_id", "qingyun")):
			destiny = dest
			break
	spirit_stones = int(d.get("spirit_stones", 1500))
	dao_heart = int(d.get("dao_heart", 76))
	reputation = int(d.get("reputation", 5))
	realm_idx = clampi(int(d.get("realm_idx", 0)), 0, REALMS.size() - 1)
	cultivation_qi = int(d.get("cultivation_qi", 45))
	skill_points = int(d.get("skill_points", 2))
	day_minutes = int(d.get("day_minutes", 390))
	day_count = int(d.get("day_count", 15))
	month_count = int(d.get("month_count", 3))
	year_count = int(d.get("year_count", 618))
	chronicle.clear()
	for line in d.get("chronicle", []):
		chronicle.append(str(line))
	spell_levels = d.get("spell_levels", spell_levels)
	equipped = d.get("equipped", equipped)
	artifact_refine = d.get("artifact_refine", {"weapon": 0, "array": 0, "robe": 0, "pet": 0, "talisman": 0})
	inventory.clear()
	for entry in d.get("inventory", []):
		inventory.append(entry)
	squads.clear()
	for sq in d.get("squads", []):
		squads.append(sq)
	var sr_arr: Variant = d.get("sect_roster", [])
	_next_roster_id = int(d.get("next_roster_id", 1))
	if typeof(sr_arr) == TYPE_ARRAY and (sr_arr as Array).size() > 0:
		sect_roster.clear()
		for rd in sr_arr:
			sect_roster.append(_normalize_roster_disciple(rd))
		sync_squads_from_roster()
	else:
		sect_roster.clear()
		for sq in squads:
			for _k in range(int(sq.get("count", 0))):
				sect_roster.append(_make_roster_disciple(str(sq.unit_id)))
			for _w in range(int(sq.get("wounded", 0))):
				var wd: Dictionary = _make_roster_disciple(str(sq.unit_id))
				wd["wounded"] = true
				sect_roster.append(wd)
		sync_squads_from_roster()
	var wp: Array = d.get("world_pos", [560, 420])
	world_pos = Vector2(float(wp[0]), float(wp[1]))
	world_target = world_pos
	world_wave = int(d.get("world_wave", 1))
	tutorial_done = bool(d.get("tutorial_done", true))
	quests = d.get("quests", quests)
	bounties.clear()
	for b in d.get("bounties", []):
		bounties.append(b)
	controlled_veins = d.get("controlled_veins", {"luoxia_vein": {"claimed": false, "stored_stones": 0, "stored_qi": 0}})
	init_world_caravans()
	if d.has("world_caravans"):
		world_caravans = d["world_caravans"]
		for caravan in world_caravans:
			caravan["pos"] = _decode_position(caravan.get("pos", []))
	vein_raid_event = d.get("vein_raid_event", {})
	if not vein_raid_event.is_empty():
		vein_raid_event["pos"] = _decode_position(vein_raid_event.get("pos", []))
		vein_raid_event["target_pos"] = _decode_position(vein_raid_event.get("target_pos", []))
	sect_halls = d.get("sect_halls", {"spirit_array": 1, "alchemy_pavilion": 1, "preach_hall": 1, "sword_tomb": 1})
	tribulation_pity = int(d.get("tribulation_pity", 0))
	dao_pages = int(d.get("dao_pages", 2))
	love_tokens = int(d.get("love_tokens", 2))
	sect_rank = int(d.get("sect_rank", 1))
	sect_prestige = int(d.get("sect_prestige", 0))
	tower_best_floor = int(d.get("tower_best_floor", 0))
	active_beauty_id = str(d.get("active_beauty_id", "su_qingli"))
	var ld: Variant = d.get("lineage_disciples", [])
	if typeof(ld) == TYPE_ARRAY and (ld as Array).size() > 0:
		lineage_disciples.clear()
		for item in ld:
			lineage_disciples.append(item)
	var bs: Variant = d.get("beauties_state", {})
	if typeof(bs) == TYPE_DICTIONARY and not (bs as Dictionary).is_empty():
		beauties_state = bs
	var atr: Variant = d.get("active_tower_run", {})
	if typeof(atr) == TYPE_DICTIONARY:
		active_tower_run = atr
	seen_stories.clear()
	for sid in d.get("seen_stories", []):
		seen_stories.append(str(sid))
	alchemy_count = int(d.get("alchemy_count", 0))
	var mp: Variant = d.get("market_prices", {})
	if typeof(mp) == TYPE_DICTIONARY and not (mp as Dictionary).is_empty():
		market_prices = mp
	enemy_respawns.clear()
	for er in d.get("enemy_respawns", []):
		enemy_respawns.append(er)
	state_changed.emit()
	return true

func has_seen_story(story_id: String) -> bool:
	return story_id in seen_stories

func mark_story_seen(story_id: String) -> void:
	if not (story_id in seen_stories):
		seen_stories.append(story_id)
		state_changed.emit()

func apply_story_reward(reward: Dictionary) -> String:
	var parts: Array[String] = []
	if int(reward.get("stones", 0)) > 0:
		var st: int = int(reward.stones)
		spirit_stones += st
		parts.append("灵石+%d" % st)
	if int(reward.get("qi", 0)) > 0:
		var q: int = int(reward.qi)
		cultivation_qi += q
		parts.append("修为+%d" % q)
	if int(reward.get("dao_heart", 0)) > 0:
		var dh: int = int(reward.dao_heart)
		dao_heart = mini(100, dao_heart + dh)
		parts.append("道心+%d" % dh)
	if int(reward.get("skill_points", 0)) > 0:
		var sp: int = int(reward.skill_points)
		skill_points += sp
		parts.append("悟道点+%d" % sp)
	if int(reward.get("dao_pages", 0)) > 0:
		var dp: int = int(reward.dao_pages)
		dao_pages += dp
		parts.append("悟道残页+%d" % dp)
	if int(reward.get("reputation", 0)) > 0:
		var rp: int = int(reward.reputation)
		reputation += rp
		parts.append("声望+%d" % rp)
	if str(reward.get("item_id", "")) != "":
		var iid: String = str(reward.item_id)
		var cnt: int = int(reward.get("item_cnt", 1))
		add_item(iid, cnt)
		if ITEM_DEFS.has(iid):
			parts.append("%s×%d" % [ITEM_DEFS[iid].name, cnt])
	if str(reward.get("beauty_id", "")) != "":
		var bid: String = str(reward.beauty_id)
		var aff: int = int(reward.get("affinity", 20))
		var bst: Dictionary = get_beauty_state(bid)
		beauties_state[bid] = {
			"unlocked": bool(bst.get("unlocked", true)),
			"affinity": int(bst.get("affinity", 0)) + aff,
			"dual_day": int(bst.get("dual_day", -1))
		}
		parts.append("好感+%d" % aff)
	var out := "、".join(parts) if parts.size() > 0 else "铭记于心"
	chronicle.append("[仙缘] 剧情抉择收获：%s。" % out)
	state_changed.emit()
	return "仙缘收获：%s！" % out

# ==================== 宗门传承系统 ====================

func get_sect_rank_def(rank_val: int = -1) -> Dictionary:
	var rk := sect_rank if rank_val < 0 else rank_val
	for rd in SECT_RANK_DEFS:
		if int(rd.rank) == rk:
			return rd
	return SECT_RANK_DEFS[0]

func get_lineage_bonuses() -> Dictionary:
	var atk_pct := 0.0
	var hp_pct := 0.0
	var mana_pct := 0.0
	var def_flat := 0
	var qi_pct := 0.0
	var alchemy_disc := 0.0
	var sr: Dictionary = get_sect_rank_def()
	atk_pct += float(sr.get("atk_pct", 0.0))
	hp_pct += float(sr.get("hp_pct", 0.0))
	for disc in lineage_disciples:
		var r_idx: int = int(disc.get("realm_idx", 0))
		atk_pct += float(r_idx + 1) * 0.015
		hp_pct += float(r_idx + 1) * 0.015
		var tid: String = str(disc.get("trait_id", ""))
		for tr in DISCIPLE_TRAITS:
			if tr.id == tid:
				match str(tr.key):
					"atk_pct": atk_pct += float(tr.val)
					"hp_pct": hp_pct += float(tr.val)
					"mana_pct": mana_pct += float(tr.val)
					"def_flat": def_flat += int(tr.val)
					"qi_pct": qi_pct += float(tr.val)
					"alchemy_disc": alchemy_disc += float(tr.val)
	return {
		"atk_pct": atk_pct, "hp_pct": hp_pct, "mana_pct": mana_pct,
		"def_flat": def_flat, "qi_pct": qi_pct, "alchemy_disc": minf(0.35, alchemy_disc)
	}

func roll_disciple_candidates() -> Array[Dictionary]:
	var surnames := ["顾", "苏", "陆", "江", "洛", "叶", "温", "谢", "萧", "楚"]
	var names_a := ["清", "玄", "云", "疏", "慕", "星", "沧", "景", "凌", "若"]
	var names_b := ["尘", "羽", "澜", "影", "渊", "遥", "寒", "舟", "雪", "歌"]
	var roles := ["sword", "tank", "talisman"]
	var out: Array[Dictionary] = []
	for i in range(3):
		var full_name: String = surnames[randi() % surnames.size()] + names_a[randi() % names_a.size()] + names_b[randi() % names_b.size()]
		var root_d: Dictionary = SPIRIT_ROOTS[randi() % SPIRIT_ROOTS.size()]
		var tr: Dictionary = DISCIPLE_TRAITS[randi() % DISCIPLE_TRAITS.size()]
		var role_s: String = roles[i % roles.size()]
		var apt := randi_range(72, 96)
		var cost := 90 + (apt - 70) * 4
		out.append({
			"id": "cand_%d_%d" % [Time.get_ticks_msec(), i],
			"name": full_name, "role": role_s, "root_id": root_d.id,
			"realm_idx": 0, "aptitude": apt, "trait_id": tr.id,
			"age": randi_range(15, 21), "lifespan": 130 + apt / 2, "cost": cost
		})
	return out

func recruit_lineage_disciple(cand: Dictionary, master_id: String = "leader") -> String:
	var sr: Dictionary = get_sect_rank_def()
	if lineage_disciples.size() >= int(sr.max_disciples):
		return "当前宗门品阶最多容纳 %d 名亲传弟子，请先晋升宗门大殿！" % int(sr.max_disciples)
	var cost: int = int(cand.get("cost", 120))
	if spirit_stones < cost:
		return "灵石不足（需 %d 灵石）" % cost
	spirit_stones -= cost
	var new_d := {
		"id": "disc_%d_%d" % [lineage_disciples.size() + 1, randi() % 999],
		"name": str(cand.get("name", "无名弟子")),
		"role": str(cand.get("role", "sword")),
		"root_id": str(cand.get("root_id", "metal")),
		"realm_idx": 0,
		"aptitude": int(cand.get("aptitude", 80)),
		"trait_id": str(cand.get("trait_id", "sword_bone")),
		"master_id": master_id,
		"age": int(cand.get("age", 18)),
		"lifespan": int(cand.get("lifespan", 150))
	}
	lineage_disciples.append(new_d)
	sect_prestige += 5
	var m_name := player_name if master_id == "leader" else "师兄长老"
	for d in lineage_disciples:
		if d.id == master_id:
			m_name = str(d.name)
			break
	chronicle.append("[收徒] %s 收入【%s】入门下，继承浮云道统。" % [m_name, new_d.name])
	state_changed.emit()
	return "喜收良徒！【%s】拜入【%s】门下！" % [new_d.name, m_name]

func impart_disciple(disciple_id: String) -> String:
	for disc in lineage_disciples:
		if str(disc.id) == disciple_id:
			var r_idx: int = int(disc.get("realm_idx", 0))
			if r_idx >= 7:
				return "【%s】已臻元婴初成，需自行感悟化神大道！" % disc.name
			var stone_cost := 65 + r_idx * 45
			var qi_cost := 35 + r_idx * 25
			if spirit_stones < stone_cost:
				return "灵石不足（传功需 %d 灵石）" % stone_cost
			if cultivation_qi < qi_cost:
				return "修为不足（传功需 %d 修为）" % qi_cost
			spirit_stones -= stone_cost
			cultivation_qi -= qi_cost
			disc["realm_idx"] = r_idx + 1
			disc["lifespan"] = int(disc.get("lifespan", 150)) + 40
			skill_points += 1
			sect_prestige += 6
			var nr: Dictionary = REALMS[r_idx + 1]
			chronicle.append("[传功] 为亲传弟子【%s】灌顶传道，破境至【%s】，反哺悟道点 +1！" % [disc.name, nr.name])
			state_changed.emit()
			return "传功成功！【%s】踏入【%s】，教学相长获悟道点 +1！" % [disc.name, nr.name]
	return "未找到该弟子"

func can_upgrade_sect_rank() -> Dictionary:
	if sect_rank >= 4:
		return {"ok": false, "msg": "浮云宗已晋升为元婴圣地！", "next": {}}
	var nxt: Dictionary = get_sect_rank_def(sect_rank + 1)
	var qual_cnt := 0
	var req_r: int = int(nxt.req_realm_idx)
	for d in lineage_disciples:
		if int(d.get("realm_idx", 0)) >= req_r:
			qual_cnt += 1
	var ok: bool = spirit_stones >= int(nxt.req_stones) and tower_best_floor >= int(nxt.req_tower) and qual_cnt >= int(nxt.req_realm_cnt)
	return {"ok": ok, "next": nxt, "qual_cnt": qual_cnt}

func upgrade_sect_rank() -> String:
	var chk: Dictionary = can_upgrade_sect_rank()
	var nxt: Dictionary = chk.get("next", {})
	if nxt.is_empty():
		return str(chk.msg)
	if not bool(chk.ok):
		return "晋升条件未齐：需灵石 %d、古塔 %d 层、%d 名弟子达【%s】！" % [
			int(nxt.req_stones), int(nxt.req_tower), int(nxt.req_realm_cnt), REALMS[int(nxt.req_realm_idx)].name
		]
	spirit_stones -= int(nxt.req_stones)
	sect_rank += 1
	sect_prestige += 25
	reputation += 10
	chronicle.append("[大殿] 浮云宗正式晋升为【%s】，威震九州！" % nxt.name)
	state_changed.emit()
	return "宗门大兴！浮云宗晋升为【%s】，可收弟子增至 %d 人！" % [nxt.name, int(nxt.max_disciples)]

# ==================== 修仙红颜系统 ====================

func get_beauty_stage(affinity: int) -> String:
	if affinity >= 150:
		return "仙侣同心"
	elif affinity >= 90:
		return "道侣倾心"
	elif affinity >= 45:
		return "红颜知己"
	return "初识仙缘"

func get_beauty_state(bid: String) -> Dictionary:
	var def_d := {"met": false, "unlocked": false, "affinity": 0, "dual_day": -1, "bonded_story_done": false, "use_bonded_skin": false}
	var cur: Dictionary = beauties_state.get(bid, def_d)
	for k in def_d:
		if not cur.has(k):
			cur[k] = def_d[k]
	return cur

func get_beauty_portrait_key(bid: String) -> String:
	for b in BEAUTY_DEFS:
		if b.id == bid:
			var st: Dictionary = get_beauty_state(bid)
			if bool(st.get("bonded_story_done", false)) and bool(st.get("use_bonded_skin", true)):
				return str(b.get("bonded_portrait", b.portrait))
			return str(b.portrait)
	return "portrait_su_qingli"

func complete_beauty_meet(bid: String) -> void:
	var st: Dictionary = get_beauty_state(bid)
	st["met"] = true
	beauties_state[bid] = st
	state_changed.emit()

func complete_beauty_bond(bid: String) -> void:
	var st: Dictionary = get_beauty_state(bid)
	st["bonded_story_done"] = true
	st["use_bonded_skin"] = true
	beauties_state[bid] = st
	state_changed.emit()

func toggle_beauty_skin(bid: String) -> String:
	var st: Dictionary = get_beauty_state(bid)
	if not bool(st.get("bonded_story_done", false)):
		return "完成道侣同心剧情后方可解锁盛装立绘"
	st["use_bonded_skin"] = not bool(st.get("use_bonded_skin", true))
	beauties_state[bid] = st
	state_changed.emit()
	return "已切换至【%s】" % ("道侣盛装" if bool(st["use_bonded_skin"]) else "初识常服")

func can_unlock_beauty(bid: String) -> Dictionary:
	var bdef: Dictionary = {}
	for b in BEAUTY_DEFS:
		if b.id == bid:
			bdef = b
			break
	if bdef.is_empty():
		return {"ok": false, "msg": "未知红颜"}
	var st: Dictionary = get_beauty_state(bid)
	if bool(st.get("unlocked", false)):
		return {"ok": false, "msg": "已入宗门伴修"}
	if not bool(st.get("met", false)):
		return {"ok": false, "msg": "尚未完成初遇相识剧情任务"}
	match str(bdef.unlock_type):
		"power_stones":
			var req_p: int = int(bdef.get("req_power", 2800))
			var cost: int = int(bdef.get("unlock_cost", 160))
			if estimate_player_power() < req_p:
				return {"ok": false, "msg": "全宗战力未达 %d（当前 %d）" % [req_p, estimate_player_power()]}
			if spirit_stones < cost:
				return {"ok": false, "msg": "灵石不足（需 %d 灵石剑礼）" % cost}
		"alchemy_stones":
			var req_a: int = int(bdef.get("req_alchemy", 2))
			var cost: int = int(bdef.get("unlock_cost", 420))
			if alchemy_count < req_a:
				return {"ok": false, "msg": "山门炼丹未满 %d 次（当前 %d 次）" % [req_a, alchemy_count]}
			if spirit_stones < cost:
				return {"ok": false, "msg": "灵石不足（需 %d 灵石灵礼）" % cost}
		"tower_stones":
			var req_f: int = int(bdef.get("unlock_floor", 4))
			var cost: int = int(bdef.get("unlock_cost", 300))
			if tower_best_floor < req_f:
				return {"ok": false, "msg": "镇妖古塔未通第 %d 层（当前 %d 层）" % [req_f, tower_best_floor]}
			if spirit_stones < cost:
				return {"ok": false, "msg": "灵石不足（需 %d 灵石）" % cost}
		"token_realm":
			var req_r: int = int(bdef.get("req_realm_idx", 3))
			var req_t: int = int(bdef.get("unlock_tokens", 3))
			if realm_idx < req_r:
				return {"ok": false, "msg": "掌门境界未达【%s】" % REALMS[req_r].name}
			if love_tokens < req_t:
				return {"ok": false, "msg": "同心玉佩不足（需 %d 枚）" % req_t}
	return {"ok": true, "msg": "条件已齐，可正式结缘"}

func unlock_beauty(bid: String) -> String:
	var chk: Dictionary = can_unlock_beauty(bid)
	if not bool(chk.ok):
		return str(chk.msg)
	var bdef: Dictionary = {}
	for b in BEAUTY_DEFS:
		if b.id == bid:
			bdef = b
			break
	match str(bdef.unlock_type):
		"power_stones", "alchemy_stones", "tower_stones":
			spirit_stones -= int(bdef.get("unlock_cost", 0))
		"token_realm":
			love_tokens -= int(bdef.get("unlock_tokens", 3))
	var st: Dictionary = get_beauty_state(bid)
	st["unlocked"] = true
	st["affinity"] = maxi(25, int(st.get("affinity", 0)))
	beauties_state[bid] = st
	active_beauty_id = bid
	chronicle.append("[仙缘] 与【%s】正式结缘，相伴修行共抗魔劫。" % bdef.name)
	state_changed.emit()
	return "红颜倾心！【%s】已正式入浮云宗红颜阁！" % bdef.name

func set_active_beauty(bid: String) -> String:
	var st: Dictionary = get_beauty_state(bid)
	if not bool(st.get("unlocked", false)):
		return "尚未与该红颜结缘"
	active_beauty_id = bid
	state_changed.emit()
	for b in BEAUTY_DEFS:
		if b.id == bid:
			return "已请【%s】作为主护道仙侣随行斗法！" % b.name
	return "已切换主护道"

func gift_beauty(bid: String, gift_type: String) -> String:
	var st: Dictionary = get_beauty_state(bid)
	if not bool(st.get("unlocked", false)):
		return "尚未结缘"
	var add_aff := 0
	var msg := ""
	if gift_type == "stones":
		if spirit_stones < 80:
			return "灵石不足（需 80 灵石）"
		spirit_stones -= 80
		add_aff = 15
		msg = "赠予灵石钗环，好感 +15！"
	elif gift_type == "herb":
		if not remove_item("spirit_herb", 1):
			return "乾坤袋中无九叶灵草"
		add_aff = 22
		msg = "赠予九叶灵草，好感 +22！"
	elif gift_type == "token":
		if love_tokens < 1:
			return "同心玉佩不足"
		love_tokens -= 1
		add_aff = 45
		dao_heart = mini(100, dao_heart + 8)
		msg = "赠予同心玉佩，好感 +45，道心 +8！"
	st["affinity"] = int(st.get("affinity", 0)) + add_aff
	beauties_state[bid] = st
	state_changed.emit()
	return msg

func dual_cultivate_beauty(bid: String) -> String:
	var st: Dictionary = get_beauty_state(bid)
	if not bool(st.get("unlocked", false)):
		return "尚未结缘，无法共修"
	var today_key := year_count * 400 + month_count * 35 + day_count
	if int(st.get("dual_day", -1)) == today_key:
		return "今日已与仙侣共修吐纳，请待明日再行调息。"
	var aff: int = int(st.get("affinity", 0))
	var bonus_mult := 1.0 + minf(0.8, float(aff) / 200.0)
	var gain_qi: int = int(round(55.0 * bonus_mult))
	cultivation_qi += gain_qi
	dao_heart = mini(100, dao_heart + 8)
	var extra_pt := 1 if (aff >= 90 or randf() < 0.45) else 0
	skill_points += extra_pt
	st["affinity"] = aff + 18
	st["dual_day"] = today_key
	beauties_state[bid] = st
	state_changed.emit()
	var pt_txt := "，灵光顿悟获悟道点 +1" if extra_pt > 0 else ""
	return "双修吐纳周天！修为 +%d，道心 +8，好感 +18%s！" % [gain_qi, pt_txt]

func get_active_beauty_def() -> Dictionary:
	for b in BEAUTY_DEFS:
		if b.id == active_beauty_id:
			return b
	return BEAUTY_DEFS[0]

func get_active_beauty_bonuses() -> Dictionary:
	var bdef: Dictionary = get_active_beauty_def()
	var st: Dictionary = get_beauty_state(str(bdef.id))
	if not bool(st.get("unlocked", false)):
		return {"atk_pct": 0.0, "hp_pct": 0.0, "crit_bonus": 0.0, "mana_pct": 0.0, "spell_pct": 0.0, "heal_bonus": 0.0}
	var aff: int = int(st.get("affinity", 0))
	var scale := 1.0 + minf(0.6, float(aff) / 250.0)
	var base: Dictionary = bdef.get("aura_stats", {})
	return {
		"atk_pct": float(base.get("atk_pct", 0.0)) * scale,
		"hp_pct": float(base.get("hp_pct", 0.0)) * scale,
		"crit_bonus": float(base.get("crit_bonus", 0.0)) * scale,
		"mana_pct": float(base.get("mana_pct", 0.0)) * scale,
		"spell_pct": float(base.get("spell_pct", 0.0)) * scale,
		"heal_bonus": float(base.get("heal_bonus", 0.0)) * scale
	}

# ==================== 镇妖古塔 (Rogue 爬塔) ====================

func _generate_tower_floor(f: int) -> Dictionary:
	var mod_keys: Array = TOWER_MODIFIERS.keys()
	var choices: Array[Dictionary] = []
	if f % 3 == 0:
		var boss_name: String = "赤炎妖虎凶殿" if (f / 3) % 3 == 1 else ("九幽剑傀冢" if (f / 3) % 3 == 2 else "太古玄蛟魔尊殿")
		var mod_id: String = str(mod_keys[(f + randi()) % mod_keys.size()])
		choices.append({
			"id": "f%d_boss" % f, "type": "boss", "title": boss_name,
			"mod_id": mod_id, "desc": "守关妖王镇守此层，破关必得珍稀灵宝与悟道残页。"
		})
	else:
		var m1: String = str(mod_keys[randi() % mod_keys.size()])
		var m2: String = str(mod_keys[(randi() + 2) % mod_keys.size()])
		choices.append({
			"id": "f%d_n1" % f, "type": "battle", "title": "妖阵清剿",
			"mod_id": m1, "desc": "击退妖邪守卫，战后可得三选一天道赐福。"
		})
		if f % 2 == 0:
			choices.append({
				"id": "f%d_n2" % f, "type": "elite", "title": "魔道精英坛",
				"mod_id": m2, "desc": "强敌环伺，战后必出珍品以上赐福与悟道残页。"
			})
			choices.append({
				"id": "f%d_n3" % f, "type": "shop", "title": "妖商秘阁",
				"mod_id": "", "desc": "以塔内暂存灵石换取稀有赐福、镇妖符或全宗疗伤。"
			})
		else:
			var ev: Dictionary = TOWER_EVENTS[randi() % TOWER_EVENTS.size()]
			choices.append({
				"id": "f%d_n2" % f, "type": "event", "title": "奇遇 " + str(ev.title),
				"event_id": ev.id, "mod_id": "", "desc": "古塔深处的未解遗迹，蕴含机缘或抉择。"
			})
			choices.append({
				"id": "f%d_n3" % f, "type": "rest", "title": "灵泉石室",
				"mod_id": "", "desc": "暂歇调息，治愈伤员或汲取古塔灵气。"
			})

	return {"floor": f, "nodes": choices}

func ensure_tower_floor(f: int) -> Dictionary:
	if active_tower_run.is_empty() or f < 1:
		return {}
	var floors: Array = active_tower_run.get("floors", [])
	while floors.size() < f:
		floors.append(_generate_tower_floor(floors.size() + 1))
	active_tower_run["floors"] = floors
	return floors[f - 1]

func start_tower_run(difficulty: String = "normal") -> Dictionary:
	var floors: Array[Dictionary] = []
	for f in range(1, 6):
		floors.append(_generate_tower_floor(f))
	var diff_key := difficulty if difficulty in ["normal", "spirit", "heaven"] else "normal"
	active_tower_run = {
		"active": true,
		"difficulty": diff_key,
		"floor": 1,
		"max_floor": 0,
		"endless": true,
		"floors": floors,
		"blessings": [],
		"pending_blessing": false,
		"pending_rare": false,
		"pending_node": {},
		"debuff_next": false,
		"loot_stones": 0,
		"loot_qi": 0,
		"loot_pages": 0,
		"loot_tokens": 0
	}
	state_changed.emit()
	return active_tower_run

func get_tower_diff_info() -> Dictionary:
	var dk: String = str(active_tower_run.get("difficulty", "normal"))
	if dk == "heaven":
		return {"id": "heaven", "name": "天劫", "enemy_mult": 1.38, "loot_mult": 1.90}
	elif dk == "spirit":
		return {"id": "spirit", "name": "灵劫", "enemy_mult": 1.18, "loot_mult": 1.40}
	return {"id": "normal", "name": "凡劫", "enemy_mult": 1.0, "loot_mult": 1.0}

func build_tower_enemy_group(floor_num: int, node_dict: Dictionary) -> Dictionary:
	var ntype: String = str(node_dict.get("type", "battle"))
	var mod_id: String = str(node_dict.get("mod_id", "thunder_domain"))
	var dinfo: Dictionary = get_tower_diff_info()
	var wscale: float = (0.82 + float(floor_num - 1) * 0.11 + pow(maxf(0.0, float(floor_num - 10)), 1.15) * 0.03 + (0.16 if ntype == "elite" else (0.24 if ntype == "boss" else 0.0))) * float(dinfo.enemy_mult)
	var hp_debuff: float = 0.80 if bool(active_tower_run.get("debuff_next", false)) else 1.0
	if not active_tower_run.is_empty():
		active_tower_run["debuff_next"] = false
	var sqs: Array[Dictionary] = []
	var role_k := "beast_wolf"
	var ename := "古塔第 %d 层妖阵" % floor_num
	if floor_num % 3 == 0 and (floor_num / 3) % 3 == 1:
		role_k = "boss_tiger"
		ename = "镇妖第 %d 层 赤炎妖虎王" % floor_num
		sqs = [{"unit_id": "boss_tiger", "count": 1}, {"unit_id": "beast_wolf", "count": 5}]
	elif floor_num % 3 == 0 and (floor_num / 3) % 3 == 2:
		role_k = "ancient_golem"
		ename = "镇妖第 %d 层 九幽剑傀阵" % floor_num
		sqs = [{"unit_id": "ancient_golem", "count": 2}, {"unit_id": "enemy_sect", "count": 5}]
	elif floor_num % 3 == 0:
		role_k = "beast_wyrm"
		ename = "镇妖第 %d 层 太古玄蛟尊" % floor_num
		sqs = [{"unit_id": "beast_wyrm", "count": 1}, {"unit_id": "ancient_golem", "count": 2}, {"unit_id": "demon", "count": 4}]
	elif ntype == "elite":
		role_k = "ancient_golem"
		ename = "第 %d 层魔道精英阵" % floor_num
		sqs = [{"unit_id": "ancient_golem", "count": 1}, {"unit_id": "demon", "count": mini(12, 4 + floor_num / 2)}]
	else:
		role_k = "demon" if floor_num >= 4 else "beast_wolf"
		ename = "第 %d 层守塔妖邪" % floor_num
		sqs = [{"unit_id": role_k, "count": mini(12, 5 + floor_num)}, {"unit_id": "enemy_sect", "count": mini(4, floor_num / 2 + 1)}]
	return {
		"id": "tower_f%d" % floor_num, "name": ename, "faction": "镇妖古塔", "role_key": role_k,
		"wave_scale": wscale, "hp_debuff": hp_debuff, "squads": sqs, "reward_stones": int(round(float(120 + floor_num * 45) * float(dinfo.loot_mult))),
		"loot_pool": ["blood_core" if floor_num >= 4 else "wolf_fang"],
		"is_tower": true, "tower_floor": floor_num, "tower_node_type": ntype, "tower_mod": mod_id,
		"formation_hint": "塔内法则：%s" % TOWER_MODIFIERS.get(mod_id, {}).get("name", "无")
	}

func get_tower_blessing_choices(count: int = 3, guaranteed_rare: bool = false) -> Array[Dictionary]:
	var owned: Array = active_tower_run.get("blessings", [])
	var pool: Array[Dictionary] = []
	for b in TOWER_BLESSINGS:
		if not (b.id in owned):
			pool.append(b)
	if pool.size() < count:
		pool = TOWER_BLESSINGS.duplicate()
	pool.shuffle()
	var res: Array[Dictionary] = []
	if guaranteed_rare:
		for b in pool:
			if str(b.rarity) in ["珍品", "绝品"]:
				res.append(b)
				pool.erase(b)
				break
	while res.size() < count and not pool.is_empty():
		res.append(pool.pop_front())
	return res

func apply_tower_blessing(blessing_id: String) -> void:
	if active_tower_run.is_empty():
		return
	var arr: Array = active_tower_run.get("blessings", [])
	arr.append(blessing_id)
	active_tower_run["blessings"] = arr
	active_tower_run["pending_blessing"] = false
	state_changed.emit()

func get_tower_bonuses() -> Dictionary:
	var out := {
		"sword_atk_pct": 0.0, "atk_spd_pct": 0.0, "crit_pair": 0.0, "hp_pct": 0.0,
		"shield_pct": 0.0, "thorns": 0.0, "spell_pct": 0.0, "extra_thunder": 0.0,
		"mana_cost_disc": 0.0, "mana_pct": 0.0, "start_mana": 0.0, "kill_mana": 0.0,
		"beauty_boost": 0.0, "leader_boost": 0.0, "all_atk_pct": 0.0, "all_def_flat": 0.0,
		"tower_loot_pct": 0.0, "lifesteal": 0.0
	}
	if active_tower_run.is_empty() or not bool(active_tower_run.get("active", false)):
		return out
	for bid in active_tower_run.get("blessings", []):
		for b in TOWER_BLESSINGS:
			if b.id == str(bid):
				var k: String = str(b.key)
				out[k] = float(out.get(k, 0.0)) + float(b.val)
				break
	return out

func finish_tower_run(victory: bool) -> Dictionary:
	if active_tower_run.is_empty():
		return {"stones": 0, "qi": 0, "pages": 0, "tokens": 0, "floor": 0}
	var reached: int = int(active_tower_run.get("floor", 1))
	var cleared: int = reached if victory else maxi(0, reached - 1)
	if cleared > tower_best_floor:
		tower_best_floor = cleared
	var tb: Dictionary = get_tower_bonuses()
	var dinfo: Dictionary = get_tower_diff_info()
	var loot_mult: float = (1.0 + float(tb.get("tower_loot_pct", 0.0))) * float(dinfo.loot_mult)
	var stones: int = int(round(float(active_tower_run.get("loot_stones", 0) + cleared * 70) * loot_mult))
	var qi: int = int(round(float(int(active_tower_run.get("loot_qi", 0)) + cleared * 45) * float(dinfo.loot_mult)))
	var pages: int = int(active_tower_run.get("loot_pages", 0)) + (2 if victory else (1 if cleared >= 3 else 0)) + (1 if str(dinfo.id) == "heaven" and cleared >= 6 else 0)
	var tokens: int = int(active_tower_run.get("loot_tokens", 0)) + (1 if cleared >= 5 else 0)
	spirit_stones += stones
	cultivation_qi += qi
	dao_pages += pages
	love_tokens += tokens
	sect_prestige += cleared * 4
	active_tower_run = {}
	chronicle.append("[镇妖塔] 征战至第 %d 层，带回灵石 +%d、修为 +%d、悟道残页 +%d！" % [cleared, stones, qi, pages])
	state_changed.emit()
	return {"stones": stones, "qi": qi, "pages": pages, "tokens": tokens, "floor": cleared}

func get_tower_synergies() -> Dictionary:
	var counts: Dictionary = {}
	for bid in active_tower_run.get("blessings", []):
		for b in TOWER_BLESSINGS:
			if b.id == str(bid):
				var p: String = str(b.path)
				counts[p] = int(counts.get(p, 0)) + 1
				break
	var tags: Array[String] = []
	var atk_pct := 0.0
	var hp_pct := 0.0
	var mana_pct := 0.0
	if int(counts.get("剑道", 0)) >= 2:
		tags.append("剑魄共鸣 剑修攻击 +12%")
		atk_pct += 0.12
	if int(counts.get("体道", 0)) >= 2:
		tags.append("金身护塔 全军气血 +15%")
		hp_pct += 0.15
	if int(counts.get("符道", 0)) >= 2 or int(counts.get("阵道", 0)) >= 2:
		tags.append("阵符同辉 灵力回复 +20%")
		mana_pct += 0.20
	return {"tags": tags, "atk_pct": atk_pct, "hp_pct": hp_pct, "mana_pct": mana_pct}

func tower_shop_buy(action_id: String) -> String:
	if active_tower_run.is_empty():
		return "未在古塔中"
	var ls: int = int(active_tower_run.get("loot_stones", 0))
	if action_id == "blessing":
		if ls < 120:
			return "塔内暂存灵石不足（需 120）"
		active_tower_run["loot_stones"] = ls - 120
		var ch: Array[Dictionary] = get_tower_blessing_choices(1, true)
		if ch.size() > 0:
			apply_tower_blessing(str(ch[0].id))
			return "购得天道赐福【%s】！" % ch[0].name
		return "暂无新赐福可购"
	elif action_id == "debuff":
		if ls < 80:
			return "塔内暂存灵石不足（需 80）"
		active_tower_run["loot_stones"] = ls - 80
		active_tower_run["debuff_next"] = true
		state_changed.emit()
		return "购得【镇妖弱化符】，下场敌人气血削减 20%！"
	elif action_id == "heal":
		if ls < 70:
			return "塔内暂存灵石不足（需 70）"
		active_tower_run["loot_stones"] = ls - 70
		var c: int = heal_wounded(999)
		dao_heart = mini(100, dao_heart + 10)
		state_changed.emit()
		return "妖商灵泉洗伤！治愈 %d 名伤员，道心 +10！" % c
	return "未知商品"

# ==================== 四季灵候、动态行情与独立刷怪 ====================

func get_season_info() -> Dictionary:
	var m := ((month_count - 1) % 12) + 1
	if m >= 3 and m <= 5:
		return {"name": "春", "desc": "木灵充沛 回血效率微升"}
	elif m >= 6 and m <= 8:
		return {"name": "夏", "desc": "离火炽盛 符法神通略增"}
	elif m >= 9 and m <= 11:
		return {"name": "秋", "desc": "庚金肃杀 剑修锋芒更盛"}
	return {"name": "冬", "desc": "玄水凝气 灵力回复略增"}

func refresh_market_prices() -> void:
	for mid in ["spirit_herb", "wolf_fang", "blood_core"]:
		market_prices[mid] = snappedf(randf_range(0.75, 1.45), 0.05)

func get_market_sell_price(item_id: String) -> int:
	var base: int = int(ITEM_DEFS.get(item_id, {}).get("price", 30))
	var mult: float = float(market_prices.get(item_id, 1.0))
	return maxi(10, int(round(float(base) * 0.85 * mult)))

func get_market_trend_label(item_id: String) -> String:
	var mult: float = float(market_prices.get(item_id, 1.0))
	if mult >= 1.20:
		return "紧俏高价"
	elif mult <= 0.88:
		return "充裕低价"
	return "行情平稳"

func sell_item_at_market(item_id: String, count: int = 1) -> String:
	if not ITEM_DEFS.has(item_id):
		return "未知物品"
	if not remove_item(item_id, count):
		return "持有数量不足"
	var gain: int = get_market_sell_price(item_id) * count
	spirit_stones += gain
	state_changed.emit()
	return "按今日行情售出【%s】×%d，获灵石 +%d！" % [ITEM_DEFS[item_id].name, count, gain]

func _respawn_single_enemy(eid: String) -> bool:
	for existing in world_enemies:
		if str(existing.get("id", "")) == eid:
			return true
	return _spawn_enemy_from_template(eid, true)

func get_talent_tier_by_sum(total: int) -> Dictionary:
	for td in RECRUIT_TALENT_TIERS:
		if total >= int(td.min_sum) and total <= int(td.max_sum):
			return td
	return RECRUIT_TALENT_TIERS[0]

func roll_recruit_dice(dice_count: int) -> Dictionary:
	var n := clampi(dice_count, 1, DICE_MAX)
	var cost := n * DICE_COST
	if spirit_stones < cost:
		return {"ok": false, "msg": "灵石不足，购买 %d 枚问仙骰需要 %d 灵石" % [n, cost]}
	spirit_stones -= cost
	var rolls: Array[int] = []
	var total := 0
	for _i in range(n):
		var r := randi_range(1, 6)
		rolls.append(r)
		total += r
	var tier: Dictionary = get_talent_tier_by_sum(total)
	var surnames := ["沈", "林", "顾", "陆", "谢", "苏", "叶", "温", "楚", "萧", "墨", "白"]
	var given := ["景行", "清晏", "星河", "知微", "长风", "惊鸿", "青崖", "忘尘", "灵均", "明霜", "玄策", "子瞻"]
	var d_name: String = surnames[randi() % surnames.size()] + given[randi() % given.size()]
	var tr: Dictionary = DISCIPLE_TRAITS[randi() % DISCIPLE_TRAITS.size()]
	var tid: String = str(tier.id)
	var pkey := "portrait_male"
	if tid == "red":
		pkey = "portrait_taoist"
	elif tid == "gold":
		pkey = "portrait_female"
	elif tid == "purple":
		pkey = "portrait_male" if randi() % 2 == 0 else "portrait_female"
	var out_res := {
		"ok": true,
		"dice_count": n,
		"cost": cost,
		"rolls": rolls,
		"total": total,
		"tier": tier,
		"can_inner": bool(tier.can_inner),
		"name": d_name,
		"trait": tr,
		"portrait": pkey
	}
	pending_recruit_res = out_res
	state_changed.emit()
	return out_res

func assign_recruited_disciple(recruit_res: Dictionary, dest_unit_id: String) -> String:
	if recruit_res.is_empty() or not bool(recruit_res.get("ok", false)):
		return "无效的招收结果"
	var tier: Dictionary = recruit_res.get("tier", RECRUIT_TALENT_TIERS[0])
	var can_in: bool = bool(recruit_res.get("can_inner", false))
	if dest_unit_id != "outer_disciple" and not can_in:
		return "蓝品凡骨尚不足以直入内门，请先拜入外门修行"
	if not UNIT_DEFS.has(dest_unit_id):
		return "未知宗门编制"
	var tr_n: String = str(recruit_res.get("trait", {}).get("name", ""))
	var pkey: String = str(recruit_res.get("portrait", "portrait_male"))
	var dname: String = str(recruit_res.get("name", "新晋弟子"))
	sect_roster.append(_make_roster_disciple(dest_unit_id, dname, str(tier.id), pkey, tr_n))
	sync_squads_from_roster()
	pending_recruit_res = {}
	quests["recruit_10"] = true
	var b_qi: int = int(tier.get("bonus_qi", 0))
	var b_rep: int = int(tier.get("bonus_rep", 0))
	var b_pts: int = int(tier.get("bonus_pts", 0))
	cultivation_qi += b_qi
	reputation += b_rep
	skill_points += b_pts
	var uname: String = str(UNIT_DEFS[dest_unit_id].name)
	var bonus_parts: Array[String] = []
	if b_qi > 0:
		bonus_parts.append("修为 +%d" % b_qi)
	if b_rep > 0:
		bonus_parts.append("声望 +%d" % b_rep)
	if b_pts > 0:
		bonus_parts.append("悟道点 +%d" % b_pts)
	var b_txt := ("（" + " ".join(bonus_parts) + "）") if bonus_parts.size() > 0 else ""
	chronicle.append("[收徒] 掷出 %d 点迎入【%s】%s 担任【%s】%s。" % [
		int(recruit_res.get("total", 0)), str(tier.short), dname, uname, b_txt
	])
	state_changed.emit()
	return "【%s】%s 已正式编入【%s】%s！" % [str(tier.short), dname, uname, b_txt]

# ==================== 个体弟子突破、升降级与功勋晋升 ====================

func breakthrough_roster_disciple(rid: String) -> String:
	var d: Dictionary = get_roster_disciple(rid)
	if d.is_empty():
		return "未找到该弟子"
	var cur_r: int = int(d.get("realm_idx", 0))
	if cur_r >= REALMS.size() - 1:
		return "%s 已达化神圆满绝巅" % str(d.name)
	var req_qi: int = int(REALMS[cur_r].req_qi)
	var req_merit := 30
	if int(d.get("qi", 0)) < req_qi:
		return "%s 个人修为不足（需 %d/%d）" % [str(d.name), int(d.get("qi", 0)), req_qi]
	if int(d.get("merit", 0)) < req_merit:
		return "%s 战功功勋不足（需 %d 功勋）" % [str(d.name), req_merit]
	d["qi"] = int(d.get("qi", 0)) - req_qi
	d["merit"] = int(d.get("merit", 0)) - req_merit
	d["realm_idx"] = cur_r + 1
	d["lifespan"] = int(d.get("lifespan", 120)) + 40
	var nr_name: String = str(REALMS[cur_r + 1].name)
	chronicle.append("[弟子突破] %s 凭战功踏破桎梏，证入【%s】，寿限增至 %d 载！" % [str(d.name), nr_name, int(d["lifespan"])])
	state_changed.emit()
	return "%s 成功突破至【%s】，寿限 +40 年！" % [str(d.name), nr_name]

func promote_roster_to_inner(rid: String, target_uid: String) -> String:
	var d: Dictionary = get_roster_disciple(rid)
	if d.is_empty():
		return "未找到该弟子"
	if str(d.get("unit_id", "")) != "outer_disciple":
		return "仅外门弟子需晋升内门"
	if not (str(d.get("talent_id", "blue")) in ["purple", "gold", "red"]):
		return "蓝品凡骨尚不足以入内门（需紫品及以上天资）"
	if not (target_uid in ["inner_sword", "inner_tank", "inner_talisman"]):
		return "无效的内门编制"
	var req_merit := 80
	if int(d.get("merit", 0)) < req_merit:
		return "功勋不足（升入内门需 %d 功勋）" % req_merit
	d["merit"] = int(d.get("merit", 0)) - req_merit
	d["unit_id"] = target_uid
	promoted_inner_count += 1
	sync_squads_from_roster()
	var uname: String = str(UNIT_DEFS[target_uid].name)
	chronicle.append("[宗门晋升] 外门弟子 %s 屡立战功，正式晋升为【%s】！" % [str(d.name), uname])
	state_changed.emit()
	return "%s 凭战功正式升为【%s】！" % [str(d.name), uname]

func demote_roster_to_outer(rid: String) -> String:
	var d: Dictionary = get_roster_disciple(rid)
	if d.is_empty():
		return "未找到该弟子"
	if str(d.get("unit_id", "")) == "outer_disciple":
		return "已是外门弟子"
	var old_name: String = str(UNIT_DEFS.get(str(d.unit_id), {}).get("name", "弟子"))
	_cleanup_roster_departure(d, true)
	d["unit_id"] = "outer_disciple"
	sync_squads_from_roster()
	chronicle.append("[宗门调任] %s 由【%s】降调为外门弟子重历修行。" % [str(d.name), old_name])
	state_changed.emit()
	return "已将 %s 降级为【外门弟子】。" % str(d.name)

func get_next_elder_rank(cur_uid: String) -> Dictionary:
	if cur_uid in ["outer_disciple", "inner_sword", "inner_tank", "inner_talisman"]:
		return {"uid": "outer_elder", "name": "外门长老", "merit": 160, "req_realm": 1}
	elif cur_uid == "outer_elder":
		return {"uid": "inner_elder", "name": "内门长老", "merit": 260, "req_realm": 2}
	elif cur_uid == "inner_elder":
		return {"uid": "guardian_elder", "name": "护法长老", "merit": 400, "req_realm": 3}
	elif cur_uid == "guardian_elder":
		return {"uid": "ancestor", "name": "太上老祖", "merit": 600, "req_realm": 4}
	return {}

func promote_roster_to_elder(rid: String) -> String:
	var d: Dictionary = get_roster_disciple(rid)
	if d.is_empty():
		return "未找到该弟子"
	var nxt: Dictionary = get_next_elder_rank(str(d.get("unit_id", "")))
	if nxt.is_empty():
		return "%s 已位列太上老祖尊位" % str(d.name)
	var req_r: int = int(nxt.req_realm)
	var req_m: int = int(nxt.merit)
	if int(d.get("realm_idx", 0)) < req_r:
		return "境界未达【%s】，无法封授【%s】" % [str(REALMS[req_r].name), str(nxt.name)]
	if int(d.get("merit", 0)) < req_m:
		return "功勋不足（封授【%s】需 %d 功勋）" % [str(nxt.name), req_m]
	d["merit"] = int(d.get("merit", 0)) - req_m
	d["unit_id"] = str(nxt.uid)
	if str(d.get("mentor_mode", "none")) == "auto":
		d["mentor_mode"] = "none"
		d["mentor_id"] = ""
	sync_squads_from_roster()
	chronicle.append("[宗门封授] %s 战功赫赫，正式升职为【%s】！" % [str(d.name), str(nxt.name)])
	state_changed.emit()
	return "%s 正式升职为【%s】！" % [str(d.name), str(nxt.name)]


func get_roster_disciple_stats(rd: Dictionary) -> Dictionary:
	var unit: Dictionary = UNIT_DEFS.get(str(rd.get("unit_id", "")), {})
	var mults: Dictionary = {"blue": 1.0, "purple": 1.12, "gold": 1.26, "red": 1.42}
	var talent: float = float(mults.get(str(rd.get("talent_id", "blue")), 1.0))
	var factor: float = talent * (1.0 + float(rd.get("realm_idx", 0)) * 0.1)
	var hp: float = float(unit.get("hp", 100)) * factor
	var atk: float = float(unit.get("atk", 15)) * factor
	var defense: float = float(unit.get("def", 5)) * factor
	var crit: float = 0.0
	var inner: bool = is_inner_or_above(str(rd.get("unit_id", "")))
	if inner:
		_normalize_roster_disciple(rd)
		for iid in rd.equip.values():
			var item: Dictionary = ITEM_DEFS.get(str(iid), {})
			hp += float(item.get("hp", 0))
			atk += float(item.get("atk", 0))
			defense += float(item.get("def", 0))
		var spells: Dictionary = rd.personal_spells
		var lv: int = int(spells.get("sword_art", 0))
		atk += lv * 5
		crit += lv * 0.02
		hp += int(spells.get("body_forge", 0)) * 28 + int(spells.get("iron_armor", 0)) * 12 + int(spells.get("turtle_array", 0)) * 18 + int(spells.get("vein_master", 0)) * 15
		atk += int(spells.get("talisman_art", 0)) * 6 + int(spells.get("vein_master", 0)) * 3
		defense += int(spells.get("iron_armor", 0)) * 4 + int(spells.get("turtle_array", 0)) * 3
		var bonus: Dictionary = rd.pill_bonuses
		hp += int(bonus.get("hp", 0))
		atk += int(bonus.get("atk", 0))
		defense += int(bonus.get("def", 0))
		if str(rd.mentor_mode) == "player":
			hp *= 1.08
			atk *= 1.08
			defense *= 1.08
	return {"hp": int(hp), "atk": int(atk), "def": int(defense), "crit_bonus": crit, "is_inner": inner, "talent_mult": talent}

func get_player_direct_disciples() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for d in sect_roster:
		if str(d.get("mentor_mode", "none")) == "player":
			result.append(d)
	return result

func get_max_direct_disciples() -> int:
	return int(get_sect_rank_def().get("max_disciples", 3))

func _clear_mentored(rid: String) -> void:
	for d in sect_roster:
		if str(d.get("mentor_mode", "none")) == "auto" and str(d.get("mentor_id", "")) == rid:
			d["mentor_mode"] = "none"
			d["mentor_id"] = ""

func _cleanup_roster_departure(rd: Dictionary, return_equip: bool) -> void:
	_normalize_roster_disciple(rd)
	if return_equip:
		for slot in rd.equip:
			var iid: String = str(rd.equip[slot])
			if iid != "":
				add_item(iid)
			rd.equip[slot] = ""
	_clear_mentored(str(rd.get("id", "")))
	rd["mentor_mode"] = "none"
	rd["mentor_id"] = ""

func set_roster_as_player_direct(rid: String) -> String:
	var d: Dictionary = get_roster_disciple(rid)
	if d.is_empty() or not is_inner_or_above(str(d.get("unit_id", ""))):
		return "仅内门及以上弟子可拜师"
	if str(d.get("mentor_mode", "none")) == "player":
		return "该弟子已是亲传"
	if get_player_direct_disciples().size() >= get_max_direct_disciples():
		return "亲传弟子名额已满"
	d["mentor_mode"] = "player"
	d["mentor_id"] = ""
	state_changed.emit()
	return "已收为掌门亲传"

func get_disciple_branch(unit_id: String) -> String:
	match unit_id:
		"inner_sword", "outer_elder", "ancestor":
			return "sword"
		"inner_tank", "guardian_elder":
			return "tank"
		"inner_talisman", "inner_elder":
			return "talisman"
	return ""

func is_inner_disciple(unit_id: String) -> bool:
	return unit_id in ["inner_sword", "inner_tank", "inner_talisman"]

func assign_roster_to_mentor(rid: String, mentor_rid: String) -> String:
	var d: Dictionary = get_roster_disciple(rid)
	var mentor: Dictionary = get_roster_disciple(mentor_rid)
	if rid == mentor_rid or d.is_empty() or mentor.is_empty() or not is_inner_disciple(str(d.get("unit_id", ""))) or not is_inner_or_above(str(mentor.get("unit_id", ""))) or str(mentor.get("mentor_mode", "none")) != "player":
		return "只能拜其他掌门亲传为师，且须为内门弟子"
	if get_disciple_branch(str(d.get("unit_id", ""))) != get_disciple_branch(str(mentor.get("unit_id", ""))):
		return "同系相传：仅同流派内门弟子可拜入其门下"
	if str(d.get("mentor_mode", "none")) == "player":
		_clear_mentored(rid)
	d["mentor_mode"] = "auto"
	d["mentor_id"] = mentor_rid
	state_changed.emit()
	return "已安排师父托管"

func unassign_roster_mentor(rid: String) -> String:
	var d: Dictionary = get_roster_disciple(rid)
	if d.is_empty():
		return "未找到该弟子"
	if str(d.get("mentor_mode", "none")) == "player":
		_clear_mentored(rid)
	d["mentor_mode"] = "none"
	d["mentor_id"] = ""
	state_changed.emit()
	return "已解除师承"

func master_impart_roster_qi(rid: String) -> String:
	var d: Dictionary = get_roster_disciple(rid)
	if d.is_empty() or not is_inner_or_above(str(d.get("unit_id", ""))) or str(d.get("mentor_mode", "none")) != "player":
		return "仅掌门亲传可接受传功"
	if spirit_stones < 80 or cultivation_qi < 40:
		return "灵石或掌门修为不足"
	spirit_stones -= 80
	cultivation_qi -= 40
	d["qi"] = int(d.get("qi", 0)) + 75
	d["merit"] = int(d.get("merit", 0)) + 10
	state_changed.emit()
	return "传功成功"

func equip_roster_item(rid: String, slot_key: String, item_id: String) -> String:
	var d: Dictionary = get_roster_disciple(rid)
	if d.is_empty() or not is_inner_or_above(str(d.get("unit_id", ""))):
		return "仅内门及以上弟子可装备"
	var item: Dictionary = ITEM_DEFS.get(item_id, {})
	var slot: String = str(item.get("slot", ""))
	if not slot_key in ["weapon", "robe", "talisman"] or not (slot == slot_key or (slot_key == "talisman" and slot in ["array", "pet"])):
		return "装备与法位不匹配"
	if not remove_item(item_id):
		return "乾坤袋中无此物"
	_normalize_roster_disciple(d)
	var old: String = str(d.equip.get(slot_key, ""))
	d.equip[slot_key] = item_id
	if old != "":
		add_item(old)
	state_changed.emit()
	return "装备成功"

func unequip_roster_item(rid: String, slot_key: String) -> String:
	var d: Dictionary = get_roster_disciple(rid)
	if d.is_empty() or not is_inner_or_above(str(d.get("unit_id", ""))):
		return "仅内门及以上弟子可卸装"
	_normalize_roster_disciple(d)
	if not slot_key in ["weapon", "robe", "talisman"] or str(d.equip.get(slot_key, "")) == "":
		return "该法位没有装备"
	var old: String = str(d.equip[slot_key])
	d.equip[slot_key] = ""
	add_item(old)
	state_changed.emit()
	return "已卸下装备"

func upgrade_roster_spell(rid: String, spell_id: String) -> String:
	var d: Dictionary = get_roster_disciple(rid)
	if d.is_empty() or not is_inner_or_above(str(d.get("unit_id", ""))):
		return "仅内门及以上弟子可修习功法"
	if not spell_id in DISCIPLE_SPELL_IDS:
		return "未知功法"
	_normalize_roster_disciple(d)
	var spells: Dictionary = d.personal_spells
	var lv: int = int(spells.get(spell_id, 0))
	if lv >= 5 or (lv == 0 and spells.size() >= 2):
		return "功法已满级或已修习两门"
	var cost: int = 50 + lv * 40
	var merit: int = 15 + lv * 10
	if spirit_stones < cost or int(d.get("merit", 0)) < merit:
		return "灵石或弟子功勋不足"
	spirit_stones -= cost
	d["merit"] = int(d.get("merit", 0)) - merit
	spells[spell_id] = lv + 1
	state_changed.emit()
	return "功法修习成功"

func feed_roster_pill(rid: String, pill_id: String) -> String:
	var d: Dictionary = get_roster_disciple(rid)
	if d.is_empty() or not is_inner_or_above(str(d.get("unit_id", ""))):
		return "仅内门及以上弟子可服丹"
	if not pill_id in ["qi_pill", "heal_pill", "calm_pill", "revive_pill"]:
		return "此丹不可用于弟子"
	_normalize_roster_disciple(d)
	var counts: Dictionary = d.pill_counts
	var limit: int = 3 if pill_id == "revive_pill" else 5
	if pill_id != "qi_pill" and int(counts.get(pill_id, 0)) >= limit:
		return "服用次数已达上限"
	if not remove_item(pill_id):
		return "乾坤袋中无此丹"
	if pill_id != "qi_pill":
		counts[pill_id] = int(counts.get(pill_id, 0)) + 1
	match pill_id:
		"qi_pill": d["qi"] = int(d.get("qi", 0)) + 90
		"heal_pill":
			d["wounded"] = false
			d.pill_bonuses["hp"] = int(d.pill_bonuses.get("hp", 0)) + 15
		"calm_pill":
			d.pill_bonuses["atk"] = int(d.pill_bonuses.get("atk", 0)) + 3
			d.pill_bonuses["def"] = int(d.pill_bonuses.get("def", 0)) + 2
		"revive_pill":
			d["wounded"] = false
			d["lifespan"] = int(d.get("lifespan", 120)) + 15
			d["qi"] = int(d.get("qi", 0)) + 120
	sync_squads_from_roster()
	state_changed.emit()
	return "服丹成功"

func _tick_daily_disciple_cultivation() -> void:
	for d in sect_roster:
		var mode: String = str(d.get("mentor_mode", "none"))
		if mode == "player":
			d["qi"] = int(d.get("qi", 0)) + 12
		elif mode == "auto":
			var mentor: Dictionary = get_roster_disciple(str(d.get("mentor_id", "")))
			if mentor.is_empty() or str(mentor.get("mentor_mode", "none")) != "player" or not is_inner_or_above(str(d.get("unit_id", ""))):
				d["mentor_mode"] = "none"
				d["mentor_id"] = ""
				continue
			_normalize_roster_disciple(d)
			var rid: String = str(d.id)
			var gain: int = 16 + int(mentor.get("realm_idx", 0)) * 8 + int(sect_halls.get("preach_hall", 1)) * 5
			d["qi"] = int(d.get("qi", 0)) + gain
			var logs: Array[String] = ["修为 +%d" % gain]
			for slot in ["weapon", "robe", "talisman"]:
				if str(d.equip.get(slot, "")) != "":
					continue
				var best: String = ""
				var score: float = -1.0
				for entry in inventory:
					var iid: String = str(entry.get("item_id", ""))
					var item: Dictionary = ITEM_DEFS.get(iid, {})
					var item_slot: String = str(item.get("slot", ""))
					if int(entry.get("count", 0)) <= 0 or not (item_slot == slot or (slot == "talisman" and item_slot in ["array", "pet"])):
						continue
					var value: float = float(item.get("hp", 0)) * 0.25 + float(item.get("atk", 0)) * 4.0 + float(item.get("def", 0)) * 3.0
					if value > score:
						score = value
						best = iid
				if best != "":
					equip_roster_item(rid, slot, best)
					logs.append("装备 " + best)
			if bool(d.get("wounded", false)):
				var healed: String = feed_roster_pill(rid, "heal_pill")
				if healed != "服丹成功":
					healed = feed_roster_pill(rid, "revive_pill")
				if healed == "服丹成功":
					logs.append("疗伤")
			var realm: int = int(d.get("realm_idx", 0))
			if realm < REALMS.size() - 1:
				var req: int = int(REALMS[realm].req_qi)
				if int(d.qi) < req and int(d.qi) + 90 >= req and feed_roster_pill(rid, "qi_pill") == "服丹成功":
					logs.append("服用聚气丹")
				if int(d.qi) >= req and int(d.get("merit", 0)) >= 30:
					logs.append(breakthrough_roster_disciple(rid))
			if spirit_stones >= 360:
				var preferred: String = "sword_art"
				if str(d.unit_id) == "inner_tank":
					preferred = "body_forge"
				elif str(d.unit_id) == "inner_talisman":
					preferred = "talisman_art"
				if not d.personal_spells.is_empty() and not d.personal_spells.has(preferred) and d.personal_spells.size() >= 2:
					preferred = str(d.personal_spells.keys()[0])
				if upgrade_roster_spell(rid, preferred) == "功法修习成功":
					logs.append("修习 " + preferred)
			d["last_auto_log"] = "；".join(logs)

func complete_tutorial() -> String:
	if not tutorial_done:
		tutorial_done = true
		spirit_stones += 200
		add_item("qi_pill", 1)
		state_changed.emit()
		return "教程完成，获得 200 灵石和聚气丹 1 枚！"
	return "新手教程已完成，入门赠礼已领取。"

func get_active_tracked_tasks() -> Array[Dictionary]:
	var tasks: Array[Dictionary] = []
	if can_breakthrough():
		tasks.append({"id": "bt_ready", "title": "境界突破", "progress_text": "修为已满", "progress": "修为已满", "reward_text": "", "done": false, "claimable": false, "claimed": false, "action_type": "hint", "action_arg": "bt_ready"})
	var vein_done: bool = false
	for vein in controlled_veins.values():
		if bool(vein.get("claimed", false)):
			vein_done = true
	var inner_done: bool = promoted_inner_count >= 1
	var goals: Array = [
		["first_win", "初战扬名：击败1队野外敌军", bool(quests.get("first_win", false))],
		["first_trade", "初涉跑商：完成1次特产买卖", trade_count > 0],
		["first_vein", "占领灵脉：夺取任意灵脉", vein_done],
		["first_inner", "提拔内门：晋升1名内门弟子", inner_done],
		["first_tower", "无尽古塔：通关古塔第1层", tower_best_floor >= 1]
	]
	for goal in goals:
		var id: String = str(goal[0])
		var done: bool = bool(goal[2])
		var claimed: bool = id in claimed_goal_ids
		var progress: String = "1/1" if done else "0/1"
		tasks.append({"id": id, "title": str(goal[1]), "progress_text": progress, "progress": progress, "reward_text": "灵石 ×100", "done": done, "claimable": done and not claimed, "claimed": claimed, "action_type": "claim" if done and not claimed else "hint", "action_arg": id})
	for bounty in bounties:
		if not bool(bounty.get("accepted", false)):
			continue
		var done: bool = bool(bounty.get("done", false))
		var id: String = str(bounty.get("id", ""))
		var progress: String = "1/1" if done else "0/1"
		tasks.append({"id": id, "title": str(bounty.get("title", "悬赏")), "progress_text": progress, "progress": progress, "reward_text": "灵石 ×%d" % int(bounty.get("reward", 0)), "done": done, "claimable": done, "claimed": false, "action_type": "claim" if done else "hint", "action_arg": id})
	return tasks

func claim_tracked_task_reward(task_id: String) -> Dictionary:
	for task in get_active_tracked_tasks():
		if str(task.id) != task_id or not bool(task.claimable):
			continue
		for bounty in bounties:
			if str(bounty.get("id", "")) == task_id:
				var mult: float = 1.2 if str(destiny.get("id", "")) == "qingyun" else 1.0
				var reward: int = int(float(bounty.get("reward", 0)) * mult)
				bounty["claimed"] = true
				spirit_stones += reward
				reputation += int(float(bounty.get("rep", 0)) * mult)
				state_changed.emit()
				bounties.erase(bounty)
				return {"ok": true, "msg": "悬赏奖励已领取", "stones": reward}
		claimed_goal_ids.append(task_id)
		spirit_stones += 100
		state_changed.emit()
		return {"ok": true, "msg": "目标奖励已领取", "stones": 100}
	return {"ok": false, "msg": "目标未完成或奖励已领取", "stones": 0}

func _refresh_trade() -> void:
	trade_stocks = {}
	trade_price_factors = {}
	for loc_id in TRADE_LOCATIONS:
		var loc: Dictionary = TRADE_LOCATIONS[loc_id]
		var stocks: Dictionary = {}
		var factors: Dictionary = {}
		for good_id in TRADE_GOODS:
			stocks[good_id] = randi_range(15, 25) if good_id == loc.specialty else randi_range(2, 6)
			factors[good_id] = randf_range(0.97, 1.03)
		trade_stocks[loc_id] = stocks
		trade_price_factors[loc_id] = factors

func get_trade_goods_for_location(loc_id: String) -> Array:
	var result: Array = []
	if not TRADE_LOCATIONS.has(loc_id):
		return result
	var loc: Dictionary = TRADE_LOCATIONS[loc_id]
	var stocks: Dictionary = trade_stocks.get(loc_id, {})
	var factors: Dictionary = trade_price_factors.get(loc_id, {})
	for good_id in TRADE_GOODS:
		var item: Dictionary = ITEM_DEFS[good_id]
		var specialty: bool = good_id == loc.specialty
		var scarce: bool = good_id == loc.scarce
		var factor: float = float(factors.get(good_id, 1.0))
		var owned: int = 0
		for entry in inventory:
			if str(entry.get("item_id", "")) == good_id:
				owned += int(entry.get("count", 0))
		result.append({"id": good_id, "name": item.name, "desc": item.desc, "buy_price": int(round(float(item.price) * (0.68 if specialty else 1.2) * factor * get_trade_price_multiplier_by_faction(loc_id, true))), "sell_price": int(round(float(item.price) * (1.55 if scarce else 0.55 if specialty else 0.85) * factor * get_trade_price_multiplier_by_faction(loc_id, false))), "stock": int(stocks.get(good_id, 0)), "owned": owned, "is_specialty": specialty, "is_scarce": scarce})
	return result

func buy_trade_good(loc_id: String, good_id: String, count: int) -> Dictionary:
	if count <= 0:
		return {"ok": false, "msg": "数量必须大于零"}
	for good in get_trade_goods_for_location(loc_id):
		if good.id == good_id:
			var cost: int = int(good.buy_price) * count
			if int(good.stock) < count or spirit_stones < cost:
				return {"ok": false, "msg": "库存或灵石不足"}
			spirit_stones -= cost
			trade_stocks[loc_id][good_id] = int(good.stock) - count
			add_item(good_id, count)
			trade_count += 1
			_complete_bounty_type("trade")
			return {"ok": true, "msg": "购买成功"}
	return {"ok": false, "msg": "未知商品或地点"}

func sell_trade_good(loc_id: String, good_id: String, count: int) -> Dictionary:
	if count <= 0:
		return {"ok": false, "msg": "数量必须大于零"}
	for good in get_trade_goods_for_location(loc_id):
		if good.id == good_id:
			if not remove_item(good_id, count):
				return {"ok": false, "msg": "持有数量不足"}
			spirit_stones += int(good.sell_price) * count
			trade_stocks[loc_id][good_id] = int(good.stock) + count
			trade_count += 1
			state_changed.emit()
			return {"ok": true, "msg": "出售成功"}
	return {"ok": false, "msg": "未知商品或地点"}

func get_best_trade_routes(from_loc_id: String) -> Array:
	var routes: Array = []
	for good in get_trade_goods_for_location(from_loc_id):
		for target_id in TRADE_LOCATIONS:
			if target_id == from_loc_id:
				continue
			for target in get_trade_goods_for_location(target_id):
				if target.id == good.id:
					var loc: Dictionary = TRADE_LOCATIONS[target_id]
					routes.append({"good_id": good.id, "good_name": good.name, "buy_price": good.buy_price, "target_id": target_id, "target_name": loc.name, "sell_price": target.sell_price, "unit_profit": int(target.sell_price) - int(good.buy_price)})
	routes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.unit_profit) > int(b.unit_profit))
	return routes


func get_faction_relation(fid: String) -> int:
	if not FACTIONS.has(fid):
		return 0
	var faction: Dictionary = FACTIONS[fid]
	return clampi(int(faction_relations.get(fid, faction["init"])), -100, 100)

func change_faction_relation(fid: String, delta: int, reason: String = "") -> void:
	if not FACTIONS.has(fid):
		return
	faction_relations[fid] = clampi(get_faction_relation(fid) + delta, -100, 100)
	if reason != "":
		chronicle.append("[外交] %s：%s（%+d）" % [str(FACTIONS[fid]["name"]), reason, delta])
	state_changed.emit()

func get_faction_tier_text(fid: String) -> String:
	var relation: int = get_faction_relation(fid)
	if relation <= -50: return "死敌"
	if relation <= -15: return "敌对"
	if relation < 20: return "中立"
	if relation < 55: return "友善"
	return "盟友"

func get_trade_price_multiplier_by_faction(loc_id: String, is_buy: bool) -> float:
	if loc_id == "": return 1.0
	for fid in FACTIONS:
		var faction: Dictionary = FACTIONS[fid]
		if str(faction["loc_id"]) != loc_id: continue
		match get_faction_tier_text(str(fid)):
			"盟友": return 0.85 if is_buy else 1.10
			"友善": return 0.92 if is_buy else 1.05
			"敌对": return 1.15 if is_buy else 0.88
			"死敌": return 1.30 if is_buy else 0.78
	return 1.0

func get_trade_cargo_count() -> int:
	var count: int = 0
	for entry in inventory:
		if str(entry.get("item_id", "")) in TRADE_GOODS:
			count += maxi(0, int(entry.get("count", 0)))
	return count

func get_party_speed_breakdown() -> Dictionary:
	var roster_count: int = sect_roster.size()
	var cargo: int = get_trade_cargo_count()
	var heart_mult: float = 1.12 if dao_heart >= 85 else 1.0
	var streak_bonus: float = minf(float(maxi(win_streak, 0)) * 0.03, 0.15)
	var wounded_mult: float = 0.85 if roster_count > 0 and float(get_total_wounded()) / float(roster_count) > 0.25 else 1.0
	var speed: float = clampf((128.0 - roster_count * 1.6 - cargo * 1.2) * heart_mult * (1.0 + streak_bonus) * wounded_mult, 68.0, 190.0)
	return {"base": 128.0, "roster_count": roster_count, "roster_penalty": roster_count * 1.6, "cargo_count": cargo, "cargo_penalty": cargo * 1.2, "dao_heart_multiplier": heart_mult, "streak_bonus": streak_bonus, "wounded_multiplier": wounded_mult, "speed": speed}

func get_party_move_speed() -> float:
	var breakdown: Dictionary = get_party_speed_breakdown()
	return float(breakdown["speed"])

func resolve_battle_captive(captive: Dictionary, action: String) -> Dictionary:
	if captive.is_empty() or bool(captive.get("resolved", false)) or str(captive.get("id", "")) == "":
		return {"ok": false, "msg": "俘虏无效或已处置"}
	match action:
		"recruit":
			var disciple: Dictionary = _make_roster_disciple("outer_disciple", str(captive.get("name", "")), str(captive.get("quality", "blue")))
			sect_roster.append(disciple)
			sync_squads_from_roster()
		"ransom":
			spirit_stones += maxi(0, int(captive.get("ransom_stones", 0)))
		"release":
			dao_heart = mini(100, dao_heart + 4)
			reputation += 5
			change_faction_relation(str(captive.get("faction_id", "")), 6, "释放俘虏")
		_:
			return {"ok": false, "msg": "未知处置方式"}
	captive["resolved"] = true
	state_changed.emit()
	return {"ok": true, "msg": "俘虏处置成功"}

func _world_location_pos(id: String) -> Vector2:
	var mapped: String = "shuanghua" if id == "frost_city" else id
	for location in settlements:
		if str(location.get("id", "")) == mapped:
			return location.get("pos", Vector2.ZERO)
	if id == "fuyun_gate":
		return Vector2(240, 300)
	return Vector2.ZERO

func init_world_caravans() -> void:
	world_caravans = [
		{"id": "caravan_qingyun", "name": "青云商会商队", "faction_id": "qingyun_guild", "from_loc": "qingyun_market", "to_loc": "frost_city", "cargo_good": "cloud_tea", "cargo_count": 4, "escort_reward": 160},
		{"id": "caravan_frost", "name": "霜华剑阁镖队", "faction_id": "frost_pavilion", "from_loc": "frost_city", "to_loc": "fuyun_gate", "cargo_good": "frost_silk", "cargo_count": 3, "escort_reward": 185}
	]
	for caravan in world_caravans:
		caravan["pos"] = _world_location_pos(str(caravan["from_loc"]))
		caravan["progress"] = 0.0
		caravan["speed"] = 40.0
		caravan["escort_active"] = false
		caravan["cooldown_days"] = 0

func _find_caravan(id: String) -> Dictionary:
	for caravan in world_caravans:
		if str(caravan.get("id", "")) == id:
			return caravan
	return {}

func _return_caravan(caravan: Dictionary) -> void:
	var origin: String = str(caravan.get("from_loc", ""))
	caravan["from_loc"] = str(caravan.get("to_loc", ""))
	caravan["to_loc"] = origin
	caravan["pos"] = _world_location_pos(str(caravan["from_loc"]))
	caravan["progress"] = 0.0
	caravan["escort_active"] = false

func start_caravan_escort(caravan_id: String) -> Dictionary:
	var caravan: Dictionary = _find_caravan(caravan_id)
	if caravan.is_empty() or bool(caravan.get("escort_active", false)) or int(caravan.get("cooldown_days", 0)) > 0:
		return {"ok": false, "msg": "商队不存在或暂不可护送"}
	caravan["escort_active"] = true
	state_changed.emit()
	return {"ok": true, "msg": "已接下护送"}

func complete_caravan_escort(caravan_id: String) -> Dictionary:
	var caravan: Dictionary = _find_caravan(caravan_id)
	if caravan.is_empty() or not bool(caravan.get("escort_active", false)):
		return {"ok": false, "msg": "没有进行中的护送", "stones": 0}
	var reward: int = int(caravan.get("escort_reward", 0))
	spirit_stones += reward
	sect_prestige += 6
	change_faction_relation(str(caravan.get("faction_id", "")), 10, "护送商队")
	_return_caravan(caravan)
	_complete_bounty_type("escort")
	state_changed.emit()
	return {"ok": true, "msg": "护送完成", "stones": reward}

func raid_caravan_penalty(caravan_id: String) -> Dictionary:
	var caravan: Dictionary = _find_caravan(caravan_id)
	if caravan.is_empty() or int(caravan.get("cooldown_days", 0)) > 0:
		return {"ok": false, "msg": "商队不存在或处于冷却", "stones": 0}
	add_item(str(caravan.get("cargo_good", "")), int(caravan.get("cargo_count", 0)))
	spirit_stones += 140
	dao_heart = maxi(0, dao_heart - 10)
	change_faction_relation(str(caravan.get("faction_id", "")), -35, "劫掠商队")
	_return_caravan(caravan)
	caravan["cooldown_days"] = 2
	state_changed.emit()
	return {"ok": true, "msg": "劫掠商队，获得货物与灵石", "stones": 140}

func trigger_vein_raid_if_eligible(force: bool = false) -> bool:
	if bool(vein_raid_event.get("active", false)):
		return false
	var veins: Array = []
	for id in controlled_veins:
		var vein: Dictionary = controlled_veins[id]
		if bool(vein.get("claimed", false)):
			veins.append(id)
	var enemies: Array = []
	for id in ["chiyang_sect", "blood_sect"]:
		if get_faction_relation(id) <= -20:
			enemies.append(id)
	if veins.is_empty() or enemies.is_empty() or (not force and randf() >= 0.3):
		return false
	var vein_id: String = str(veins.pick_random())
	var faction_id: String = str(enemies.pick_random())
	var target: Vector2 = _world_location_pos(vein_id)
	vein_raid_event = {"active": true, "vein_id": vein_id, "attacker_faction": faction_id, "attacker_name": str(FACTIONS[faction_id]["name"]), "pos": target + Vector2(300, -180), "target_pos": target, "power": 500, "reward_stones": 200}
	state_changed.emit()
	return true

func resolve_vein_raid(defended: bool) -> Dictionary:
	if not bool(vein_raid_event.get("active", false)):
		return {"ok": false, "msg": "没有进行中的攻脉事件", "stones": 0}
	var reward: int = 0
	var message: String = "灵脉失守，存储产出受损"
	if defended:
		reward = int(vein_raid_event.get("reward_stones", 0))
		spirit_stones += reward
		sect_prestige += 12
		change_faction_relation("qingyun_guild", 5, "守护灵脉")
		message = "成功守护灵脉"
	else:
		var id: String = str(vein_raid_event.get("vein_id", ""))
		var vein: Dictionary = controlled_veins.get(id, {})
		if not vein.is_empty():
			vein["stored_stones"] = int(int(vein.get("stored_stones", 0)) / 2)
			vein["stored_qi"] = int(int(vein.get("stored_qi", 0)) / 2)
	vein_raid_event = {}
	state_changed.emit()
	return {"ok": true, "msg": message, "stones": reward}

func _rotate_daily_bounties() -> void:
	var kept: Array[Dictionary] = []
	for bounty in bounties:
		if bool(bounty.get("accepted", false)) and not bool(bounty.get("claimed", false)):
			kept.append(bounty)
	bounties = kept
	var target: String = ""
	if not world_enemies.is_empty():
		var enemy: Dictionary = world_enemies[0]
		target = str(enemy.get("id", ""))
	var stamp: String = "%d_%d_%d" % [year_count, month_count, day_count]
	for kind in ["hunt", "trade", "escort"]:
		var title: String = "清剿妖邪" if kind == "hunt" else ("采买特产" if kind == "trade" else "护送商队")
		bounties.append({"id": "daily_%s_%s" % [stamp, kind], "type": kind, "title": title, "target_id": target if kind == "hunt" else "", "reward": 180, "rep": 4, "accepted": false, "done": false})

func _complete_bounty_type(kind: String) -> void:
	for bounty in bounties:
		if str(bounty.get("type", "")) == kind and bool(bounty.get("accepted", false)) and not bool(bounty.get("done", false)):
			bounty["done"] = true
			quests["finish_bounty"] = true

func _decode_position(value: Variant) -> Vector2:
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return Vector2.ZERO

func _encode_world_caravans() -> Array:
	var result: Array = []
	for caravan in world_caravans:
		var copy: Dictionary = caravan.duplicate(true)
		var pos: Vector2 = copy.get("pos", Vector2.ZERO)
		copy["pos"] = [pos.x, pos.y]
		result.append(copy)
	return result

func _encode_raid_event() -> Dictionary:
	var copy: Dictionary = vein_raid_event.duplicate(true)
	if not copy.is_empty():
		for key in ["pos", "target_pos"]:
			var pos: Vector2 = copy.get(key, Vector2.ZERO)
			copy[key] = [pos.x, pos.y]
	return copy

func _encode_strongholds() -> Dictionary:
	var result: Dictionary = strongholds.duplicate(true)
	for sid in result:
		var sh: Dictionary = result[sid]
		var pos: Vector2 = sh.get("pos", Vector2.ZERO)
		sh["pos"] = [pos.x, pos.y]
	return result

func get_stronghold_battle_group(sh_id: String) -> Dictionary:
	var sh: Dictionary = strongholds.get(sh_id, {})
	if sh.is_empty() or str(sh.get("owner", "")) != "enemy":
		return {}
	var count: int = 9 if sh_id == "chiyang_outpost" else 13
	return {"id": sh_id, "stronghold_id": sh_id, "name": sh.get("name", ""), "faction_id": sh.get("faction_id", ""), "faction": "敌宗", "power": sh.get("power", 0), "wave_scale": 1.0, "squads": [{"unit_id": "enemy_sect", "count": count}], "reward_stones": 0, "loot_pool": []}

func capture_stronghold(sh_id: String) -> Dictionary:
	var sh: Dictionary = strongholds.get(sh_id, {})
	if sh.is_empty() or str(sh.get("owner", "")) != "enemy":
		return {"ok": false, "msg": "据点不存在或已攻占"}
	sh["owner"] = "player"
	var bounty: int = 260 if sh_id == "chiyang_outpost" else 380
	spirit_stones += bounty
	sect_prestige += 25
	change_faction_relation(str(sh.get("faction_id", "")), -20, "据点失守")
	change_faction_relation("qingyun_guild", 10, "攻占敌宗据点")
	state_changed.emit()
	return {"ok": true, "msg": "成功攻占据点", "stones": bounty}

func _stronghold_guard(sh: Dictionary) -> Dictionary:
	var rid: String = str(sh.get("garrison_id", ""))
	for disciple: Dictionary in sect_roster:
		if rid != "" and str(disciple.get("id", "")) == rid and not bool(disciple.get("wounded", false)):
			var unit: Dictionary = UNIT_DEFS.get(str(disciple.get("unit_id", "")), {})
			if int(unit.get("tier", 1)) >= 2 and str(disciple.get("unit_id", "")) != "ancestor":
				return disciple
	return {}

func assign_stronghold_garrison(sh_id: String, disciple_id: String) -> Dictionary:
	var sh: Dictionary = strongholds.get(sh_id, {})
	if sh.is_empty() or str(sh.get("owner", "")) != "player":
		return {"ok": false, "msg": "据点尚未攻占"}
	if disciple_id == "":
		sh["garrison_id"] = ""
		state_changed.emit()
		return {"ok": true, "msg": "已撤回驻军"}
	var candidate: Dictionary = _stronghold_guard({"garrison_id": disciple_id})
	if candidate.is_empty():
		return {"ok": false, "msg": "须指派未受伤的内门弟子或长老"}
	for sid in strongholds:
		if sid != sh_id and str(strongholds[sid].get("garrison_id", "")) == disciple_id:
			return {"ok": false, "msg": "该弟子已驻守其他据点"}
	sh["garrison_id"] = disciple_id
	state_changed.emit()
	return {"ok": true, "msg": "驻军已指派"}

func collect_stronghold_tax(sh_id: String) -> Dictionary:
	var sh: Dictionary = strongholds.get(sh_id, {})
	if sh.is_empty() or str(sh.get("owner", "")) != "player":
		return {"ok": false, "msg": "据点尚未攻占", "stones": 0, "qi": 0}
	var stones: int = int(sh.get("stored_stones", 0))
	var qi: int = int(sh.get("stored_qi", 0))
	sh["stored_stones"] = 0
	sh["stored_qi"] = 0
	spirit_stones += stones
	cultivation_qi += qi
	state_changed.emit()
	return {"ok": true, "msg": "已领取据点税收", "stones": stones, "qi": qi}

func _add_guest(tier: String) -> Dictionary:
	var unit: String = "outer_disciple" if tier == "blue" else "inner_sword"
	var disciple: Dictionary = _make_roster_disciple(unit, "", tier)
	disciple["realm_idx"] = 2 if tier == "blue" else (3 if tier == "purple" else 5)
	sect_roster.append(disciple)
	sync_squads_from_roster()
	return disciple

func hire_mercenary_guest(tier: String) -> Dictionary:
	var costs: Dictionary = {"blue": 320, "purple": 580, "gold": 920}
	if not costs.has(tier):
		return {"ok": false, "msg": "客卿品级无效"}
	var cost: int = int(costs[tier])
	if spirit_stones < cost:
		return {"ok": false, "msg": "灵石不足"}
	spirit_stones -= cost
	var disciple: Dictionary = _add_guest(tier)
	state_changed.emit()
	return {"ok": true, "msg": "客卿已加入宗门", "disciple": disciple, "stones": cost}

func upgrade_sect_armory() -> Dictionary:
	if sect_armory_level >= 3:
		return {"ok": false, "msg": "制式换装已满级"}
	var cost: int = 450 * (sect_armory_level + 1)
	if spirit_stones < cost:
		return {"ok": false, "msg": "灵石不足"}
	spirit_stones -= cost
	sect_armory_level += 1
	state_changed.emit()
	return {"ok": true, "msg": "宗门制式换装已升级", "level": sect_armory_level, "stones": cost}

func can_claim_seven_day_checkin() -> bool:
	return checkin_days_claimed < 7 and checkin_last_day_key != ("%d_%d_%d" % [year_count, month_count, day_count])

func get_seven_day_checkin_status() -> Dictionary:
	return {"claimed_days": checkin_days_claimed, "can_claim": can_claim_seven_day_checkin(), "next_day": mini(checkin_days_claimed + 1, 7) if checkin_days_claimed < 7 else 0, "rewards": SEVEN_DAY_REWARDS.duplicate(true)}

func claim_seven_day_checkin(double_reward: bool = false) -> Dictionary:
	if not can_claim_seven_day_checkin():
		return {"ok": false, "msg": "今日已领取或七日奖励已领完"}
	var reward: Dictionary = SEVEN_DAY_REWARDS[checkin_days_claimed]
	var multiplier: int = 2 if double_reward else 1
	var stones: int = int(reward.get("stones", 0)) * multiplier
	spirit_stones += stones
	var items: Dictionary = reward.get("items", {})
	for item_id in items:
		var amount: int = int(items[item_id])
		match str(item_id):
			"purple_guest": _add_guest("purple")
			"gold_guest": _add_guest("gold")
			"dao_pages": dao_pages += amount * multiplier
			"love_tokens": love_tokens += amount * multiplier
			_:
				var item: Dictionary = ITEM_DEFS.get(item_id, {})
				var factor: int = multiplier if str(item.get("cat", "")) in ["pill", "material"] else 1
				add_item(str(item_id), amount * factor)
	checkin_days_claimed += 1
	checkin_last_day_key = "%d_%d_%d" % [year_count, month_count, day_count]
	state_changed.emit()
	return {"ok": true, "msg": "签到奖励已领取", "day": checkin_days_claimed, "stones": stones}
