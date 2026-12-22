extends RefCounted
## store_item_art.gd — a ARTE dos cartões da LOJA: a cena de pacote/oferta
## (núcleo atrás à esquerda, torre atrás à direita, herói na skin na frente — as
## cenas das skins só são LIDAS, nunca rodam) e o monte de cristais dos pacotes.
## Tudo centrado na caixa, que pode crescer com o cartão.
## ver docs/notas/ui__store__store_item_art.md#cabecalho

const HeroSkins := preload("res://scripts/data/hero_skin_catalog.gd")
const CoreSkins := preload("res://scripts/data/core_skin_catalog.gd")
const TowerSkins := preload("res://scripts/data/tower_skin_catalog.gd")
const HeroAvatarArt := preload("res://scripts/data/hero_avatar_art.gd")
const StoreItems := preload("res://scripts/shop/store_items.gd")
const TowerScenesScript := preload("res://scripts/data/tower_scenes.gd")
## Núcleo PADRÃO de cada herói (a skin "padrao" não tem cena própria).
const CORE_TUNING = preload("res://tuning/core_gate_tuning.tres")

## SpriteFrames já tirados de uma cena (caminho -> [frames, animação]).
static var _frames_cache := {}

## O PACOTE em cena (2026-09-25, pedido dele): núcleo atrás à esquerda, torre
## atrás à direita e o herói na skin na frente — tudo na escala do herói.
## ver docs/notas/ui__store__store_item_art.md#pacote
static func bundle_scene(hero_id: String, skin_id: String, core_id: String, tower: Dictionary, box: Vector2) -> Control:
	var root := _holder(box)
	# Herói mais estreito que a caixa: sobra lado pra torre e núcleo aparecerem.
	var side := minf(box.y, box.x * 0.6)
	var art := HeroSkins.art(hero_id, skin_id)
	if art.is_empty():
		art = HeroAvatarArt.base_art(hero_id)
	var zoom := side / float(art.get("frame_size", 64))
	# Pé do herói: o frame é desenhado centrado e o pé fica perto da base dele.
	var feet := side * 0.35
	var pivot := _pivot()
	root.add_child(pivot)
	if core_id != "":
		_add_scene_sprite(pivot, core_scene(hero_id, core_id), Vector2(-side * 0.52, feet), zoom)
	if not tower.is_empty():
		_add_scene_sprite(pivot, tower_scene(hero_id, str(tower.get("slot", "")), str(tower.get("id", ""))),
			Vector2(side * 0.52, feet), zoom)
	var preview := HeroSelectCard.build_preview(hero_id)
	preview.art_override = art
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center(preview, Vector2(side, side))
	root.add_child(preview)
	preview.play("idle", true)
	return root

## A OFERTA DO DIA em cena (2026-09-25, pedido dele): igual ao pacote — o item
## do dia no lugar dele e o resto é o que o jogador tem EQUIPADO naquele herói.
static func deal_scene(item: Dictionary, box: Vector2) -> Control:
	var hero := str(item.get("hero", ""))
	var kind := str(item.get("kind", ""))
	var id := str(item.get("id", ""))
	var skin: String = id if kind == StoreItems.HERO else Progression.selected_cosmetic(StoreItems.HERO, hero)
	var core: String = id if kind == StoreItems.CORE else Progression.selected_cosmetic(StoreItems.CORE, hero)
	var tower: Dictionary = item if kind == StoreItems.TOWER \
		else {"slot": "melee_base", "id": Progression.selected_tower_skin(hero, "melee_base")}
	return bundle_scene(hero, skin, core, tower, box)

## Cena do núcleo da skin; a PADRÃO sai do CoreGateTuning (a do herói na partida).
static func core_scene(hero_id: String, core_id: String) -> String:
	var path := CoreSkins.scene_path(hero_id, core_id)
	if path != "":
		return path
	var packed = CORE_TUNING.scene_for(hero_id, "blue")
	return packed.resource_path if packed is PackedScene else ""

## Cena da torre no nível 1 (skin de pasta própria, a que reaproveita a cena
## base, ou — na PADRÃO — a torre de partida do herói).
static func tower_scene(hero_id: String, slot: String, skin_id: String) -> String:
	var path := TowerSkins.level_scene_path(hero_id, slot, skin_id, 1)
	if path == "":
		path = TowerSkins.base_scene_path(hero_id, slot, skin_id)
	if path == "":
		var paths: Dictionary = TowerScenesScript.TOWER_SCENE_PATHS.get(hero_id, {})
		path = str(paths.get(slot, ""))
	return path

## Sprite de uma cena com a BASE da arte em `foot`, na escala `zoom`.
static func _add_scene_sprite(parent: Node, path: String, foot: Vector2, zoom: float) -> void:
	var found := _frames_of(path)
	if found.is_empty():
		return
	var frames: SpriteFrames = found[0]
	var anim := str(found[1])
	var tex := frames.get_frame_texture(anim, 0)
	var height := tex.get_size().y if tex != null else 48.0
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.animation = anim
	sprite.centered = true
	sprite.scale = Vector2.ONE * zoom
	sprite.position = foot - Vector2(0.0, height * zoom * 0.5)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(sprite)
	sprite.play(anim)

## O primeiro AnimatedSprite2D da cena (SpriteFrames + "idle"). A cena é
## instanciada só pra ler e liberada na hora — nunca entra na árvore.
static func _frames_of(path: String) -> Array:
	if _frames_cache.has(path):
		return _frames_cache[path]
	var out := []
	if path != "" and ResourceLoader.exists(path):
		var packed := load(path) as PackedScene
		var node: Node = null
		if packed != null:
			node = packed.instantiate()
		if node != null:
			var sprite := _first_sprite(node)
			if sprite != null and sprite.sprite_frames != null:
				var anim := ""
				if sprite.sprite_frames.has_animation("idle"):
					anim = "idle"
				elif sprite.sprite_frames.has_animation(sprite.animation):
					anim = String(sprite.animation)
				else:
					var names := sprite.sprite_frames.get_animation_names()
					if names.size() > 0:
						anim = names[0]
				if anim != "":
					out = [sprite.sprite_frames, anim]
			node.free()
	_frames_cache[path] = out
	return out

static func _first_sprite(node: Node) -> AnimatedSprite2D:
	if node is AnimatedSprite2D:
		return node as AnimatedSprite2D
	for child in node.get_children():
		var found := _first_sprite(child)
		if found != null:
			return found
	return null

## Monte de cristais do pacote `index` (0 = o menor): 1, 2, 3, 5 pedras.
static func crystal_pile(index: int, box: Vector2) -> Control:
	var root := _holder(box)
	var layouts := [
		[[0.0, 0.0, 0.62]],
		[[-0.14, 0.06, 0.46], [0.14, -0.04, 0.5]],
		[[-0.2, 0.1, 0.38], [0.2, 0.1, 0.38], [0.0, -0.08, 0.48]],
		[[-0.3, 0.16, 0.3], [0.3, 0.16, 0.3], [-0.14, 0.0, 0.36], [0.14, 0.0, 0.36], [0.0, -0.14, 0.44]],
	]
	var chosen: Array = layouts[clampi(index, 0, layouts.size() - 1)]
	var side := minf(box.x, box.y)
	var pivot := _pivot()
	root.add_child(pivot)
	for spec in chosen:
		var gem_size := side * float(spec[2])
		var gem := CrystalIcon.build(gem_size, false)
		gem.position = Vector2(box.x * float(spec[0]), box.y * float(spec[1])) - Vector2(gem_size, gem_size) * 0.5
		gem.size = Vector2(gem_size, gem_size)
		pivot.add_child(gem)
	return root

static func _holder(box: Vector2) -> Control:
	var root := Control.new()
	root.custom_minimum_size = box
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return root

## Um ponto sem tamanho preso no MEIO da caixa: filho posicionado em volta dele
## continua centrado quando a caixa cresce com o cartão.
static func _pivot() -> Control:
	var pivot := Control.new()
	pivot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pivot.set_anchors_preset(Control.PRESET_CENTER)
	pivot.offset_left = 0.0
	pivot.offset_top = 0.0
	pivot.offset_right = 0.0
	pivot.offset_bottom = 0.0
	return pivot

## Prende `node` no meio do pai com o tamanho `node_size`, seguindo o pai quando ele cresce.
static func _center(node: Control, node_size: Vector2) -> void:
	node.set_anchors_preset(Control.PRESET_CENTER)
	node.offset_left = -node_size.x * 0.5
	node.offset_top = -node_size.y * 0.5
	node.offset_right = node_size.x * 0.5
	node.offset_bottom = node_size.y * 0.5
