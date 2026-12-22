extends RefCounted
## march_band_troop_hint.gd — A DICA ANTIGA de volta (2026-10-01, pedido dele
## pra comparar com o halo branco): uma TROPINHA correndo pela metade da
## estrada que a torre alimenta + a SETINHA na frente dela, na cor do time.
## Liga/desliga em MarchBandTuning.troop_arrow_enabled (Inspector).
## A camada (MarchBandHintLayer) chama `place_troop` todo quadro e `draw` na
## cadência do HUD; o chão aceso da lane é o march_band_lane_glow.gd.
##
## A tropinha é a CENA da tropa do herói (MarchBandGhost), não folha de sprite:
## folha só existe pra meia dúzia de aliases e o resto caía no ESQUELETO
## (2026-10-01, de novo — ver docs/notas/troops__march_band.md#aviso).
const TUNING: MarchBandTuning = preload("res://tuning/march_band_tuning.tres")
const VISUAL_TUNING = preload("res://tuning/troop_visual_tuning.tres")


## A casa da dica agora: a do anel do tabuleiro aberto, senão a mirada com uma
## torre na mão. (-1,-1) = nada.
static func hint_cell(game: Node2D) -> Vector2i:
	if game.board_ring != null:
		var ring_cell: Vector2i = game.board_ring.build_confirmation_cell()
		if ring_cell.x >= 0:
			return ring_cell
	if (game.selected_action == "tower" or game.selected_action == "feint_tower") and not game.pending_tower_slot.is_empty():
		var aimed: Vector2i = game._pointer_cell()
		if game._valid_cell(aimed) and game.tower_system._is_tower_cell(aimed) and not game.towers.has(game._resolve_cell(aimed)):
			return aimed
	return Vector2i(-1, -1)


## A casa da dica, já passada pelos interruptores gerais — é o que a lane
## acesa lê, mesmo com a tropinha desligada. (-1,-1) = nada.
static func active_cell(game: Node2D) -> Vector2i:
	if not TUNING.hint_enabled or game.game_over or not game.wide_central_lane:
		return Vector2i(-1, -1)
	return hint_cell(game)


## Tem tropinha pra mostrar agora? (a camada só redesenha enquanto sim)
static func is_active(game: Node2D) -> bool:
	return TUNING.troop_arrow_enabled and active_cell(game).x >= 0


## Onde a tropinha está AGORA no loop dela. Relógio de PAREDE: um congelamento
## (time_scale 0) não pode parar a dica.
static func _pose(game: Node2D, cell: Vector2i) -> Dictionary:
	var team: String = game._local_build_team()
	var dir: float = -1.0 if team == "red" else 1.0
	var row: float = MarchBand.row_for_band(game, MarchBand.band_for_cell(game, cell))
	var clock: float = float(Time.get_ticks_msec()) / 1000.0
	var t: float = fposmod(clock, TUNING.troop_hint_loop_seconds) / TUNING.troop_hint_loop_seconds
	var start_x: float = game._cell_to_pos(cell).x + dir * float(game.CELL) * TUNING.troop_hint_start_cells
	var x: float = start_x + dir * float(game.CELL) * TUNING.troop_hint_run_cells * t
	# Some/aparece nas pontas do loop pra não "teleportar" seco.
	var fade: float = clampf(minf(t, 1.0 - t) * 6.0, 0.0, 1.0)
	var roster: Dictionary = game.HERO_TROOP_ROSTER.get(team, {})
	var slot: String = game.pending_tower_slot if roster.has(game.pending_tower_slot) else "melee_base"
	return {
		"team": team,
		"dir": dir,
		"slot": slot,
		"type": str(roster.get(slot, "orc_grunt")),
		"pos": Vector2(x, game.ORIGIN.y + row * float(game.CELL)),
		"fade": fade,
	}


## Todo quadro, enquanto a dica está de pé: põe o corpo da tropa no lugar. Se
## parar de chamar, o MarchBandGhost some sozinho no quadro seguinte.
static func place_troop(game: Node2D, cell: Vector2i) -> void:
	var pose := _pose(game, cell)
	var troop_type: String = pose["type"]
	var flip: bool = game.troop_system._should_flip_side_sprite(troop_type, str(pose["team"]))
	var base_scale: float = VISUAL_TUNING.especial_scale if str(pose["slot"]) == "especial" else VISUAL_TUNING.level_1_base_scale
	if VISUAL_TUNING.tipos_escala_propria.has(troop_type):
		base_scale = 1.0
	MarchBandGhost.show_at(game, troop_type, pose["pos"], flip, TUNING.troop_hint_alpha * float(pose["fade"]), base_scale * TUNING.troop_hint_scale)


## A setinha (o corpo é nó, não desenho — ver place_troop).
static func draw(game: Node2D, canvas: CanvasItem) -> void:
	if not TUNING.troop_hint_arrow or not is_active(game):
		return
	var pose := _pose(game, hint_cell(game))
	var dir: float = pose["dir"]
	var tint: Color = game.RED if str(pose["team"]) == "red" else game.BLUE
	var color := Color(tint.r, tint.g, tint.b, 0.9 * float(pose["fade"]))
	_draw_arrow(canvas, Vector2(pose["pos"]) + Vector2(dir * 18.0, -6.0), dir, color)


## Setinha cheia apontando pra onde a tropa anda. `tip` é a ponta.
static func _draw_arrow(canvas: CanvasItem, tip: Vector2, dir: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		tip + Vector2(-7.0 * dir, -5.0),
		tip + Vector2(5.0 * dir, 0.0),
		tip + Vector2(-7.0 * dir, 5.0),
	]), color)
