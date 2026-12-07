extends RefCounted

const Style := preload("res://scripts/ui/orchard_style.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Wallet := preload("res://scripts/save/orchard_wallet.gd")


static func show_in(parent: Control, save: Save) -> void:
	var card := Style.popup(parent, Vector2(858, 492))
	Style.label(card, "蕉园金币", Vector2(31, 24), 40)
	var back := Style.button(card, "返回", Rect2(687, 28, 140, 48))
	back.pressed.connect(card.get_parent().queue_free)
	back.grab_focus()

	var balance := Style.box(card, Rect2(30, 101, 320, 136), Color("#62482e"), 15, Color("#c49655"))
	Style.label(balance, "金币余额", Vector2(20, 15), 23)
	Style.label(balance, str(save.wallet.balance), Vector2(20, 48), 48, Style.GOLD)

	var rewards := Style.box(card, Rect2(30, 252, 320, 207), Style.PAPER, 15, Style.EDGE)
	Style.label(rewards, "对局收益", Vector2(20, 16), 24, Style.INK)
	Style.label(rewards, "通关  +%d    失守  +%d" % [Wallet.WIN, Wallet.LOSS],
		Vector2(20, 60), 21, Style.INK)
	Style.label(rewards, "关卡历史最佳每升一星  +%d" % Wallet.NEW_STAR,
		Vector2(20, 99), 19, Style.INK)
	Style.label(rewards, "规则挑战首次达成  +%d" % Wallet.CHALLENGE_FIRST,
		Vector2(20, 138), 19, Style.INK)

	var ledger := Style.box(card, Rect2(369, 101, 458, 358), Style.PAPER, 15, Style.EDGE)
	Style.label(ledger, "最近收支", Vector2(20, 16), 25, Style.INK)
	if save.wallet.recent.is_empty():
		Style.label(ledger, "暂无收支记录", Vector2(20, 66), 20, Style.INK)
	for i in save.wallet.recent.size():
		var entry: Dictionary = save.wallet.recent[i]
		var amount: int = entry.amount
		var row := Style.box(ledger, Rect2(18, 59 + 54 * i, 422, 47),
			Color("#e9d8b8"), 8)
		Style.label(row, entry.label, Vector2(13, 9), 20, Style.INK)
		var color := Color("#315b36") if amount > 0 else Color("#8d432b")
		var value := Style.label(row, "%+d" % amount, Vector2(292, 8), 22, color)
		value.size.x = 115
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
