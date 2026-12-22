extends Node
## tower_level_sprite_dump.gd — bancada de extração (2026-09-11, otimização de
## memória das torres). Roda headless, NÃO precisa de janela: só lê
## TileMapLayer/TileSet via API do Godot (get_used_cells/get_tile_texture_region)
## e recorta Image em CPU — nada disso passa pelo viewport.
##
## Uso: "$GODOT" --headless --path . res://tools/palette/tower_level_sprite_dump.tscn -- \
##      res://scenes/torres/Torre_X.tscn torre1/Nivel1 out/Torre_X_Nivel1
##
## Pra cada TileMapLayer dentro do nó de nível indicado (procura recursiva),
## recorta um PNG por tile único usado (dedup por textura+região) e imprime um
## manifesto JSON com, por CÉLULA usada: layer (ordem de desenho), png salvo,
## posição local (map_to_local) e o texture_origin do tile (offset de desenho,
## mesma convenção que TileMapLayer usa internamente). Não escreve nenhuma
## cena nova — isso fica pra mão, olhando o manifesto.
## ver docs/notas/tools__palette__tower_level_sprite_dump.md#cabecalho

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		printerr("uso: <cena_torre.tscn> <caminho/do/nivel> <pasta_de_saida>")
		get_tree().quit(1)
		return
	var scene_path: String = args[0]
	var level_node_path: String = args[1]
	var out_dir: String = args[2]
	DirAccess.make_dir_recursive_absolute(out_dir)

	var packed: PackedScene = load(scene_path)
	if packed == null:
		printerr("não carregou: %s" % scene_path)
		get_tree().quit(1)
		return
	var root: Node = packed.instantiate()
	add_child(root)
	var level_node: Node = root.get_node_or_null(level_node_path)
	if level_node == null:
		printerr("não achou nó '%s' em %s" % [level_node_path, scene_path])
		get_tree().quit(1)
		return

	var layers: Array[TileMapLayer] = []
	_collect_tilemap_layers(level_node, layers)

	var manifest := {"scene": scene_path, "level_node": level_node_path, "layers": []}
	var png_cache: Dictionary = {} # "tex_path|x|y|w|h" -> caminho do png já salvo
	var tile_counter := 0

	for layer_index in layers.size():
		var layer := layers[layer_index]
		var layer_entry := {
			"name": layer.name,
			"path": str(root.get_path_to(layer)),
			"z_index": layer.z_index,
			"position": {"x": layer.position.x, "y": layer.position.y},
			"scale": {"x": layer.scale.x, "y": layer.scale.y},
			"cells": [],
		}
		var tile_set := layer.tile_set
		for cell in layer.get_used_cells():
			var source_id := layer.get_cell_source_id(cell)
			var atlas_coords := layer.get_cell_atlas_coords(cell)
			var alt := layer.get_cell_alternative_tile(cell)
			var source := tile_set.get_source(source_id)
			if source == null or not (source is TileSetAtlasSource):
				continue
			var atlas_source := source as TileSetAtlasSource
			var region: Rect2i = atlas_source.get_tile_texture_region(atlas_coords, 0)
			var tex := atlas_source.texture
			var tex_path := tex.resource_path
			var tile_data := atlas_source.get_tile_data(atlas_coords, alt)
			var texture_origin := tile_data.texture_origin if tile_data != null else Vector2i.ZERO

			var cache_key := "%s|%d|%d|%d|%d" % [tex_path, region.position.x, region.position.y, region.size.x, region.size.y]
			var png_path: String
			if png_cache.has(cache_key):
				png_path = png_cache[cache_key]
			else:
				var img := tex.get_image()
				if img.is_compressed():
					img.decompress()
				var cropped := img.get_region(region)
				tile_counter += 1
				png_path = "%s/tile_%03d.png" % [out_dir, tile_counter]
				cropped.save_png(png_path)
				png_cache[cache_key] = png_path

			layer_entry["cells"].append({
				"cell": {"x": cell.x, "y": cell.y},
				"local_pos": {"x": layer.map_to_local(cell).x, "y": layer.map_to_local(cell).y},
				"texture_origin": {"x": texture_origin.x, "y": texture_origin.y},
				"region_size": {"x": region.size.x, "y": region.size.y},
				"png": png_path,
				"source_id": source_id,
				"atlas_coords": {"x": atlas_coords.x, "y": atlas_coords.y},
			})
		manifest["layers"].append(layer_entry)

	var manifest_path := "%s/manifest.json" % out_dir
	var f := FileAccess.open(manifest_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(manifest, "\t"))
	f.close()
	print("OK manifest=%s tiles=%d" % [manifest_path, tile_counter])
	get_tree().quit(0)

func _collect_tilemap_layers(node: Node, out: Array[TileMapLayer], is_root: bool = true) -> void:
	# Não desce pra dentro de uma sub-cena instanciada (ex.: "Weapon" ->
	# WeaponBuffEffect1.tscn) — aquilo pertence a OUTRO arquivo, mexer nos
	# TileMapLayer internos dele quebraria a cena original (que pode ser
	# reusada em outro lugar, como projétil).
	if not is_root and not node.scene_file_path.is_empty():
		return
	if node is TileMapLayer:
		out.append(node as TileMapLayer)
	for child in node.get_children():
		_collect_tilemap_layers(child, out, false)
