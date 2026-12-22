extends Control
## feint_tally_fx.gd — o EFEITO da FICHA DO RIVAL (2026-09-23): quando um blefe
## se resolve, a máscara ESTOURA grande no lugar dele, VOA até o número daquele
## time na dock e o número PULSA. O número só sobe quando ela pousa.
## ver docs/notas/ui__feint_tally_fx.md#cabecalho

const TUNING = preload("res://tuning/feint_tally_tuning.tres")
const MASK := preload("res://ui/icones/botoes_ui/acao_feint.png")
const FeintTallyRow = preload("res://scripts/ui/feint_tally_row.gd")
## Teto de máscaras no ar. Passou disso o número sobe direto, sem voo.
const MAX_FLIGHTS := 4

var game: Node2D
## A caixa do relógio (MatchClockDock): sabe onde fica o número de cada time.
var dock: Control
## Quantas mentiras de cada time a dock já MOSTRA — as que estão voando não.
var _seen := {"blue": 0, "red": 0}
## Máscaras no ar: {team, cell, start_ms}. start_ms -1 = esperando a vez.
var _flights: Array = []
## Anéis de pouso: {pos, start_ms}.
var _rings: Array = []
## Relógio de parede do último pouso de cada time (-1 = sem pulso).
var _landed_ms := {"blue": -1, "red": -1}
## Houve desenho no quadro anterior? Garante o quadro de limpeza.
var _drew := false


## Começa mostrando o que já existe: nada voa por mentira antiga.
func setup() -> void:
	var record = game.bluff_record
	if record == null:
		return
	for team in _seen:
		_seen[team] = int(record.lies(team))


## Uma vez por quadro, do MatchClockDock._process. Parado não custa nada além
## de ler dois números.
## ver docs/notas/ui__feint_tally_fx.md#tick
func tick() -> void:
	var record = game.bluff_record
	if record == null:
		return
	var now := Time.get_ticks_msec()
	for team in ["blue", "red"]:
		_watch(team, int(record.lies(team)), record.last_cell(team))
	_start_waiting(now)
	_land_arrived(now)
	var active: bool = not _flights.is_empty() or not _rings.is_empty() \
		or pulse("blue") >= 0.0 or pulse("red") >= 0.0
	if active or _drew:
		queue_redraw()
	_drew = active


## O número que a dock deve MOSTRAR agora pra este time.
func shown(team: String) -> int:
	return int(_seen.get(team, 0))


## Progresso 0..1 do pulso do número deste time, ou -1 se não está pulsando.
func pulse(team: String) -> float:
	var landed: int = int(_landed_ms.get(team, -1))
	if landed < 0:
		return -1.0
	var t: float = float(Time.get_ticks_msec() - landed) / 1000.0 / maxf(TUNING.pulse_seconds, 0.01)
	return t if t < 1.0 else -1.0


func _watch(team: String, real: int, cell: Vector2i) -> void:
	# O retrato pode voltar atrás (rebobinada do cliente): acompanha sem efeito.
	if real < shown(team):
		_seen[team] = real
		_flights = _flights.filter(func(f): return str(f.team) != team)
		return
	while real > shown(team) + _flying(team):
		if not TUNING.enabled or _flights.size() >= MAX_FLIGHTS:
			_seen[team] = real - _flying(team)
			return
		_flights.append({"team": team, "cell": cell, "start_ms": -1})


func _flying(team: String) -> int:
	var n := 0
	for f in _flights:
		if str(f.team) == team:
			n += 1
	return n


## Solta as máscaras que estão esperando: depois da cena do cancelamento, e uma
## de cada vez por time (a 2ª só estoura quando a 1ª já partiu).
func _start_waiting(now: int) -> void:
	# A cena do golpe (investida + "ERA FEINT!") congela com estes dois tipos.
	if TUNING.wait_cancel_scene and game.freeze_until_ms > 0 and str(game.freeze_kind) in ["dash", "cancel"]:
		return
	var gap_ms := int((TUNING.pop_seconds + TUNING.hold_seconds) * 1000.0)
	var last_start := {"blue": -1, "red": -1}
	for f in _flights:
		var team := str(f.team)
		if int(f.start_ms) >= 0:
			last_start[team] = maxi(int(last_start[team]), int(f.start_ms))
			continue
		if int(last_start[team]) >= 0 and now - int(last_start[team]) < gap_ms:
			continue
		f["start_ms"] = now
		last_start[team] = now


func _land_arrived(now: int) -> void:
	var total_ms := int(_total_seconds() * 1000.0)
	var keep: Array = []
	for f in _flights:
		if int(f.start_ms) >= 0 and now - int(f.start_ms) >= total_ms:
			var team := str(f.team)
			_seen[team] = shown(team) + 1
			_landed_ms[team] = now
			_rings.append({"pos": _target(team), "start_ms": now})
		else:
			keep.append(f)
	_flights = keep
	var ring_ms := int(TUNING.ring_seconds * 1000.0)
	_rings = _rings.filter(func(r): return now - int(r.start_ms) < ring_ms)


func _total_seconds() -> float:
	return TUNING.pop_seconds + TUNING.hold_seconds + TUNING.fly_seconds


## Onde a máscara pousa: o ícone do time na caixa do relógio (tela).
func _target(team: String) -> Vector2:
	return dock.feint_icon_global(team) if dock != null else size * 0.5


## Onde o blefe estava, em tela. Sem célula, nasce no meio da tela.
func _source(cell: Vector2i) -> Vector2:
	if cell.x < 0 or not game._valid_cell(cell):
		return get_viewport_rect().size * 0.5
	return game.get_global_transform_with_canvas() * game._cell_to_pos(cell)


func _draw() -> void:
	var now := Time.get_ticks_msec()
	var cyan: Color = ActionButtonAccent.color_for("feint")
	for r in _rings:
		_draw_ring(r.pos, float(now - int(r.start_ms)) / 1000.0, TUNING.ring_radius * 0.5, cyan)
	for f in _flights:
		if int(f.start_ms) < 0:
			continue
		_draw_flight(f, float(now - int(f.start_ms)) / 1000.0, cyan)


## ver docs/notas/ui__feint_tally_fx.md#draw-flight
func _draw_flight(f: Dictionary, t: float, cyan: Color) -> void:
	var src := _source(f.cell)
	var dst := _target(str(f.team))
	var pop: float = _back_out(clampf(t / maxf(TUNING.pop_seconds, 0.01), 0.0, 1.0))
	var travel: float = clampf((t - TUNING.pop_seconds - TUNING.hold_seconds) / maxf(TUNING.fly_seconds, 0.01), 0.0, 1.0)
	var eased: float = travel * travel * (3.0 - 2.0 * travel)
	var side: float = lerpf(TUNING.pop_px * pop, FeintTallyRow.ICON_PX, eased)
	var pos: Vector2 = src.lerp(dst, eased)
	pos.y -= sin(eased * PI) * TUNING.arc
	# Parada, ela respira: não é adesivo colado na tela.
	if travel <= 0.0:
		pos.y += sin(t * 9.0) * 3.0
	_draw_ring(src, t, TUNING.ring_radius, cyan)
	var halo := cyan
	halo.a = TUNING.halo_alpha * (1.0 - eased)
	if halo.a > 0.01:
		draw_circle(pos, side * 0.62, halo)
	if side > 0.5:
		draw_texture_rect(MASK, Rect2(pos - Vector2(side, side) * 0.5, Vector2(side, side)), false)


func _draw_ring(center: Vector2, t: float, radius: float, cyan: Color) -> void:
	var k: float = t / maxf(TUNING.ring_seconds, 0.01)
	if k >= 1.0:
		return
	var color := cyan
	color.a = 1.0 - k
	var grow: float = 1.0 - pow(1.0 - k, 3.0)
	draw_arc(center, maxf(radius * grow, 1.0), 0.0, TAU, 48, color, maxf(TUNING.ring_width * (1.0 - k * 0.6), 1.0))


## Passa do ponto e volta (ease-out-back): é o que faz o estouro BATER.
static func _back_out(x: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)
