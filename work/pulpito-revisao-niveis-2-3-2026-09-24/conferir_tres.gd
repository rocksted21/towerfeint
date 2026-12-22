extends SceneTree

func _init() -> void:
	call_deferred("render_preview")

func render_preview() -> void:
	var here: String = ProjectSettings.globalize_path(get_script().resource_path).get_base_dir()
	var project_dir := here.get_base_dir().get_base_dir()
	root.size = Vector2i(780, 220)
	root.title = "Púlpito alcance — 3 níveis — câmera 2x"
	root.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	RenderingServer.set_default_clear_color(Color("7faa50"))
	var world := Node2D.new()
	root.add_child(world)
	var camera := Camera2D.new()
	camera.position = Vector2(130, -45)
	camera.zoom = Vector2(2, 2)
	world.add_child(camera)
	for i in 3:
		var level := i + 1
		var path := project_dir.path_join("tilesets/torres_recorte/Torre_Religiosos_Alcance_Nivel%d/base_pixelada/base.png" % level)
		var image := Image.load_from_file(path)
		var sprite := Sprite2D.new()
		sprite.texture = ImageTexture.create_from_image(image)
		var heights := [48.0, 58.0, 66.0]
		var x_positions := [43.0, 130.0, 217.0]
		sprite.scale = Vector2.ONE * heights[i] / image.get_height()
		sprite.position = Vector2(x_positions[i], -16.0 - heights[i] / 2.0)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		world.add_child(sprite)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	for i in 3:
		var label := Label.new()
		label.text = "Nível %d" % (i + 1)
		label.position = Vector2(24 + i * 260, 12)
		label.add_theme_font_size_override("font_size", 16)
		layer.add_child(label)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(here.path_join("comparacao-tres-niveis-2x.png")) == OK)
	quit()
