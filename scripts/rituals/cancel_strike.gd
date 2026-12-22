extends RefCounted
class_name CancelStrike
## cancel_strike.gd — O GOLPE ATRAVESSANDO O VÃO: o projétil de tribo que sai
## do herói que interrompeu e pousa na barra de cast inimiga no frame exato em
## que ela quebra, mais o estouro na chegada.
## ver docs/notas/rituals__cancel_strike.md#cabecalho

const TUNING: InterruptSceneTuning = preload("res://tuning/interrupt_scene_tuning.tres")

## A forma de cada tribo.
## ver docs/notas/rituals__cancel_strike.md#shape-by-hero
const SHAPE_BY_HERO := {
	"orc": "axe",
	"infernal": "comet",
	"vampire": "crescent",
	"slime": "glob",
}


## O projétil em voo, durante a PREPARAÇÃO. `age` conta do clique.
static func draw_flight(game: Node2D, canvas: CanvasItem, entry: Dictionary, age: float, color: Color) -> void:
	if not TUNING.strike_enabled:
		return
	var t := flight_t(game, age)
	# O corte agora é o IMPACTO, não a chegada: entre o contato e a quebra o voo
	# já terminou (t == 1.0) mas o projétil continua desenhado, parado em cima da
	# barra — é o hit stop (ver stalled_age).
	if t <= 0.0 or age >= game.CANCEL_WINDUP_SECONDS:
		return
	var from := _origin(game, entry)
	var to := _bar_point(game, entry)
	if from == to:
		return
	var shape := _shape_for(game, entry)
	var tint := _tint(game, entry, color)
	if in_hitstop(game, age):
		# GRUDADO NA BARRA. Sem rastro (as cópias atrás congelariam junto e denunciariam que…
		# ver docs/notas/rituals__cancel_strike.md#bloco-3
		_draw_shape(canvas, shape, to, _angle_at(from, to, 1.0), TUNING.strike_size * 1.18, tint, 1.0)
		return
	# RASTRO primeiro (é passado), corpo depois. Mesma gramática do rastro da
	# investida: cópias mais velhas menores e mais apagadas.
	var count: int = maxi(TUNING.strike_trail, 0)
	for i in range(count):
		var lag := float(count - i) / float(count + 1)
		var tt: float = maxf(t - TUNING.strike_trail_spread * lag, 0.0)
		var fade: float = (1.0 - lag) * (1.0 - lag) * TUNING.strike_trail_alpha
		_draw_shape(canvas, shape, _point_at(from, to, tt), _angle_at(from, to, tt), TUNING.strike_size * (1.0 - 0.35 * lag), Color(tint.r, tint.g, tint.b, fade), tt)
	_draw_shape(canvas, shape, _point_at(from, to, t), _angle_at(from, to, t), TUNING.strike_size, tint, t)


## O ESTOURO na chegada: espinhos saindo da barra na cor da tribo. `impact`
## conta do instante da quebra. Curto de propósito — ele existe pra marcar o
## frame do golpe, não pra competir com os cacos que caem logo depois.
static func draw_burst(game: Node2D, canvas: CanvasItem, entry: Dictionary, impact: float, color: Color) -> void:
	if not TUNING.strike_enabled or impact < 0.0 or impact >= TUNING.strike_burst_seconds:
		return
	var t: float = impact / maxf(TUNING.strike_burst_seconds, 0.001)
	var center := _bar_point(game, entry)
	var tint := _tint(game, entry, color)
	var alpha: float = (1.0 - t) * (1.0 - t)
	var radius: float = lerpf(2.0, TUNING.strike_burst_radius, sqrt(t))
	var spikes: int = maxi(TUNING.strike_burst_spikes, 0)
	for i in range(spikes):
		# Ângulos fixos, sem sorteio: o estouro tem que sair IGUAL toda vez —
		# é a assinatura do golpe, não fumaça ambiente. O meio passo de
		# defasagem entre os pares deixa a estrela menos "roda de bicicleta".
		var a: float = TAU * (float(i) + 0.5 * float(i % 2)) / float(spikes)
		var dir := Vector2(cos(a), sin(a))
		# Achatado na vertical: a barra é um objeto largo e baixo, e um estouro
		# redondo perfeito parece explosão de bomba, não coisa quebrando.
		dir.y *= 0.55
		var inner := center + dir * radius * 0.35
		var outer := center + dir * radius
		canvas.draw_line(inner, outer, Color(tint.r, tint.g, tint.b, alpha), lerpf(2.6, 0.8, t))
	# Núcleo branco quentíssimo no primeiro instante, some rápido.
	if t < 0.45:
		var core: float = 1.0 - t / 0.45
		canvas.draw_circle(center, lerpf(5.0, 1.0, t / 0.45), Color(1.0, 0.98, 0.92, 0.75 * core))


## Fração da preparação em que o braço do herói fecha e o projétil sai.
## ver docs/notas/rituals__cancel_strike.md#launch-ratio
static func launch_ratio() -> float:
	return clampf(TUNING.strike_launch_t, 0.05, 0.95) if TUNING.strike_enabled else 1.0


## ─────────────────────────── O HIT STOP ─────────────────────────── Ver…
## ver docs/notas/rituals__cancel_strike.md#bloco-5

## O instante do CONTATO: alguns milissegundos antes da quebra, não nela.
static func contact_age(game: Node2D) -> float:
	return maxf(game.CANCEL_WINDUP_SECONDS - maxf(TUNING.strike_hitstop_seconds, 0.0), 0.001)

## Relógio da preparação com o hit stop embutido: anda normal até o contato, TRAVA no…
## ver docs/notas/rituals__cancel_strike.md#stalled-age
static func stalled_age(game: Node2D, age: float) -> float:
	var contact := contact_age(game)
	if age > contact and age < game.CANCEL_WINDUP_SECONDS:
		return contact
	return age

## Estamos DENTRO do hit stop agora?
static func in_hitstop(game: Node2D, age: float) -> bool:
	return age > contact_age(game) and age < game.CANCEL_WINDUP_SECONDS

## 0 → 1 do voo. Fica em 0 antes do lançamento e chega a 1 no CONTATO — que
## desde 2026-09-05 acontece um tico antes da quebra (ver contact_age), e não
## nela: é nesse vão que o projétil fica parado grudado na barra.
static func flight_t(game: Node2D, age: float) -> float:
	var launch: float = game.CANCEL_WINDUP_DELAY + (game.CANCEL_WINDUP_SECONDS - game.CANCEL_WINDUP_DELAY) * launch_ratio()
	var span: float = maxf(contact_age(game) - launch, 0.001)
	return clampf((stalled_age(game, age) - launch) / span, 0.0, 1.0)


# ─────────────────────────── GEOMETRIA ───────────────────────────

## Sai da altura do PEITO do herói que pagou, não dos pés — arremesso nasce da
## mão. payer_cell vem gravado na marca (ver ritual_system._mark_cancelled_ritual).
static func _origin(game: Node2D, entry: Dictionary) -> Vector2:
	var cell: Vector2i = entry.get("payer_cell", entry.get("target", Vector2i.ZERO))
	return game._cell_to_pos(cell) + Vector2(0.0, TUNING.strike_origin_y)

## O MEIO DA BARRA condenada — o alvo é o ritual, não a torre nem o herói.
## ver docs/notas/rituals__cancel_strike.md#bar-point
static func _bar_point(game: Node2D, entry: Dictionary) -> Vector2:
	# SELO (evoluir/capturar/vender): o golpe acerta o selo que vai rachar.
	if CancelGlyphBreak.applies(entry):
		return CancelGlyphBreak.center(game, entry)
	var origin: Variant = entry.get("origin")
	var base: Vector2 = origin if typeof(origin) == TYPE_VECTOR2 else game._cell_to_pos(entry.get("target", Vector2i.ZERO))
	return base + Vector2(0.0, _bar_center_y(entry))

## Meio da barra de cast, em coordenadas locais da célula.
## ver docs/notas/rituals__cancel_strike.md#bar-center-y
const BAR_CENTER_Y := -31.0
const BADGE_TUNING: TowerBadgeTuning = preload("res://tuning/tower_badge_tuning.tres")

static func _bar_center_y(entry: Dictionary) -> float:
	if bool(entry.get("block_below", false)):
		# +3.0 = metade da altura da barra (CancelScene.BAR_HEIGHT), pra mirar no
		# MEIO dela e não na borda de cima.
		return BADGE_TUNING.ritual_block_below_y + 3.0
	return BAR_CENTER_Y

## Parábola leve entre os dois pontos: reta pura lê como laser, e o que sai da
## mão de alguém tem peso. A altura é fixa em pixels (não proporcional à
## distância) pra um cancelamento colado não virar um arco de catapulta.
static func _point_at(from: Vector2, to: Vector2, t: float) -> Vector2:
	var flat := from.lerp(to, t)
	return flat - Vector2(0.0, sin(t * PI) * TUNING.strike_arc)

## Direção do voo naquele ponto, pra forma apontar pra onde vai (a derivada da
## parábola acima, amostrada — mais curto que derivar na mão e imune a mexer na
## curva depois).
static func _angle_at(from: Vector2, to: Vector2, t: float) -> float:
	var ahead: float = minf(t + 0.04, 1.0)
	var behind: float = maxf(t - 0.04, 0.0)
	return (_point_at(from, to, ahead) - _point_at(from, to, behind)).angle()

static func _shape_for(game: Node2D, entry: Dictionary) -> String:
	var hero: String = game._hero_id_for_team(str(entry.get("payer", "blue")))
	var override := str(TUNING.strike_shape_by_hero.get(hero, ""))
	if not override.is_empty():
		return override
	return str(SHAPE_BY_HERO.get(hero, "bolt"))

## Cor do projétil: a ASSINATURA do herói que interrompeu (o ouro do Orc, o
## laranja do Infernal…), não a cor do time. É o mesmo critério do rastro da
## investida — o golpe é dele, e os dois momentos são o mesmo gesto.
static func _tint(game: Node2D, entry: Dictionary, fallback: Color) -> Color:
	if not TUNING.strike_hero_color:
		return fallback
	return HeroUltimates.color_for(game._hero_id_for_team(str(entry.get("payer", "blue"))))


# ─────────────────────── AS FORMAS DE CADA TRIBO ───────────────────────
# Desenhadas na unha, com o canvas transladado/rodado pro ponto do voo — todas
# em espaço local, olhando pro +x. `spin` é o tempo de voo, pros que giram.

static func _draw_shape(canvas: CanvasItem, shape: String, pos: Vector2, angle: float, size: float, color: Color, spin: float) -> void:
	if color.a <= 0.01 or size <= 0.1:
		return
	match shape:
		"axe": _draw_axe(canvas, pos, angle, size, color, spin)
		"comet": _draw_comet(canvas, pos, angle, size, color)
		"crescent": _draw_crescent(canvas, pos, angle, size, color)
		"glob": _draw_glob(canvas, pos, angle, size, color, spin)
		_: _draw_bolt(canvas, pos, angle, size, color)

## ORC — machado girando (o GIRO DE GUERRA dele, ver HeroUltimates.LOADOUT).
## Gira de verdade em vez de apontar pra frente: é a única forma da lista que
## um guerreiro ARREMESSA, e machado arremessado que não roda parece flutuar.
static func _draw_axe(canvas: CanvasItem, pos: Vector2, _angle: float, size: float, color: Color, spin: float) -> void:
	canvas.draw_set_transform(pos, spin * TAU * 2.2, Vector2.ONE)
	var haft := color.darkened(0.45)
	haft.a = color.a
	canvas.draw_line(Vector2(-size * 0.7, 0.0), Vector2(size * 0.55, 0.0), haft, maxf(size * 0.16, 1.0))
	# Lâmina: um leque nas duas pontas do cabo (machado de guerra, dois gumes).
	for side in [1.0, -1.0]:
		var tip := Vector2(size * 0.55 * side, 0.0)
		canvas.draw_colored_polygon(PackedVector2Array([
			tip + Vector2(-size * 0.16 * side, -size * 0.52),
			tip + Vector2(size * 0.30 * side, -size * 0.20),
			tip + Vector2(size * 0.30 * side, size * 0.20),
			tip + Vector2(-size * 0.16 * side, size * 0.52),
		]), color)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## INFERNAL — cabeça de meteoro com cauda de fogo (a CHUVA DE FOGO dele).
static func _draw_comet(canvas: CanvasItem, pos: Vector2, angle: float, size: float, color: Color) -> void:
	canvas.draw_set_transform(pos, angle, Vector2.ONE)
	# Cauda: triângulo longo pra trás, mais apagado — a brasa que fica no ar.
	var tail := Color(color.r, color.g, color.b, color.a * 0.45)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(-size * 2.4, 0.0),
		Vector2(0.0, -size * 0.46),
		Vector2(0.0, size * 0.46),
	]), tail)
	canvas.draw_circle(Vector2.ZERO, size * 0.5, color)
	canvas.draw_circle(Vector2(size * 0.12, 0.0), size * 0.26, Color(1.0, 0.96, 0.86, color.a))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## VAMPIRA — foice de sangue (a NOITE DE SANGUE dela): uma lua crescente
## afiada, cortando na horizontal.
static func _draw_crescent(canvas: CanvasItem, pos: Vector2, angle: float, size: float, color: Color) -> void:
	canvas.draw_set_transform(pos, angle, Vector2.ONE)
	var points := PackedVector2Array()
	var steps := 9
	# Borda externa (o gume) e volta pela interna, mais rasa — a lua fica fina
	# nas pontas e grossa no meio, que é o que dá o corte.
	for i in range(steps + 1):
		var a: float = lerpf(-PI * 0.62, PI * 0.62, float(i) / float(steps))
		points.append(Vector2(cos(a), sin(a)) * size * 0.78)
	for i in range(steps + 1):
		var a: float = lerpf(PI * 0.62, -PI * 0.62, float(i) / float(steps))
		points.append(Vector2(cos(a) * size * 0.34, sin(a) * size * 0.70))
	canvas.draw_colored_polygon(points, color)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## SLIME — bolha de ácido (a ERUPÇÃO ÁCIDA dele), tremendo no ar e pingando.
static func _draw_glob(canvas: CanvasItem, pos: Vector2, angle: float, size: float, color: Color, spin: float) -> void:
	canvas.draw_set_transform(pos, angle, Vector2.ONE)
	var wobble := 1.0 + 0.18 * sin(spin * 34.0)
	canvas.draw_circle(Vector2.ZERO, size * 0.52 * wobble, color)
	canvas.draw_circle(Vector2(-size * 0.5, size * 0.12), size * 0.2 / wobble, Color(color.r, color.g, color.b, color.a * 0.7))
	canvas.draw_circle(Vector2(size * 0.16, -size * 0.14), size * 0.16, Color(1.0, 1.0, 0.94, color.a * 0.8))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Reserva pra herói sem tribo anotada: um raio arcano, losango com cauda.
static func _draw_bolt(canvas: CanvasItem, pos: Vector2, angle: float, size: float, color: Color) -> void:
	canvas.draw_set_transform(pos, angle, Vector2.ONE)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(size * 0.9, 0.0),
		Vector2(0.0, -size * 0.4),
		Vector2(-size * 1.5, 0.0),
		Vector2(0.0, size * 0.4),
	]), color)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## QUADRO DA POSE DO HERÓI que está interrompendo, em três tempos (ver…
## ver docs/notas/rituals__cancel_strike.md#pose-frame
static func pose_frame(game: Node2D, renderer, character_type: String, age: float) -> int:
	var frames: int = maxi(game.troop_system._animation_frame_count(character_type, "attack"), 1)
	var impact_index: int = renderer._hero_attack_impact_frame(character_type, 1.0)
	var launch: float = game.CANCEL_WINDUP_DELAY + (game.CANCEL_WINDUP_SECONDS - game.CANCEL_WINDUP_DELAY) * launch_ratio()
	# HIT STOP: o herói trava junto com a barra e o projétil (ver stalled_age).
	# Quem bate para no mesmo instante em que quem apanha — se só a vítima
	# congelasse, o soco viraria "a barra bugou".
	age = stalled_age(game, age)
	if age <= launch:
		# Preparação: corre do primeiro quadro até o de contato. A divisão pelo
		# lançamento (e não pela preparação inteira) é o que faz o braço fechar
		# no instante em que o projétil sai — ver o cabeçalho deste arquivo.
		var span: float = maxf(launch - game.CANCEL_WINDUP_DELAY, 0.001)
		var t: float = clampf((age - game.CANCEL_WINDUP_DELAY) / span, 0.0, 1.0)
		return clampi(int(round(t * float(impact_index))), 0, impact_index)
	var recover: float = clampf((age - launch) / maxf(TUNING.strike_recover_seconds, 0.001), 0.0, 1.0)
	var last: int = frames - 1
	if last <= impact_index:
		return impact_index
	return clampi(impact_index + int(round(recover * float(last - impact_index))), impact_index, last)
