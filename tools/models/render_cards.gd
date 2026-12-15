extends SceneTree

const Data := preload("res://data/campaign.gd")
const Stage := preload("res://scripts/ui/monkey_stage.gd")
const Studio := preload("res://scripts/ui/cast_studio.gd")
const OUTPUT := "res://assets/tower_cards"


func _initialize() -> void:
	render.call_deferred()


func render() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var view := SubViewport.new()
	view.size = Vector2i(480, 480)
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(view)
	var camera := Studio.camera_for(view, 1.0, .08, true)
	for kind: String in Data.TOWERS:
		for tier in 2:
			var key := kind + ("_upgraded" if tier else "")
			var scene := load("res://assets/models/gallery/%s.glb" % key) as PackedScene
			var model := Studio.figure(kind, tier == 1, 0, scene)
			view.add_child(model)
			model.rotation.y = .27 if kind == "drum" and tier else -.21
			var face: Vector3 = Stage.FACE[kind][tier]
			var center := model.basis * face - Vector3.UP * .085
			camera.size = {"king":1.14, "net":.95, "coconut":1.2, "dart":1.11}.get(kind, 1.03)
			camera.look_at_from_position(center + Vector3(0,.86,12), center)
			view.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			var frame := view.get_texture().get_image()
			frame.resize(192,192,Image.INTERPOLATE_LANCZOS)
			for y in 192:
				for x in 192:
					var pixel := frame.get_pixel(x,y)
					pixel.a *= 1.0-smoothstep(94,96,Vector2(x-95.5,y-95.5).length())
					frame.set_pixel(x,y,pixel)
			if frame.get_used_rect().size.y < 100 or frame.save_png(OUTPUT.path_join(key+".png")) != OK:
				push_error("Portrait failed: " + key)
				quit(1)
				return
			model.free()
			print("Portrait ", key)
	quit()
