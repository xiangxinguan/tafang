extends RefCounted

const SLOTS := {
	&"roof": {"name": "屋顶", "items": {&"leaf_roof": "竹叶屋顶", &"moon_roof": "月夜弦瓦"}},
	&"plaque": {"name": "门牌", "items": {
		&"woven_plaque": "竹编门牌", &"stone_plaque": "溪石门牌", &"moon_plaque": "月轮门牌"}},
	&"lamp": {"name": "角灯", "items": {
		&"night_lamp": "月夜灯", &"amber_lamp": "琥珀角灯", &"moon_lamps": "月夜双灯"}},
	&"dart": {"name": "竹镖猴", "items": {&"dart_knot": "竹叶发结"}},
	&"net": {"name": "藤网猴", "items": {&"net_belt": "织纹腰带"}},
	&"drum": {"name": "雷鼓猴", "items": {&"drum_ribbon": "彩结"}},
}
const MOON := {&"roof": &"moon_roof", &"plaque": &"moon_plaque", &"lamp": &"moon_lamps"}
const REWARDS := [
	{"stars": 2, "name": "竹叶屋顶、竹叶发结", "items": [&"leaf_roof", &"dart_knot"]},
	{"stars": 4, "name": "竹编门牌、织纹腰带", "items": [&"woven_plaque", &"net_belt"]},
	{"stars": 8, "name": "溪石门牌", "items": [&"stone_plaque"]},
	{"stars": 12, "name": "月夜灯、彩结", "items": [&"night_lamp", &"drum_ribbon"]},
	{"stars": 16, "name": "琥珀角灯", "items": [&"amber_lamp"]},
	{"stars": 18, "name": "月夜蕉仓、全战役徽章",
		"items": [&"moon_roof", &"moon_plaque", &"moon_lamps", &"campaign_badge"]},
]


static func threshold(item: StringName) -> int:
	for reward: Dictionary in REWARDS:
		if reward.items.has(item):
			return reward.stars
	return 0


static func next_reward(total: int) -> Dictionary:
	for reward: Dictionary in REWARDS:
		if total < reward.stars:
			return reward
	return {}


static func next_text(total: int) -> String:
	var reward := next_reward(total)
	if reward.is_empty():
		return "已解锁月夜蕉仓和全战役徽章"
	return "再得 %d 星可解锁 %s" % [reward.stars - total, reward.name]
