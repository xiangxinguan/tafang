extends RefCounted

const Style := preload("res://scripts/ui/orchard_style.gd")
const AudioSettings := preload("res://scripts/ui/audio_settings.gd")


static func show_in(parent: Control, label: String, resume: Callable, leave: Callable) -> Panel:
	var card := Style.popup(parent, Vector2(446, 419))
	Style.label(card, "战斗暂停", Vector2(39, 26), 42)
	AudioSettings.mount(card, Vector2(38, 112))
	Style.button(card, "继续战斗", Rect2(38, 250, 370, 61), "green", false).pressed.connect(resume)
	Style.button(card, label, Rect2(38, 327, 370, 61)).pressed.connect(leave)
	return card
