extends RefCounted

enum CheckInStatus { MISSED, CLAIMED, UNKNOWN }

const START := 120
const WIN := 60
const LOSS := 20
const NEW_STAR := 15
const CHALLENGE_FIRST := 40
const CHECK_IN := 45
const STREAK_BONUS := 30
const CHECK_IN_WINDOW := 30
const DAY_SECONDS := 86400

var balance := START
var owned: Dictionary = {}
var paid: Dictionary = {}
var last_check_in := ""
var streak := 0
var recent: Array = []
var _check_in_days: Dictionary = {}
var _check_in_history_start := ""


func restore(state: Dictionary) -> void:
	balance = int(state.get("balance", START))
	owned = state.get("owned", {}).duplicate()
	paid = state.get("paid", {}).duplicate()
	last_check_in = state.get("last_check_in", "")
	streak = int(state.get("streak", 0))
	recent = state.get("recent", []).duplicate()
	_check_in_days = state.get("check_in_days", {}).duplicate()
	_check_in_history_start = state.get("check_in_history_start", "")
	if not state.has("check_in_days") and last_check_in != "":
		var confirmed := clampi(streak, 1, CHECK_IN_WINDOW)
		for offset in confirmed:
			_check_in_days[days_before(last_check_in, offset)] = true
		_check_in_history_start = days_before(last_check_in, confirmed)


func snapshot() -> Dictionary:
	return {"balance": balance, "owned": owned.duplicate(), "paid": paid.duplicate(),
		"last_check_in": last_check_in, "streak": streak, "recent": recent.duplicate(),
		"check_in_days": _check_in_days.duplicate(), "check_in_history_start": _check_in_history_start}


static func days_before(date: String, days: int) -> String:
	var midnight := Time.get_unix_time_from_datetime_string(date + "T00:00:00")
	return Time.get_date_string_from_unix_time(midnight - days * DAY_SECONDS)


func check_in_status(date: String) -> CheckInStatus:
	if _check_in_days.has(date):
		return CheckInStatus.CLAIMED
	if date < _check_in_history_start:
		return CheckInStatus.UNKNOWN
	return CheckInStatus.MISSED


func streak_on(date: String) -> int:
	return streak if last_check_in == date or last_check_in == days_before(date, 1) else 0


func can_check_in(date: String) -> bool:
	return date > last_check_in


func check_in(date: String) -> int:
	if not can_check_in(date):
		return 0
	streak = streak_on(date) + 1
	last_check_in = date
	_check_in_days[date] = true
	var first := days_before(date, CHECK_IN_WINDOW - 1)
	for claimed: String in _check_in_days.keys():
		if claimed < first:
			_check_in_days.erase(claimed)
	var amount := CHECK_IN + (STREAK_BONUS if streak % 3 == 0 else 0)
	_change(amount, "每日签到")
	return amount


func reward(match_id: String, won: bool, new_stars: int, first_challenge: bool) -> int:
	if match_id == "" or paid.has(match_id):
		return 0
	var amount := (WIN if won else LOSS) + new_stars * NEW_STAR +		+ (CHALLENGE_FIRST if first_challenge else 0)
	paid[match_id] = true
	_change(amount, "守园通关" if won else "战斗结算")
	return amount


func spend(amount: int, reason: String) -> bool:
	if amount <= 0 or amount > balance:
		return false
	_change(-amount, reason)
	return true


func _change(amount: int, reason: String) -> void:
	balance += amount
	recent.push_front({"label": reason, "amount": amount})
	if recent.size() > 5:
		recent.pop_back()
