extends RefCounted

const GRID := 64.0
const BANANAS := 20
const Tactics := preload("res://data/tower_tactics.gd")
const LateLevels := preload("res://data/ravine_levels.gd")
const ANIMALS := ["mouse", "weasel", "beetle", "raccoon", "fox", "bear"]
const TOWERS := ["dart", "coconut", "net", "crossbow", "drum", "king"]

const ENEMIES := {
	"mouse": {"name": "灰尾鼠", "speed": 2.0, "loaded": 1.6, "hp": 3, "carry": 1, "armor": 0},
	"weasel": {"name": "疾跑鼬", "speed": 3.2, "loaded": 2.8, "hp": 4, "carry": 1, "armor": 0},
	"beetle": {"name": "硬壳甲虫", "speed": 1.3, "loaded": 1.0, "hp": 10, "carry": 2, "armor": 1},
	"raccoon": {"name": "背篓浣熊", "speed": 1.7, "loaded": 1.2, "hp": 12, "carry": 3, "armor": 0},
	"fox": {"name": "赤尾狐", "speed": 2.7, "loaded": 2.4, "hp": 9, "carry": 2, "armor": 0},
	"bear": {"name": "黑熊首领", "speed": 1.10, "loaded": 0.80, "hp": 60, "carry": 5, "armor": 2},
}

const MONKEYS := {
	"dart": {"name": "竹镖猴", "cost": 70, "upgrade": 60, "interval": 0.55, "range": 3.0,
		"intro": "快速投出竹镖，逐个打击动物。",
		"level": 1, "detail": "单发 1 点 · 升级为 2 点"},
	"coconut": {"name": "椰果猴", "cost": 110, "upgrade": 80, "interval": 1.20, "range": 3.0,
		"intro": "椰果落地爆开，能同时打击一群动物。",
		"level": 1, "detail": "范围 1 格 · 升级为 1.3 格"},
	"net": {"name": "藤网猴", "cost": 80, "upgrade": 60, "interval": 1.25, "range": 3.0,
		"intro": "抛出藤网，减慢一只动物的脚步。",
		"level": 2, "detail": "减速 30% · 升级为 45%"},
	"crossbow": {"name": "穿甲弩猴", "cost": 150, "upgrade": 95, "interval": 1.00, "range": 4.0,
		"intro": "从远处发射弩箭，无视动物护甲。",
		"level": 4, "detail": "无视护甲 · 伤害 4 → 6"},
	"drum": {"name": "雷鼓猴", "cost": 180, "upgrade": 110, "interval": 1.40, "range": 3.0,
		"intro": "雷珠在相邻动物间跳跃，连续命中。",
		"level": 5, "detail": "跃距 1.8 格 · 连锁 3 → 4"},
	"king": {"name": "金箍猴王", "cost": 220, "upgrade": 140, "interval": 1.50, "range": 2.4,
		"intro": "每1.5秒投棒，旋转2.4秒打击途经的怪物。",
		"level": 6, "detail": "每0.4秒造成3→4点伤害"},
}

# Campaign only. Each route has a different length and different tower coverage.
# HP at wave endpoints, time between spawns, movement multiplier and late cargo bonus.
const PRESSURE := [
	{"first": 1.75, "last": 5.85, "interval": 1.08, "pace": 1.04, "escape": .03},
	{"first": 2.05, "last": 6.85, "interval": .96, "pace": 1.05, "escape": .06},
	{"first": 1.90, "last": 6.45, "interval": .90, "pace": 1.06, "escape": .09},
	{"first": 1.60, "last": 7.25, "interval": .88, "pace": 1.06, "escape": .12},
	{"first": 1.65, "last": 7.45, "interval": .82, "pace": 1.06, "escape": .12},
	{"first": 1.38, "last": 7.95, "interval": .80, "pace": 1.07, "escape": .12},
]
const FINAL_BEAR_HP := 220

const LEVELS := [
	{
		"name": "竹林小径", "terrain": "竹林宽弧", "cash": 180, "interval": 1.60,
		"route": [Vector2(58,312), Vector2(246,236), Vector2(447,190), Vector2(644,197),
			Vector2(811,263), Vector2(897,329)],
		"slots": [Vector2(175,204), Vector2(383,209), Vector2(504,294), Vector2(602,425),
			Vector2(755,313), Vector2(805,190)],
		"waves": [[4], [5], [6], [7], [8], [9], [10], [11]],
	},
	{
		"name": "竹溪浅滩", "terrain": "沿溪 S 弯", "cash": 180, "interval": 1.40,
		"route": [Vector2(906,169), Vector2(755,168), Vector2(641,222), Vector2(540,321),
			Vector2(404,322), Vector2(305,254), Vector2(222,240), Vector2(63,310)],
		"slots": [Vector2(151,252), Vector2(341,259), Vector2(434,222), Vector2(581,224),
			Vector2(721,233), Vector2(823,359)],
		"waves": [[6,0], [6,1], [6,2], [7,2], [7,3], [7,4], [8,4], [8,5]],
	},
	{
		"name": "石门竹坡", "terrain": "石坡回折", "cash": 190, "interval": 1.20,
		"route": [Vector2(60,363), Vector2(300,362), Vector2(398,320), Vector2(425,255),
			Vector2(335,242), Vector2(220,242), Vector2(208,153), Vector2(291,133),
			Vector2(552,153), Vector2(715,207), Vector2(909,221)],
		"slots": [Vector2(165,224), Vector2(343,208), Vector2(349,307), Vector2(507,305),
			Vector2(609,434), Vector2(754,304), Vector2(836,173)],
		"waves": [[6,2,0], [6,2,1], [6,3,1], [6,3,2], [6,4,2], [6,4,3], [6,5,3], [6,5,4], [6,6,4]],
	},
	LateLevels.BRIDGE, LateLevels.MIST, LateLevels.MOON,
]


static func campaign_stats(id: int, wave: int, kind: String) -> Dictionary:
	var stats: Dictionary = ENEMIES[kind].duplicate()
	var pressure: Dictionary = PRESSURE[id - 1]
	var progress := float(wave) / maxi(1, LEVELS[id - 1].waves.size() - 1)
	var strength := lerpf(pressure.first, pressure.last, progress)
	stats.hp = FINAL_BEAR_HP if kind == "bear" else roundi(stats.hp * strength)
	stats.speed *= pressure.pace
	stats.loaded *= pressure.pace * lerpf(1.0, 1.0 + pressure.escape, progress)
	return stats


static func wave_order(counts: Array) -> Array[String]:
	var result: Array[String] = []
	var remaining := counts.duplicate()
	var bosses := int(remaining.pop_back()) if remaining.size() == ANIMALS.size() else 0
	while remaining.max() > 0:
		for index in remaining.size():
			if remaining[index] > 0:
				result.append(ANIMALS[index])
				remaining[index] -= 1
	for i in bosses:
		result.append("bear")
	return result


static func introduced_animals(level_id: int) -> Array[String]:
	var seen := {}
	var introduced: Array[String] = []
	for index in level_id:
		for counts: Array in LEVELS[index].waves:
			for column in counts.size():
				var kind: String = ANIMALS[column]
				if counts[column] > 0 and not seen.has(kind):
					seen[kind] = true
					if index == level_id - 1:
						introduced.append(kind)
	return introduced


static func tower_investment(tower: Dictionary) -> int:
	var stats: Dictionary = MONKEYS[tower.kind]
	var total := int(stats.cost) + (int(stats.upgrade) if tower.upgraded else 0)
	if Tactics.BRANCHES.has(tower.get("specialization", &"")):
		total += specialization_price(tower.kind)
	return total


static func specialization_price(kind: String) -> int:
	return int(MONKEYS[kind].upgrade) + 40


static func tower_range(kind: String, specialization: StringName = &"") -> float:
	var extra := Tactics.CONTROL_RANGE if specialization == Tactics.CONTROL else 0.0
	return (float(MONKEYS[kind].range) + extra) * GRID
