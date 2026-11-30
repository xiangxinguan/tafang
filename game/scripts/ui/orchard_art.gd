extends RefCounted

static var _textures: Dictionary = {}
const GOLD := Color("#ffdb59")


static func texture(group: String, key: String) -> Texture2D:
	var path := "res://assets/%s/%s.png" % [group, key]
	if not _textures.has(path):
		_textures[path] = load(path) if ResourceLoader.exists(path, "Texture2D") else null
	return _textures[path]


static func icon(canvas: CanvasItem, key: String, at: Vector2, radius: float) -> void:
	var asset := texture("icons", key)
	if asset:
		canvas.draw_texture_rect(asset, Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2), false)
	elif key == "coin":
		canvas.draw_circle(at, radius, Color("#82401f"), true, -1, true)
		canvas.draw_circle(at - Vector2(0, 1), radius - 2, GOLD, true, -1, true)
		canvas.draw_arc(at, radius * 0.55, 0, TAU, 20, Color("#e8a035"), 2.0, true)
	else:
		canvas.draw_arc(at + Vector2(0, -radius * 0.35), radius * 0.78, 0.05, 2.85, 24,
			Color("#7d421c"), radius * 0.55, true)
		canvas.draw_arc(at + Vector2(0, -radius * 0.38), radius * 0.78, 0.05, 2.85, 24,
			GOLD, radius * 0.37, true)


static func monkey(canvas: CanvasItem, kind: String, at: Vector2, angle := 0.0,
		kick := 0.0, level_up := false, ink := Color.WHITE) -> void:
	var accent: Color = {"dart": Color("#438932"), "coconut": Color("#bf662b"),
		"net": Color("#439476"), "crossbow": Color("#d79842"), "drum": Color("#8a58bd"),
		"king": Color("#eb7744")}[kind] * ink
	canvas.draw_set_transform(at - Vector2.from_angle(angle) * kick, angle)
	var asset := texture("towers", kind)
	if asset:
		canvas.draw_texture_rect(asset, Rect2(-27, -27, 54, 54), false, ink)
	else:
		canvas.draw_circle(Vector2(-7, 0), 20, Color("#583524") * ink, true, -1, true)
		for side in [-1, 1]:
			canvas.draw_circle(Vector2(-5, side * 17), 9, Color("#9e5835") * ink, true, -1, true)
			canvas.draw_circle(Vector2(-4, side * 17), 5, Color("#dd9462") * ink, true, -1, true)
		canvas.draw_circle(Vector2(-5, 0), 18, Color("#a3653b") * ink, true, -1, true)
		canvas.draw_circle(Vector2(4, 0), 13, Color("#f4c790") * ink, true, -1, true)
		canvas.draw_line(Vector2(-12, -15), Vector2(-12, 15), accent, 6, true)
		for side in [-1, 1]:
			canvas.draw_circle(Vector2(10, side * 5), 2.7, Color("#32251c") * ink, true, -1, true)
		if kind in ["coconut", "drum"]:
			canvas.draw_circle(Vector2(12, 16), 8, accent, true, -1, true)
		else:
			canvas.draw_line(Vector2(10, 15), Vector2(29, 15), accent, 6, true)
		if kind == "crossbow":
			canvas.draw_line(Vector2(23, 8), Vector2(23, 22), accent, 4, true)
		if kind == "king":
			canvas.draw_arc(Vector2(-4, 0), 18, 1.7, 4.6, 18, GOLD, 4, true)
	canvas.draw_set_transform(Vector2.ZERO)
	if level_up:
		canvas.draw_circle(at + Vector2(-18, -17), 6, GOLD, true, -1, true)


static func animal(canvas: CanvasItem, kind: String, at: Vector2, direction: Vector2, white: bool) -> void:
	canvas.draw_set_transform(at, direction.angle())
	var asset := texture("enemies", kind)
	var mask := Color.WHITE if white else Color("#473124")
	if asset:
		canvas.draw_texture_rect(asset, Rect2(-20, -20, 40, 40), false)
		if white:
			canvas.draw_circle(Vector2.ZERO, 15, Color("#ffffffc9"), true, -1, true)
	elif kind == "beetle":
		_beetle(canvas, mask, white)
	else:
		_mammal(canvas, kind, mask, white)
	canvas.draw_set_transform(Vector2.ZERO)


static func _mammal(canvas: CanvasItem, kind: String, mask: Color, white: bool) -> void:
	var body: Color = {"weasel": Color("#93552e"), "raccoon": Color("#5c617c"),
		"fox": Color("#da7138"), "bear": Color("#39303c")}.get(kind, Color("#796962"))
	if white:
		body = Color.WHITE
	canvas.draw_line(Vector2(-8, 0), Vector2(-27, 7), mask, 4, true)
	canvas.draw_circle(Vector2(-4, 0), 15, mask, true, -1, true)
	canvas.draw_circle(Vector2(-4, 0), 13, body, true, -1, true)
	for side in [-1, 1]:
		canvas.draw_circle(Vector2(5, side * 9), 6, body, true, -1, true)
	canvas.draw_circle(Vector2(10, 0), 9, Color.WHITE if white else body.lightened(0.24), true, -1, true)
	if not white:
		canvas.draw_circle(Vector2(14, -3), 2, mask, true, -1, true)


static func _beetle(canvas: CanvasItem, mask: Color, white: bool) -> void:
	for band in [-8, 0, 8]:
		canvas.draw_line(Vector2(band, -14), Vector2(band - 4, 14), mask, 4, true)
	canvas.draw_circle(Vector2.ZERO, 14, mask, true, -1, true)
	canvas.draw_circle(Vector2.ZERO, 11, Color.WHITE if white else Color("#529887"), true, -1, true)
	canvas.draw_arc(Vector2.ZERO, 8, 1.75, 4.45, 18, Color.WHITE if white else Color("#91cc8e"), 3, true)
