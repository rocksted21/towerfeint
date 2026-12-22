extends RefCounted
class_name TowerLevelArt
## tower_level_art.gd — carrega/descarrega sob demanda o nó de NÍVEL de uma torre "split"
## (Torre_X.tscn com Nivel1 embutido + Torre_X_Nivel2.tscn + Torre_X_Nivel3.tscn como
## arquivos à parte), pra não subir atlas/TileSet/SpriteFrames de um nível que a torre
## ainda não alcançou. Só entra em ação pra torres que TÊM esse split (checado por
## ResourceLoader.exists da subcena de nível 2) — torres antigas (forge neutro,
## Natureza/ReinoHumano, Torre1/Torre2, e as 3 torres reais que só têm Nivel1) continuam
## com todos os níveis pré-instanciados e só alternando .visible, como sempre — ver
## _sync_tower_node em tower_nodes.gd, que cai nesse caminho quando is_split() é false.
## ver docs/notas/towers__tower_level_art.md#cabecalho

const LazyArt := preload("res://scripts/data/lazy_art.gd")
const TowerSkinCatalog := preload("res://scripts/data/tower_skin_catalog.gd")

static var _split_cache: Dictionary = {}

## Troca o primeiro nível padrão pela cena fechada da skin. A raiz da torre
## continua sendo a cena de gameplay original; só a arte/projétil mudam. Uma
## skin com `base_scene` já nasce com essa arte e só troca os níveis seguintes.
static func apply_skin(tower_node: Node2D, hero_id: String, slot: String, skin_id: String) -> bool:
	var base_scene := TowerSkinCatalog.base_scene_path(hero_id, slot, skin_id)
	if base_scene != "":
		# Skin baseada na cena principal: ela já nasce com a arte correta. Ainda
		# assim marcamos o estado para que os níveis 2/3 usem os arquivos split
		# indicados pelo catálogo.
		if not ResourceLoader.exists(base_scene):
			return false
		tower_node.set_meta("tower_skin_active", true)
		tower_node.set_meta("tower_skin_hero", hero_id)
		tower_node.set_meta("tower_skin_slot", slot)
		tower_node.set_meta("tower_skin_id", skin_id)
		tower_node.set_meta("loaded_level", 1)
		_apply_projectile_paths(tower_node, hero_id, slot, skin_id)
		return true
	var level_path := TowerSkinCatalog.level_scene_path(hero_id, slot, skin_id, 1)
	if level_path == "" or not ResourceLoader.exists(level_path):
		return false
	var torre1 := tower_node.get_node_or_null("torre1") as Node2D
	if torre1 == null:
		return false
	var packed := LazyArt.scene(level_path)
	if packed == null:
		return false
	var replacement := packed.instantiate() as Node2D
	if replacement == null:
		return false
	replacement.name = "Nivel1"
	_align_level_scene_to_torre1(replacement, torre1)
	var current := torre1.get_node_or_null("Nivel1")
	if current != null:
		torre1.remove_child(current)
		current.queue_free()
	torre1.add_child(replacement)
	tower_node.set_meta("tower_skin_active", true)
	tower_node.set_meta("tower_skin_hero", hero_id)
	tower_node.set_meta("tower_skin_slot", slot)
	tower_node.set_meta("tower_skin_id", skin_id)
	tower_node.set_meta("loaded_level", 1)
	_apply_projectile_paths(tower_node, hero_id, slot, skin_id)
	return true

static func _apply_projectile_paths(tower_node: Node2D, hero_id: String, slot: String, skin_id: String) -> void:
	for level in range(1, 4):
		var path := TowerSkinCatalog.projectile_scene_path(hero_id, slot, skin_id, level)
		if path == "" or not ResourceLoader.exists(path):
			continue
		var property := "level_%d_projectile_scene_path" % level
		tower_node.set(property, path)

static func ensure_skin_level(tower_node: Node2D, level: int, outline_color: Color) -> Node2D:
	var loaded := int(tower_node.get_meta("loaded_level", 1))
	var torre1 := tower_node.get_node_or_null("torre1") as Node2D
	if torre1 == null:
		return null
	var current := torre1.get_node_or_null("Nivel%d" % loaded) as Node2D
	if level == loaded:
		return current
	var hero_id := str(tower_node.get_meta("tower_skin_hero", ""))
	var slot := str(tower_node.get_meta("tower_skin_slot", ""))
	var skin_id := str(tower_node.get_meta("tower_skin_id", ""))
	var path := TowerSkinCatalog.level_scene_path(hero_id, slot, skin_id, level)
	if path == "" or not ResourceLoader.exists(path):
		return current
	var packed := LazyArt.scene(path)
	if packed == null:
		return current
	var replacement := packed.instantiate() as Node2D
	if replacement == null:
		return current
	replacement.name = "Nivel%d" % level
	_align_level_scene_to_torre1(replacement, torre1)
	replacement.visible = true
	torre1.add_child(replacement)
	TowerOutline.apply(replacement, outline_color)
	if current != null and is_instance_valid(current):
		current.queue_free()
	tower_node.set_meta("loaded_level", level)
	return replacement

## As cenas de arte de cada nível são editadas no próprio editor, em relação à
## origem da torre. Em runtime elas entram sob `torre1`, que pode ter um offset
## próprio na cena-base. Compensa o offset do pai sem descartar a posição
## autorada da cena de nível: pai + (posição da cena - posição do pai) = posição
## que foi ajustada no editor. Sobrescrever a posição aqui deslocava níveis que
## têm um offset salvo na própria cena (como a Orc Alcance, 8 px à esquerda e
## 24 px acima no nível 2).
static func _align_level_scene_to_torre1(level_scene: Node2D, torre1: Node2D) -> void:
	level_scene.position -= torre1.position

static func _level_scene_path(base_path: String, level: int) -> String:
	return base_path.trim_suffix(".tscn") + "_Nivel%d.tscn" % level

## Uma torre é "split" quando existe a subcena do nível 2 ao lado da cena base. Resultado
## cacheado por caminho — isto é chamado a cada _sync_tower_node, inclusive no cliente do
## online (que resincroniza a cada retrato, não só quando o nível muda de verdade).
static func is_split(base_path: String) -> bool:
	if base_path.is_empty():
		return false
	if not _split_cache.has(base_path):
		_split_cache[base_path] = ResourceLoader.exists(_level_scene_path(base_path, 2))
	return _split_cache[base_path]

## Garante que `tower_node` tem o nó do NÍVEL pedido carregado sob "torre1", liberando o nó
## do nível anterior com queue_free(). Idempotente: repetir com o mesmo `level` não faz
## nada. Assume nível só SOBE, nunca desce — não existe downgrade de torre no jogo.
static func ensure_level(tower_node: Node2D, level: int, outline_color: Color) -> Node2D:
	if tower_node == null or not is_instance_valid(tower_node):
		return null
	var torre1 := tower_node.get_node_or_null("torre1") as Node2D
	if torre1 == null:
		return null
	var loaded: int = int(tower_node.get_meta("loaded_level", 1))
	var current := torre1.get_node_or_null("Nivel%d" % loaded) as Node2D
	if level == loaded:
		return current
	var level_path := _level_scene_path(str(tower_node.scene_file_path), level)
	if not ResourceLoader.exists(level_path):
		# Nível sem cena própria (upgrade sem sprite novo nesse degrau): mantém
		# o que já está carregado, mesma regra de fallback de sempre.
		return current
	MemProbe.mark("torre upgrade iniciou: %s / nivel %d" % [tower_node.name, level])
	var packed := LazyArt.scene(level_path)
	if packed == null:
		return current
	var new_node := packed.instantiate() as Node2D
	if new_node == null:
		return current
	new_node.name = "Nivel%d" % level
	_align_level_scene_to_torre1(new_node, torre1)
	new_node.visible = true
	torre1.add_child(new_node)
	TowerOutline.apply(new_node, outline_color)
	if current != null and is_instance_valid(current):
		current.queue_free()
	tower_node.set_meta("loaded_level", level)
	MemProbe.mark("torre evoluiu: %s / nivel %d" % [tower_node.name, level])
	return new_node
