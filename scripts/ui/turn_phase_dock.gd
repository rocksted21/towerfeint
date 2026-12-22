extends Control
class_name TurnPhaseDock
## turn_phase_dock.gd — a FASE DO TURNO contada pelos próprios docks
## (2026-09-06, 2ª passada). Substitui a placa TurnPhaseBanner, que morava no
## meio do topo do tabuleiro.
## ver docs/notas/ui__turn_phase_dock.md#cabecalho

const TUNING: TurnPhaseDockTuning = preload("res://tuning/turn_phase_dock_tuning.tres")
const VisualTheme = preload("res://scripts/data/visual_theme.gd")

## Quantos pontos por canto arredondado. 5 já basta pra não ver o polígono num
## raio de 8px.
const CORNER_STEPS := 5

var game: Node2D


static func build(match_node: Node2D, hud: CanvasLayer) -> TurnPhaseDock:
	var node := TurnPhaseDock.new()
	node.name = "TurnPhaseDock"
	node.game = match_node
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(node)
	# Depois do add_child: sem pai na árvore o preset não tem retângulo de
	# referência pra resolver (o pai é um CanvasLayer, então a referência é o
	# viewport) e o nó nasceria com size zero.
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	return node


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if game == null or game.turn_phase == null or game.hud == null:
		return
	var phase: TurnPhase = game.turn_phase
	# SÓ COMBATE: não há janela pra medir — a moldura não aparece (ver live_orders.gd).
	if phase.combat_only():
		return
	var color: Color = VisualTheme.RED if game._local_build_team() == "red" else VisualTheme.BLUE
	var deciding: bool = phase.deciding()
	# A moldura mede a JANELA INTEIRA, não só a parte em que o dock está solto: durante a…
	# ver docs/notas/ui__turn_phase_dock.md#fraction
	var fraction: float = phase.decision_fraction_left() if deciding else 1.0
	var alpha: float = TUNING.combat_alpha
	if deciding:
		alpha = 1.0 if phase.planning_open() else TUNING.read_alpha
	# BANCO DE TEMPO (ver scripts/match/decision_bank.gd): a moldura mede o
	# prazo PESSOAL deste jogador, e o trecho do banco vai em ouro.
	var bank: DecisionBank = game.decision_bank
	var banked: bool = deciding and bank != null and bank.enabled()
	var bank_fraction := 0.0
	var bank_color: Color = TUNING.bank_color
	if banked:
		var local: String = game._local_build_team()
		var total: float = bank.personal_total(local)
		fraction = clampf(bank.personal_left(local) / total, 0.0, 1.0) if total > 0.0 else 0.0
		bank_fraction = bank.personal_bank_fraction(local)
		if bank.spending(local):
			var wave: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * TUNING.bank_spending_pulse_hz)
			bank_color = TUNING.bank_color.lerp(TUNING.bank_spending_color, 0.55 + 0.45 * wave)
	# QUATRO molduras desde que a dock quebrou em duas (ver DockFrames): o relógio corre…
	# ver docs/notas/ui__turn_phase_dock.md#bloco-3
	var radius: float = _timer_radius()
	for rect in _timer_rects():
		if banked:
			_draw_frame_banked(rect, fraction, bank_fraction, Color(color, alpha), Color(bank_color, alpha), radius)
		else:
			_draw_frame(rect, fraction if deciding else 1.0, Color(color, alpha), radius)
	if not deciding:
		_draw_interrupt_pulse()
	_draw_build_call_pulse()


## Onde o relógio corre: as molduras das docks, ou — sem dock (anel no
## tabuleiro, ver board_ring.gd) — a borda da TELA inteira.
func _timer_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for frame in DockFrames.all(game.hud):
		out.append(_local_rect(frame))
	if out.is_empty() and _dockless():
		var rect: Rect2 = game.board_ring.timer_rect()
		rect.position -= global_position
		out.append(rect)
	return out


func _timer_radius() -> float:
	return game.board_ring.tuning().timer_corner_radius if _dockless() else TUNING.corner_radius


func _dockless() -> bool:
	return game.board_ring != null and game.board_ring.active()


## Moldura de um dock. `fraction` 1.0 desenha o perímetro inteiro; 0.4 desenha
## só os primeiros 40% dele a partir do topo, no sentido horário.
func _draw_frame(rect: Rect2, fraction: float, color: Color, radius: float = -1.0) -> void:
	if color.a <= 0.01 or fraction <= 0.0:
		return
	var half: float = TUNING.border_width * 0.5
	var path := _perimeter(rect.grow(-half), radius if radius >= 0.0 else TUNING.corner_radius)
	_draw_partial(path, fraction, color, TUNING.border_width)


## Moldura em DOIS trechos: [0, bank_fraction] é o banco (ouro), o resto são os
## segundos normais (cor do time). Os dois esvaziam pelo FIM, então o ouro é o
## último a sumir — exatamente a ordem em que o tempo é gasto.
func _draw_frame_banked(rect: Rect2, fraction: float, bank_fraction: float, color: Color, bank_color: Color, radius: float = -1.0) -> void:
	if fraction <= 0.0:
		return
	var half: float = TUNING.border_width * 0.5
	var path := _perimeter(rect.grow(-half), radius if radius >= 0.0 else TUNING.corner_radius)
	var gold_end: float = minf(fraction, bank_fraction)
	if gold_end > 0.0 and bank_color.a > 0.01:
		_draw_partial_range(path, 0.0, gold_end, bank_color, TUNING.border_width)
	if fraction > bank_fraction and color.a > 0.01:
		_draw_partial_range(path, bank_fraction, fraction, color, TUNING.border_width)


## O único botão vivo da batalha (ver TurnPhase.can_interrupt). Só pulsa quando
## ele PODE ser usado agora — piscar um botão que não faz nada seria mentira.
func _draw_interrupt_pulse() -> void:
	if not game.turn_phase.can_interrupt():
		return
	_draw_button_pulse(game.buttons.get("interrupt"))


## A torre da dock que a placa RITUAL DE TORRE manda tocar pisca IGUAL ao
## INTERROMPER — só enquanto a placa está no ar (2026-09-23). Tocou nela, a
## mira arma, a placa some e o pulso junto (ver FirstMatchCoach.build_call_active).
func _draw_build_call_pulse() -> void:
	var coach = game.first_match_coach
	if coach == null or not coach.build_call_active():
		return
	# feint_bluff_slot = o 1º de prep_slots, a torre base que a aula libera.
	_draw_button_pulse(game.tower_slot_buttons.get(coach.feint_bluff_slot()))


## A moldura pulsante + halo em volta de um botão da dock.
func _draw_button_pulse(button: Button) -> void:
	if button == null or not button.visible:
		return
	var wave: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * TUNING.interrupt_pulse_hz)
	var alpha: float = lerpf(TUNING.interrupt_alpha_min, TUNING.interrupt_alpha_max, wave)
	var rect: Rect2 = _local_rect(button).grow(TUNING.interrupt_padding)
	# HALO PRIMEIRO, de fora pra dentro: os anéis externos são a parte fraca e têm que…
	# ver docs/notas/ui__turn_phase_dock.md#bloco-4
	for i in TUNING.interrupt_glow_passes:
		var step: float = float(i + 1)
		var halo_alpha: float = alpha * TUNING.interrupt_glow_alpha / step
		if halo_alpha <= 0.01:
			break
		var halo_rect: Rect2 = rect.grow(TUNING.interrupt_glow_spread * step)
		_draw_partial(_perimeter(halo_rect, TUNING.corner_radius), 1.0,
			Color(VisualTheme.RED, halo_alpha), TUNING.interrupt_border_width)
	var path := _perimeter(rect, TUNING.corner_radius)
	_draw_partial(path, 1.0, Color(VisualTheme.RED, alpha), TUNING.interrupt_border_width)


## Retângulo de um nó da HUD no espaço de desenho DESTE nó. Hoje ele cobre a
## tela inteira a partir de (0,0), então a conta é identidade — existe pra que
## mover/aninhar este nó um dia não desloque silenciosamente todas as molduras.
func _local_rect(node: Control) -> Rect2:
	var rect: Rect2 = node.get_global_rect()
	rect.position -= global_position
	return rect


## Contorno do retângulo como lista de pontos, COMEÇANDO no meio da aresta de cima e…
## ver docs/notas/ui__turn_phase_dock.md#perimeter
func _perimeter(rect: Rect2, radius: float) -> PackedVector2Array:
	var r: float = clampf(radius, 0.0, minf(rect.size.x, rect.size.y) * 0.5)
	var left: float = rect.position.x
	var top: float = rect.position.y
	var right: float = rect.end.x
	var bottom: float = rect.end.y
	var points := PackedVector2Array()
	points.append(Vector2((left + right) * 0.5, top))
	points.append(Vector2(right - r, top))
	_append_corner(points, Vector2(right - r, top + r), r, -PI * 0.5, 0.0)
	points.append(Vector2(right, bottom - r))
	_append_corner(points, Vector2(right - r, bottom - r), r, 0.0, PI * 0.5)
	points.append(Vector2(left + r, bottom))
	_append_corner(points, Vector2(left + r, bottom - r), r, PI * 0.5, PI)
	points.append(Vector2(left, top + r))
	_append_corner(points, Vector2(left + r, top + r), r, PI, PI * 1.5)
	points.append(Vector2((left + right) * 0.5, top))
	return points


func _append_corner(points: PackedVector2Array, center: Vector2, radius: float, from_angle: float, to_angle: float) -> void:
	if radius <= 0.0:
		return
	for step in range(1, CORNER_STEPS + 1):
		var angle: float = lerpf(from_angle, to_angle, float(step) / float(CORNER_STEPS))
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)


## Desenha os primeiros `fraction` do caminho. O último segmento é cortado no
## meio (interpolado) em vez de entrar inteiro — sem isso a moldura andaria aos
## trancos de canto em canto, e o que se quer é um relógio, não um contador.
func _draw_partial(path: PackedVector2Array, fraction: float, color: Color, width: float) -> void:
	_draw_partial_range(path, 0.0, fraction, color, width)


## O trecho do caminho entre `from_fraction` e `to_fraction` (0..1 do
## comprimento total), com as duas pontas interpoladas dentro do segmento.
func _draw_partial_range(path: PackedVector2Array, from_fraction: float, to_fraction: float, color: Color, width: float) -> void:
	if path.size() < 2:
		return
	var total := 0.0
	for i in range(path.size() - 1):
		total += path[i].distance_to(path[i + 1])
	var start: float = total * clampf(from_fraction, 0.0, 1.0)
	var stop: float = total * clampf(to_fraction, 0.0, 1.0)
	if stop <= start:
		return
	var walked := 0.0
	for i in range(path.size() - 1):
		var from: Vector2 = path[i]
		var to: Vector2 = path[i + 1]
		var seg: float = from.distance_to(to)
		if seg <= 0.0:
			continue
		var seg_start: float = walked
		var seg_end: float = walked + seg
		walked = seg_end
		if seg_end <= start:
			continue
		if seg_start >= stop:
			return
		var a: Vector2 = from if start <= seg_start else from.lerp(to, (start - seg_start) / seg)
		var b: Vector2 = to if stop >= seg_end else from.lerp(to, (stop - seg_start) / seg)
		draw_line(a, b, color, width)
