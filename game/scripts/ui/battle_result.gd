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
const Wallet := preload("res://scripts/save/orchard_wallet.gd")
const RuleScores := preload("res://scripts/save/rule_scores.gd")
const DailyScores := preload("res://scripts/save/daily_scores.gd")

static func record(battle: Battle, won: bool, save: Save, daily: Dictionary,
		daily_scores: DailyScores, rules: RuleScores) -> Dictionary:
	var match_id := battle.match_id if battle.over else ""
	if battle.rule_id != &"":
		var passed := Rules.reached(battle.rule_id, won, battle.recovered)
		var first := rules.finish(battle.rule_id, won, battle.bananas, battle.recovered)
		return {"mode": "rule", "passed": passed,
			"first": first, "bonus": first, "stars": 0, "best": rules.best(battle.rule_id),
			"gold": save.reward_other_match(match_id, passed, first) if save else 0}
	if not daily.is_empty():
		var built_in: bool = daily.get("built_in", false)
		var previous := daily_scores.best(daily.date, daily.config_version, built_in)
		var best := daily_scores.record(daily.date, daily.config_version, battle.bananas, built_in) if won else previous
		return {"mode": "daily", "passed": won, "bonus": best > previous, "stars": 0, "best": best,
			"gold": save.reward_other_match(match_id, won) if save else 0}
	var previous := save.total_stars()
	var balance := save.wallet.balance
	var first := save.finish(battle.level_id, won, battle.bananas, battle.capacity, match_id)
	var tier_changed := Cosmetics.next_reward(previous) != Cosmetics.next_reward(save.total_stars())
	return {"mode": "campaign", "passed": won, "first": first,
		"stars": Prep.stars_for(won, battle.bananas, battle.capacity),
		"gold": save.wallet.balance - balance,
		"bonus": tier_changed or (first and battle.level_id < Data.LEVELS.size())}


static func show_in(parent: Control, battle: Battle, won: bool, report: Dictionary,
		save: Save, leave: String) -> Panel:
	var card := Style.popup(parent, Vector2(650, 502))
	var title := "守园成功" if won else "蕉仓失守"
	if report.mode == "rule":
		title = "挑战达成" if report.passed else "挑战未达成"
	Style.label(card, title, Vector2(40, 28), 49)
	Style.label(card, "保住 %d/%d 串    追回 %d 串    椰壳币 %d" %
		[battle.bananas, battle.capacity, battle.recovered, battle.coins], Vector2(42, 109), 23)
	var has_next: bool = report.mode == "campaign" and battle.level_id < Data.LEVELS.size()
	if report.mode == "rule":
		_rule_review(card, battle, won, report)
	elif report.mode == "daily":
		var heading := "刷新今日最佳" if report.bonus else "今日最佳纪录"
		var score := "保住香蕉  %d / %d 串" % [report.best, Data.BANANAS] if report.best > 0 else "今日尚未通关"
		_score_badge(card, heading, score, report.bonus)
	else:
		if report.first and has_next:
			_unlock(card, battle.level_id + 1)
			if battle.level_id in [1, 4]:
				var capacity: int = Prep.CAPACITIES[Prep.warehouse(battle.level_id)]
				Style.label(card, "我的蕉园可升级至 %d 串容量" % capacity, Vector2(61, 265), 17, Style.INK)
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
	if int(report.get("gold", 0)) > 0:
		Style.label(card, "蕉园金币  +%d" % report.gold, Vector2(42, 369), 20, Style.GOLD)
	Style.button(card, "再玩一次", Rect2(40, 402, 175, 61)).name = "Replay"
	Style.button(card, leave, Rect2(232, 402, 186, 61)).name = "Leave"
	if won and has_next:
		Style.button(card, "下一关", Rect2(424, 402, 185, 61), "green").name = "Next"
	return card


static func _rule_review(card: Panel, battle: Battle, won: bool, report: Dictionary) -> void:
	var mode: Dictionary = Rules.MODES[battle.rule_id]
	Style.box(card, Rect2(40, 167, 570, 152), Style.PAPER, 13, Style.EDGE)
	Style.label(card, Rules.goal(battle.rule_id), Vector2(59, 181), 20, Style.INK)
	var progress := "本局已完成目标" if report.passed else "蕉仓失守，挑战未达成"
	if won and not report.passed:
		progress = "本局追回 %d / %d 串，尚未达标" % [battle.recovered, mode.recover]
	Style.label(card, progress, Vector2(59, 222), 20, Style.INK)
	var reward := "首次达成可获 %s · 额外 +%d 金币" % [mode.reward, Wallet.CHALLENGE_FIRST]
	if report.first:
		reward = "已获得 %s · 首次额外 +%d 金币" % [mode.reward, Wallet.CHALLENGE_FIRST]
	elif report.best.completed:
		reward = "已解锁 %s" % mode.reward
	Style.label(card, reward, Vector2(59, 269), 20, Style.INK)


static func _campaign_clear(card: Control, save: Save) -> void:
	Style.box(card, Rect2(40, 167, 570, 130), Style.PAPER, 13, Style.EDGE)
	Style.label(card, "六关战役通关", Vector2(61, 183), 27, Style.INK)
	Style.label(card, "末关历史最佳  %d 串" % save.final_best,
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
