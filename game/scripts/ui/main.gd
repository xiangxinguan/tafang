extends Control

const Style := preload("res://scripts/ui/orchard_style.gd")
const BattleScreen := preload("res://scripts/ui/battle_screen.gd")
const Data := preload("res://data/campaign.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Island := preload("res://scripts/ui/campaign_island.gd")
const Preview := preload("res://scripts/ui/campaign_preview.gd")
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

var save := Save.new()
var daily_scores := DailyScores.new()
var rule_scores := RuleScores.new()
var current: Control
@onready var mix := get_node("/root/AudioManager") as Mix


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


func _background(page: Control, offset: float) -> void:
	Style.box(page, Rect2(0, 0, 1280, 720), Color("#416e61"))
	var island := Island.new()
	island.position.y = offset
	page.add_child(island)


func _title_screen() -> void:
	var page := Menu.new()
	page.title_only = true
	page.enter_requested.connect(_home)
	_show(page)


func _home() -> void:
	var page := Menu.new()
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
	var page := Control.new()
	_show(page)
	_background(page, 112)
	Style.label(page, "竹林溪谷战役", Vector2(61, 34), 51)
	Style.button(page, "返回主菜单", Rect2(1038, 43, 176, 55)).pressed.connect(_home)
	for i in Data.LEVELS.size():
		_level_card(page, i)
	if not save.pending.is_empty():
		var id: int = save.pending.level
		var summary := "继续  %s · 第 %d 波" % [Data.LEVELS[id - 1].name, int(save.pending.wave) + 1]
		Style.button(page, summary, Rect2(64, 636, 361, 59), "green") \
			.pressed.connect(func() -> void: _start(id, save.pending))
	if save.complete:
		Style.label(page, "战役已通关  ·  末关最佳 %d 串" % save.final_best, Vector2(835, 653), 21)


func _level_card(page: Control, index: int) -> void:
	var info: Dictionary = Data.LEVELS[index]
	var unlocked := index <= save.best
	var at: Vector2 = Island.POSITIONS[index] + Vector2(0, 112)
	var pin := Style.button(page, str(index + 1), Rect2(at - Vector2(27, 27), Vector2(54, 54)),
		"green" if unlocked else "")
	pin.pressed.connect(func() -> void:
		Preview.show_in(page, index + 1, unlocked, _start.bind(index + 1, {}),
			save.warehouse_tier, rule_scores.appearance(save.appearance)))
	var label := Style.label(page, info.name,
		at + Vector2(-112, 34), 21)
	label.size.x = 224
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Style.outline(label)
	var earned := save.stars(index + 1)
	Style.box(page, Rect2(at + Vector2(-62, 63), Vector2(124, 26)), Color("#263b30ed"), 8)
	var stars := Style.label(page, "★".repeat(earned) + "☆".repeat(3 - earned) + "  %d/3" % earned,
		at + Vector2(-89, 63), 18)
	stars.name = "Level%dStars" % (index + 1)
	stars.size.x = 178
	stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stars.add_theme_color_override("font_color", Color("#ffe090") if unlocked else Color("#cdd0b4"))
	stars.add_theme_color_override("font_outline_color", Color("#2a3023"))
	stars.add_theme_constant_override("outline_size", 4)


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
