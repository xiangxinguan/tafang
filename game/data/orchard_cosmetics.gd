extends RefCounted

const TONES := ["原色", "蜜金", "霜蓝", "绯红"]
const WAREHOUSE_SLOTS := [&"roof", &"plaque", &"lamp"]
const MONKEY_SLOTS := [&"dart", &"coconut", &"net", &"crossbow", &"drum", &"king"]
const SLOTS := {
	&"roof": {"name": "屋顶", "items": {&"leaf_roof": "竹叶屋顶", &"moon_roof": "月夜弦瓦",
		&"moss_roof": "苔青瓦", &"copper_roof": "赤铜瓦", &"frost_roof": "青霜瓦"}},
	&"plaque": {"name": "门牌", "items": {
		&"woven_plaque": "竹编门牌", &"stone_plaque": "溪石门牌", &"moon_plaque": "月轮门牌",
		&"leaf_plaque": "青叶门牌", &"sun_plaque": "金穗门牌"}},
	&"lamp": {"name": "角灯", "items": {
		&"night_lamp": "月夜灯", &"amber_lamp": "琥珀角灯", &"moon_lamps": "月夜双灯",
		&"jade_lamp": "青玉灯", &"peach_lamp": "桃花灯", &"river_lamps": "溪蓝双灯"}},
	&"dart": {"name": "竹镖猴", "items": {&"dart_knot": "竹叶发结", &"dart_feather": "翠羽帽饰", &"dart_scarf": "柿红围巾"}},
	&"coconut": {"name": "椰果猴", "items": {&"coco_necklace": "琥珀项链", &"coco_badge": "象牙别针"}},
	&"net": {"name": "藤网猴", "items": {&"net_belt": "织纹腰带", &"net_ribbon": "水纹领带", &"net_bead": "溪蓝珠链"}},
	&"crossbow": {"name": "穿甲弩猴", "items": {&"bow_pin": "银盾胸针", &"bow_collar": "靛蓝护领"}},
	&"drum": {"name": "雷鼓猴", "items": {&"drum_ribbon": "彩结", &"drum_ring": "铜环项链", &"drum_sash": "朱红领巾"}},
	&"king": {"name": "金箍猴王", "items": {&"king_plume": "金冠羽饰", &"king_clasp": "紫玉胸扣"}},
}
const MOON := {&"roof": &"moon_roof", &"plaque": &"moon_plaque", &"lamp": &"moon_lamps"}
const BAMBOO_SET := {&"roof": &"moss_roof", &"plaque": &"leaf_plaque", &"lamp": &"jade_lamp"}
const SET_PRICE := 145
const PRICES := {
	&"moss_roof": 70, &"copper_roof": 85, &"frost_roof": 85,
	&"leaf_plaque": 45, &"sun_plaque": 60,
	&"jade_lamp": 55, &"peach_lamp": 65, &"river_lamps": 90,
	&"dart_feather": 55, &"dart_scarf": 70, &"coco_necklace": 60, &"coco_badge": 55,
	&"net_ribbon": 65, &"net_bead": 60, &"bow_pin": 75, &"bow_collar": 80,
	&"drum_ring": 75, &"drum_sash": 85, &"king_plume": 105, &"king_clasp": 95,
}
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


static func allowed(slot: StringName, item: StringName) -> bool:
	return SLOTS.has(slot) and (item == &"" or SLOTS[slot].items.has(item))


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


static func tone(look: Dictionary, slot: StringName) -> int:
	return clampi(int(look.get(String(slot) + "_tone", 0)), 0, TONES.size() - 1)
