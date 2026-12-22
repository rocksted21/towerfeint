extends RefCounted
## Auditoria de texturas VIVAS na cena atual. Não tenta adivinhar pelo nome
## do herói: percorre nós, TileSets e SpriteFrames já montados e agrupa a
## textura-base pelo caminho. A estimativa é RGBA8; a memória real pode usar
## compressão/mipmaps, por isso o monitor `tex_mb` continua sendo a verdade.

static func report(root: Node, limit: int = 16) -> String:
	if root == null:
		return "[TextureAudit] sem cena ativa"
	return report_snapshot(snapshot(root), limit)


## Foto das texturas alcançáveis pelos nós da cena. A chave é o caminho do
## arquivo-base, então o MemProbe pode comparar duas telas sem confundir os
## vários AtlasTexture que apontam para o mesmo PNG.
static func snapshot(root: Node) -> Dictionary:
	if root == null:
		return {}
	var seen_resources: Dictionary = {}
	var textures: Dictionary = {}
	_walk_node(root, seen_resources, textures)
	return textures


static func report_snapshot(textures: Dictionary, limit: int = 16) -> String:
	var entries: Array = textures.values()
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.bytes) > int(b.bytes))
	var total := 0
	for entry in entries:
		total += int(entry.bytes)
	var lines := ["[TextureAudit] ativas=%d estimativa-RGBA=%.1fMB (top %d)" % [entries.size(), float(total) / 1048576.0, mini(limit, entries.size())]]
	for i in mini(limit, entries.size()):
		var entry: Dictionary = entries[i]
		lines.append("  %.1fMB  %dx%d  x%d  %s" % [float(entry.bytes) / 1048576.0, entry.width, entry.height, entry.uses, entry.path])
	return "\n".join(lines)


## Diferença entre duas fotos da CENA. Isto não promete que o driver já
## devolveu a VRAM naquele exato quadro; o campo tex_mb do MemProbe mostra
## isso. Aqui respondemos a outra pergunta: qual arte deixou de ser usada pela
## tela anterior e qual arte a tela nova passou a referenciar?
static func diff(previous: Dictionary, current: Dictionary, limit: int = 24) -> String:
	if previous.is_empty():
		return "[TextureAudit] primeira foto da sessão\n" + report_snapshot(current, limit)
	var added: Array = []
	var removed: Array = []
	for path in current:
		if not previous.has(path):
			added.append(current[path])
	for path in previous:
		if not current.has(path):
			removed.append(previous[path])
	added.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.bytes) > int(b.bytes))
	removed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.bytes) > int(b.bytes))
	var lines := ["[TextureAudit] transição: +%d textura(s), -%d textura(s)" % [added.size(), removed.size()]]
	_append_delta_entries(lines, "+", added, limit)
	_append_delta_entries(lines, "-", removed, limit)
	return "\n".join(lines)


## Mostra quais páginas de atlas cada TileMapLayer de torre realmente usa em
## células. Isto complementa `snapshot`: um TileSet pode referenciar 7 PNGs,
## mas a arte do nível 1 pode desenhar apenas 1 deles. Essa diferença é o que
## permite enxugar um TileSet sem alterar a aparência da torre.
static func report_tower_cell_sources(root: Node) -> String:
	if root == null:
		return "[TextureAudit] torres: sem cena ativa"
	var lines: Array[String] = []
	for node in root.find_children("*", "Node2D", true, false):
		if not node.name.begins_with("Torre_"):
			continue
		var tower := node as Node2D
		var used_by_layer: Array[String] = []
		for child in tower.find_children("*", "TileMapLayer", true, false):
			var layer := child as TileMapLayer
			var tile_set := layer.tile_set
			if tile_set == null:
				continue
			var cells := layer.get_used_cells()
			if cells.is_empty():
				continue
			var paths: Dictionary = {}
			for cell in cells:
				var source_id := layer.get_cell_source_id(cell)
				if source_id < 0:
					continue
				var source := tile_set.get_source(source_id)
				if not (source is TileSetAtlasSource):
					continue
				var texture := (source as TileSetAtlasSource).texture
				if texture == null:
					continue
				var path := texture.resource_path
				if path.is_empty():
					path = "%s#%d" % [texture.get_class(), texture.get_instance_id()]
				paths[path] = int(paths.get(path, 0)) + 1
			if paths.is_empty():
				continue
			var state := "visível" if layer.is_visible_in_tree() else "oculto"
			var path_list: Array[String] = []
			for path in paths:
				path_list.append("%s x%d" % [path, int(paths[path])])
			path_list.sort()
			used_by_layer.append("  %s %s (%d célula%s): %s" % [
				state,
				str(tower.get_path_to(layer)),
				cells.size(),
				"s" if cells.size() != 1 else "",
				" | ".join(path_list),
			])
		if not used_by_layer.is_empty():
			lines.append("[TextureAudit] células usadas em %s" % tower.name)
			lines.append_array(used_by_layer)
	return "\n".join(lines) if not lines.is_empty() else "[TextureAudit] torres: nenhuma célula de TileMap ativa"


static func _append_delta_entries(lines: Array, sign: String, entries: Array, limit: int) -> void:
	for i in mini(limit, entries.size()):
		var entry: Dictionary = entries[i]
		lines.append("  %s %.1fMB  %dx%d  %s" % [sign, float(entry.bytes) / 1048576.0, int(entry.width), int(entry.height), str(entry.path)])


static func _walk_node(node: Node, seen_resources: Dictionary, textures: Dictionary) -> void:
	_walk_object_properties(node, seen_resources, textures)
	for child in node.get_children():
		_walk_node(child, seen_resources, textures)


static func _walk_object_properties(object: Object, seen_resources: Dictionary, textures: Dictionary) -> void:
	for property in object.get_property_list():
		if not (int(property.get("usage", 0)) & PROPERTY_USAGE_STORAGE):
			continue
		_walk_value(object.get(str(property.get("name", ""))), seen_resources, textures)


## PackedScene e nó podem manter arte indiretamente numa constante de script
## (`const FX := preload(...)`). Antes esta auditoria parava no Script e a
## coluna "cena" subestimava justamente os recursos residentes fora da árvore.
## Percorremos somente o mapa de constantes do script já anexado a um nó ou
## recurso vivo; não tentamos varrer todos os scripts do projeto.
static func _walk_value(value, seen_resources: Dictionary, textures: Dictionary) -> void:
	if value is Texture2D:
		_add_texture(value as Texture2D, textures)
	elif value is Resource:
		_walk_resource(value as Resource, seen_resources, textures)
	elif value is Dictionary:
		for item in (value as Dictionary).values():
			_walk_value(item, seen_resources, textures)
	elif value is Array:
		for item in value:
			_walk_value(item, seen_resources, textures)


static func _walk_resource(resource: Resource, seen_resources: Dictionary, textures: Dictionary) -> void:
	if resource == null:
		return
	var instance_id := resource.get_instance_id()
	if seen_resources.has(instance_id):
		return
	seen_resources[instance_id] = true
	if resource is Texture2D:
		_add_texture(resource as Texture2D, textures)
		return
	if resource is TileSet:
		var tile_set := resource as TileSet
		for i in tile_set.get_source_count():
			var source := tile_set.get_source(tile_set.get_source_id(i))
			if source is TileSetAtlasSource:
				_add_texture((source as TileSetAtlasSource).texture, textures)
		return
	if resource is SpriteFrames:
		var frames := resource as SpriteFrames
		for animation in frames.get_animation_names():
			for frame in frames.get_frame_count(animation):
				_add_texture(frames.get_frame_texture(animation, frame), textures)
		return
	if resource is Script:
		for constant in (resource as Script).get_script_constant_map().values():
			_walk_value(constant, seen_resources, textures)
		return
	_walk_object_properties(resource, seen_resources, textures)


static func _add_texture(texture: Texture2D, textures: Dictionary) -> void:
	if texture == null:
		return
	if texture is AtlasTexture:
		_add_texture((texture as AtlasTexture).atlas, textures)
		return
	var path := texture.resource_path
	if path.is_empty():
		path = "%s#%d" % [texture.get_class(), texture.get_instance_id()]
	var width := texture.get_width()
	var height := texture.get_height()
	if width <= 0 or height <= 0:
		return
	var bytes := width * height * 4
	var entry: Dictionary = textures.get(path, {"path": path, "width": width, "height": height, "bytes": bytes, "uses": 0})
	entry.uses = int(entry.uses) + 1
	textures[path] = entry
