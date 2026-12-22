extends RefCounted
class_name CliffOcclusion

## Frente visual dos cliffs dos terrenos.
##
## O TileSet não permite z por INSTÂNCIA de célula: TileData.z_index vale para
## todo uso daquele atlas. Por isso esta camada copia somente as células do
## Bloco que o artista marcou como face/borda do barranco. O piso continua na
## camada original e não sobe junto com a parede.

const SOURCE_ID := 0
const FRONT_Z := 0
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")

const DEFAULT_SOURCE_LAYERS: Array[String] = ["Bloco NORTE", "Bloco SUL"]
const DEFAULT_FRONT_ATLAS: Array[Vector2i] = [
	Vector2i(11, 0), Vector2i(12, 0), Vector2i(13, 0),
	Vector2i(11, 1), Vector2i(12, 1),
	Vector2i(11, 2), Vector2i(11, 3), Vector2i(11, 4),
	Vector2i(12, 2),
]


static func install(
	terrain_root: Node,
	quadrant_size: int,
	source_layer_names: Array[String] = DEFAULT_SOURCE_LAYERS,
	front_atlas_coords: Array[Vector2i] = DEFAULT_FRONT_ATLAS,
	source_id: int = SOURCE_ID,
	front_z: int = FRONT_Z,
) -> void:
	# Procura recursivamente: cada terreno pode organizar seus TileMapLayer de
	# forma diferente, sem obrigar o componente a conhecer uma hierarquia fixa.
	var wanted_layers := {}
	for layer_name in source_layer_names:
		wanted_layers[str(layer_name)] = true
	var wanted_atlas := {}
	for atlas in front_atlas_coords:
		wanted_atlas[atlas] = true
	for candidate in _all_nodes(terrain_root):
		if not candidate is TileMapLayer or not wanted_layers.has(str(candidate.name)):
			continue
		var source := candidate as TileMapLayer
		if source.tile_set == null:
			continue
		var parent := source.get_parent()
		if parent == null:
			continue
		var front_name: String = str(source.name) + " Frente"
		if parent.get_node_or_null(front_name) != null:
			continue
		var front := TileMapLayer.new()
		front.name = front_name
		front.tile_set = source.tile_set
		front.transform = source.transform
		front.visible = source.visible
		front.modulate = source.modulate
		front.self_modulate = source.self_modulate
		front.rendering_quadrant_size = quadrant_size
		# Z absoluto: acima dos corpos de tropa/torre, abaixo de adornos e HUD.
		front.z_as_relative = false
		front.z_index = front_z
		parent.add_child(front)

		var copied := 0
		for cell in source.get_used_cells():
			if source.get_cell_source_id(cell) != source_id:
				continue
			var atlas := source.get_cell_atlas_coords(cell)
			if not wanted_atlas.has(atlas):
				continue
			front.set_cell(cell, source_id, atlas, source.get_cell_alternative_tile(cell))
			copied += 1
		if copied == 0:
			front.queue_free()


static func _all_nodes(root: Node) -> Array:
	var out: Array = [root]
	for child in root.get_children():
		out.append_array(_all_nodes(child))
	return out


static func keep_projectile_in_front(projectile: CanvasItem) -> void:
	## Mantém o projétil no plano de combate, abaixo de tropas/heróis e acima do chão.
	PROJECTILE_VISUAL_DEPTH.set_below_actors(projectile)
