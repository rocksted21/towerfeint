extends Node2D
## tower_sprite_overlay_check.gd — verificação PRECISA (2026-09-11) da fórmula
## de posição do recorte. A comparação lado a lado anterior escondia um erro
## sistemático (deslocamento igual em todos os sprites não distorce o
## desenho, só desloca ele inteiro). Aqui original e candidato ficam NA MESMA
## posição, sobrepostos, com um crosshair em (0,0) — se a fórmula estiver
## errada, aparece um "fantasma" duplicado deslocado.
## Ferramenta de uso único.
## Uso: "$GODOT" --path . res://tools/palette/tower_sprite_overlay_check.tscn -- \
##      res://scenes/torres/Torre_X.tscn torre1/Nivel1 /tmp/manifest_dir/manifest.json /tmp/out.png [centered]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path: String = args[0]
	var level_path: String = args[1]
	var manifest_path: String = args[2]
	var out_png: String = args[3]
	var use_centered: bool = args.size() > 4 and args[4] == "centered"

	var cam := Camera2D.new()
	cam.zoom = Vector2(8, 8)
	add_child(cam)
	cam.make_current()

	var packed: PackedScene = load(scene_path)
	var original: Node = packed.instantiate()
	add_child(original)
	var original_level: Node = original.get_node(level_path)
	var torre1 := original_level.get_parent()
	for child in torre1.get_children():
		if child is CanvasItem:
			child.visible = (child == original_level)
	original_level.position = Vector2.ZERO
	original_level.modulate = Color(1, 1, 1, 0.5)

	var f := FileAccess.open(manifest_path, FileAccess.READ)
	var manifest: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	var candidate := Node2D.new()
	add_child(candidate)
	for layer in manifest["layers"]:
		for cell in layer["cells"]:
			var spr := Sprite2D.new()
			var tile_img := Image.load_from_file(cell["png"])
			spr.texture = ImageTexture.create_from_image(tile_img)
			spr.centered = use_centered
			var origin := Vector2(cell["texture_origin"]["x"], cell["texture_origin"]["y"])
			var local_pos := Vector2(cell["local_pos"]["x"], cell["local_pos"]["y"])
			spr.position = local_pos - origin
			spr.modulate = Color(1, 0, 0, 0.5)
			candidate.add_child(spr)

	# crosshair em (0,0)
	var ch := Node2D.new()
	add_child(ch)
	ch.z_index = 10
	var l1 := Line2D.new()
	l1.add_point(Vector2(-6, 0)); l1.add_point(Vector2(6, 0))
	l1.width = 1
	l1.default_color = Color.YELLOW
	ch.add_child(l1)
	var l2 := Line2D.new()
	l2.add_point(Vector2(0, -6)); l2.add_point(Vector2(0, 6))
	l2.width = 1
	l2.default_color = Color.YELLOW
	ch.add_child(l2)

	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_png)
	print("OK %s (centered=%s)" % [out_png, use_centered])
	get_tree().quit(0)
