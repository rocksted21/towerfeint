extends RefCounted
class_name RenderField
## render_field.gd — camada do TABULEIRO (quebra de match_renderer.gd,
## 2026-09-09). Tudo que se pinta no chão antes de qualquer peça: o tapete de
## alcance da torre, a dica de lane da construção, a mira da ação escolhida, o
## quadrado sob o mouse, a prévia da torre presa ao cursor, as rotas ativas, o
## portão do rodapé e o clarão do evento.
## ver docs/notas/rendering__render_field.md#cabecalho
var game: Node2D
var core: MatchRenderer

func _init(match_node: Node2D, renderer: MatchRenderer) -> void:
	game = match_node
	core = renderer

## Feixe de luz caindo na célula da relíquia quando ela acende.
## ver docs/notas/rendering__render_field.md#event-flash-top-y
## O caminho do ATAQUE virou setas + cantos (assault_trail.gd); ligado, o tracejado sai.
const ASSAULT_TUNING = preload("res://tuning/tower_assault_tuning.tres")
const EVENT_FLASH_TOP_Y := -160.0
const EVENT_FLASH_WIDTH := 14.0
const EVENT_FLASH_FADE_SECONDS := 0.35

## 2026-09-07 (3ª passada): o feixe deixou de ser um flash de 0,35s preso ao…
## ver docs/notas/rendering__render_field.md#draw-event-flash
func _draw_event_flash() -> void:
	if game.event_stage == null or not game.event_stage.active():
		return
	var pos: Vector2 = game._cell_to_pos(game.event_stage.cell)
	# Respira junto com o holofote (mesma leitura, uma coisa só) e nunca some
	# de vez: piso em 0.45 pra a coluna continuar apontando a célula enquanto o
	# jogador lê a janela.
	var intensity: float = lerpf(0.45, 1.0, game.event_stage.veil_mix())
	var half := EVENT_FLASH_WIDTH * 0.5
	# Cone: estreito lá em cima (fora da tela), alargando até a célula — leitura
	# de "feixe caindo do céu", não uma coluna reta e artificial.
	var points := PackedVector2Array([
		Vector2(pos.x - half, EVENT_FLASH_TOP_Y),
		Vector2(pos.x + half, EVENT_FLASH_TOP_Y),
		Vector2(pos.x + half * 1.6, pos.y),
		Vector2(pos.x - half * 1.6, pos.y),
	])
	var top_color := Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, 0.0)
	var bottom_color := Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, 0.55 * intensity)
	game.draw_polygon(points, PackedColorArray([top_color, top_color, bottom_color, bottom_color]))
	# Núcleo mais forte perto do chão — sem isso o cone lê como uma sombra
	# apagada em vez de um impacto de luz.
	game.draw_circle(pos, 20.0 * intensity, Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, 0.35 * intensity))

## Cor do tapete de ALCANCE da torre (ver _paint_range_cells).
## ver docs/notas/rendering__render_field.md#range-overlay-color
const RANGE_OVERLAY_COLOR := Color("ffb45c")

## Alcance da torre pintado nas células do chão.
## ver docs/notas/rendering__render_field.md#draw-tower-range-overlay
func _draw_tower_range_overlay() -> void:
	if game.game_over:
		return
	var placing_tower: bool = game.selected_action in ["tower", "feint_tower"] and not game.pending_tower_slot.is_empty()
	var touch_aiming: bool = game.touch_place_aim != null and game.touch_place_aim.aiming()
	if placing_tower and (touch_aiming or not game.match_ui._mouse_is_over_ui()):
		# No celular não existe hover: o alvo atual é a célula escolhida pela
		# mira de toque, inclusive a primeira célula automática após o botão da
		# dock. No desktop _pointer_cell continua lendo o mouse.
		var aimed_cell: Vector2i = game._pointer_cell()
		if game._valid_cell(aimed_cell):
			var hovered_tower: Vector2i = game._resolve_cell(aimed_cell)
			if game.towers.has(hovered_tower):
				_paint_built_tower_range(hovered_tower)
				return
			var build_team: String = game._local_build_team()
			var anchor: Vector2i = game.tower_system._resolve_tower_anchor(game.pending_tower_slot, aimed_cell, build_team)
			if anchor.x >= 0:
				# Nível 1: torre nova. O nível só alarga pros lados depois
				# (ver _paint_built_tower_range).
				_paint_range_cells(game.tower_system._tower_range_cells(anchor, game.pending_tower_slot, game._hero_id_for_team(build_team), 1))
				return
		# Mira inválida sobre uma torre pronta: cai no caminho de hover abaixo
		# para manter visível apenas o alcance laranja daquela torre.
	if game.towers.has(game.tower_menu_target):
		_paint_built_tower_range(game.tower_menu_target)
		return
	if game.match_ui._mouse_is_over_ui():
		return
	# _resolve_cell traduz qualquer célula do CORPO de uma torre grande pra
	# célula-âncora — sem isso, o mouse na metade direita da torre não acendia nada.
	var hovered_cell: Vector2i = game._resolve_cell(game._world_to_cell(game.get_global_mouse_position()))
	if game.towers.has(hovered_cell):
		_paint_built_tower_range(hovered_cell)

## Fileira onde um MARCADOR de lane (seta de dica, linha de rota, prévia) deve ser…
## ver docs/notas/rendering__render_field.md#lane-center-row
func _lane_center_row(lane: int) -> float:
	return float(lane) + game._lane_row_span(int(lane)) * 0.5

func _paint_range_cells(cells: Array[Vector2i], level_cells: Array[Vector2i] = [], gain_is_vertical := false) -> void:
	for cell in cells:
		var pos: Vector2 = game._cell_to_pos(cell)
		var rect := Rect2(pos - Vector2(14, 14), Vector2(28, 28))
		var gained := cell in level_cells
		var fill_alpha := 0.32 if gained else 0.15
		var line_alpha := 0.95 if gained else 0.5
		game.draw_rect(rect, Color(RANGE_OVERLAY_COLOR.r, RANGE_OVERLAY_COLOR.g, RANGE_OVERLAY_COLOR.b, fill_alpha), true)
		game.draw_rect(rect, Color(RANGE_OVERLAY_COLOR.r, RANGE_OVERLAY_COLOR.g, RANGE_OVERLAY_COLOR.b, line_alpha), false, 2.4 if gained else 1.6)
	_draw_level_side_arrows(level_cells, gain_is_vertical)

## Alcance de uma torre PRONTA: o que ela ganhou por nível (só esquerda/direita,
## ver TowerRangeShape.far_for) sai mais forte e com seta pra fora.
## ver docs/notas/towers__tower_range_shape.md#far-for
func _paint_built_tower_range(cell: Vector2i) -> void:
	var cells: Array[Vector2i] = game.tower_system._built_tower_range_cells(cell)
	var slot: String = game.tower_system._tower_slot(cell)
	var level_cells: Array[Vector2i] = []
	if game.tower_system._tower_level(cell) > 1 and cell != game.neutral_tower_cell:
		var base: Array[Vector2i] = game.tower_system._tower_range_cells(cell, slot, "", 1)
		for c in cells:
			if not c in base:
				level_cells.append(c)
	# A ELITE é a única que cresce PRA FRENTE (campo adentro), então a setinha
	# dela aponta pra cima/baixo, não pros lados. Ver TowerRangeShape.far_for.
	_paint_range_cells(cells, level_cells, slot == "melee_especial")

## Setinha (triângulo, nada de unicode) na fileira/coluna mais de fora do que o
## nível abriu, apontando pra fora: "o nível abriu pra cá". `vertical` é a
## elite, que abre campo adentro em vez de pros lados.
func _draw_level_side_arrows(level_cells: Array[Vector2i], vertical := false) -> void:
	if level_cells.is_empty():
		return
	var lo: int = level_cells[0].y if vertical else level_cells[0].x
	var hi := lo
	for c in level_cells:
		var v: int = c.y if vertical else c.x
		lo = mini(lo, v)
		hi = maxi(hi, v)
	var color := Color(RANGE_OVERLAY_COLOR.r, RANGE_OVERLAY_COLOR.g, RANGE_OVERLAY_COLOR.b, 0.95)
	for c in level_cells:
		var v: int = c.y if vertical else c.x
		if v != lo and v != hi:
			continue
		var dir := -1.0 if v == lo else 1.0
		var out := Vector2(0, 8.0 * dir) if vertical else Vector2(8.0 * dir, 0)
		var side := Vector2(6.0, 0) if vertical else Vector2(0, 6.0)
		var back := Vector2(0, -9.0 * dir) if vertical else Vector2(-9.0 * dir, 0)
		var tip: Vector2 = game._cell_to_pos(c) + out
		game.draw_colored_polygon(PackedVector2Array([
			tip,
			tip + back - side,
			tip + back + side,
		]), color)

## Cor do retículo aceso nas células-alvo válidas (ver _draw_targeting_overlay).
## Dourado: mesma cor de "atenção/interação" usada no custo em ouro do dock.
const TARGETING_VALID_COLOR := Color("ffd166")

## "Modo de mira" (targeting_layer.gd, z 9): quando uma ação de alvo único está armada…
## ver docs/notas/rendering__render_field.md#draw-targeting-overlay
func _draw_targeting_overlay(canvas: CanvasItem) -> void:
	if game.game_over:
		return
	# MENTIR genérico (2026-09-17): sem véu amarelo. O blefe de construir torre
	# usa o mesmo modo de mira da construção real.
	if game.selected_action == "feint":
		return
	var valid_cells: Array[Vector2i] = game._valid_action_target_cells()
	if valid_cells.is_empty():
		return
	# Véu escuro cobrindo a TELA INTEIRA (2026-09-18, pedido do usuário:
	# "aumenta essa tela escura pra tela inteira... tá feio isso sem tá na tela
	# inteira"). Antes ele parava nas bordas do campo ativo e sobrava um
	# retângulo claro em volta. Uma folga de meia célula cobre o arredondamento
	# da câmera nas três distâncias de zoom.
	var screen: Rect2 = visible_world_rect().grow(game.CELL)
	canvas.draw_rect(screen, Color(0.02, 0.01, 0.03, 0.6), true)
	# Retículo pulsante em cada alvo válido: preenchimento + contorno + anel.
	# RELÓGIO DE PAREDE (2026-09-09): o modo de mira acontece com o mundo parado
	# (preparação do Turno Zero, aula do MENTIR) — `animation_clock` congela lá
	# e os quadrados ficavam ESTÁTICOS (relato do usuário). E cada célula respira
	# um tico FORA DE FASE (phase por posição): "vivo", não um pisca-pisca só.
	var clock: float = float(Time.get_ticks_msec()) / 1000.0
	var is_building: bool = game.selected_action in ["tower", "feint_tower"]
	var target_color: Color = game.BLUE if game._local_build_team() == "blue" else game.RED
	if not is_building:
		target_color = TARGETING_VALID_COLOR
	for cell in valid_cells:
		# TORRE não ganha mais o quadrado amarelo (2026-09-18, pedido do
		# usuário: "tira esse quadrante amarelo velho tb"): ela SOBE por cima do
		# véu e fica acesa sozinha — ver scripts/rendering/targeting_spotlight.gd.
		# O retículo sobrevive só onde não há corpo pra acender: ritual de
		# construção numa célula vazia e o herói inimigo do INTERROMPER.
		if game.tower_nodes.has(cell):
			continue
		var pos: Vector2 = game._cell_to_pos(cell)
		var wave: float = 0.5 + 0.5 * sin(clock * 3.6 + float(cell.x + cell.y) * 0.7)
		var fill_a: float = lerpf(0.12, 0.26, wave)
		var ring_r: float = lerpf(game.CELL * 0.42, game.CELL * 0.50, wave)
		var rect := Rect2(pos - Vector2(14, 14), Vector2(28, 28))
		canvas.draw_rect(rect, Color(target_color.r, target_color.g, target_color.b, fill_a), true)
		canvas.draw_rect(rect, Color(target_color.r, target_color.g, target_color.b, lerpf(0.7, 0.95, wave)), false, 2.0)
		canvas.draw_arc(pos, ring_r, 0.0, TAU, 28, Color(target_color.r, target_color.g, target_color.b, lerpf(0.35, 0.6, wave)), 1.6)

## O pedaço do MUNDO que cabe na tela, em coordenadas do tabuleiro.
## ver docs/notas/rendering__render_field.md#visible-world-rect
func visible_world_rect() -> Rect2:
	var inverse: Transform2D = game.get_global_transform_with_canvas().affine_inverse()
	var screen: Rect2 = game.get_viewport_rect()
	var a: Vector2 = inverse * screen.position
	var b: Vector2 = inverse * screen.end
	return Rect2(a, b - a).abs()

## Realce da grade sob o mouse (só desktop). A célula sob o cursor acende mais
## forte e as 4 vizinhas ortogonais ganham um véu de leve.
const GRID_HOVER_FILL := Color(0.68, 0.80, 1.0, 0.30)
const GRID_HOVER_EDGE := Color(0.82, 0.90, 1.0, 0.55)
const GRID_NEIGHBOR_FILL := Color(0.66, 0.76, 1.0, 0.10)

func _draw_grid_hover() -> void:
	# NO CELULAR ele existe SÓ enquanto a mira de duas etapas está no ar (ver…
	# ver docs/notas/rendering__render_field.md#touch-aiming
	var touch_aiming: bool = game.touch_place_aim != null and game.touch_place_aim.aiming()
	if (game._has_touchscreen and not touch_aiming) or game.game_over or not game.capture_contest.is_empty():
		return
	if not touch_aiming and game.match_ui != null and game.match_ui._mouse_is_over_ui():
		return
	var cell: Vector2i = game._pointer_cell()
	if not game._valid_cell(cell):
		return
	# NA PREPARAÇÃO (Turno Zero) o realce só existe na ZONA DE CONSTRUÇÃO: o jogo pede…
	# ver docs/notas/rendering__render_field.md#build-only
	var build_only: bool = _hover_is_build_only()
	if build_only and not game.tower_rows.has(cell.y):
		return
	# Sobre o corpo de uma torre: realça o FOOTPRINT INTEIRO como uma peça só.
	# _resolve_cell leva qualquer célula do corpo até a âncora da torre.
	var tower_cell: Vector2i = game._resolve_cell(cell)
	if game.towers.has(tower_cell):
		_draw_tower_footprint_hover(tower_cell)
		return
	# POSICIONANDO uma torre: a grade de hover acompanha o FOOTPRINT que a prévia
	# (cyan) vai ocupar, não a célula solta — senão o véu da vizinha de cima
	# escapava por baixo da prévia e ficava um quadradinho claro sozinho.
	if (game.selected_action == "tower" or game.selected_action == "feint_tower") and not game.pending_tower_slot.is_empty():
		var anchor: Vector2i = game.tower_system._resolve_tower_anchor(game.pending_tower_slot, cell, game._local_build_team())
		if anchor.x >= 0:
			_draw_footprint_neighbor_veil(game.tower_system._tower_footprint_cells(anchor, game.pending_tower_slot))
			return
	# CHÃO VAZIO: NADA (2026-09-07).
	# ver docs/notas/rendering__render_field.md#bloco-12
	return

## Realce do footprint inteiro da torre sob o mouse, como um bloco contíguo: as…
## ver docs/notas/rendering__render_field.md#hover-is-build-only
func _hover_is_build_only() -> bool:
	var tz = game.turn_zero_system
	return tz != null and tz.phase == "prep"

func _draw_tower_footprint_hover(tower_cell: Vector2i) -> void:
	var slot: String = game.tower_system._tower_slot(tower_cell)
	var cells: Array[Vector2i] = game.tower_system._tower_footprint_cells(tower_cell, slot)
	if cells.is_empty():
		cells.append(tower_cell)
	_draw_footprint_neighbor_veil(cells)
	var in_fp := {}
	for c in cells:
		in_fp[c] = true
	var half: float = game.CELL * 0.5
	for c in cells:
		var p: Vector2 = game._cell_to_pos(c)
		game.draw_rect(Rect2(p - Vector2(half, half), Vector2(game.CELL, game.CELL)), GRID_HOVER_FILL, true)
	for c in cells:
		var p: Vector2 = game._cell_to_pos(c)
		var tl: Vector2 = p + Vector2(-half, -half)
		var tr: Vector2 = p + Vector2(half, -half)
		var bl: Vector2 = p + Vector2(-half, half)
		var br: Vector2 = p + Vector2(half, half)
		if not in_fp.has(c + Vector2i(0, -1)):
			game.draw_line(tl, tr, GRID_HOVER_EDGE, 1.4)
		if not in_fp.has(c + Vector2i(0, 1)):
			game.draw_line(bl, br, GRID_HOVER_EDGE, 1.4)
		if not in_fp.has(c + Vector2i(-1, 0)):
			game.draw_line(tl, bl, GRID_HOVER_EDGE, 1.4)
		if not in_fp.has(c + Vector2i(1, 0)):
			game.draw_line(tr, br, GRID_HOVER_EDGE, 1.4)

## Véu de leve (GRID_NEIGHBOR_FILL) em toda célula ortogonalmente vizinha do footprint…
## ver docs/notas/rendering__render_field.md#draw-footprint-neighbor-veil
func _draw_footprint_neighbor_veil(cells: Array[Vector2i]) -> void:
	var in_fp := {}
	for c in cells:
		in_fp[c] = true
	var neighbors := {}
	for c in cells:
		for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + offset
			if not in_fp.has(n) and game._valid_cell(n):
				neighbors[n] = true
	for n in neighbors:
		var np: Vector2 = game._cell_to_pos(n)
		game.draw_rect(Rect2(np - Vector2(15, 15), Vector2(30, 30)), GRID_NEIGHBOR_FILL, true)

func _draw_hover_preview() -> void:
	# A prévia é local: ajuda a posicionar a próxima ordem, mas nada é criado até o…
	# ver docs/notas/rendering__render_field.md#touch-aiming-2
	var touch_aiming: bool = game.touch_place_aim != null and game.touch_place_aim.aiming()
	if game.game_over or game.selected_action.is_empty():
		return
	if not touch_aiming and game.match_ui._mouse_is_over_ui():
		return
	var cell: Vector2i = game._pointer_cell()
	if not game._valid_cell(cell):
		return
	if game.selected_action == "tower" or game.selected_action == "feint_tower":
		# O fantasma (game.tower_system._update_tower_ghost) já mostra o sprite; aqui só…
		# ver docs/notas/rendering__render_field.md#bloco-16
		_draw_tower_footprint_preview(cell)
		return
	var valid: bool = game._is_valid_target_for_selected_action(cell)
	var color := Color("68ddff") if valid else Color("ff6579")
	var pos: Vector2 = game._cell_to_pos(cell)
	game.draw_rect(Rect2(pos - Vector2(15, 15), Vector2(30, 30)), Color(color.r, color.g, color.b, 0.22), true)
	game.draw_rect(Rect2(pos - Vector2(15, 15), Vector2(30, 30)), color, false, 2.8)
	match game.selected_action:
		"feint":
			if game.towers.has(cell):
				game.draw_arc(pos, 20.0, 0.0, TAU, 20, color, 3.6)
			else:
				_draw_tower_preview(pos, color)
		"wave":
			var aimed_lane: int = game._nearest_lane(cell.y)
			# Mesma regra de _draw_active_routes: na lane larga a prévia corre no
			# meio das duas fileiras centrais.
			var aimed_row: float = _lane_center_row(aimed_lane)
			var y: float = game.ORIGIN.y + aimed_row * game.CELL
			game.draw_line(Vector2(0, y), Vector2(368, y), color, 3.0)
		"capture", "profane", "interrupt", "sell", "send":
			game.draw_arc(pos, 20.0, 0.0, TAU, 20, color, 3.6)

func _draw_tower_footprint_preview(cell: Vector2i) -> void:
	var anchor: Vector2i = game.tower_system._resolve_tower_anchor(game.pending_tower_slot, cell, game._local_build_team())
	if anchor.x < 0:
		return
	var valid: bool = game.tower_system._is_tower_footprint_free(anchor, game.pending_tower_slot)
	var color := Color("68ddff") if valid else Color("ff6579")
	for fp_cell in game.tower_system._tower_footprint_cells(anchor, game.pending_tower_slot):
		var pos: Vector2 = game._cell_to_pos(fp_cell)
		game.draw_rect(Rect2(pos - Vector2(15, 15), Vector2(30, 30)), Color(color.r, color.g, color.b, 0.22), true)
		game.draw_rect(Rect2(pos - Vector2(15, 15), Vector2(30, 30)), color, false, 2.8)

func _draw_tower_preview(pos: Vector2, color: Color) -> void:
	game.draw_circle(pos, 16, Color(color.r, color.g, color.b, 0.16))
	game.draw_rect(Rect2(pos - Vector2(8, 10), Vector2(16, 20)), Color(0.10, 0.08, 0.16, 0.72), true)
	game.draw_rect(Rect2(pos - Vector2(8, 10), Vector2(16, 20)), color, false, 2.8)
	game.draw_circle(pos + Vector2(0, -10), 4.6, color)

## Confirmação de clique em QUALQUER ordem: clicar sela `queued_order` na hora, mas…
## ver docs/notas/rendering__render_field.md#draw-queued-move-preview
func _draw_queued_move_preview() -> void:
	if game.game_over or not game.order_sealed:
		return
	var order: Dictionary = game.queued_order
	var order_type: String = str(order.get("type", ""))
	if order_type == "" or order_type == "wave" or not order.has("target"):
		return
	# ORDEM AGENDADA (sem ouro ainda) ganha o MESMO tracejado, no OURO do carimbo: o…
	# ver docs/notas/rendering__render_field.md#waiting
	var waiting: bool = core.orders._queued_order_waiting()
	if not waiting and (order_type == "tower" or order_type == "upgrade"):
		return
	# TIME LOCAL, não "blue" fixo: online, quem olha pode ser o CLIENTE
	# (vermelho). Fora de online _local_build_team() devolve "blue".
	var team: String = game._local_build_team()
	var team_color: Color = game.GOLD if waiting else (game.RED if team == "red" else game.BLUE)
	var target: Vector2i = order.target
	# A LINHA NASCE ONDE O HERÓI ESTÁ DESENHADO, não na célula crua dele (2026-09-08…
	# ver docs/notas/rendering__render_field.md#previous
	var previous: Vector2 = HeroMotion.ground_pos(game, team)
	for cell in game._manhattan_path(game._hero_cell(team), target):
		var next: Vector2 = game._cell_to_pos(cell)
		game.draw_dashed_line(previous, next, team_color, 2.0, 4.0)
		previous = next
	# O anelzinho do destino virou cena editável RouteMarker.tscn
	# (ritual_system._sync_route_markers). Só a linha tracejada fica.

func _draw_active_routes() -> void:
	# A rota só existe publicamente DEPOIS da virada. Durante o planejamento a
	# ordem fica guardada, sem marcador no mapa.
	for data in [["blue", game.blue_active, game.blue_path, game.BLUE], ["red", game.red_active, game.red_path, game.RED]]:
		var team := str(data[0])
		var order: Dictionary = data[1]
		if order.is_empty():
			continue
		if order.type == "wave":
			# Lane larga (cena2): a linha corre no MEIO das duas fileiras centrais.
			var route_row: float = _lane_center_row(int(order.lane))
			var y: float = game.ORIGIN.y + route_row * game.CELL
			game.draw_line(Vector2(0, y), Vector2(368, y), data[3], 2.0)
			continue
		# O marcador de destino virou cena editável RouteMarker.tscn
		# (ritual_system._sync_route_markers). Aqui fica só a linha tracejada.
		if order.type == "tower" or order.type == "upgrade":
			continue
		if order.type == "assault" and bool(ASSAULT_TUNING.trail_enabled):
			continue
		# Mesma régua de _draw_queued_move_preview: a linha sai do herói
		# DESENHADO (estacionado ao lado do dock ele não está na célula crua),
		# e o resto do traçado continua célula a célula.
		var previous: Vector2 = HeroMotion.ground_pos(game, team)
		var cells: Array = data[2]
		# PRÉ-AVISO do ataque à torre: herói parado, mas a linha já aparece (tower_assault.gd).
		if cells.is_empty() and game.tower_assault != null:
			cells = game.tower_assault.warn_path(team)
		for cell in cells:
			var next: Vector2 = game._cell_to_pos(cell)
			game.draw_dashed_line(previous, next, data[3], 2.0, 4.0)
			previous = next

## Portão de um flanco (rodapé ou topo).
## ver docs/notas/rendering__render_field.md#draw-footer-gate
func _draw_footer_gate(pos: Vector2, color: Color) -> void:
	game.draw_circle(pos, 13, Color(color.r, color.g, color.b, 0.22))
	game.draw_rect(Rect2(pos - Vector2(5, 11), Vector2(10, 22)), Color("241b2d"), true)
	game.draw_rect(Rect2(pos - Vector2(5, 11), Vector2(10, 22)), color, false, 2.0)
