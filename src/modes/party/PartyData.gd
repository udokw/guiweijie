extends RefCounted
## 岔路决斗版共享数据：队伍、主题、角色技能、道具。
## 只放常量与纯函数，不持有节点。

const TEAM_COLORS := [Color("e0503f"), Color("3f7fe0"), Color("3fbf6f"), Color("e0b040")]
const TEAM_NODES := ["红队", "蓝队", "绿队", "金队"]

const THEME_IDS := [
	"cozy", "dusk", "frost", "ember", "jade", "void", "dune", "clock",
	"suzhou", "taihe", "pingyao", "lujiazui", "venice", "iceland", "camp", "leiyu",
]
const THEME_NAMES := [
	"晴日牧野", "暮色浮岛", "霜封冰湖", "熔火裂谷", "翠玉雨林", "虚空星海", "沙海神庙", "齿轮高塔",
	"拙政园·曲廊", "太和殿·金砖广场", "平遥古城·雨街", "陆家嘴·滨江夜色", "威尼斯·晨运河",
	"冰岛·黑沙滩", "星辉营地", "雷域",
]
const THEME_SHORT := [
	"晴日", "暮色", "霜封", "熔火", "翠玉", "虚空", "沙海", "齿轮",
	"园林", "金殿", "雨街", "滨江", "水城", "黑沙", "营地", "雷域",
]

## 12 个国风角色，与 assets/pieces/<slug>/gen/final_*.glb 一一对应。
## effect：move 立即前进 / shield 护盾 / coins 金币 / duel 下次决斗加值 /
##         shield_duel / coins_shield / shield_coins / move_safe
static var CHARACTERS := [
	{"slug": "swordsman", "name": "剑客", "skill": "剑意·疾行", "desc": "立即前进 2 格", "effect": "move", "value": 2},
	{"slug": "daoshi", "name": "道士", "skill": "八卦护身", "desc": "获得护盾，免疫一次决斗退后", "effect": "shield", "value": 0},
	{"slug": "gongshou", "name": "弓手", "skill": "疾风步", "desc": "立即前进 3 格", "effect": "move", "value": 3},
	{"slug": "diwang", "name": "帝王", "skill": "王者号令", "desc": "获得 3 金币", "effect": "coins", "value": 3},
	{"slug": "anqi", "name": "暗器使", "skill": "淬毒暗器", "desc": "下一次决斗拼点 +3", "effect": "duel", "value": 3},
	{"slug": "biaoshi", "name": "镖师", "skill": "铁镖护体", "desc": "获得护盾，下次决斗 +2", "effect": "shield_duel", "value": 2},
	{"slug": "nvjiang", "name": "女将", "skill": "红缨突进", "desc": "立即前进 2 格", "effect": "move", "value": 2},
	{"slug": "jiguan", "name": "机关傀", "skill": "机关巧取", "desc": "获得 2 金币与护盾", "effect": "coins_shield", "value": 2},
	{"slug": "danshi", "name": "丹师", "skill": "炼丹服饵", "desc": "获得护盾并回复 1 金币", "effect": "shield_coins", "value": 1},
	{"slug": "yueshi", "name": "乐师", "skill": "余音绕梁", "desc": "获得 2 金币", "effect": "coins", "value": 2},
	{"slug": "yingwei", "name": "影卫", "skill": "潜行", "desc": "立即前进 1 格，本回合不触发决斗", "effect": "move_safe", "value": 1},
	{"slug": "yulong", "name": "御龙使", "skill": "龙威", "desc": "下次决斗 +3 并获得护盾", "effect": "duel_shield", "value": 3},
]

const ITEM_ORDER := ["shield", "feather", "charm"]
const ITEMS := {
	"shield": {"name": "护身符", "desc": "免疫一次决斗失败后的退后"},
	"feather": {"name": "疾行符", "desc": "下一次移动 +2 格"},
	"charm": {"name": "锦囊", "desc": "下一次决斗 +2 拼点"},
}

## 内容包覆盖：按 slug 合并字段（只改数据，不新增代码行为）
static func apply_content(rows) -> void:
	if not (rows is Array):
		return
	for row in rows:
		if not (row is Dictionary):
			continue
		var slug := String(row.get("slug", ""))
		if slug == "":
			continue
		for i in CHARACTERS.size():
			if String(CHARACTERS[i].get("slug", "")) != slug:
				continue
			for k in row.keys():
				if String(k) != "slug":
					CHARACTERS[i][k] = row[k]
			break


static func char_of(index: int) -> Dictionary:
	return CHARACTERS[posmod(index, CHARACTERS.size())]

static func theme_name(id: String) -> String:
	var i := THEME_IDS.find(id)
	return THEME_NAMES[i] if i >= 0 else id
