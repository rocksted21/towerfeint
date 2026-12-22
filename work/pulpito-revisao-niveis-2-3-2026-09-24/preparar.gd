extends SceneTree

func _init() -> void:
	var here: String = ProjectSettings.globalize_path(get_script().resource_path).get_base_dir()
	var project_dir := here.get_base_dir().get_base_dir()
	for level in [2, 3]:
		var source := Image.load_from_file(here.path_join("nivel%d-fonte.png" % level))
		source.convert(Image.FORMAT_RGBA8)
		for y in source.get_height():
			for x in source.get_width():
				var c := source.get_pixel(x, y)
				if c.r - c.g > 0.28 and c.b - c.g > 0.28:
					source.set_pixel(x, y, Color.TRANSPARENT)
		var art := source.get_region(source.get_used_rect())
		var art_relative := "tilesets/torres_recorte/Torre_Religiosos_Alcance_Nivel%d/base_pixelada/base.png" % level
		assert(art.save_png(project_dir.path_join(art_relative)) == OK)
		var suffix := "Nivel%d.tscn" % level
		var scene_name := "Torre_Religiosos_Alcance_" + suffix
		var previous := FileAccess.get_file_as_string(here.path_join("nivel%d-anterior.tscn" % level))
		var scene := FileAccess.get_file_as_string(project_dir.path_join("scenes/torres/" + scene_name))
		var path_regex := RegEx.new()
		path_regex.compile('path="res://tilesets/torres_recorte/Torre_Religiosos_Alcance_Nivel%d/[^"\\n]+"' % level)
		var match := path_regex.search(previous)
		assert(match != null)
		var old_asset_path: String = match.get_string().trim_prefix('path="').trim_suffix('"')
		scene = scene.replace(old_asset_path, "res://" + art_relative)
		var region_regex := RegEx.new()
		region_regex.compile("region = Rect2\\([^\\n]+\\)")
		scene = region_regex.sub(scene, "region = Rect2(0, 0, %d, %d)" % [art.get_width(), art.get_height()], true)
		var height := 58.0 if level == 2 else 66.0
		var scale_factor := height / art.get_height()
		var marker := '[node name="Torre" type="AnimatedSprite2D"'
		var start := scene.find(marker)
		assert(start >= 0)
		var head := scene.substr(0, start)
		var tail := scene.substr(start)
		var properties := RegEx.new()
		properties.compile("(?m)^(position|scale|texture_filter) = [^\\n]+\\n")
		tail = properties.sub(tail, "", true)
		tail = tail.insert(tail.find("\n") + 1, "position = Vector2(0, %.1f)\nscale = Vector2(%.10f, %.10f)\ntexture_filter = 1\n" % [-16.0 - height / 2.0, scale_factor, scale_factor])
		FileAccess.open(project_dir.path_join("scenes/torres/" + scene_name), FileAccess.WRITE).store_string(head + tail)
		print("N", level, " estático ", art.get_size(), "; câmera 2× aprox ", art.get_width() * scale_factor * 2.0, "×", height * 2.0)
	quit()
