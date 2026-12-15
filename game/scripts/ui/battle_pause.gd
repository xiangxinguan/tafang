extends RefCounted

const Snow := preload("res://scripts/ui/snow_overlay.gd")
const Style := preload("res://scripts/ui/orchard_style.gd")
const AudioSettings := preload("res://scripts/ui/audio_settings.gd")


static func show_in(parent: Control, label: String, resume: Callable, leave: Callable,
		snow: Snow = null) -> Panel:
	var extra := 64 if snow else 0
	var card := Style.popup(parent, Vector2(446, 419 + extra))
	Style.label(card, "战斗暂停", Vector2(39, 26), 42)
	AudioSettings.mount(card, Vector2(38, 112))
	if snow:
		var quality := Style.button(card, snow.quality_text(), Rect2(38, 242, 370, 52), "blue")
		quality.pressed.connect(func() -> void:
			snow.toggle_quality()
			quality.text = snow.quality_text())
	Style.button(card, "继续战斗", Rect2(38, 250 + extra, 370, 61), "green", false).pressed.connect(resume)
	Style.button(card, label, Rect2(38, 327 + extra, 370, 61)).pressed.connect(leave)
	return card
