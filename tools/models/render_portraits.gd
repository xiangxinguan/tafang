extends SceneTree

const Data := preload("res://data/campaign.gd")
const Studio := preload("res://scripts/ui/cast_studio.gd")
const OUTPUT := "res://assets/towers"
const PORTRAIT_PIXELS := 180

func _initialize() -> void:
	call_deferred("_render")


func _render() -> void:
	for kind: String in Data.TOWERS:
		var view := SubViewport.new()
		view.size = Vector2i(260, 260)
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var camera := Studio.camera_for(view, 2.95, deg_to_rad(21))
		camera.position.y += 1.17
		var actor := Studio.figure(kind)
		actor.rotation.y = -0.40
		view.add_child(actor)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var snapshot := view.get_texture().get_image()
		var bounds := snapshot.get_used_rect()
		if bounds.size.x < 50 or bounds.size.y < 50:
			push_error("No visible portrait for " + kind)
			quit(1)
			return
		var crop := snapshot.get_region(bounds)
		var scale_by := 151.0 / maxf(crop.get_width(), crop.get_height())
		var size := Vector2i(Vector2(crop.get_size()) * scale_by)
		crop.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		var portrait := Image.create_empty(PORTRAIT_PIXELS, PORTRAIT_PIXELS, false, Image.FORMAT_RGBA8)
		portrait.blit_rect(crop, Rect2i(Vector2i.ZERO, size), (portrait.get_size() - size) / 2)
		var status := portrait.save_png(OUTPUT.path_join(kind + ".png"))
		view.queue_free()
		if status != OK:
			push_error(error_string(status))
			quit(1)
			return
		print("Portrait: ", kind)
	quit()
