extends Control

signal back_requested

const Style := preload("res://scripts/ui/orchard_style.gd")
const Air := preload("res://scripts/ui/garden_air.gd")
const Stage := preload("res://scripts/ui/wildlife_stage.gd")
const Data := preload("res://data/campaign.gd")
const Preview := preload("res://scripts/ui/campaign_preview.gd")
const FOREST := Color("#153f36")
const GOLD := Color("#f0cb81")
const TIPS := {
	"mouse": "鼠群常结队进场。在弯道放一座椰果猴，能同时打中几只。",
	"weasel": "疾跑鼬会抢先冲到蕉仓。在长直道前布下藤网猴，给后方猴塔留出时间。",
	"beetle": "硬壳能抵消部分伤害。穿甲弩猴解锁后，可以直接穿过甲壳。",
	"raccoon": "留意背篓里的香蕉，优先拦住带蕉返程的浣熊。",
	"fox": "赤尾狐带蕉后仍跑得很快。把藤网猴和穿甲弩猴放在同一段回程路旁。",
	"bear": "集火拦截黑熊。仅在「黑熊试炼」规则挑战中，它会在半血时蓄力冲锋。"
}

var stage := Stage.new()
var roster: Array[Button] = []
var actions: Array[Button] = []
var portrait := TextureRect.new()
var retry: Button
var title: Label
var debut: Label
var tips: Label
var stats: Array[Label] = []
var campaign_stats: Array[Label] = []


func _ready() -> void:
	Air.background(self, Color("#16332955"))
	Style.box(self, Rect2(32, 20, 1216, 68), FOREST, 17, GOLD, 4)
	Style.label(self, "怪物图鉴", Vector2(58, 31), 31)
	Style.label(self, "拖动旋转　双指或滚轮缩放", Vector2(244, 41), 18, Color("#cde8ce"))
	Style.button(self, "返回主菜单", Rect2(1065, 29, 166, 50)).pressed.connect(back_requested.emit)
	_viewer()
	_details()
	for i in Data.ANIMALS.size():
		var kind: String = Data.ANIMALS[i]
		var button := Style.button(self, "", Rect2(32 + i * 205, 593, 191, 96))
		button.name = kind
		var icon := TextureRect.new()
		_image(button, icon, Rect2(3, 6, 84, 84))
		icon.texture = Preview.ANIMAL_PORTRAITS[kind]
		var label := Style.label(button, Data.ENEMIES[kind].name, Vector2(84, 32), 20, Style.INK)
		label.size.x = 101
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.pressed.connect(_choose.bind(kind))
		roster.append(button)
	_choose(Data.ANIMALS[0])


func _viewer() -> void:
	var grove_copy := BackBufferCopy.new()
	grove_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(grove_copy)
	Style.box(self, Rect2(32, 108, 747, 458), FOREST, 17, GOLD, 5)
	var grove := ColorRect.new()
	grove.position = Vector2(39, 116)
	grove.size = Vector2(733, 378)
	var blur := ShaderMaterial.new()
	blur.shader = preload("res://assets/models/grove_blur.gdshader")
	grove.material = blur
	grove.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(grove)
	stage.position = grove.position
	stage.size = grove.size
	add_child(stage)
	_image(self, portrait, Rect2(279, 155, 250, 250))
	retry = Style.button(self, "重新加载", Rect2(322, 418, 165, 54))
	retry.pressed.connect(func() -> void: _choose(stage.kind))
	stage.loading_changed.connect(func(busy: bool) -> void:
		portrait.visible = busy
		retry.hide())
	stage.unavailable.connect(retry.show)
	Style.button(self, "面部特写", Rect2(548, 30, 156, 48), "blue").pressed.connect(stage.close_up)
	var spin := Style.button(self, "自动旋转", Rect2(719, 30, 156, 48), "blue")
	spin.pressed.connect(func() -> void: stage.set_spinning(not stage.rotating))
	stage.rotation_changed.connect(func(on: bool) -> void: spin.text = "停止旋转" if on else "自动旋转")
	Style.button(self, "复位", Rect2(890, 30, 121, 48), "blue").pressed.connect(stage.reset_view)
	for key: String in ["待机", "奔跑", "拿香蕉", "受击", "规则挑战冲锋"]:
		var button := Style.button(self, key, Rect2(0, 504, 130, 50))
		button.add_theme_font_size_override("font_size", 18)
		button.pressed.connect(_action.bind(actions.size()))
		actions.append(button)


func _details() -> void:
	var panel := Style.box(self, Rect2(802, 108, 446, 458), Color("#fff2d9fa"), 18, Color("#906031"), 6)
	title = Style.label(panel, "", Vector2(26, 15), 34, FOREST)
	debut = Style.label(panel, "", Vector2(27, 71), 19, Color("#81572f"))
	Style.label(panel, "属性", Vector2(28, 103), 17, Color("#81572f"))
	_value(panel, 103, 190, 74, "基础")
	_value(panel, 103, 270, 146, "战役")
	for i in 5:
		var y := 132 + i * 37
		Style.box(panel, Rect2(25, y - 4, 396, 2), Color("#dfc99e"))
		var key: String = ["生命", "护甲", "空载（格/秒）", "带蕉（格/秒）", "携带上限（串）"][i]
		Style.label(panel, key, Vector2(28, y), 19, Style.INK)
		stats.append(_value(panel, y, 190, 74))
		campaign_stats.append(_value(panel, y, 270, 146))
	Style.box(panel, Rect2(20, 326, 406, 113), Color("#e3e7c6"), 12)
	Style.label(panel, "应对建议", Vector2(33, 333), 19, FOREST)
	tips = Style.label(panel, "", Vector2(33, 366), 18, Style.INK)
	tips.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tips.size.x = 380


func _value(panel: Control, y: int, x: int, width: int, header := "") -> Label:
	var ink := Color("#81572f") if header else FOREST
	var label := Style.label(panel, header, Vector2(x, y), 17 if header else 19, ink)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.size.x = width
	return label


func _choose(kind: String) -> void:
	var data: Dictionary = Data.ENEMIES[kind]
	title.text = data.name
	tips.text = TIPS[kind]
	var fields := ["hp", "armor", "speed", "loaded", "carry"]
	var minimum := {}
	var maximum := {}
	var index := Data.ANIMALS.find(kind)
	for id in range(1, Data.LEVELS.size() + 1):
		var level: Dictionary = Data.LEVELS[id - 1]
		for wave in level.waves.size():
			var counts: Array = level.waves[wave]
			if index >= counts.size() or counts[index] == 0:
				continue
			var actual := Data.campaign_stats(id, wave, kind)
			if minimum.is_empty():
				debut.text = "首次出现　%s　第 %d 波" % [level.name, wave + 1]
			for key: String in fields:
				minimum[key] = minf(minimum.get(key, INF), actual[key])
				maximum[key] = maxf(maximum.get(key, -INF), actual[key])
	for i in fields.size():
		var key: String = fields[i]
		var fmt := "%.2f" if key in ["speed", "loaded"] else "%d"
		stats[i].text = fmt % data[key]
		var low := fmt % minimum[key]
		var high := fmt % maximum[key]
		campaign_stats[i].text = low if low == high else low + "–" + high
	for button in roster:
		_mark(button, button.name == kind)
	portrait.texture = Preview.ANIMAL_PORTRAITS[kind]
	stage.select(kind)
	actions.back().visible = kind == "bear"
	var width := 135 if kind == "bear" else 171
	for i in actions.size():
		actions[i].position.x = 47 + (width + 10) * i
		actions[i].size.x = width
	_action(Stage.Action.IDLE)


func _action(index: int) -> void:
	stage.demonstrate(index as Stage.Action)
	for i in actions.size():
		_mark(actions[i], index == i)


func _mark(button: Button, on: bool) -> void:
	var base := Color("#ffe48c") if on else Style.PAPER
	var edge := Color("#ed9b19") if on else Style.EDGE
	button.add_theme_stylebox_override("normal", Style.surface(base, 12, edge, 3))
	button.add_theme_stylebox_override("hover", Style.surface(base.lightened(.1), 12, edge, 3))


func _image(parent: Control, image: TextureRect, rect: Rect2) -> void:
	image.position = rect.position
	image.size = rect.size
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(image)
