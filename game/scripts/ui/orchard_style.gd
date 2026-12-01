extends RefCounted

const Elastic := preload("res://scripts/ui/elastic_button.gd")
const THEME := preload("res://assets/themes/orchard.tres")
const CREAM := Color("#fff0c9")
const INK := Color("#3b291b")
const WOOD := Color("#8b5a2b")
const EDGE := Color("#4a2e14")
const PAPER := Color("#f5e6c8")
const GREEN := Color("#58cc02")
const BLUE := Color("#387fa3")
const GOLD := Color("#ffd467")

static var _button_skins: Dictionary = {}


static func box(parent: Control, area: Rect2, color: Color, corner: int = 0,
		border: Color = Color.TRANSPARENT, shadow: int = 0) -> Panel:
	var node := Panel.new()
	node.position = area.position
	node.size = area.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_stylebox_override("panel", surface(color, corner, border, shadow))
	parent.add_child(node)
	return node


static func label(parent: Control, value: String, pos: Vector2, px: int, color: Color = CREAM) -> Label:
	var node := Label.new()
	node.text = value
	node.position = pos
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", px)
	node.add_theme_color_override("font_color", color)
	parent.add_child(node)
	return node


static func outline(node: Label) -> void:
	var font := FontVariation.new()
	font.base_font = node.get_theme_font("font")
	font.variation_embolden = 0.45
	node.add_theme_font_override("font", font)
	node.add_theme_color_override("font_color", Color.WHITE)
	node.add_theme_color_override("font_outline_color", Color("#171710"))
	node.add_theme_constant_override("outline_size", 2)


static func button(parent: Control, value: String, area: Rect2, skin := "", tap := true) -> Button:
	var node := Elastic.new()
	node.tap = tap
	node.text = value
	node.position = area.position
	node.size = area.size
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(node)
	if skin == "green":
		_tint_button(node, GREEN, Color("#2b6b00"))
	elif skin == "blue":
		_tint_button(node, BLUE, Color("#193d5c"))
	elif skin == "clear":
		for key in ["normal", "hover", "pressed", "disabled"]:
			node.add_theme_stylebox_override(key, StyleBoxEmpty.new())
	return node


static func _tint_button(node: Button, fill: Color, border: Color) -> void:
	for state in ["normal", "hover", "pressed"]:
		var base := fill.lightened(0.14) if state == "hover" else fill
		if state == "pressed":
			base = base.darkened(0.12)
		node.add_theme_stylebox_override(state, _gradient_box(base, border))
	for color_key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		node.add_theme_color_override(color_key, CREAM)
	node.add_theme_color_override("font_outline_color", border)
	node.add_theme_constant_override("outline_size", 3)


static func _gradient_box(base: Color, border: Color) -> StyleBoxTexture:
	if _button_skins.has(base):
		return _button_skins[base]
	var image := Image.create_empty(40, 56, false, Image.FORMAT_RGBA8)
	for y in 56:
		var fill := base.lightened(0.28).lerp(base.darkened(0.15), float(y) / 55.0)
		for x in 40:
			var radius := Vector2(maxi(0, absi(x - 20) - 8), maxi(0, absi(y - 28) - 16)).length()
			if radius <= 12.0:
				image.set_pixel(x, y, border if radius > 9.5 or y > 50 else fill)
	var style := StyleBoxTexture.new()
	style.texture = ImageTexture.create_from_image(image)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, 13.0)
		style.set_content_margin(side, 4.0)
	_button_skins[base] = style
	return style


static func surface(fill: Color, radius: int, border: Color, shadow: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	if border.a > 0.0:
		style.set_border_width_all(2)
		style.border_width_bottom = 4
		style.border_color = border
	style.shadow_color = Color("#3b2617b0")
	style.shadow_offset = Vector2(0, shadow)
	style.shadow_size = shadow
	return style


static func popup(parent: Control, size: Vector2) -> Panel:
	var shade := box(parent, Rect2(0, 0, 1280, 720), Color("#16251bbd"))
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var card := box(shade, Rect2((Vector2(1280, 720) - size) / 2.0, size), WOOD, 24, EDGE, 7)
	card.pivot_offset = size / 2.0
	card.scale = Vector2(0.83, 0.83)
	card.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT) \
		.tween_property(card, "scale", Vector2.ONE, 0.28)
	return card
