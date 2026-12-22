extends SceneTree

func _init() -> void:
	var here: String = ProjectSettings.globalize_path(get_script().resource_path).get_base_dir()
	var project_dir := here.get_base_dir().get_base_dir()
	var source := Image.load_from_file(here.path_join("preview-fonte.png"))
	var source_cell := source.get_width() / 3
	var base := source.get_region(Rect2i(0, 0, source_cell, source.get_height()))
	base.convert(Image.FORMAT_RGBA8)
	# Só transparência e corte de margem. Sem resize, paleta ou dithering.
	for y in base.get_height():
		for x in base.get_width():
			var c := base.get_pixel(x, y)
			if c.r - c.g > 0.28 and c.b - c.g > 0.28:
				base.set_pixel(x, y, Color.TRANSPARENT)
	var bounds := base.get_used_rect()
	base = base.get_region(bounds)
	var art_path := "tilesets/torres_recorte/Torre_Religiosos_Alcance_Nivel1/base_preview/base.png"
	assert(base.save_png(project_dir.path_join(art_path)) == OK)
	# Mantém altura aparente de 48 unidades e pé y=-16. Escala uniforme.
	var display_scale := 48.0 / float(base.get_height())
	var scene_path := project_dir.path_join("scenes/torres/Torre_Religiosos_Alcance.tscn")
	var scene := FileAccess.get_file_as_string(here.path_join("cena-antes.tscn.txt"))
	scene = scene.replace("Torre_Religiosos_Alcance_Nivel1/limpo_v1/idle.png", "Torre_Religiosos_Alcance_Nivel1/base_preview/base.png")
	scene = scene.replace("Torre_Religiosos_Alcance_Nivel1/limpo_v1/attack.png", "Torre_Religiosos_Alcance_Nivel1/base_preview/base.png")
	var regex := RegEx.new()
	regex.compile("region = Rect2\\([^\\n]+\\)")
	scene = regex.sub(scene, "region = Rect2(0, 0, %d, %d)" % [base.get_width(), base.get_height()], true)
	scene = scene.replace("position = Vector2(-1, -41)", "position = Vector2(-1, -40)\nscale = Vector2(%.10f, %.10f)\ntexture_filter = 1" % [display_scale, display_scale])
	var file := FileAccess.open(scene_path, FileAccess.WRITE)
	file.store_string(scene)
	file.close()
	var colors := {}
	for y in base.get_height():
		for x in base.get_width():
			var c := base.get_pixel(x, y)
			if c.a > 0:
				# Os pixels da torre são idênticos aos do preview-fonte.
				assert(c == source.get_pixel(x + bounds.position.x, y + bounds.position.y))
				colors[c.to_rgba32()] = true
	var report := "Base estática: %dx%d\nCores preservadas: %d\nEscala uniforme do sprite: %.10f\nTamanho no mundo: %.3fx48\nCom câmera 2x: %.3fx96 (antes do stretch da janela)\nNenhum pixel opaco recolorido ou redimensionado no PNG.\n" % [base.get_width(), base.get_height(), colors.size(), display_scale, base.get_width() * display_scale, base.get_width() * display_scale * 2.0]
	FileAccess.open(here.path_join("conferencia.txt"), FileAccess.WRITE).store_string(report)
	print(report)
	quit()
