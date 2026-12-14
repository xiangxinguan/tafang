extends RefCounted

const RESCUE := &"rescue"
const VANGUARD := &"vanguard"
const STRONG := &"strong"
const NEAREST := &"nearest"
const PRIORITIES := {
	RESCUE: ["救蕉优先", "先打背蕉动物，再拦截先头。"],
	VANGUARD: ["拦截先头", "优先拦截快到蕉仓的动物。"],
	STRONG: ["优先强敌", "优先攻击血量最高的动物。"],
	NEAREST: ["就近攻击", "优先攻击离塔最近的动物。"],
}

const POWER := &"power"
const CONTROL := &"control"
const BRANCHES := {POWER: "强攻专精", CONTROL: "牵制专精"}
const CONTROL_RANGE := 0.6
const CONTROL_SLOW := 0.20
const CONTROL_NET_SLOW := 0.55
const COMMAND_SLOW := 0.50
const COMMAND_SECONDS := 4.0
const COMMAND_MAX := 2
const COMMAND_REFILL_WAVES := 3


static func bonus_damage(kind: String) -> int:
	return 2 if kind == "crossbow" or kind == "king" else 1
