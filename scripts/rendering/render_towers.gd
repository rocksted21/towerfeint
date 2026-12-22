extends RefCounted
class_name RenderTowers
## render_towers.gd — camada das TORRES (quebra de match_renderer.gd,
## 2026-09-09). A torre em si e tudo que se pendura nela: marcas de selo,
## contagem regressiva da profanação, o X e a barra do APAGÃO, os selos de
## buff no pé, a dica da Forja e o selo de "evolução confirmada".
## ver docs/notas/rendering__render_towers.md#cabecalho
var game: Node2D
var core: MatchRenderer

func _init(match_node: Node2D, renderer: MatchRenderer) -> void:
	game = match_node
	core = renderer

## Cinza da relíquia SEM dono nenhum ainda.
## ver docs/notas/rendering__render_towers.md#neutral-flag-gray
const NEUTRAL_FLAG_GRAY := Color("5f5f68")

## Devolve {"team":.., "ratio":..} se AZUL ou VERMELHO tem um ritual de captura
## (real ou feint_capture) mirando esta célula agora, ou {} se não. ratio = 0..1
## junto com a barra do CastRing.
func _capture_progress_for_cell(cell: Vector2i) -> Dictionary:
	for team in ["blue", "red"]:
		var project: Dictionary = game.blue_project if team == "blue" else game.red_project
		if project.is_empty() or project.get("target", Vector2i(-1, -1)) != cell:
			continue
		var ptype: String = project.get("type", "")
		if ptype == "capture" or ptype == "feint_capture":
			return {"team": team, "ratio": game.ritual_system._project_progress_ratio(project, true)}
	return {}

func _draw_forge_capture_hint(canvas: CanvasItem) -> void:
	core.tower_chips.draw_capture_hint(canvas)

func _draw_first_tower_upgrade_hint(canvas: CanvasItem) -> void:
	core.tower_chips.draw_upgrade_hint(canvas)

## Anel pulsando na base da torre entre o clique em "Upgrade Lvl N" (que sela a ordem…
## ver docs/notas/rendering__render_towers.md#draw-upgrade-confirmed-badge
func _draw_upgrade_confirmed_badge(cell: Vector2i, tower_pos: Vector2) -> void:
	var owner_color: Color
	if _order_pending_real_upgrade(cell, "blue"):
		owner_color = game.BLUE
	elif _order_pending_real_upgrade(cell, "red"):
		owner_color = game.RED
	else:
		return
	# Sem texto: o anel pulsando na base já lê como "algo tá pra acontecer aqui".
	var pulse := 0.65 + 0.35 * sin(game.animation_clock * 6.0)
	game.draw_arc(tower_pos, 20.0, 0.0, TAU, 28, Color(owner_color.r, owner_color.g, owner_color.b, pulse), 2.4)

func _order_pending_real_upgrade(cell: Vector2i, team: String) -> bool:
	# `queued_order` é a ordem selada de quem está OLHANDO esta tela — o azul no
	# solo/host, o vermelho no cliente online. Era "blue" fixo, então o anel
	# nunca aparecia pro cliente.
	var local_team: String = game._local_build_team()
	var queued: Dictionary = game.queued_order if team == local_team else {}
	if team == local_team and not queued.is_empty() and game.order_sealed and queued.get("type", "") == "upgrade" and queued.get("target", Vector2i(-1, -1)) == cell:
		return true
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	if not active.is_empty() and active.get("type", "") == "upgrade" and active.get("target", Vector2i(-1, -1)) == cell:
		return true
	return false

## Iconografia de buff na BASE da torre.
## ver docs/notas/rendering__render_towers.md#bloco-4

## Ponto de entrada da camada de selos (tower_badge_layer.gd), desenhando no…
## ver docs/notas/rendering__render_towers.md#bloco-5

## "SELADA N" + X dourado nas torres desligadas (Blackout / Profanar) e o anel…
## ver docs/notas/rendering__render_towers.md#blackout-x-color
const BLACKOUT_X_COLOR := Color("ff5b5b")

func _draw_sealed_tower_marks(canvas: CanvasItem) -> void:
	var surto_marked: Dictionary = {}
	for target in game.arcane_surto_pending:
		for cluster_cell in game.tower_system._surto_cluster(target):
			surto_marked[cluster_cell] = true
	# APAGÃO TOTAL em vigor: X sem o rótulo "SELADA N" — o apagão dura 1 turno, contar…
	# ver docs/notas/rendering__render_towers.md#blackout-pulse
	var blackout_pulse: float = 0.72 + 0.28 * sin(game.animation_clock * 4.2)
	for cell in game.towers:
		# Torre marchando (TowerMarch): nada de marca no platô vazio.
		if game.tower_march != null and game.tower_march.marching(cell):
			continue
		var slot: String = game.tower_system._tower_slot(cell)
		var tower_pos: Vector2 = game.tower_system._tower_visual_position(cell, slot, game.tower_system._tower_level(cell))
		if surto_marked.has(cell) and not game.tower_system._is_tower_disabled(cell):
			var surto_pulse: float = 0.5 + 0.5 * sin(game.animation_clock * 6.0)
			canvas.draw_arc(tower_pos, 15.0, 0.0, TAU, 24, Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, 0.35 + 0.5 * surto_pulse), 2.4 + 1.6 * surto_pulse)
		if game.tower_system._blackout_dims(cell):
			var x_color := Color(BLACKOUT_X_COLOR.r, BLACKOUT_X_COLOR.g, BLACKOUT_X_COLOR.b, blackout_pulse)
			canvas.draw_line(tower_pos + Vector2(-13, -13), tower_pos + Vector2(13, 13), x_color, 3.4)
			canvas.draw_line(tower_pos + Vector2(13, -13), tower_pos + Vector2(-13, 13), x_color, 3.4)
			# Quanto falta pra ESTA torre religar, colada no X — ver
			# _draw_blackout_tower_bar (substituiu a placa do meio do mapa).
			_draw_blackout_tower_bar(tower_pos, cell, canvas)
			continue
		if game.tower_system._is_tower_disabled(cell):
			# X amarelo + contador mínimo "n/N" colado nele — saber quantos
			# turnos faltam pra torre voltar é informação de jogo, mas o rótulo
			# "PROFANADA N" em caixa poluía. Ver _draw_seal_countdown.
			canvas.draw_line(tower_pos + Vector2(-12, -12), tower_pos + Vector2(12, 12), game.GOLD, 3.0)
			canvas.draw_line(tower_pos + Vector2(12, -12), tower_pos + Vector2(-12, 12), game.GOLD, 3.0)
			_draw_seal_countdown(tower_pos, cell, canvas)

## Contador "n/N" da torre PROFANADA/selada, logo abaixo do X.
## ver docs/notas/rendering__render_towers.md#draw-seal-countdown
func _draw_seal_countdown(tower_pos: Vector2, cell: Vector2i, canvas: CanvasItem) -> void:
	var remaining: int = int(game.disabled_towers.get(cell, 0))
	if remaining <= 0:
		return
	var span: int = int(game.disabled_tower_span.get(cell, 0))
	var text: String = str(remaining)
	if span > 0:
		text = "%d/%d" % [clampi(span - remaining + 1, 1, span), span]
	# ÚLTIMO turno do selo (remaining == 1): o número pisca forte pra dizer "é
	# agora" sem texto. Fora disso fica parado em 0.92.
	var alpha := 0.92
	if remaining <= 1:
		alpha = 0.28 + 0.72 * (0.5 + 0.5 * sin(float(game.animation_clock) * 7.0))
	var font := ThemeDB.fallback_font
	var fsize := 7
	var tsize: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
	# y = +10: encaixa o número no "V" de baixo do X (entre as pernas), não
	# pendurado abaixo dele. draw_string ancora pela BASELINE.
	core.prims._draw_outlined_text(tower_pos + Vector2(-tsize.x / 2.0, 10.0), text, fsize, Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, alpha), canvas)

## Marcador do APAGÃO TOTAL (scenes/events/apagao.tscn, célula game.blackout_cell).
## ver docs/notas/rendering__render_towers.md#draw-blackout-marker
func _draw_blackout_marker(canvas: CanvasItem) -> void:
	# Nasce aqui, na primeira vez que a run com apagão precisa dele — null
	# significa "esta run não tem apagão" (game._ensure_blackout_node).
	var node: Node2D = game._ensure_blackout_node()
	if node == null:
		return
	# Não roda em partida simplificada, e some fora da janela de aviso (nada de número na tela na…
	# ver docs/notas/rendering__render_towers.md#warning
	var warning: bool = game.blackout_turns_left <= game.BLACKOUT_WARNING_TURNS
	node.visible = not MatchConfig.simplified_run() and warning and game.arcane_blackout_beats <= 0
	if not node.visible:
		return
	var pos: Vector2 = game._cell_to_pos(game.blackout_cell)
	node.position = pos
	# Urgência 0..1: 0 na primeira virada da janela de aviso, 1 na última.
	var left: int = clampi(game.blackout_turns_left, 1, game.BLACKOUT_WARNING_TURNS)
	var span: float = float(maxi(game.BLACKOUT_WARNING_TURNS - 1, 1))
	var urgency: float = clampf(float(game.BLACKOUT_WARNING_TURNS - left) / span, 0.0, 1.0)
	var speed: float = lerpf(2.6, 10.0, urgency)
	var wave: float = 0.5 + 0.5 * sin(float(game.animation_clock) * speed)
	var flash: float = clampf(game.blackout_flash, 0.0, 1.0)
	# O tile fica sempre 100% opaco (o pulso de opacidade saiu de todos os
	# eventos de mapa). Sobrou o brilho (boost) e a escala (wave).
	var boost: float = 1.0 + 0.9 * flash
	node.modulate = Color(boost, boost, boost, 1.0)
	node.scale = Vector2.ONE * (1.0 + (0.06 + 0.10 * urgency) * wave + 0.4 * flash)
	# O anel vermelho de onda de choque saiu junto com a placa (2026-09-07): era ele o…
	# ver docs/notas/rendering__render_towers.md#bloco-11

## A BARRA DE APAGÃO DE CADA TORRE (2026-09-07, 2ª passada).
## ver docs/notas/rendering__render_towers.md#blackout-bar-width
const BLACKOUT_BAR_WIDTH := 26.0
const BLACKOUT_BAR_HEIGHT := 4.0
## Distância do centro do X até a barra (o X tem 13px de braço).
const BLACKOUT_BAR_OFFSET := 19.0
const BLACKOUT_BAR_BG := Color(0.10, 0.07, 0.12, 0.85)

func _draw_blackout_tower_bar(tower_pos: Vector2, cell: Vector2i, canvas: CanvasItem) -> void:
	var beats_left: int = maxi(game.arcane_blackout_beats, 0)
	if beats_left <= 0:
		return
	var total_beats: int = maxi(game.arcane_blackout_total_beats, 1)
	var seconds_left: float = float(beats_left - 1) * game.BEAT_LENGTH + game.beat_left
	var total_seconds: float = float(total_beats) * game.BEAT_LENGTH
	seconds_left = clampf(seconds_left, 0.0, total_seconds)
	var remaining: float = 1.0
	if total_seconds > 0.0:
		remaining = clampf(seconds_left / total_seconds, 0.0, 1.0)
	# NORTE = metade de cima do tabuleiro (as fileiras do vermelho). A barra vai
	# pra BAIXO do X lá, e pra CIMA do X nas torres do sul.
	var north: bool = float(cell.y) < float(game.ROWS) * 0.5
	var y: float = tower_pos.y + (BLACKOUT_BAR_OFFSET if north else -BLACKOUT_BAR_OFFSET)
	var left: float = tower_pos.x - BLACKOUT_BAR_WIDTH * 0.5
	canvas.draw_rect(Rect2(left, y, BLACKOUT_BAR_WIDTH, BLACKOUT_BAR_HEIGHT), BLACKOUT_BAR_BG)
	if remaining > 0.0:
		canvas.draw_rect(
			Rect2(left, y, BLACKOUT_BAR_WIDTH * remaining, BLACKOUT_BAR_HEIGHT),
			BLACKOUT_X_COLOR
		)

## Ponto de entrada da camada de selos (tower_badge_layer.gd).
## ver docs/notas/rendering__render_towers.md#draw-tower-buff-badges
func _draw_tower_buff_badges(canvas: CanvasItem) -> void:
	core.tower_badges.draw_all(canvas, _tower_badge_focus_cell())

## Qual torre (se alguma) está em FOCO agora — a que mostra os selos de buff e
## acende a fileira de identidade. Prioridade pro menu de clique aberto (celular,
## sem hover); sem menu, no desktop, é a célula sob o mouse. {-1,-1} = nenhuma.
func _tower_badge_focus_cell() -> Vector2i:
	if game.tower_menu != null and game.tower_menu.visible and game.towers.has(game.tower_menu_target):
		return game.tower_menu_target
	if game._has_touchscreen or game.game_over or not game.capture_contest.is_empty():
		return Vector2i(-1, -1)
	if not game.selected_action.is_empty():
		return Vector2i(-1, -1)
	if game.match_ui != null and game.match_ui._mouse_is_over_ui():
		return Vector2i(-1, -1)
	var hover_cell: Vector2i = game._resolve_cell(game._world_to_cell(game.get_global_mouse_position()))
	if game.towers.has(hover_cell):
		return hover_cell
	return Vector2i(-1, -1)

func _draw_tower(pos: Vector2, owner: String) -> void:
	var color: Color = game.BLUE if owner == "blue" else game.RED if owner == "red" else game.NEUTRAL
	game.draw_circle(pos, 16, Color(color.r, color.g, color.b, 0.20))
	game.draw_rect(Rect2(pos - Vector2(8, 10), Vector2(16, 20)), Color("2c2238"), true)
	game.draw_rect(Rect2(pos - Vector2(8, 10), Vector2(16, 20)), color, false, 2.6)
	game.draw_circle(pos + Vector2(0, -10), 4.6, color)
	var cell: Vector2i = game._world_to_cell(pos)
	if game.captured_towers.has(cell):
		# Losango dourado: a posse já está na cor da torre; isto deixa explícito
		# que ela era neutra e foi conquistada, não construída.
		game.draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -22), pos + Vector2(6, -16), pos + Vector2(0, -10), pos + Vector2(-6, -16)]), game.GOLD)
	if game.tower_system._is_tower_disabled(cell):
		# X amarelo + contador mínimo "n/N" (ver _draw_seal_countdown e o gêmeo
		# em _draw_sealed_tower_marks).
		game.draw_line(pos + Vector2(-12, -12), pos + Vector2(12, 12), game.GOLD, 3.0)
		game.draw_line(pos + Vector2(12, -12), pos + Vector2(-12, 12), game.GOLD, 3.0)
		_draw_seal_countdown(pos, cell, game)
