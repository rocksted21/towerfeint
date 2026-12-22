extends RefCounted
class_name RenderOrders
## render_orders.gd — camada das ORDENS no mundo (quebra de match_renderer.gd,
## 2026-09-09). O que conta pro jogador o que está sendo feito e o que foi
## agendado: a marca da ordem premeditada, o tracejado do footprint do ritual,
## a barra/palavra da ação em curso e as etiquetas soltas no mundo.
## ver docs/notas/rendering__render_orders.md#cabecalho
var game: Node2D
var core: MatchRenderer

func _init(match_node: Node2D, renderer: MatchRenderer) -> void:
	game = match_node
	core = renderer

## Tamanho de fonte da placa "AGENDADA"/"PRONTA" — maior que o WORLD_TAG_FONT_SIZE
## padrão (6) porque esta placa carrega mais informação (turnos + progresso) e
## precisa ser lida de relance.
const PREMEDITATED_TAG_FONT_SIZE := 9

## Placa "AGENDADA: N Turnos" (ou "PRONTA: PRÓXIMO TURNO") + um contorno tracejado ao…
## ver docs/notas/rendering__render_orders.md#queued-order-waiting
func _queued_order_waiting() -> bool:
	if not game.order_sealed or game.queued_order.is_empty():
		return false
	var local_gold: int = game.red_gold if game._local_build_team() == "red" else game.blue_gold
	return local_gold < int(game.queued_order.get("cost", 0))

func _draw_premeditated_order_marker(canvas: CanvasItem) -> void:
	if game.game_over or not game.order_sealed or game.queued_order.is_empty():
		return
	var order: Dictionary = game.queued_order
	var order_type: String = str(order.get("type", ""))
	var local_gold: int = game.red_gold if game._local_build_team() == "red" else game.blue_gold
	# No cliente online, a ordem do vermelho é só uma confirmação visual até o
	# host recebê-la. Se já há ouro, não é uma ação agendada: o host a inicia na
	# próxima virada e os próprios marcadores do ritual passam a representá-la.
	if order_type == "tower" and game.net_match != null and game.net_match.is_client() \
			and local_gold >= int(order.get("cost", 0)):
		return
	if not MatchConfig.SCHEDULED_ORDERS_ENABLED:
		if not MatchConfig.can_schedule_without_gold(order_type) or not _queued_order_waiting():
			return
	var targeted_types: Array[String] = ["tower", "feint", "upgrade", "capture", "profane", "feint_capture", "feint_upgrade", "feint_profane", "sell", "feint_sell", "send", "feint_send"]
	if order_type not in targeted_types or not order.has("target"):
		return
	var cost: int = int(order.get("cost", 0))
	var target: Vector2i = order.target
	# Contorno tracejado: pega o footprint inteiro (1x2/2x2) só quando a ordem
	# carrega "slot" — construção nova ou blefe de construção. As outras ordens
	# sempre miram uma torre JÁ existente de 1 célula visível.
	var footprint: Array[Vector2i] = [target]
	if order.has("slot"):
		footprint = game.tower_system._tower_footprint_cells(target, str(order.slot))
	var min_cell: Vector2i = footprint[0]
	var max_cell: Vector2i = footprint[0]
	for fp_cell in footprint:
		min_cell.x = mini(min_cell.x, fp_cell.x)
		min_cell.y = mini(min_cell.y, fp_cell.y)
		max_cell.x = maxi(max_cell.x, fp_cell.x)
		max_cell.y = maxi(max_cell.y, fp_cell.y)
	var half: float = game.CELL * 0.5
	var top_left: Vector2 = game._cell_to_pos(min_cell) - Vector2(half, half)
	var bottom_right: Vector2 = game._cell_to_pos(max_cell) + Vector2(half, half)
	# Texto centralizado no MEIO do footprint inteiro, não só da célula-âncora —
	# numa torre 1x2/2x2 a âncora fica numa ponta e a placa ficaria torta.
	var center: Vector2 = (top_left + bottom_right) * 0.5
	# 2026-09-17 (print do usuário: contorno "mal posicionado" nas torres
	# ALCANCE/ESPECIAL): o footprint lógico acima já está certo, mas a ARTE
	# dessas duas tem um offset manual por herói dentro da própria cena (ver
	# docs/notas/rendering__render_orders.md#visual-center) que não bate com o
	# centro lógico. Quando dá pra achar o nó visual de verdade (fantasma da
	# construção ainda não plantada, ou a torre já em pé), recentraliza a
	# caixa NELE — mesmo tamanho, só desliza pro lugar certo.
	var visual_center: Variant = _premeditated_visual_center(order_type, target)
	if visual_center != null:
		var shift: Vector2 = visual_center - center
		top_left += shift
		bottom_right += shift
		center = visual_center
	var corners: Array[Vector2] = [top_left, Vector2(bottom_right.x, top_left.y), bottom_right, Vector2(top_left.x, bottom_right.y)]
	for i in range(4):
		canvas.draw_dashed_line(corners[i], corners[(i + 1) % 4], game.GOLD, 2.0, 5.0)
	# ESPELHO NORTE/SUL (2026-09-06, print do usuário: nas torres da zona SUL o carimbo…
	# ver docs/notas/rendering__render_orders.md#chip-anchor
	var chip_anchor: Vector2 = _schedule_chip_anchor(center, max_cell)
	# No cliente a prévia só é selada quando a ordem já é pagável
	# (NetMatch._seal_client_preview), então ele sempre lê PRONTA.
	var is_waiting: bool = _queued_order_waiting()
	var turns_left: int = 0
	if is_waiting:
		turns_left = maxi(1, int(ceil(float(cost - local_gold) / float(game.TURN_INCOME))))
	# CARIMBO (ampulheta + número) em vez de caixa com texto — pra voltar ao
	# texto antigo, TowerBadgeTuning.schedule_compact = false.
	if core.BADGE_TUNING.schedule_compact:
		core.tower_chips.draw_schedule_chip(canvas, chip_anchor, turns_left, is_waiting)
	else:
		var turn_word: String = "Turno" if turns_left == 1 else "Turnos"
		var line1: String = "PRONTA: PRÓXIMO TURNO" if not is_waiting else "AGENDADA: %d %s" % [turns_left, turn_word]
		_draw_world_tag(chip_anchor + Vector2(0, -4), line1, game.GOLD, PREMEDITATED_TAG_FONT_SIZE, 1.0, false, canvas)
	# Explicação extra, só na PRIMEIRA vez que o time local vê a placa "AGENDADA": sem…
	# ver docs/notas/rendering__render_orders.md#bloco-4
	if is_waiting and not MatchConfig.simplified_run() and not game.has_shown_schedule_hint:
		var hint_y: float = chip_anchor.y - core.BADGE_TUNING.schedule_height - 14.0
		_draw_world_tag(Vector2(chip_anchor.x, hint_y), "Sem ouro agora? Ela espera e sai sozinha.", game.GOLD, game.WORLD_TAG_FONT_SIZE, 1.0, true, canvas)
		game.has_shown_schedule_hint = true

## Centro de verdade da ARTE da torre (fantasma ainda não plantado, ou a…
## ver docs/notas/rendering__render_orders.md#premeditated-visual-center
func _premeditated_visual_center(order_type: String, target: Vector2i) -> Variant:
	var node: Node2D = null
	if order_type == "tower" or order_type == "feint":
		node = game.tower_ghost_node
	else:
		node = game.tower_nodes.get(target) as Node2D
	if node == null or not is_instance_valid(node):
		return null
	var torre1 := node.get_node_or_null("torre1") as Node2D
	if torre1 == null:
		return null
	var loaded_level: int = int(node.get_meta("loaded_level", 1))
	var level_node := torre1.get_node_or_null("Nivel%d" % loaded_level) as Node2D
	if level_node == null:
		return null
	return node.global_position + torre1.position + level_node.position

## Onde o carimbo da ampulheta se centra, em MUNDO.
## ver docs/notas/rendering__render_orders.md#schedule-chip-anchor
func _schedule_chip_anchor(center: Vector2, foot_cell: Vector2i) -> Vector2:
	var south: bool = foot_cell.y * 2 >= int(game.ROWS)
	var off: Vector2 = core.BADGE_TUNING.schedule_offset
	if south:
		off = Vector2(off.x, -off.y)
	return center + off

## MARCHA TRACEJADA em volta da torre em ritual (2026-09-06, pedido do usuário: "sai…
## ver docs/notas/rendering__render_orders.md#draw-ritual-footprint-dashes
func _draw_ritual_footprint_dashes(canvas: CanvasItem) -> void:
	for entry in [
		[game.blue_project, game.BLUE, 1.0],
		[game.red_project, game.RED, 1.0],
		[game.blue_paused_project, game.BLUE, 0.5],
		[game.red_paused_project, game.RED, 0.5],
	]:
		var project: Dictionary = entry[0]
		if project.is_empty():
			continue
		var base: Color = entry[1]
		var alpha: float = float(entry[2])
		# Pausado respira, pra ler como "esperando você voltar".
		if alpha < 1.0:
			alpha *= 0.55 + 0.45 * (0.5 + 0.5 * sin(game.animation_clock * 4.0))
		var cells: Array[Vector2i] = game.ritual_system._footprint_cells_for_target(
			project.target, str(project.get("slot", "")))
		if cells.is_empty():
			continue
		var min_c: Vector2i = cells[0]
		var max_c: Vector2i = cells[0]
		for c in cells:
			min_c.x = mini(min_c.x, c.x)
			min_c.y = mini(min_c.y, c.y)
			max_c.x = maxi(max_c.x, c.x)
			max_c.y = maxi(max_c.y, c.y)
		var half: float = game.CELL * 0.5
		var tl: Vector2 = game._cell_to_pos(min_c) - Vector2(half, half)
		var br: Vector2 = game._cell_to_pos(max_c) + Vector2(half, half)
		# Laço FECHADO (volta ao 1º ponto): _draw_reveal_dashes marcha as
		# tracinhas ao longo da polilinha, então fechar o retângulo faz elas
		# darem a volta na torre sem emenda visível.
		var loop := PackedVector2Array([
			tl, Vector2(br.x, tl.y), br, Vector2(tl.x, br.y), tl,
		])
		core.reveal._draw_reveal_dashes(canvas, loop, Color(base.r, base.g, base.b, alpha), 1.0)

## Desenho procedural do ritual PAUSADO (esperando "VOLTAR AO RITUAL") — hoje o único…
## ver docs/notas/rendering__render_orders.md#draw-project
func _draw_project(project: Dictionary, color: Color, live: bool = false) -> void:
	if project.is_empty():
		return
	# Pausado (esperando "VOLTAR AO RITUAL", inclusive quando veio de um DESISTIR)
	# pulsa a alpha pra avisar que aquilo está esperando o jogador voltar lá.
	var pulse := 0.55 + 0.45 * (0.5 + 0.5 * sin(game.animation_clock * 4.0))
	color.a *= pulse
	var pos: Vector2 = game._cell_to_pos(project.target)
	# O anel sólido saiu (2026-09-06): _draw_ritual_footprint_dashes já cerca a
	# torre pausada com a marcha tracejada, mais fraca e pulsando. Aqui fica só a
	# BARRA de progresso, que o tracejado não carrega.
	game.draw_rect(Rect2(pos - Vector2(18, 34), Vector2(36, 6)), Color("201827"), true)
	if project.type == "interrupt":
		game.draw_rect(Rect2(pos - Vector2(18, 34), Vector2(36, 6)), game.GOLD, true)
	else:
		var fill: float = 36.0 * game.ritual_system._project_progress_ratio(project, live)
		game.draw_rect(Rect2(pos - Vector2(18, 34), Vector2(fill, 6)), color, true)

## Igual a _draw_hero_taunts, mas ancorada numa posição FIXA do mundo (taunt.pos, já…
## ver docs/notas/rendering__render_orders.md#bloco-8

## Texto com CONTORNO, sem caixa — o padrão de rótulo de ação em cima do tabuleiro.
## ver docs/notas/rendering__render_orders.md#draw-action-word
func _draw_action_word(canvas: CanvasItem, anchor: Vector2, text: String, color: Color, alpha: float) -> void:
	if alpha <= 0.01:
		return
	text = Lang.t(text)
	var font := ThemeDB.fallback_font
	var ts: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, core.FORGE_HINT_FONT_SIZE)
	var origin := Vector2(anchor.x - ts.x / 2.0, anchor.y)
	var outline := Color(0.04, 0.03, 0.02, 0.85 * alpha)
	for off in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
		canvas.draw_string(font, origin + off, text, HORIZONTAL_ALIGNMENT_LEFT, -1, core.FORGE_HINT_FONT_SIZE, outline)
	canvas.draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, core.FORGE_HINT_FONT_SIZE, Color(color.r, color.g, color.b, alpha))

## Só vale quando o CastRing ainda não nasceu (criado no _process, e a pausa da
## revelação congela o _process). Aproxima o topo da barra da cena atual.
const RITUAL_WORD_FALLBACK_BAR_TOP := -34.0

## A palavra do ritual em andamento ("Construindo", "Capturando", "Evoluindo"…)…
## ver docs/notas/rendering__render_orders.md#draw-ritual-action-words
func _draw_ritual_action_words(canvas: CanvasItem) -> void:
	_draw_ritual_action_word(canvas, "blue")
	_draw_ritual_action_word(canvas, "red")

func _draw_ritual_action_word(canvas: CanvasItem, team: String) -> void:
	var project: Dictionary = game.blue_project if team == "blue" else game.red_project
	if project.is_empty():
		return
	var color: Color = game.BLUE if team == "blue" else game.RED
	var blink := 0.4 + 0.6 * absf(sin(game.animation_clock * 4.0))
	# CENTRO DO FOOTPRINT, não a célula-âncora: o CastRing é posicionado em
	# RitualSystem._project_footprint_center, e numa torre de 2–3 células a âncora
	# é a BORDA do bloco — a palavra saía deslocada da barra na horizontal.
	var center: Vector2 = game.ritual_system._project_footprint_center(project)
	var bar_top: float = _cast_bar_top(team)
	var anchor: Vector2 = ritual_word_anchor(center, bar_top)
	# A PALAVRA ("Construindo"/"Evoluindo"…) está DORMENTE desde 2026-09-08
	# (pedido do usuário): o texto e o _draw_action_word continuam aqui, ligados
	# só se BADGE_TUNING.show_ritual_action_word voltar a true pra teste.
	if core.BADGE_TUNING.show_ritual_action_word:
		_draw_action_word(canvas, anchor, game.ritual_system._project_action_word(project), color, blink)
	# PILHA DE SELOS: ÍCONE DE ARQUÉTIPO (2026-09-07) + SELO DE ESTADO (2026-09-08…
	# ver docs/notas/rendering__render_orders.md#block-below
	var block_below: bool = game.ritual_system._ritual_block_below(team, project)
	var dir := -1.0 if block_below else 1.0
	var type_size: float = core.BADGE_TUNING.ritual_type_icon_size
	var type_gap: float = core.BADGE_TUNING.ritual_type_icon_gap
	var state_size: float = core.BADGE_TUNING.ritual_state_icon_size
	var state_gap: float = core.BADGE_TUNING.ritual_state_icon_gap
	var cy: float = ritual_stack_edge(center, bar_top, block_below)
	# O par "1 -> 2" (ver ritual_level_pair.gd) só existe na EVOLUÇÃO, e quando ele…
	# ver docs/notas/rendering__render_orders.md#levels
	var levels: Dictionary = RitualLevelPair.levels_for(project, game) if core.BADGE_TUNING.ritual_show_level_pair else {}
	var type_slot: String = "" if not levels.is_empty() else RitualTypeGlyph.slot_of(project, game)
	if type_slot != "" and ObraAndaime.shows_on(project):
		# OBRA: o ícone desce pro MEIO do andaime e deixa o martelo à vista em cima.
		# A obra não tem selo de estado nem par de níveis, então ele é o bloco todo.
		var mid: Vector2 = ObraAndaime.type_icon_center(game, project)
		RitualTypeGlyph.draw(canvas, mid.x, mid.y, type_slot, core.BADGE_TUNING, blink)
		return
	if type_slot != "":
		cy += dir * (type_gap + type_size * 0.5)
		var type_y: float = _ritual_glyph_visible_y(cy, type_size, block_below)
		RitualTypeGlyph.draw(canvas, anchor.x, type_y, type_slot, core.BADGE_TUNING, blink)
		cy += dir * (type_size * 0.5)
	# VENDER: a MOEDA QUICANDO (2026-09-14, ver RitualCoinGlyph) toma o lugar do
	# selo de estado. A venda não tem arquétipo nem nível pra mostrar — o que o
	# adversário precisa ler ali é "essa torre está virando ouro E QUANTO" — o
	# número ao lado da moeda é o que deixa ele decidir se vale gastar uma carga
	# de INTERROMPER. O blefe mostra a mesma moeda e o mesmo número.
	if RitualCoinGlyph.applies(project):
		# Venda não tem arquétipo: a moeda abre a pilha (a quebra no cancelamento usa a mesma conta).
		cy = ritual_coin_center_y(center, bar_top, block_below)
		RitualCoinGlyph.draw(canvas, anchor.x, cy, core.BADGE_TUNING, blink, TowerSell.refund_for(game, project.get("target", Vector2i(-1, -1))), core.prims)
		return
	var state_tex: Texture2D = RitualStateGlyph.texture_for(project, core.BADGE_TUNING)
	if state_tex == null:
		return
	var progress_ratio: float = game.ritual_system._project_progress_ratio(project, true)
	# EVOLUÇÃO: em vez da seta sozinha, o par "1 -> 2" (ver ritual_level_pair.gd) — nível…
	# ver docs/notas/rendering__render_orders.md#bloco-13
	if not levels.is_empty():
		var pair_y: float = ritual_pair_center_y(center, bar_top, block_below, progress_ratio)
		RitualLevelPair.draw(canvas, anchor.x, pair_y, levels, state_tex, core.BADGE_TUNING, blink, core.prims, progress_ratio)
		return
	cy += dir * (state_gap + state_size * 0.5)
	var state_y: float = _ritual_glyph_visible_y(cy, state_size, block_below)
	RitualStateGlyph.draw(canvas, anchor.x, state_y, state_tex, core.BADGE_TUNING, blink, progress_ratio)


## Linha da palavra do ritual, que ancora a pilha de selos (mundo). draw_string usa
## o Y como BASELINE, então basta descontar o descent pra o texto ficar acima da barra.
func ritual_word_anchor(center: Vector2, bar_top: float) -> Vector2:
	var font := ThemeDB.fallback_font
	var anchor := center + Vector2(0.0, bar_top - core.BADGE_TUNING.ritual_word_gap - font.get_descent(core.FORGE_HINT_FONT_SIZE))
	# Uma torre na fileira de cima empurraria a palavra pra fora do tabuleiro.
	anchor.y = maxf(anchor.y, float(game.ORIGIN.y) - float(game.CELL) * 0.5 + 10.0)
	return anchor

## Onde a pilha de selos começa; com o bloco embaixo ela cresce pra cima.
func ritual_stack_edge(center: Vector2, bar_top: float, block_below: bool) -> float:
	if block_below:
		return ritual_word_anchor(center, bar_top).y - ThemeDB.fallback_font.get_ascent(core.FORGE_HINT_FONT_SIZE)
	return center.y + bar_top + CancelScene.BAR_HEIGHT

## Centro Y da moeda da venda, 1º selo da pilha.
func ritual_coin_center_y(center: Vector2, bar_top: float, block_below: bool) -> float:
	var dir := -1.0 if block_below else 1.0
	return ritual_stack_edge(center, bar_top, block_below) + dir * (core.BADGE_TUNING.ritual_coin_gap + RitualCoinGlyph.height(core.BADGE_TUNING) * 0.5)

## Centro Y do par "1 -> 2" da evolução, 1º selo da pilha (o par toma o lugar do arquétipo).
func ritual_pair_center_y(center: Vector2, bar_top: float, block_below: bool, progress_ratio: float) -> float:
	var dir := -1.0 if block_below else 1.0
	var pair_h: float = RitualLevelPair.height(core.BADGE_TUNING, progress_ratio)
	var cy: float = ritual_stack_edge(center, bar_top, block_below) + dir * (core.BADGE_TUNING.ritual_state_icon_gap + pair_h * 0.5)
	return _ritual_glyph_visible_y(cy, pair_h, block_below)

## Mantém apenas os selos do ritual dentro da borda superior visível no norte.
## O texto/barra, a torre e o herói conservam suas âncoras originais.
func _ritual_glyph_visible_y(center_y: float, glyph_height: float, block_below: bool) -> float:
	if not block_below:
		return center_y
	var view: Rect2 = game.renderer.visible_world_rect()
	var top_margin: float = glyph_height * 0.5 + 3.0
	return maxf(center_y, view.position.y + top_margin)

## Topo da barra do CastRing deste time, em coordenadas locais do anel.
## ver docs/notas/rendering__render_orders.md#cast-bar-top
func _cast_bar_top(team: String) -> float:
	var ring: Node2D = game.cast_ring_blue if team == "blue" else game.cast_ring_red
	if ring == null:
		return RITUAL_WORD_FALLBACK_BAR_TOP
	var bar := ring.get_node_or_null("BarBg") as Control
	if bar == null:
		return RITUAL_WORD_FALLBACK_BAR_TOP
	return bar.position.y

func _draw_world_tag(anchor: Vector2, text: String, color: Color, font_size: int = -1, alpha: float = 1.0, keep_on_screen: bool = false, canvas: CanvasItem = null) -> void:
	if font_size < 0:
		font_size = game.WORLD_TAG_FONT_SIZE
	# canvas != null quando o rótulo precisa sair numa camada acima do tabuleiro
	# (ex.: "SELADA N" na tower_badge_layer, z 6, senão fica atrás da torre).
	var c: CanvasItem = canvas if canvas != null else game
	text = Lang.t(text)
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var draw_anchor := anchor
	if keep_on_screen:
		# Rótulo empurrado na horizontal não pode vazar a borda do tabuleiro
		# (mesma trava dos avisos flutuantes).
		var half := text_size.x / 2.0 + 8.0
		draw_anchor.x = clampf(draw_anchor.x, half, game.COLS * game.CELL - half)
	# A caixa É centrada no draw_anchor (metade da altura do texto pra cada lado)
	# e a baseline usa ascent/descent de verdade — sem isso o retângulo esticava
	# pra baixo do ponto-âncora.
	var ascent := font.get_ascent(font_size)
	var descent := font.get_descent(font_size)
	var text_height := ascent + descent
	var rect := Rect2(draw_anchor - Vector2(text_size.x / 2.0 + 6.0, text_height / 2.0 + 6.0), Vector2(text_size.x + 12.0, text_height + 12.0))
	c.draw_rect(rect, Color(0.025, 0.015, 0.06, 0.90 * alpha), true)
	c.draw_rect(rect, Color(color.r, color.g, color.b, alpha), false, 1.3)
	c.draw_string(font, Vector2(draw_anchor.x - text_size.x / 2.0, draw_anchor.y + (ascent - descent) / 2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1.0, 0.97, 0.87, alpha))
