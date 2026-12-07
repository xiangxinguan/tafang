extends RefCounted

const WAREHOUSES := ["竹编仓", "加固仓", "守园站"]
const CAPACITIES := [20, 24, 28]
const UPGRADE_CLEARS := [0, 1, 4]
const UPGRADE_PRICES := [0, 100, 180]
const CART_COINS := 5
const MODULES := {
	&"lockbox": {"name": "锁蕉箱", "price": 45, "clear": 1,
		"detail": "每波首次有普通动物能拿走至少 2 串时，少拿 1 串。灰尾鼠和黑熊无效。"},
	&"bell": {"name": "警铃架", "price": 40, "clear": 1,
		"detail": "每波首只带蕉离仓的普通动物减速 25%，持续 2 秒。"},
	&"cart": {"name": "回运滑车", "price": 35, "clear": 4,
		"detail": "每波首次追回香蕉时，额外获得 5 椰壳币。"},
}


static func warehouse(cleared: int) -> int:
	return int(cleared >= 1) + int(cleared >= 4)


static func silver_target(capacity: int) -> int:
	return ceili(capacity * 0.8)


static func stars_for(won: bool, bananas: int, capacity := 20) -> int:
	if not won:
		return 0
	return 1 + int(bananas >= silver_target(capacity)) + int(bananas == capacity)
