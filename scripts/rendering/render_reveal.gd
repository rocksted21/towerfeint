extends RefCounted
class_name RenderReveal
## render_reveal.gd — camada da REVELAÇÃO (quebra de match_renderer.gd,
## 2026-09-09). O véu P&B da janela de revelação, os buracos que ele abre nas
## células que importam, o tracejado que liga herói e alvo, e a placa que diz
## o que cada lado mandou fazer.
## ver docs/notas/rendering__render_reveal.md#cabecalho
const SpectateMatch = preload("res://scripts/net/spectate_match.gd")
var game: Node2D
var core: MatchRenderer

func _init(match_node: Node2D, renderer: MatchRenderer) -> void:
	game = match_node
	core = renderer

## ─── FASE DE REVELAÇÃO ─────────────────────────────────────────────────────…
## ver docs/notas/rendering__render_reveal.md#reveal-veil-alpha
const REVEAL_VEIL_ALPHA := 0.58
const REVEAL_VEIL_FADE := 0.30
## Quanto tempo a linha tracejada leva pra "se desenhar" do herói até o alvo. Ela
## cresce em vez de aparecer pronta: primeiro QUEM, depois PRA ONDE, depois O QUÊ.
const REVEAL_LINE_DRAW_SECONDS := 0.34
const REVEAL_DASH := 4.0
const REVEAL_GAP := 3.0
## Rótulo em três alturas de texto, estilo "lower third" de TV: etiqueta minúscula
## (de quem é), o verbo grande, e o destino embaixo. Sem moldura fechada: placa
## escura com uma barra de cor só na ESQUERDA e um fio de luz em cima.
const REVEAL_TAG_FONT := 5
const REVEAL_VERB_FONT := 11
const REVEAL_SUB_FONT := 10
const REVEAL_PLATE_PAD := Vector2(7.0, 5.0)
## Piscada de atenção do texto do TIPO: pulso triangular centrado em 0,5s depois
## da placa aparecer, com 0,15s de subida e 0,15s de descida.
const REVEAL_SUB_BLINK_AT := 0.5
const REVEAL_SUB_BLINK_HALF_WIDTH := 0.15
## Âmbar do BLEFE do próprio jogador (game._reveal_entry): cor de aviso, pra ler
## como "atenção, este é o truque" e não se confundir com as cores de time.
const REVEAL_BLUFF_COLOR := Color("ffd36a")

## Duração do anúncio (véu + placas).
const TURN_PHASE_TUNING: TurnPhaseTuning = preload("res://tuning/turn_phase_tuning.tres")

func _draw_order_reveal(canvas: CanvasItem) -> void:
	var combat_intro: bool = game.combat_intro_active()
	var entries: Array[Dictionary] = game.combat_intro_entries if combat_intro else game.reveal_entries
	if (not combat_intro and not game.reveal_active()) or entries.is_empty():
		return
	# O ANÚNCIO tem vida PRÓPRIA, mais curta que a janela…
	# ver docs/notas/rendering__render_reveal.md#bloco-3
	if not combat_intro and TURN_PHASE_TUNING.announce_seconds <= 0.0:
		return
	var started_ms: int = game.freeze_started_ms if combat_intro else game.reveal_started_ms
	var total_seconds: float = (
		float(game.freeze_until_ms - game.freeze_started_ms) / 1000.0
		if combat_intro else float(game.reveal_until_ms - game.reveal_started_ms) / 1000.0
	)
	var duration := total_seconds if combat_intro else minf(total_seconds, TURN_PHASE_TUNING.announce_seconds)
	if duration <= 0.0:
		return
	var elapsed := float(Time.get_ticks_msec() - started_ms) / 1000.0
	var fade_out := clampf((duration - elapsed) / REVEAL_VEIL_FADE, 0.0, 1.0)
	var veil := minf(1.0, elapsed / REVEAL_VEIL_FADE) * fade_out * REVEAL_VEIL_ALPHA
	if veil <= 0.0:
		return
	_draw_reveal_veil(canvas, veil, combat_intro, entries)
	# Piscada compartilhada pelos alvos dos dois lados: uma só, pra os dois
	# piscarem NO MESMO ritmo (fora de fase leem como dois efeitos diferentes).
	var blink := 0.34 + 0.66 * absf(sin(float(Time.get_ticks_msec()) * 0.0085))
	var plates: Array[Rect2] = []
	for index in entries.size():
		var entry: Dictionary = entries[index]
		var ea: float = elapsed if combat_intro else elapsed - (float(game.REVEAL_FIRST_DELAY) + float(game.REVEAL_STAGGER) * float(index))
		if ea <= 0.0:
			continue
		var alpha := minf(1.0, ea / 0.20) * fade_out
		_draw_reveal_entry(canvas, entry, ea, alpha, blink, plates)

## O véu escuro, com BURACOS.
## ver docs/notas/rendering__render_reveal.md#reveal-hole-keep
const REVEAL_HOLE_KEEP := 0.22

func _draw_reveal_veil(canvas: CanvasItem, veil: float, neutral: bool = false, entries: Array[Dictionary] = []) -> void:
	var dark := Color(0.012, 0.012, 0.016, veil) if neutral else Color(0.024, 0.014, 0.052, veil)
	var half := Vector2(game.CELL, game.CELL) * 0.5
	var board_min: Vector2 = game.ORIGIN - half
	var board_size := Vector2(float(game.COLS) * float(game.CELL), float(game.ROWS) * float(game.CELL))
	# Fora do tabuleiro é escuridão cheia, em quatro faixas largas — nada de
	# interessante mora ali e não vale varrer célula por célula.
	var far := 800.0
	canvas.draw_rect(Rect2(board_min - Vector2(far, far), Vector2(far, board_size.y + far * 2.0)), dark, true)
	canvas.draw_rect(Rect2(Vector2(board_min.x + board_size.x, board_min.y - far), Vector2(far, board_size.y + far * 2.0)), dark, true)
	canvas.draw_rect(Rect2(Vector2(board_min.x, board_min.y - far), Vector2(board_size.x, far)), dark, true)
	canvas.draw_rect(Rect2(Vector2(board_min.x, board_min.y + board_size.y), Vector2(board_size.x, far)), dark, true)
	var holes := _reveal_hole_cells(entries)
	var soft := Color(dark.r, dark.g, dark.b, veil * REVEAL_HOLE_KEEP)
	for x in range(game.COLS):
		for y in range(game.ROWS):
			var cell := Vector2i(x, y)
			canvas.draw_rect(Rect2(game._cell_to_pos(cell) - half, half * 2.0), soft if holes.has(cell) else dark, true)

## Células que ficam acesas: o alvo inteiro de cada ordem e a área do herói.
## ver docs/notas/rendering__render_reveal.md#reveal-hole-cells
func _reveal_hole_cells(entries: Array[Dictionary] = []) -> Dictionary:
	var holes := {}
	var source: Array[Dictionary] = entries if not entries.is_empty() else game.reveal_entries
	for entry in source:
		var hero: Vector2i = entry.get("hero", Vector2i(-1, -1))
		holes[hero] = true
		holes[hero + Vector2i.UP] = true
		var target: Vector2i = entry.get("target", hero)
		holes[target] = true
		holes[target + Vector2i.UP] = true
		for cell in entry.get("cells", []):
			var c: Vector2i = cell
			holes[c] = true
			holes[c + Vector2i.UP] = true
	return holes

func _draw_reveal_entry(canvas: CanvasItem, entry: Dictionary, ea: float, alpha: float, blink: float, plates: Array[Rect2]) -> void:
	var team := str(entry.team)
	var color: Color = game.BLUE if team == "blue" else game.RED
	var hero_cell: Vector2i = entry.hero
	# A descida da fileira da zona sul (_draw_hero/home_drop) entra por
	# HeroMotion.cell_ground_pos — sem ela o anel de chão fica flutuando no peito
	# dele nos turnos em que ele está construindo lá embaixo.
	var hero_pos: Vector2 = HeroMotion.cell_ground_pos(game, hero_cell)
	# 1. ANEL NO CHÃO DO HERÓI — com o resto do tabuleiro apagado, é o único
	# ponto aceso da cor do time.
	var foot: Vector2 = hero_pos + Vector2(0.0, 7.0)
	canvas.draw_circle(foot, 12.0, Color(color, alpha * 0.14))
	canvas.draw_arc(foot, 12.0, 0.0, TAU, 26, Color(color, alpha * 0.95), 1.6)
	canvas.draw_arc(foot, 12.0 + minf(ea, 0.5) * 14.0, 0.0, TAU, 26, Color(color, alpha * maxf(0.0, 0.5 - minf(ea, 0.5)) * 1.1), 1.0)
	var line_t := clampf(ea / REVEAL_LINE_DRAW_SECONDS, 0.0, 1.0)
	var target_pos := foot
	if str(entry.type) == "wave":
		# WAVE não tem célula alvo: quem pisca é a própria rota, de ponta a ponta
		# do tabuleiro (mesma linha que _draw_active_routes usa depois).
		var y: float = game.ORIGIN.y + core.field._lane_center_row(int(entry.lane)) * game.CELL
		canvas.draw_line(Vector2(0.0, y), Vector2(368.0 * line_t, y), Color(color, alpha * blink * 0.9), 2.0)
		target_pos = Vector2(184.0, y)
	else:
		# 2. LINHA TRACEJADA se desenhando do herói até o alvo.
		var points := PackedVector2Array()
		points.append(hero_pos)
		for cell in entry.path:
			points.append(game._cell_to_pos(cell))
		if points.size() >= 2:
			_draw_reveal_dashes(canvas, points, Color(color, alpha * 0.95), line_t)
		var target: Vector2i = entry.get("target", hero_cell)
		target_pos = game._cell_to_pos(target)
		# 3. ALVO PISCANDO — o footprint INTEIRO da torre, não só a célula âncora.
		if line_t >= 1.0:
			for cell in entry.cells:
				var rect := Rect2(game._cell_to_pos(cell) - Vector2(game.CELL, game.CELL) * 0.5, Vector2(game.CELL, game.CELL)).grow(-2.0)
				# Preenchimento BEM leve: estas células têm buraco no véu
				# justamente pra a arte de baixo aparecer — uma lavagem de cor
				# por cima anulava o buraco.
				canvas.draw_rect(rect, Color(color, alpha * blink * 0.06), true)
				canvas.draw_rect(rect, Color(color, alpha * blink * 0.85), false, 1.4)
	# 4. ANEL DO RITUAL no destino, com um pulso saindo dele. Só depois da linha
	# chegar lá — é o fim da frase.
	if line_t >= 1.0:
		var pulse := fmod(float(Time.get_ticks_msec()) * 0.0011, 1.0)
		canvas.draw_arc(target_pos, 13.0, 0.0, TAU, 30, Color(color, alpha * 0.95), 1.6)
		canvas.draw_arc(target_pos, 13.0 + pulse * 13.0, 0.0, TAU, 30, Color(color, alpha * (1.0 - pulse) * 0.5), 1.2)
	# hero_pos já traz a descida da fileira-cantinho embutida (ver
	# HeroMotion.cell_ground_pos) — era o `drop` que esta linha somava à mão.
	_draw_reveal_label(canvas, entry, color, hero_pos, ea, alpha, plates)

## Caminha a polilinha emitindo tracinhos, com o padrão MARCHANDO na direção do alvo…
## ver docs/notas/rendering__render_reveal.md#draw-reveal-dashes
func _draw_reveal_dashes(canvas: CanvasItem, points: PackedVector2Array, color: Color, progress: float) -> void:
	var total := 0.0
	for i in range(points.size() - 1):
		total += points[i].distance_to(points[i + 1])
	if total <= 0.0:
		return
	var budget := total * progress
	var period := REVEAL_DASH + REVEAL_GAP
	var march := fmod(float(Time.get_ticks_msec()) * 0.018, period)
	var cursor := march - period
	while cursor < budget:
		var start_d := maxf(cursor, 0.0)
		var end_d := minf(cursor + REVEAL_DASH, budget)
		if end_d > start_d:
			canvas.draw_line(_point_along(points, start_d), _point_along(points, end_d), color, 1.8)
		cursor += period

func _point_along(points: PackedVector2Array, distance: float) -> Vector2:
	var walked := 0.0
	for i in range(points.size() - 1):
		var seg := points[i].distance_to(points[i + 1])
		if seg <= 0.0:
			continue
		if walked + seg >= distance:
			return points[i].lerp(points[i + 1], (distance - walked) / seg)
		walked += seg
	return points[points.size() - 1]

## A placa com o nome da ação.
## ver docs/notas/rendering__render_reveal.md#draw-reveal-label
func _draw_reveal_label(canvas: CanvasItem, entry: Dictionary, color: Color, hero_pos: Vector2, ea: float, alpha: float, plates: Array[Rect2]) -> void:
	if ea < 0.10:
		return
	var font := ThemeDB.fallback_font
	var team := str(entry.team)
	var lane_cell: Vector2i = entry.get("target", entry.get("hero", Vector2i(-1, -1)))
	var lane: int = int(entry.get("lane", game._nearest_lane(lane_cell.y)))
	var lane_tag: String = str(game._lane_name(lane)).to_upper()
	# "VOCÊ" é o time LOCAL (no online o cliente joga de vermelho — ver o
	# checklist do ONLINE no CLAUDE.md, item 3), nunca "blue" chumbado.
	var tag: String
	if bool(entry.get("combat_intro", false)):
		tag = ("HERÓI AZUL" if team == "blue" else "HERÓI VERMELHO") + " · " + lane_tag
	elif SpectateMatch.watching():
		tag = "AZUL" if team == "blue" else "VERMELHO"  # plateia não é nenhum dos dois
	else:
		tag = "VOCÊ" if team == game._local_build_team() else "INIMIGO"
	if bool(entry.get("bluff", false)):
		# Só o blefe do PRÓPRIO jogador aparece marcado — o do inimigo lê
		# igualzinho à ação de verdade.
		tag += "  •  BLEFE"
	elif bool(entry.get("done", false)):
		# A janela mostra o que ACABOU DE FECHAR. Sem isto o verbo no infinitivo
		# lia como promessa quando já era história.
		tag += "  •  CONCLUÍDO"
	elif int(entry.get("progress", -1)) >= 0:
		# "CONCLUINDO" na ÚLTIMA virada do ritual: a barra já está cheia, mas o
		# ritual só fecha quando ela terminar. Dizer "EM ANDAMENTO" ali é o
		# oposto do que a barra mostra (fez abandonar cast pronto achando trava).
		tag += "  •  CONCLUINDO" if bool(entry.get("closing", false)) else "  •  EM ANDAMENTO"
	tag = Lang.t(tag)
	var verb := Lang.t(str(entry.verb))
	var sub := Lang.t(str(entry.get("where", "")))
	var tag_size := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, REVEAL_TAG_FONT)
	var verb_size := font.get_string_size(verb, HORIZONTAL_ALIGNMENT_LEFT, -1, REVEAL_VERB_FONT)
	var sub_size := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, REVEAL_SUB_FONT)
	var inner := Vector2(
		maxf(maxf(tag_size.x, verb_size.x), sub_size.x),
		tag_size.y + verb_size.y + sub_size.y + 5.0
	)
	var plate_size := inner + REVEAL_PLATE_PAD * 2.0 + Vector2(4.0, 0.0)
	# Sobe da posição final durante a entrada: 5px de deslize, o bastante pra o
	# olho perceber que ela CHEGOU, sem virar animação de UI.
	var slide := (1.0 - minf(1.0, (ea - 0.10) / 0.22)) * 5.0
	# PLACA ABAIXO DO HERÓI quando ele está perto do TOPO do tabuleiro: acima do
	# herói vazava pra fora ou tapava a barra de status ali em cima. Pra baixo é
	# sempre território livre nessas fileiras.
	var hero_cell: Vector2i = entry.get("hero", Vector2i(-1, -1))
	var place_below: bool = hero_cell.y <= game.min_active_row
	var anchor := hero_pos + (Vector2(0.0, 46.0 - slide) if place_below else Vector2(0.0, -46.0 + slide))
	var left := anchor.x - plate_size.x / 2.0
	# Nunca vaza a borda do tabuleiro (mesma trava dos avisos flutuantes).
	left = clampf(left, 4.0, game.COLS * game.CELL - plate_size.x - 4.0)
	var top := anchor.y if place_below else anchor.y - plate_size.y
	# Dois heróis vizinhos geravam placas encavaladas: a segunda foge (pra cima,
	# ou pra baixo se `place_below`) até não encostar na primeira.
	var plate := Rect2(Vector2(left, top), plate_size)
	var guard := 0
	while guard < 8 and _rect_hits_any(plate, plates):
		plate.position.y += (plate_size.y + 5.0) if place_below else -(plate_size.y + 5.0)
		guard += 1
	plates.append(plate)
	# Fio ligando a placa ao anel do herói — sai da borda da placa mais perto
	# dele.
	var plate_edge: Vector2 = Vector2(anchor.x, plate.position.y) if place_below else Vector2(anchor.x, plate.position.y + plate.size.y)
	var hero_link: Vector2 = hero_pos + (Vector2(0.0, 19.0) if place_below else Vector2(0.0, -5.0))
	canvas.draw_line(plate_edge, hero_link, Color(color, alpha * 0.32), 1.0)
	canvas.draw_rect(plate, Color(0.026, 0.016, 0.058, alpha * 0.86), true)
	# Barra de cor na esquerda + fio de luz em cima: a "moldura" inteira da placa
	# é só isto.
	canvas.draw_rect(Rect2(plate.position, Vector2(2.5, plate.size.y)), Color(color, alpha * 0.95), true)
	canvas.draw_rect(Rect2(plate.position, Vector2(plate.size.x, 1.0)), Color(color, alpha * 0.30), true)
	var text_x := plate.position.x + 4.0 + REVEAL_PLATE_PAD.x
	var cursor_y := plate.position.y + REVEAL_PLATE_PAD.y + tag_size.y - 1.0
	var tag_color: Color = REVEAL_BLUFF_COLOR if bool(entry.get("bluff", false)) else color
	canvas.draw_string(font, Vector2(text_x, cursor_y), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, REVEAL_TAG_FONT, Color(tag_color, alpha * 0.82))
	cursor_y += verb_size.y + 1.0
	# Sombra dura de 1px atrás do verbo: mesmo com o véu, ele às vezes cai em
	# cima da arte clara de uma torre.
	canvas.draw_string(font, Vector2(text_x + 1.0, cursor_y + 1.0), verb, HORIZONTAL_ALIGNMENT_LEFT, -1, REVEAL_VERB_FONT, Color(0.0, 0.0, 0.0, alpha * 0.55))
	canvas.draw_string(font, Vector2(text_x, cursor_y), verb, HORIZONTAL_ALIGNMENT_LEFT, -1, REVEAL_VERB_FONT, Color(1.0, 0.97, 0.87, alpha))
	cursor_y += sub_size.y + 2.0
	if not sub.is_empty():
		# O TIPO da torre é leitura rápida: fonte quase do tamanho do verbo e sombra dura de…
		# ver docs/notas/rendering__render_reveal.md#blink-delta
		var blink_delta: float = absf(ea - REVEAL_SUB_BLINK_AT)
		var sub_blink: float = clampf(1.0 - blink_delta / REVEAL_SUB_BLINK_HALF_WIDTH, 0.0, 1.0)
		var sub_color: Color = color.lerp(Color(1.0, 1.0, 1.0), sub_blink * 0.75)
		canvas.draw_string(font, Vector2(text_x + 1.0, cursor_y + 1.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, REVEAL_SUB_FONT, Color(0.0, 0.0, 0.0, alpha * 0.55))
		canvas.draw_string(font, Vector2(text_x, cursor_y), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, REVEAL_SUB_FONT, Color(sub_color, alpha))

func _rect_hits_any(rect: Rect2, others: Array[Rect2]) -> bool:
	for other in others:
		if rect.grow(3.0).intersects(other):
			return true
	return false
