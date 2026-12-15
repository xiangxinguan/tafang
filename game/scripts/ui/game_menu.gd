extends Control

signal enter_requested
signal title_requested
signal campaign_requested
signal continue_requested
signal daily_requested
signal rules_requested
signal orchard_requested
signal gallery_requested
signal wildlife_requested
signal audio_requested

const Style := preload("res://scripts/ui/orchard_style.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Data := preload("res://data/campaign.gd")
const Prep := preload("res://data/orchard_prep.gd")
const Wallet := preload("res://scripts/ui/orchard_wallet_dialog.gd")
const CheckIn := preload("res://scripts/ui/orchard_check_in_dialog.gd")
const Daily := preload("res://scripts/ui/daily_page.gd")
const Warehouse := preload("res://scenes/warehouse.tscn")
const WAREHOUSE_VIEW := preload("res://scripts/ui/warehouse_view.gd")
const ICON := preload("res://assets/icon.png")
const FIELD := preload("res://assets/landscape/maps/level_1.webp")
const Air := preload("res://scripts/ui/garden_air.gd")
const SCREEN := Rect2(0, 0, 1280, 720)
const PALE := Color("#d8e6cb")

var title_only := false
var save: Save
var appearance: Dictionary = {}


func _ready() -> void:
	if title_only:
		_title()
	else:
		_hub()


func _title() -> void:
	Air.background(self)
	var title := Style.label(self, "猴子塔防", Vector2(0, 207), 108, Color("#fff1b5"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size.x = 1280
	title.add_theme_color_override("font_outline_color", Color("#164e3d"))
	title.add_theme_constant_override("outline_size", 18)
	title.add_theme_color_override("font_shadow_color", Color("#103526a0"))
	title.add_theme_constant_override("shadow_offset_y", 10)
	title.add_theme_constant_override("shadow_outline_size", 14)
	var start := Style.button(self, "开始游戏", Rect2(485, 400, 310, 74), "green")
	start.add_theme_font_size_override("font_size", 31)
	start.pressed.connect(enter_requested.emit)


func _hub() -> void:
	Air.background(self, Color("#12373338"))
	Style.box(self, Rect2(52, 29, 1176, 74), Color("#243d30"), 15, Color("#52694c"), 5)
	_image(self, ICON, Rect2(66, 39, 54, 54))
	Style.label(self, "猴子塔防", Vector2(136, 42), 32)
	var coins := Style.button(self, "", Rect2(522, 40, 210, 52), "blue")
	var refresh := func() -> void: coins.text = "蕉园金币  %d" % save.wallet.balance
	coins.pressed.connect(func() -> void: Wallet.show_in(self, save))
	var check_in := Style.button(self, "每日签到", Rect2(748, 40, 149, 52))
	check_in.pressed.connect(func() -> void: CheckIn.show_in(self, save, refresh))
	refresh.call()
	Style.button(self, "音量设置", Rect2(913, 40, 133, 52)).pressed.connect(audio_requested.emit)
	Style.button(self, "返回开始页", Rect2(1062, 40, 149, 52)).pressed.connect(title_requested.emit)
	_campaign()
	_challenges()
	_orchard()


func _campaign() -> void:
	Style.box(self, Rect2(52, 130, 628, 530), Color("#224635ed"), 17, Color("#6f8457"), 7)
	Style.label(self, "战役", Vector2(80, 148), 40)
	var levels := Data.LEVELS.size()
	Style.label(self, "通关 %d/%d  ·  累计 %d/%d 星" % [save.best, levels, save.total_stars(), levels * 3],
		Vector2(84, 203), 19, PALE)
	Style.box(self, Rect2(76, 240, 580, 294), Color("#173222"), 8, Color("#758858"))
	_image(self, FIELD, Rect2(80, 244, 572, 286))
	var battle := Style.button(self, "开始战役", Rect2(80, 559, 263, 65), "green")
	battle.add_theme_font_size_override("font_size", 24)
	battle.pressed.connect(campaign_requested.emit)
	if not save.pending.is_empty():
		var summary := "继续第 %d 关 · 第 %d 波" % [save.pending.level, int(save.pending.wave) + 1]
		Style.button(self, summary, Rect2(360, 559, 292, 65)).pressed.connect(continue_requested.emit)


func _challenges() -> void:
	Style.box(self, Rect2(706, 130, 522, 266), Color("#21424aef"), 17, Color("#608283"), 6)
	Style.label(self, "挑战", Vector2(732, 153), 35)
	Style.box(self, Rect2(732, 221, 226, 151), Color("#344f57"), 12, Color("#658186"))
	Style.box(self, Rect2(976, 221, 226, 151), Color("#344f57"), 12, Color("#658186"))
	Style.label(self, "每天换题 · 守园赢金币", Vector2(746, 244), 17, PALE)
	Style.label(self, "特殊规则 · 解锁门牌", Vector2(990, 244), 18, PALE)
	Daily.entry_on(self, Rect2(746, 298, 198, 56)).pressed.connect(daily_requested.emit)
	Style.button(self, "规则挑战", Rect2(990, 298, 198, 56)).pressed.connect(rules_requested.emit)


func _orchard() -> void:
	Style.box(self, Rect2(706, 418, 252, 242), Color("#59432bef"), 17, Color("#d8ad65"), 6)
	var tier := save.warehouse_tier
	Style.label(self, "%s · %d 串" % [Prep.WAREHOUSES[tier], Prep.CAPACITIES[tier]], Vector2(728, 438), 19)
	var barn := Warehouse.instantiate() as WAREHOUSE_VIEW
	barn.position = Vector2(832, 530)
	barn.scale = Vector2.ONE * 1.48
	barn.tier = tier
	barn.appearance = appearance
	add_child(barn)
	Style.button(self, "我的蕉园", Rect2(729, 580, 206, 58)).pressed.connect(orchard_requested.emit)
	Style.box(self, Rect2(976, 418, 252, 242), Color("#184942f2"), 17, Color("#e2b960"), 6)
	_book("猴塔图鉴", preload("res://assets/tower_cards/king.png"), 435, gallery_requested)
	_book("怪物图鉴", preload("res://assets/animals/fox.png"), 547, wildlife_requested)


func _book(title: String, icon: Texture2D, y: int, open: Signal) -> void:
	var button := Style.button(self, title, Rect2(991, y, 222, 96), "blue")
	button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for state in ["normal", "hover", "pressed"]:
		var skin := button.get_theme_stylebox(state).duplicate() as StyleBoxTexture
		skin.content_margin_right = 17
		button.add_theme_stylebox_override(state, skin)
	button.add_theme_font_size_override("font_size", 24)
	_image(button, icon, Rect2(6, 4, 88, 88))
	button.pressed.connect(open.emit)


func _image(parent: Control, texture: Texture2D, area: Rect2) -> void:
	var view := TextureRect.new()
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	view.texture = texture
	view.position = area.position
	view.size = area.size
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(view)
