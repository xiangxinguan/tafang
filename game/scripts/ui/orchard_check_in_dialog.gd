extends Control

const Style := preload("res://scripts/ui/orchard_style.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Wallet := preload("res://scripts/save/orchard_wallet.gd")
const Daily := preload("res://scripts/services/daily_config.gd")
const WEEKDAYS := ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
const MUTED := Color("#665239")

var save: Save
var on_claimed: Callable
var _today := ""
var _calendar: Control
var _date_range: Label
var _calendar_note: Label
var _today_date: Label
var _streak: Label
var _feedback: Label
var _claim: Button


static func show_in(parent: Control, save_data: Save, refresh_balance: Callable) -> void:
	var card := Style.popup(parent, Vector2(1100, 622))
	var content := new()
	content.save = save_data
	content.on_claimed = refresh_balance
	content.size = card.size
	card.add_child(content)


func _ready() -> void:
	Style.label(self, "每日签到", Vector2(31, 18), 40)
	_date_range = Style.label(self, "", Vector2(32, 75), 20)
	var back := Style.button(self, "返回", Rect2(921, 28, 149, 48))
	back.pressed.connect(get_parent().get_parent().queue_free)
	back.grab_focus()

	var paper := Style.box(self, Rect2(30, 118, 733, 473), Style.PAPER, 15, Style.EDGE)
	for col in WEEKDAYS.size():
		Style.label(paper, WEEKDAYS[col], Vector2(43 + col * 102, 14), 20, MUTED)
	_calendar = Control.new()
	_calendar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_child(_calendar)
	_calendar_note = Style.label(paper, "", Vector2(13, 447), 15, MUTED)
	_build_today()
	_update_date()

	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_update_date)
	add_child(timer)


func _build_today() -> void:
	var panel := Style.box(self, Rect2(784, 118, 286, 473), Color("#60462f"), 15, Color("#c49655"))
	Style.label(panel, "今日签到", Vector2(23, 24), 29)
	_today_date = Style.label(panel, "", Vector2(24, 70), 22)
	_streak = Style.label(panel, "", Vector2(24, 123), 22)

	var rules := Style.box(panel, Rect2(19, 178, 248, 111), Style.PAPER, 10)
	Style.label(rules, "每日签到  +%d 金币" % Wallet.CHECK_IN, Vector2(13, 16), 20, Style.INK)
	Style.label(rules, "连续每 3 天再加 %d 金币" % Wallet.STREAK_BONUS,
		Vector2(13, 59), 17, MUTED)

	_feedback = Style.label(panel, "", Vector2(24, 324), 18, Style.GOLD)
	_claim = Style.button(panel, "", Rect2(20, 370, 246, 64), "green")
	_claim.add_theme_font_size_override("font_size", 23)
	_claim.add_theme_color_override("font_disabled_color", Color("#394831"))
	_claim.add_theme_stylebox_override("disabled", Style.surface(Color("#d0d5b9"), 12, Color("#a8ae87"), 0))
	_claim.pressed.connect(_claim_today)


func _update_date() -> void:
	var date := Daily.today()
	if date != _today:
		_today = date
		_feedback.text = ""
		_render()


func _render() -> void:
	var first := Wallet.days_before(_today, Wallet.CHECK_IN_WINDOW - 1)
	var weekday := int(Time.get_datetime_dict_from_datetime_string(first + "T00:00:00", true).weekday)
	var start := (weekday + 6) % 7
	var has_unknown := false
	_date_range.text = "最近 30 天  ·  %s 至 %s  ·  上海时间" % [first, _today]
	for child in _calendar.get_children():
		_calendar.remove_child(child)
		child.queue_free()
	for i in Wallet.CHECK_IN_WINDOW:
		var date := Wallet.days_before(first, -i)
		var status := save.wallet.check_in_status(date)
		_draw_day(date, start + i, status)
		has_unknown = has_unknown or status == Wallet.CheckInStatus.UNKNOWN
	_calendar_note.text = "无记录：旧存档未保存该日状态" if has_unknown else ""
	_today_date.text = _today
	var streak := save.wallet.streak_on(_today)
	_streak.text = "连续签到 %d 天" % streak
	var claimed := save.wallet.check_in_status(_today) == Wallet.CheckInStatus.CLAIMED
	_claim.disabled = not save.wallet.can_check_in(_today)
	_claim.add_theme_constant_override("outline_size", 0 if _claim.disabled else 3)
	var award := Wallet.CHECK_IN + (Wallet.STREAK_BONUS if (streak + 1) % 3 == 0 else 0)
	if _claim.disabled:
		_claim.text = "今日已签到" if claimed else "今日无法签到"
	else:
		_claim.text = "签到领 %d 金币" % award


func _draw_day(date: String, cell: int, status: Wallet.CheckInStatus) -> void:
	var fill := Color("#eadfc9")
	var ink := Color("#655140")
	var label := "未签到"
	match status:
		Wallet.CheckInStatus.CLAIMED:
			fill = Color("#dce8bb")
			ink = Color("#305331")
			label = "已签到"
		Wallet.CheckInStatus.UNKNOWN:
			label = "无记录"
	var today := date == _today
	var border := Color("#a37331") if today else Color("#c9b894")
	@warning_ignore("integer_division")
	var pos := Vector2(13 + cell % 7 * 102, 47 + cell / 7 * 66)
	var tile := Style.box(_calendar, Rect2(pos, Vector2(95, 59)), fill, 8, border)
	Style.label(tile, date.substr(5).replace("-", "/"), Vector2(9, 3), 18, Style.INK)
	if today:
		Style.label(tile, "今天", Vector2(63, 6), 13, Color("#674316"))
	Style.label(tile, label, Vector2(9, 30), 17, ink)


func _claim_today() -> void:
	_update_date()
	if not save.wallet.can_check_in(_today):
		return
	var award := save.check_in(_today)
	if award > 0:
		_feedback.text = "已获得 %d 蕉园金币" % award
		_render()
		on_claimed.call()
	else:
		_feedback.text = "签到未保存，请重试"
