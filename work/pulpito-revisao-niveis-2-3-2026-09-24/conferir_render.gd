extends SceneTree

func _init() -> void:
	call_deferred("render_preview")

func render_preview() -> void:
	var here: String = ProjectSettings.globalize_path(get_script().resource_path).get_base_dir()
	var project_dir := here.get_base_dir().get_base_dir()
	root.size = Vector2i(520, 200)
	root.title = "Conferência do púlpito — câmera 2x"
	root.transparent_bg = false
	root.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	RenderingServer.set_default_clear_color(Color("7faa50"))
	var world := Node2D.new()
	root.add_child(world)
	var camera := Camera2D.new()
	camera.position = Vector2(130, 50)
	camera.zoom = Vector2(2, 2)
	world.add_child(camera)
	var old_image := Image.load_from_file(project_dir.path_join("tilesets/torres_recorte/Torre_Religiosos_Alcance_Nivel1/base_pixelada/base.png"))
	var new_image := Image.load_from_file(project_dir.path_join("tilesets/torres_recorte/Torre_Religiosos_Alcance_Nivel2/base_pixelada/base.png"))
	var old_sprite := Sprite2D.new()
	old_sprite.texture = ImageTexture.create_from_image(old_image)
	old_sprite.position = Vector2(65, 59)
	old_sprite.scale = Vector2.ONE * (48.0 / old_image.get_height())
	world.add_child(old_sprite)
	var new_sprite := Sprite2D.new()
	new_sprite.texture = ImageTexture.create_from_image(new_image)
	new_sprite.position = Vector2(195, 54)
	new_sprite.scale = Vector2.ONE * (58.0 / new_image.get_height())
	new_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world.add_child(new_sprite)
	var hud := CanvasLayer.new()
	root.add_child(hud)
	for i in 2:
		var label := Label.new()
		label.text = ["Nível 1 — preview pixelado", "Nível 2 — um quadro"][i]
		label.position = Vector2(20 + 260 * i, 12)
		label.add_theme_font_size_override("font_size", 14)
		hud.add_child(label)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var screenshot := root.get_texture().get_image()
	assert(screenshot.save_png(here.path_join("comparacao-camera-2x.png")) == OK)
	print("Render real do Godot salvo, câmera 2x, filtro nearest.")
	quit()
