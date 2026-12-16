extends SceneTree

func _initialize():
	var folder := OS.get_cmdline_user_args()[0]
	for name in DirAccess.get_files_at(folder):
		if name.ends_with(".img"):
			var path := folder.path_join(name)
			var bytes := FileAccess.get_file_as_bytes(path)
			var img := Image.new()
			var err := img.load_jpg_from_buffer(bytes) if bytes[0] == 255 else img.load_png_from_buffer(bytes)
			assert(err == OK)
			img.convert(Image.FORMAT_RGB8)
			img.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
			var saved := img.save_jpg(path + ".jpg", .94)
			assert(saved == OK)
	quit()
