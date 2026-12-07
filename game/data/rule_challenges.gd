extends RefCounted

const BEAR_HALF := 30
const WINDUP := .8
const RUSH_TIME := 1.5
const RUSH_SPEED := 2.2
const MODES := {
	&"bridges": {"level": 4, "name": "双桥限塔", "limit": 4, "recover": 0,
		"rule": "场上同时最多 %d 座猴塔，卖掉可腾出名额。",
		"reward": "双桥门牌", "color": Color("#c6894a")},
	&"mist": {"level": 5, "name": "雾谷追回", "limit": 0, "recover": 6,
		"rule": "击退正在携蕉返程的动物，就能追回香蕉。",
		"reward": "雾谷门牌", "color": Color("#89c7b1")},
	&"bear": {"level": 6, "name": "黑熊试炼", "limit": 0, "recover": 0,
		"rule": "黑熊在末波出场，血量降至一半时会蓄力冲刺。",
		"reward": "黑熊门牌", "color": Color("#d48785")},
}
const CLEAR_GOAL := "守完全部波次，至少保住 1 串香蕉"


static func reached(key: StringName, won: bool, recovered: int) -> bool:
	return won and recovered >= int(MODES[key].recover)


static func goal(key: StringName) -> String:
	var required: int = MODES[key].recover
	if required > 0:
		return CLEAR_GOAL + "，并追回至少 %d 串" % required
	return CLEAR_GOAL
