extends VBoxContainer

const Style := preload("res://scripts/ui/orchard_style.gd")
const Mix := preload("res://scripts/audio/audio_manager.gd")
const CHANNELS := {&"music": "音乐", &"ambience": "环境", &"effects": "音效"}


func _ready() -> void:
	var mix := get_node("/root/AudioManager") as Mix
	add_theme_constant_override("separation", 11)
	for channel: StringName in CHANNELS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		add_child(row)
		var caption := Label.new()
		caption.text = CHANNELS[channel]
		caption.custom_minimum_size.x = 60
		caption.add_theme_color_override("font_color", Style.CREAM)
		row.add_child(caption)
		var slider := HSlider.new()
		slider.name = channel
		slider.max_value = 100
		slider.step = 1
		slider.custom_minimum_size = Vector2(240, 28)
		slider.value = mix.level(channel)
		slider.accessibility_name = caption.text
		row.add_child(slider)
		var percent := Label.new()
		percent.custom_minimum_size.x = 48
		percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		percent.text = "%d%%" % slider.value
		percent.add_theme_color_override("font_color", Style.CREAM)
		row.add_child(percent)
		slider.value_changed.connect(mix.set_level.bind(channel))
		slider.value_changed.connect(func(value: float) -> void: percent.text = "%d%%" % value)


static func mount(parent: Control, at: Vector2) -> void:
	var sliders := new()
	sliders.position = at
	parent.add_child(sliders)
