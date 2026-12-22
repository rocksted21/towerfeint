extends SceneTree

func _init() -> void:
	var here: String = ProjectSettings.globalize_path(get_script().resource_path).get_base_dir()
	var project_dir := here.get_base_dir().get_base_dir()
	var backup := project_dir.get_base_dir().path_join("backups/pulpito-nivel-3-2026-09-24")
	for level in [3]:
		var source_path := project_dir.path_join("work/pulpito-limpo-2026-09-24/geracao-3-poses.png") if level == 1 else here.path_join("nivel3-fonte.png")
		var source := Image.load_from_file(source_path)
		if level == 1:
			source = source.get_region(Rect2i(0, 0, source.get_width() / 3, source.get_height()))
		source.convert(Image.FORMAT_RGBA8)
		for y in source.get_height():
			for x in source.get_width():
				var c := source.get_pixel(x, y)
				if c.r - c.g > 0.28 and c.b - c.g > 0.28:
					source.set_pixel(x, y, Color.TRANSPARENT)
		var art := source.get_region(source.get_used_rect())
		var art_relative := "tilesets/torres_recorte/Torre_Religiosos_Alcance_Nivel%d/base_pixelada/base.png" % level
		assert(art.save_png(project_dir.path_join(art_relative)) == OK)
		var scene_name := "Torre_Religiosos_Alcance%s.tscn" % ("" if level == 1 else "_Nivel%d" % level)
		var scene := FileAccess.get_file_as_string(backup.path_join(scene_name))
		var texture_regex := RegEx.new()
		texture_regex.compile('path="res://tilesets/torres_recorte/Torre_Religiosos_Alcance_Nivel%d/[^"\\n]+"' % level)
		scene = texture_regex.sub(scene, 'path="res://%s"' % art_relative, true)
		var region_regex := RegEx.new()
		region_regex.compile("region = Rect2\\([^\\n]+\\)")
		scene = region_regex.sub(scene, "region = Rect2(0, 0, %d, %d)" % [art.get_width(), art.get_height()], true)
		# Mesma altura aparente de cada nível, proporção original e pé em -16.
		var height := 48.0 if level == 1 else 66.0
		var scale_factor := height / art.get_height()
		var sprite_marker := '[node name="Torre" type="AnimatedSprite2D"'
		var start := scene.find(sprite_marker)
		assert(start >= 0)
		var head := scene.substr(0, start)
		var tail := scene.substr(start)
		var property_regex := RegEx.new()
		property_regex.compile("(?m)^(position|scale|texture_filter) = [^\\n]+\\n")
		tail = property_regex.sub(tail, "", true)
		var newline := tail.find("\n") + 1
		tail = tail.insert(newline, "position = Vector2(%d, %.1f)\nscale = Vector2(%.10f, %.10f)\ntexture_filter = 1\n" % [-1 if level == 1 else 1, -16.0 - height / 2.0, scale_factor, scale_factor])
		FileAccess.open(project_dir.path_join("scenes/torres/" + scene_name), FileAccess.WRITE).store_string(head + tail)
		print("N", level, ": ", art.get_size(), "; escala=", scale_factor, "; imagem única, sem redução ou alteração de paleta")
	quit()
