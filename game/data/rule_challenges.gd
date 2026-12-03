extends RefCounted

const BEAR_HALF := 30
const WINDUP := .8
const RUSH_TIME := 1.5
const RUSH_SPEED := 2.2
const MODES := {
	&"bridges": {"level": 4, "name": "双桥限塔", "limit": 4, "recover": 0,
		"goal": "通关溪谷栈桥 · 场上同时最多 4 座塔", "reward": "双桥门牌", "color": Color("#c6894a")},
	&"mist": {"level": 5, "name": "雾谷追回", "limit": 0, "recover": 6,
		"goal": "通关雾谷回廊 · 至少追回 6 串香蕉", "reward": "雾谷门牌", "color": Color("#89c7b1")},
	&"bear": {"level": 6, "name": "黑熊试炼", "limit": 0, "recover": 0,
		"goal": "通关月下蕉仓 · 黑熊半血后会蓄力冲刺", "reward": "黑熊门牌", "color": Color("#d48785")},
}


static func reached(key: StringName, won: bool, recovered: int) -> bool:
	return won and recovered >= int(MODES[key].recover)
