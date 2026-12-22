extends RefCounted
class_name TerrainAdornoSair
## terrain_adorno_sair.gd — a TORRE ESMAGA O ADORNO (2026-09-08, pedido do
## usuário).
## ver docs/notas/rendering__terrain_adorno_sair.md#cabecalho

const TUNING: TerrainArenaTuning = preload("res://tuning/terrain_arena_tuning.tres")

var game: Node2D

## Peças ainda de pé. Cada uma: layer — a TileMapLayer de origem (a "Adornos_sair"…
## ver docs/notas/rendering__terrain_adorno_sair.md#pieces
var _pieces: Array = []


func _init(match_node: Node2D) -> void:
	game = match_node
	_scan()


## Varre as camadas de adorno que TerrainArena montou e quebra cada uma em
## peças. Roda uma vez, no nascimento.
func _scan() -> void:
	_pieces.clear()
	var arena: TerrainArena = game.terrain_arena
	if arena == null:
		return
	for team in ["blue", "red"]:
		for layer in arena.adorno_sair_layers.get(team, []):
			if is_instance_valid(layer):
				_scan_layer(layer as TileMapLayer)


func _scan_layer(layer: TileMapLayer) -> void:
	var pending := {}
	for cell in layer.get_used_cells():
		pending[cell] = true
	while not pending.is_empty():
		var seed_cell: Vector2i = pending.keys()[0]
		var piece: Array[Vector2i] = []
		var queue: Array[Vector2i] = [seed_cell]
		pending.erase(seed_cell)
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			piece.append(c)
			for n in _neighbours(c):
				if pending.has(n):
					pending.erase(n)
					queue.append(n)
		_pieces.append({
			"layer": layer,
			"cells": piece,
			"rect": _piece_rect(layer, piece),
		})


func _neighbours(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = [
		Vector2i(c.x + 1, c.y), Vector2i(c.x - 1, c.y),
		Vector2i(c.x, c.y + 1), Vector2i(c.x, c.y - 1),
	]
	if TUNING.agrupa_na_diagonal:
		out.append_array([
			Vector2i(c.x + 1, c.y + 1), Vector2i(c.x - 1, c.y - 1),
			Vector2i(c.x + 1, c.y - 1), Vector2i(c.x - 1, c.y + 1),
		])
	return out


## Contorno da peça no espaço do TABULEIRO.
## ver docs/notas/rendering__terrain_adorno_sair.md#piece-rect
func _piece_rect(layer: TileMapLayer, cells: Array[Vector2i]) -> Rect2:
	var to_board := game.get_global_transform().affine_inverse() * layer.get_global_transform()
	var half := Vector2(layer.tile_set.tile_size) * 0.5
	var rect := Rect2()
	var first := true
	for c in cells:
		var center: Vector2 = layer.map_to_local(c)
		for corner in [center - half, center + half, Vector2(center.x - half.x, center.y + half.y), Vector2(center.x + half.x, center.y - half.y)]:
			var p: Vector2 = to_board * corner
			if first:
				rect = Rect2(p, Vector2.ZERO)
				first = false
			else:
				rect = rect.expand(p)
	return rect


## Torre nova em `anchor`: tira do mapa toda peça de adorno que ela pisa —
## pra sempre, sem volta.
func clear_under(anchor: Vector2i, slot: String) -> void:
	# A obra que virou torre não precisa mais guardar as peças pra devolver.
	_reserved.erase(anchor)
	for piece in _take_under(anchor, slot):
		_sink(piece)


## ─── OBRA EM CURSO (ver scripts/rendering/adorno_build_clear.gd) ───

## Peças escondidas por uma OBRA que ainda não virou torre, por chave (a
## célula-âncora). Guardam os tiles pra poder VOLTAR: o MENTIR é uma mentira
## de construção, e no fim dela o adorno tem que estar de volta no lugar.
var _reserved: Dictionary = {}

## Mesmo efeito de clear_under, mas reversível: guarda as peças em `key`.
func hide_under(anchor: Vector2i, slot: String, key: Variant) -> void:
	var taken := _take_under(anchor, slot)
	if taken.is_empty():
		return
	var kept: Array = _reserved.get(key, [])
	for piece in taken:
		piece["tiles"] = _read_tiles(piece)
		_sink(piece)
		kept.append(piece)
	_reserved[key] = kept


## A obra virou torre de verdade: o que saiu não volta mais.
func commit(key: Variant) -> void:
	_reserved.erase(key)


## A obra acabou sem torre (blefe revelado, ritual interrompido, ordem
## cancelada): as peças voltam pro mapa subindo de volta.
func restore(key: Variant) -> void:
	for piece in _reserved.get(key, []):
		_rise(piece)
	_reserved.erase(key)


## Tira do estoque de pé toda peça que o footprint da torre pisa e devolve.
func _take_under(anchor: Vector2i, slot: String) -> Array:
	var taken: Array = []
	if _pieces.is_empty():
		return taken
	var footprint := _footprint_rect(anchor, slot)
	if footprint.size == Vector2.ZERO:
		return taken
	var survivors := []
	for piece in _pieces:
		if is_instance_valid(piece["layer"]) and footprint.intersects(piece["rect"]):
			taken.append(piece)
		else:
			survivors.append(piece)
	_pieces = survivors
	return taken


## Foto dos tiles da peça ANTES de apagar — é o que _rise repinta na volta.
func _read_tiles(piece: Dictionary) -> Array:
	var layer: TileMapLayer = piece["layer"]
	var out: Array = []
	if not is_instance_valid(layer):
		return out
	for c in piece["cells"]:
		out.append({
			"cell": c,
			"source": layer.get_cell_source_id(c),
			"atlas": layer.get_cell_atlas_coords(c),
			"alt": layer.get_cell_alternative_tile(c),
		})
	return out


## Retângulo do tabuleiro que a torre ocupa.
## ver docs/notas/rendering__terrain_adorno_sair.md#footprint-rect
func _footprint_rect(anchor: Vector2i, slot: String) -> Rect2:
	var cells: Array[Vector2i] = game.tower_system._tower_footprint_cells(anchor, slot)
	if cells.is_empty():
		return Rect2()
	var half := Vector2(game.CELL, game.CELL) * 0.5
	var rect := Rect2(game._cell_to_pos(cells[0]) - half, Vector2(game.CELL, game.CELL))
	for i in range(1, cells.size()):
		var c: Vector2 = game._cell_to_pos(cells[i])
		rect = rect.expand(c - half).expand(c + half)
	return rect.grow(TUNING.sair_folga_pixels)


## Cópia descartável da peça, na mesma casa/tom/material da camada de origem —
## é ela que esmaece (ou aparece) no lugar, já que TileMapLayer não tem alpha
## por tile.
func _ghost_of(layer: TileMapLayer) -> TileMapLayer:
	var ghost := TileMapLayer.new()
	ghost.tile_set = layer.tile_set
	ghost.position = layer.position
	ghost.scale = layer.scale
	ghost.rotation = layer.rotation
	ghost.z_index = layer.z_index
	ghost.modulate = layer.modulate
	# O fantasma herda o dessaturador (AdornoTint): sem isso a tumba
	# PISCARIA em cor cheia no quadro em que a torre a esmaga.
	ghost.material = layer.material
	ghost.self_modulate = layer.self_modulate
	ghost.texture_filter = layer.texture_filter
	return ghost


## Tira a peça da camada do usuário e devolve uma cópia descartável que
## esmaece/afunda no lugar. Ver o cabeçalho pro porquê da mudança de casa.
func _sink(piece: Dictionary) -> void:
	var layer: TileMapLayer = piece["layer"]
	if not is_instance_valid(layer):
		return
	var cells: Array = piece["cells"]
	var ghost: TileMapLayer = null
	if TUNING.sair_fade_seconds > 0.0:
		ghost = _ghost_of(layer)
	for c in cells:
		if ghost:
			ghost.set_cell(c, layer.get_cell_source_id(c), layer.get_cell_atlas_coords(c), layer.get_cell_alternative_tile(c))
		layer.erase_cell(c)
	if ghost == null:
		return
	var parent: Node = layer.get_parent()
	if parent == null:
		ghost.free()
		return
	parent.add_child(ghost)
	# Roda em tempo de PROCESSO e não de física, e ignora time_scale: a torre
	# pode nascer dentro de uma pausa dramática (freeze/reveal), e um adorno
	# congelado no meio do esmaecer ficaria parado meio transparente na tela.
	var tween := ghost.create_tween().set_parallel(true)
	tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(ghost, "modulate:a", 0.0, TUNING.sair_fade_seconds)
	if TUNING.sair_afunda_pixels > 0.0:
		tween.tween_property(ghost, "position:y", ghost.position.y + TUNING.sair_afunda_pixels, TUNING.sair_fade_seconds)
	tween.chain().tween_callback(ghost.queue_free)


## O contrário de _sink: a peça sobe de volta e é repintada na camada de
## origem no fim da subida (a foto dos tiles é a de _read_tiles).
func _rise(piece: Dictionary) -> void:
	var layer: TileMapLayer = piece["layer"]
	var tiles: Array = piece.get("tiles", [])
	if not is_instance_valid(layer) or tiles.is_empty():
		return
	var paint := func() -> void:
		if not is_instance_valid(layer):
			return
		for t in tiles:
			layer.set_cell(t["cell"], t["source"], t["atlas"], t["alt"])
	# Peça de pé de novo: uma torre futura pode esmagá-la outra vez.
	_pieces.append(piece)
	var parent: Node = layer.get_parent()
	if TUNING.volta_fade_seconds <= 0.0 or parent == null:
		paint.call()
		return
	var ghost := _ghost_of(layer)
	for t in tiles:
		ghost.set_cell(t["cell"], t["source"], t["atlas"], t["alt"])
	var target_alpha: float = ghost.modulate.a
	var base_y: float = ghost.position.y
	ghost.modulate.a = 0.0
	ghost.position.y = base_y + TUNING.sair_afunda_pixels
	parent.add_child(ghost)
	var tween := ghost.create_tween().set_parallel(true)
	tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(ghost, "modulate:a", target_alpha, TUNING.volta_fade_seconds)
	tween.tween_property(ghost, "position:y", base_y, TUNING.volta_fade_seconds)
	# Só repinta a camada de verdade quando o fantasma já está cheio: pintar
	# antes faria a peça aparecer DUAS vezes, uma por cima da outra. Um
	# callback só pros dois passos — `tween_callback` devolve um CallbackTweener,
	# que NÃO tem `chain()` (era o crash de 2026-09-09 no online).
	tween.chain().tween_callback(func() -> void:
		paint.call()
		ghost.queue_free()
	)
