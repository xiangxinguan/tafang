extends RefCounted

const Data := preload("res://data/campaign.gd")
const Style := preload("res://scripts/ui/orchard_style.gd")
const Dock := preload("res://scripts/ui/tower_dock.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Medal := preload("res://scripts/ui/campaign_medal.gd")
const Prep := preload("res://data/orchard_prep.gd")
const Cosmetics := preload("res://data/orchard_cosmetics.gd")
const Rules := preload("res://data/rule_challenges.gd")
const RuleScores := preload("res://scripts/save/rule_scores.gd")
const DailyScores := preload("res://scripts/save/daily_scores.gd")

static func record(battle: Battle, won: bool, save: Save, daily: Dictionary,
		daily_scores: DailyScores, rules: RuleScores) -> Dictionary:
	if battle.rule_id != &"":
		var first := rules.finish(battle.rule_id, won, battle.bananas, battle.recovered)
		return {"mode": "rule", "passed": Rules.reached(battle.rule_id, won, battle.recovered),
			"first": first, "bonus": first, "stars": 0, "best": rules.best(battle.rule_id)}
	if not daily.is_empty():
		var previous := daily_scores.best(daily.date, daily.config_version)
		var best := daily_scores.record(daily.date, daily.config_version, battle.bananas) if won else previous
		return {"mode": "daily", "passed": won, "bonus": best > previous, "stars": 0, "best": best}
	var previous := save.total_stars()
	var first := save.finish(battle.level_id, won, battle.bananas)
	var tier_changed := Cosmetics.next_reward(previous) != Cosmetics.next_reward(save.total_stars())
	return {"mode": "campaign", "passed": won, "first": first, "stars": Prep.stars_for(won, battle.bananas),
		"bonus": tier_changed or (first and battle.level_id < Data.LEVELS.size())}


static func show_in(parent: Control, battle: Battle, won: bool, report: Dictionary,
		save: Save, leave: String) -> Panel:
	var card := Style.popup(parent, Vector2(650, 502))
	var title := "守园成功" if won else "蕉仓失守"
	if report.mode == "rule":
		title = "挑战达成" if report.passed else "挑战未达成"
	Style.label(card, title, Vector2(40, 28), 49)
	Style.label(card, "剩余 %d 串    追回 %d 串    椰壳币 %d" %
		[battle.bananas, battle.recovered, battle.coins], Vector2(42, 109), 23)
	var has_next: bool = report.mode == "campaign" and battle.level_id < Data.LEVELS.size()
	if report.mode == "rule":
		_rule_review(card, battle.rule_id, report)
	elif report.mode == "daily":
		_score_badge(card, "每日挑战最佳成绩", "保住香蕉  %d / %d 串" % [report.best, Data.BANANAS], report.bonus)
	else:
		if report.first and has_next:
			_unlock(card, battle.level_id + 1)
		elif won and not has_next:
			_campaign_clear(card, save)
		var total := save.total_stars()
		Style.label(card, "本局 %d 星  ·  最佳 %d 星  ·  累计 %d / 18 星" %
			[report.stars, save.stars(battle.level_id), total], Vector2(42, 301), 20)
		Style.label(card, Cosmetics.next_text(total), Vector2(42, 337), 19)
		if total >= Cosmetics.threshold(&"campaign_badge"):
			var medal := Medal.new()
			medal.position = Vector2(559, 338)
			medal.scale = Vector2.ONE * .65
			card.add_child(medal)
	Style.button(card, "再玩一次", Rect2(40, 402, 175, 61)).name = "Replay"
	Style.button(card, leave, Rect2(232, 402, 186, 61)).name = "Leave"
	if won and has_next:
		Style.button(card, "下一关", Rect2(424, 402, 185, 61), "green").name = "Next"
	return card


static func _rule_review(card: Panel, key: StringName, report: Dictionary) -> void:
	var mode: Dictionary = Rules.MODES[key]
	Style.box(card, Rect2(40, 167, 570, 152), Style.PAPER, 13, Style.EDGE)
	Style.label(card, mode.goal, Vector2(59, 185), 21, Style.INK)
	Style.label(card, "最佳保住 %d 串 · 最佳追回 %d 串" % [report.best.bananas, report.best.recovered],
		Vector2(59, 229), 20, Style.INK)
	var status := "首次达成获得" if report.first else ("已解锁" if report.best.completed else "首次达成后解锁")
	Style.label(card, "%s  %s" % [status, mode.reward], Vector2(59, 270), 20, Style.INK)


static func _campaign_clear(card: Control, save: Save) -> void:
	Style.box(card, Rect2(40, 167, 570, 130), Style.PAPER, 13, Style.EDGE)
	Style.label(card, "六关战役通关", Vector2(61, 183), 27, Style.INK)
	Style.label(card, "末关历史最佳  %d / %d 串" % [save.final_best, Data.BANANAS],
		Vector2(61, 233), 21, Style.INK)


static func _score_badge(card: Control, title: String, subtitle: String, celebrate: bool) -> void:
	Style.box(card, Rect2(40, 167, 570, 130), Style.PAPER, 13, Style.EDGE)
	Style.label(card, title, Vector2(61, 183), 27, Style.INK)
	Style.label(card, subtitle, Vector2(61, 233), 21, Style.INK)
	var medal := Medal.new()
	medal.position = Vector2(528, 228)
	card.add_child(medal)
	if not celebrate:
		medal.time = 1.85


static func _unlock(card: Control, next_level: int) -> void:
	Style.box(card, Rect2(40, 167, 570, 130), Style.PAPER, 13, Style.EDGE)
	Style.label(card, "新关卡 · " + Data.LEVELS[next_level - 1].name, Vector2(58, 183), 26, Style.INK)
	for kind: String in Data.TOWERS:
		if int(Data.MONKEYS[kind].level) == next_level:
			Style.label(card, "新猴塔 · " + Data.MONKEYS[kind].name, Vector2(58, 229), 22, Style.INK)
			var portrait := Dock.Portrait.new()
			portrait.kind = kind
			portrait.position = Vector2(544, 232)
			card.add_child(portrait)
