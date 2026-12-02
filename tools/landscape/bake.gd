extends SceneTree

const Data := preload("res://data/campaign.gd")
const Ground := preload("res://data/build_ground.gd")
const Painter := preload("res://scripts/ui/landscape_painter.gd")
const OUTPUT := "res://assets/landscape/maps"
const SCALE := 2


func _initialize() -> void:
	call_deferred("_bake")


func _bake() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Map baking needs a graphical renderer.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var view := SubViewport.new()
	view.size = Vector2i(Ground.AREA.size) * SCALE
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(view)
	for id in range(1, Data.LEVELS.size() + 1):
		var map := Painter.new()
		map.level_id = id
		map.route = PackedVector2Array(Data.LEVELS[id - 1].route)
		map.scale = Vector2.ONE * SCALE
		view.add_child(map)
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		var path := OUTPUT.path_join("level_%d.webp" % id)
		var result := image.save_webp(path, true, 0.93)
		if result != OK:
			push_error("Could not save %s: %s" % [path, error_string(result)])
			quit(1)
			return
		view.remove_child(map)
		map.queue_free()
		print("Baked ", path, " ", image.get_size())
	quit()
