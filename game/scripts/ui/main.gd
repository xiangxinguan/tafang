extends Control

const Style := preload("res://scripts/ui/orchard_style.gd")
const BattleScreen := preload("res://scripts/ui/battle_screen.gd")
const Slots := preload("res://scripts/save/save_slots.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Island := preload("res://scripts/ui/campaign_island.gd")
const Title := preload("res://scripts/ui/title_screen.gd")
const DailyPage := preload("res://scripts/ui/daily_page.gd")
const DailyConfig := preload("res://scripts/services/daily_config.gd")
const DailyScores := preload("res://scripts/save/daily_scores.gd")
const AudioSettings := preload("res://scripts/ui/audio_settings.gd")
const Mix := preload("res://scripts/audio/audio_manager.gd")
const OrchardPage := preload("res://scripts/ui/orchard_page.gd")
const Gallery := preload("res://scripts/ui/monkey_gallery.gd")
const WildlifeGallery := preload("res://scripts/ui/wildlife_gallery.gd")
const Menu := preload("res://scripts/ui/game_menu.gd")
const Rules := preload("res://data/rule_challenges.gd")
const RulePage := preload("res://scripts/ui/rule_page.gd")
const RuleScores := preload("res://scripts/save/rule_scores.gd")

var slots := Slots.new()
var save: Save
var daily_scores: DailyScores
var rule_scores: RuleScores
var current: Control
@onready var mix := get_node("/root/AudioManager") as Mix


func _init() -> void:
	_read_slot()


func _ready() -> void:
	get_window().title = "猴子塔防"
	theme = Style.THEME
	_title_screen()


func _show(page: Control) -> void:
	if current != null:
		remove_child(current)
		current.queue_free()
	current = page
	current.size = size
	mix.menu_music(not page is BattleScreen)
	add_child(current)


func _title_screen() -> void:
	var page := Title.new()
	page.slots = slots
	page.save = save
	page.resume_requested.connect(_home)
	page.game_selected.connect(func() -> void:
		_read_slot()
		_home())
	_show(page)


func _read_slot() -> void:
	save = Save.new(slots.path(Save.PATH))
	daily_scores = DailyScores.new(slots.path(DailyScores.PATH))
	rule_scores = RuleScores.new(slots.path(RuleScores.PATH))


func _home() -> void:
	var page := Menu.new()
	page.slot_name = slots.names.get(slots.active, "")
	page.save = save
	page.appearance = rule_scores.appearance(save.appearance)
	page.title_requested.connect(_title_screen)
	page.campaign_requested.connect(_level_select)
	page.continue_requested.connect(func() -> void: _start(int(save.pending.level), save.pending))
	page.daily_requested.connect(_daily)
	page.rules_requested.connect(_rules)
	page.orchard_requested.connect(_orchard)
	page.gallery_requested.connect(_gallery)
	page.wildlife_requested.connect(_wildlife)
	page.audio_requested.connect(_audio_settings.bind(page))
	_show(page)


func _rules() -> void:
	var page := RulePage.new()
	page.scores = rule_scores
	page.back_requested.connect(_home)
	page.play_requested.connect(_start_rule)
	_show(page)


func _start_rule(key: StringName) -> void:
	var screen := BattleScreen.new()
	screen.level_id = Rules.MODES[key].level
	screen.snapshot = {}
	screen.rule_id = key
	screen.save = save
	screen.rule_scores = rule_scores
	screen.quit_requested.connect(_rules)
	screen.replay_requested.connect(_start_rule.bind(key))
	_show(screen)


func _wildlife() -> void:
	var page := WildlifeGallery.new()
	page.back_requested.connect(_home)
	_show(page)


func _gallery() -> void:
	var page := Gallery.new()
	page.save = save
	page.back_requested.connect(_home)
	_show(page)


func _orchard() -> void:
	var page := OrchardPage.new()
	page.save = save
	page.rules = rule_scores
	page.back_requested.connect(_home)
	_show(page)


func _audio_settings(page: Control) -> void:
	var card := Style.popup(page, Vector2(446, 334))
	Style.label(card, "音量设置", Vector2(39, 25), 36)
	AudioSettings.mount(card, Vector2(38, 101))
	Style.button(card, "返回", Rect2(38, 242, 370, 56), "green").pressed.connect(card.get_parent().queue_free)


func _daily() -> void:
	var page := DailyPage.new()
	page.unlocked_through = save.best + 1
	page.scores = daily_scores
	page.return_requested.connect(_home)
	page.campaign_requested.connect(_level_select)
	page.play_requested.connect(_start_daily)
	_show(page)


func _start_daily(schedule: Dictionary) -> void:
	if schedule.date != DailyConfig.today():
		_daily()
		return
	var screen := BattleScreen.new()
	screen.level_id = schedule.level_id
	screen.snapshot = {}
	screen.challenge = schedule
	screen.daily_scores = daily_scores
	screen.save = save
	screen.quit_requested.connect(_daily)
	screen.replay_requested.connect(_start_daily.bind(schedule))
	_show(screen)


func _level_select() -> void:
	var page := Island.new()
	page.save = save
	page.appearance = rule_scores.appearance(save.appearance)
	page.back_requested.connect(_home)
	page.play_requested.connect(_start)
	_show(page)


func _start(id: int, snapshot: Dictionary) -> void:
	var screen := BattleScreen.new()
	screen.level_id = id
	screen.snapshot = snapshot
	screen.save = save
	screen.rule_scores = rule_scores
	screen.quit_requested.connect(_level_select)
	screen.replay_requested.connect(_start.bind(id, {}))
	screen.next_requested.connect(_start.bind(id + 1, {}))
	_show(screen)
