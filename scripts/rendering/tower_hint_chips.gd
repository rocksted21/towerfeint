extends RefCounted
## tower_hint_chips.gd — os avisos que ficam PENDURADOS numa torre, agora como
## SELO DE CANTO em vez de palavra (2026-09-05).
## ver docs/notas/rendering__tower_hint_chips.md#cabecalho

const TUNING: TowerBadgeTuning = preload("res://tuning/tower_badge_tuning.tres")

var game: Node2D
var _icon_cache: Dictionary = {}


func _init(match_node: Node2D) -> void:
	game = match_node


## Pisco em tempo REAL (Time.get_ticks_msec), não pelo animation_clock: a
## pausa da revelação põe Engine.time_scale em 0 e o relógio de animação para
## — o aviso ficaria congelado justo na tela em que o jogador está lendo.
func _blink() -> float:
	return TUNING.chip_blink_min + (1.0 - TUNING.chip_blink_min) * absf(sin(float(Time.get_ticks_msec()) * TUNING.chip_blink_speed))


## Canto superior direito da torre, preso dentro do tabuleiro (a Forja fica na
## fileira de cima e uma torre pode nascer colada na borda direita — mesma
## trava que os rótulos de mundo usam).
func _chip_anchor(cell: Vector2i, scale: float = 1.0) -> Vector2:
	var slot: String = game.tower_system._tower_slot(cell)
	var foot: Vector2 = game.tower_system._tower_visual_position(cell, slot, game.tower_system._tower_level(cell))
	var anchor: Vector2 = foot + TUNING.chip_offset
	var margin: float = maxf(TUNING.chip_radius, TUNING.chip_aura_radius) * scale + 2.0
	# Presa na TELA, não no retângulo do tabuleiro (2026-09-05).
	# ver docs/notas/rendering__tower_hint_chips.md#view
	var view: Rect2 = game.renderer.visible_world_rect()
	anchor.x = clampf(anchor.x, margin, float(game.COLS) * float(game.CELL) - margin)
	anchor.y = clampf(anchor.y, view.position.y + margin, view.end.y - margin)
	return anchor


## Chapa redonda escura + anel colorido. É o molde dos dois selos — o que muda
## de um pro outro é só o que se desenha dentro.
func _draw_plate(canvas: CanvasItem, center: Vector2, color: Color, alpha: float, scale: float = 1.0) -> void:
	if not TUNING.chip_plate_enabled:
		return
	var plate: Color = TUNING.chip_plate_color
	var r: float = TUNING.chip_radius * scale
	canvas.draw_circle(center, r, Color(plate.r, plate.g, plate.b, plate.a * alpha))
	canvas.draw_arc(center, r, 0.0, TAU, 28, Color(color.r, color.g, color.b, alpha), TUNING.chip_ring_width * scale)

## A AURA na cor do dono atrás do ícone: círculos concêntricos do maior (quase…
## ver docs/notas/rendering__tower_hint_chips.md#draw-aura
func _draw_aura(canvas: CanvasItem, center: Vector2, color: Color, alpha: float, scale: float) -> void:
	var steps: int = maxi(1, TUNING.chip_aura_steps)
	var outer: float = TUNING.chip_aura_radius * scale
	for i in range(steps):
		var t: float = float(i) / float(steps)
		var r: float = outer * (1.0 - TUNING.chip_aura_falloff * t)
		# Quadrático: os anéis de fora quase somem e a luz se concentra na
		# silhueta do ícone, que é o que faz ler como brilho e não como disco.
		var strength: float = pow(t + 1.0 / float(steps), 2.0)
		canvas.draw_circle(center, r, Color(color.r, color.g, color.b, alpha * TUNING.chip_aura_alpha * strength / float(steps) * 2.2))

## A flâmula saindo do anel, apontando pro lado do dono. `direction` é -1
## (azul, que mora à esquerda do mapa) ou +1 (vermelho, à direita); 0 não
## desenha nada — relíquia sem dono não tem lado pra apontar.
func _draw_pennant(canvas: CanvasItem, center: Vector2, color: Color, alpha: float, scale: float, direction: float) -> void:
	if not TUNING.pennant_enabled or is_zero_approx(direction):
		return
	var r: float = TUNING.chip_radius * scale
	var half: float = TUNING.pennant_half_height * scale
	var reach: float = r + TUNING.pennant_length * scale
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(direction * r * 0.72, -half),
		center + Vector2(direction * reach, -half * 0.35),
		center + Vector2(direction * r * 0.72, half * 0.35),
	]), Color(color.r, color.g, color.b, alpha))


## ──────────────────── MARCA DE POSSE DA FORJA ──────────────────── A relíquia…
## ver docs/notas/rendering__tower_hint_chips.md#draw-capture-hint
func draw_capture_hint(canvas: CanvasItem) -> void:
	for cell in game.towers:
		if str(game.towers[cell]) == "neutral" or game.captured_towers.has(cell):
			_draw_forge_marker(canvas, cell)

func _draw_forge_marker(canvas: CanvasItem, cell: Vector2i) -> void:
	var owner: String = str(game.towers.get(cell, "neutral"))
	var color: Color = _team_color(owner)
	var direction: float = _team_direction(owner)
	var scale := 1.0
	var alpha := 1.0
	var bob := 0.0
	var invite = _invite()
	# CAPTURA EM ANDAMENTO (real ou feint_capture — indistinguíveis, é o mesmo
	# mind game da construção): o selo já se veste da cor de quem está tomando,
	# aos poucos, enquanto a barra enche.
	var capturing: Dictionary = game.renderer._capture_progress_for_cell(cell)
	if not capturing.is_empty():
		var ratio: float = capturing.ratio
		var team: String = str(capturing.team)
		scale = lerpf(TUNING.chip_capture_scale, 1.0, ratio)
		alpha = 0.55 + 0.45 * sin(game.animation_clock * 10.0)
		color = color.lerp(_team_color(team), ratio)
		direction = _team_direction(team)
	elif invite != null:
		# O CONVITE (2026-09-25): o selo fica PARADO — o que pisca sempre vira
		# cenário — e só pula/pulsa na janela quando você pode tomar e o ouro paga.
		if invite.capturable.has(cell) and invite.calling():
			scale = invite.pop()
			bob = invite.bob()
	else:
		# PISCA SEMPRE, capturada ou não (2026-09-05, pedido do usuário: "quando terminar de…
		# ver docs/notas/rendering__tower_hint_chips.md#bloco-5
		alpha = _blink()
	# ESTOURO no instante em que a posse troca de mãos — sem texto, só o
	# movimento chamando atenção pro que mudou.
	if game.capture_flag_flashes.has(cell):
		var flash: float = clampf(float(game.capture_flag_flashes[cell]) / float(game.CAPTURE_FLAG_FLASH_SECONDS), 0.0, 1.0)
		scale = 1.0 + 0.7 * flash
		alpha = 1.0
		color = color.lerp(Color.WHITE, flash)
	# SETA DE POSSE no MEIO da relíquia, apontando pro lado do dono (2026-09-13,
	# pedido do usuário). Vem ANTES do selo: fica por baixo do ícone que já
	# estava lá. Módulo à parte — ver scripts/rendering/forge_owner_arrow.gd.
	# Mesma ÂNCORA do selo antigo (_chip_anchor, acima da cabeça do ferreiro):
	# o meio da célula jogava a seta em cima dele (pedido do usuário
	# 2026-09-13: "é pra pôr a seta acima da cabeça, perto de onde estava o
	# ícone antigo").
	var lift := Vector2(0.0, bob)
	ForgeOwnerArrow.draw(canvas, _chip_anchor(cell) + lift, color, direction, alpha)
	# CAPTURANDO: ícone do botão CAPTURAR embaixo da seta (2026-09-15).
	if not capturing.is_empty():
		CaptureProgressGlyph.draw(canvas, _chip_anchor(cell), float(capturing.ratio))

	if not TUNING.forge_chip_enabled:
		return

	var center: Vector2 = _chip_anchor(cell, scale) + lift
	# Ordem: aura, flâmula, chapa, ícone — tudo o que diz DE QUEM É fica atrás
	# do desenho que diz O QUE FAZER.
	_draw_aura(canvas, center, color, alpha, scale)
	_draw_pennant(canvas, center, color, alpha, scale, direction)
	_draw_plate(canvas, center, color, alpha, scale)
	var icon: Texture2D = _action_icon("capture")
	if icon != null:
		var side: float = TUNING.chip_icon_size * scale
		canvas.draw_texture_rect(icon, Rect2(center - Vector2(side, side) * 0.5, Vector2(side, side)), false, Color(1.0, 1.0, 1.0, alpha))

func _team_color(team: String) -> Color:
	if team == "blue":
		return game.BLUE
	if team == "red":
		return game.RED
	return TUNING.chip_neutral_color

## Azul mora em HERO_HOME_BLUE (x=1, lado ESQUERDO do mapa) e vermelho em
## HERO_HOME_RED (x=COLS-2, lado DIREITO) — ver arcane_feint_match.gd. 0 = sem
## dono, sem lado.
func _team_direction(team: String) -> float:
	if team == "blue":
		return -1.0
	if team == "red":
		return 1.0
	return 0.0

func _action_icon(key: String) -> Texture2D:
	var path: String = str(game.ACTION_ICONS.get(key, ""))
	if path == "":
		return null
	if _icon_cache.has(path):
		return _icon_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_icon_cache[path] = tex
	return tex


## ─────────────────────────── EVOLUÍVEL ─────────────────────────── Selo na PRIMEIRA…
## ver docs/notas/rendering__tower_hint_chips.md#draw-upgrade-hint
func draw_upgrade_hint(canvas: CanvasItem) -> void:
	if not TUNING.upgrade_hint_enabled:
		return
	if MatchConfig.simplified_run():
		return
	var invite = _invite()
	if invite != null:
		_draw_evolvable(canvas, invite)
		return
	for team in ["blue", "red"]:
		var cell: Vector2i = game.first_blue_tower_cell if team == "blue" else game.first_red_tower_cell
		if cell == Vector2i(-1, -1):
			continue
		if game.towers.get(cell, "") != team:
			continue
		if game.tower_system._tower_level(cell) > 1:
			continue
		var project: Dictionary = game.ritual_system._project(team)
		if not project.is_empty() and project.get("target", Vector2i(-1, -1)) == cell:
			continue
		var alpha: float = _blink()
		var center: Vector2 = _chip_anchor(cell)
		_draw_plate(canvas, center, game.GOLD, alpha)
		_draw_double_chevron(canvas, center, Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, alpha))


## O CONVITE (2026-09-25): as setas vão em TODA torre sua que o ouro evolui, só
## na janela e pulando; sem ouro ou fora da janela, somem.
func _draw_evolvable(canvas: CanvasItem, invite) -> void:
	if not invite.calling():
		return
	var lift := Vector2(0.0, invite.bob())
	for cell in invite.evolvable:
		if not game.towers.has(cell):
			continue
		var center: Vector2 = _chip_anchor(cell) + lift
		_draw_plate(canvas, center, game.GOLD, 1.0)
		_draw_double_chevron(canvas, center, game.GOLD)


## O convite da tela sem dock, ou null (selos no jeito de antes).
func _invite():
	var ring = game.board_ring
	if ring == null or ring.invite == null or not ring.invite.on():
		return null
	return ring.invite


## Duas setas empilhadas apontando pra cima = "sobe de nível".
## ver docs/notas/rendering__tower_hint_chips.md#draw-double-chevron
func _draw_double_chevron(canvas: CanvasItem, center: Vector2, color: Color) -> void:
	var w: float = TUNING.chip_radius * 0.62
	var h: float = TUNING.chip_radius * 0.40
	var thickness: float = 1.8
	for i in range(2):
		var y: float = center.y + float(i) * (h + 1.6) - h * 0.6
		canvas.draw_polyline(PackedVector2Array([
			Vector2(center.x - w, y + h),
			Vector2(center.x, y),
			Vector2(center.x + w, y + h),
		]), color, thickness)


## ─────────────────────── ORDEM AGENDADA (carimbo) ─────────────────────── Substitui…
## ver docs/notas/rendering__tower_hint_chips.md#draw-schedule-chip
func draw_schedule_chip(canvas: CanvasItem, anchor: Vector2, turns_left: int, waiting: bool) -> void:
	var font := ThemeDB.fallback_font
	var label: String = str(turns_left) if waiting else ""
	var glyph: float = TUNING.schedule_height * 0.46
	var text_size: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, TUNING.schedule_font_size) if label != "" else Vector2.ZERO
	var content: float = glyph + (TUNING.schedule_gap + text_size.x if label != "" else 0.0)
	var width: float = content + TUNING.schedule_pad_x * 2.0
	var pulse: float = 1.0
	if not waiting:
		pulse = 0.72 + 0.28 * absf(sin(float(Time.get_ticks_msec()) * TUNING.schedule_ready_pulse_speed))
	var rect := Rect2(anchor - Vector2(width, TUNING.schedule_height) * 0.5, Vector2(width, TUNING.schedule_height))
	var gold: Color = game.GOLD
	# Sombra dura embaixo em vez de moldura: é o que descola o carimbo do chão
	# sem fechar uma caixa em volta dele.
	canvas.draw_rect(Rect2(rect.position + Vector2(0.0, 1.5), rect.size), Color(0.03, 0.02, 0.06, 0.55 * pulse), true)
	canvas.draw_rect(rect, Color(gold.r, gold.g, gold.b, pulse), true)
	var ink: Color = Color(TUNING.schedule_ink.r, TUNING.schedule_ink.g, TUNING.schedule_ink.b, pulse)
	var cursor: float = rect.position.x + TUNING.schedule_pad_x
	if waiting:
		_draw_hourglass(canvas, Vector2(cursor + glyph * 0.5, anchor.y), glyph, ink)
	else:
		_draw_check(canvas, Vector2(cursor + glyph * 0.5, anchor.y), glyph, ink)
	if label != "":
		cursor += glyph + TUNING.schedule_gap
		var baseline: float = anchor.y + (font.get_ascent(TUNING.schedule_font_size) - font.get_descent(TUNING.schedule_font_size)) * 0.5
		canvas.draw_string(font, Vector2(cursor, baseline), label, HORIZONTAL_ALIGNMENT_LEFT, -1, TUNING.schedule_font_size, ink)


## Dois triângulos ponta com ponta. Em 8px de altura isso lê como ampulheta e
## qualquer desenho mais detalhado viraria borrão.
func _draw_hourglass(canvas: CanvasItem, center: Vector2, size: float, color: Color) -> void:
	var h: float = size * 0.5
	var w: float = size * 0.38
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-w, -h), center + Vector2(w, -h), center,
	]), color)
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-w, h), center + Vector2(w, h), center,
	]), color)
	# As duas tampas, que é o que impede a ampulheta de ler como "X".
	canvas.draw_line(center + Vector2(-w, -h), center + Vector2(w, -h), color, 1.6)
	canvas.draw_line(center + Vector2(-w, h), center + Vector2(w, h), color, 1.6)


func _draw_check(canvas: CanvasItem, center: Vector2, size: float, color: Color) -> void:
	var h: float = size * 0.5
	canvas.draw_polyline(PackedVector2Array([
		center + Vector2(-h * 0.8, 0.0),
		center + Vector2(-h * 0.15, h * 0.62),
		center + Vector2(h * 0.85, -h * 0.7),
	]), color, 2.0)
