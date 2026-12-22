extends RefCounted
class_name TroopRunnerRoute
## troop_runner_route.gd — a rota dos CORREDORES da faixa de virada.
## A faixa não cria uma leva própria: reforços de torres da zona adjacente
## recebem esta rota até o único núcleo inimigo.
## ver docs/notas/troops__troop_runner_route.md#cabecalho

const TUNING: RunnerRouteTuning = preload("res://tuning/runner_route_tuning.tres")
## Mesmo preload de TroopMovement: core_hitbox.gd não tem class_name.
const CoreHitbox = preload("res://scripts/match/core_hitbox.gd")

## Chaves que o corredor carrega no próprio dicionário (vão pela rede sozinhas,
## ver NetMatch._sanitize — são float/int).
const ROW := "route_row"
const LEG := "route_leg"
const HOME_ROW := "route_home_row"
const JITTER := "route_jitter"


## Esta tropa corre pela faixa? O que define é a LANE: quem nasce na faixa de
## virada é corredor, venha de onde vier (ver TroopSpawn._make_troop).
static func is_runner(troop: Dictionary) -> bool:
	return troop.has(ROW)


## Liga o estado de corredor numa tropa recém-nascida. Chamado uma vez, no
## nascimento — daí pra frente quem manda é advance().
static func mark(game: Node2D, troop: Dictionary) -> void:
	var team := str(troop.get("team", "blue"))
	var home: float = _core_row(game, team)
	troop[HOME_ROW] = home
	troop[ROW] = home
	troop[LEG] = 0
	troop[JITTER] = randf_range(-TUNING.row_jitter, TUNING.row_jitter)
	# A rota inteira acontece nas margens, então a checagem de "já entrou no
	# tabuleiro" (ver TroopMovement) não vale pra ele.
	troop["entered_board"] = true


## Anda `speed * delta` ao longo da rota. Devolve true quando ela ACABOU — o
## corredor chegou no núcleo inimigo e é hora de pontuar.
static func advance(game: Node2D, troop: Dictionary, speed: float, delta: float) -> bool:
	var points: Array = _points(game, troop)
	var leg: int = int(troop.get(LEG, 0))
	if leg >= points.size():
		return true
	var here := Vector2(float(troop.x), float(troop.get(ROW, 0.0)))
	var budget: float = maxf(speed, 0.0) * delta
	# Laço, e não um passo só: perna curta (a saída de lado do núcleo) pode ser
	# vencida inteira num quadro, e sem isto o corredor gastaria um frame
	# parado em cada canto da rota.
	while budget > 0.0 and leg < points.size():
		var target: Vector2 = points[leg]
		var to_go: float = here.distance_to(target)
		if to_go > budget:
			here = here.move_toward(target, budget)
			budget = 0.0
			break
		here = target
		budget -= to_go
		leg += 1
	troop.x = here.x
	troop[ROW] = here.y
	troop[LEG] = leg
	return leg >= points.size()


## "side" / "up" / "down" — o clipe do sprite segue a perna que ele está
## andando agora, senão o corredor sobe o flanco andando de lado.
static func facing(game: Node2D, troop: Dictionary) -> String:
	var points: Array = _points(game, troop)
	var leg: int = clampi(int(troop.get(LEG, 0)), 0, points.size() - 1)
	var target: Vector2 = points[leg]
	var dx: float = target.x - float(troop.x)
	var dy: float = target.y - float(troop.get(ROW, 0.0))
	if absf(dy) <= absf(dx):
		return "side"
	return "down" if dy > 0.0 else "up"


## Os cantos da rota, em (coluna, fileira). Recalculados todo quadro de
## propósito: o núcleo é uma CENA do usuário e o HitBox dela pode se mexer.
## ver docs/notas/troops__troop_runner_route.md#points
static func _points(game: Node2D, troop: Dictionary) -> Array:
	var blue: bool = str(troop.get("team", "blue")) == "blue"
	var foe: String = "red" if blue else "blue"
	var last_col: float = float(int(game.COLS) - 1)
	# SUBIDA pelo próprio flanco e DESCIDA pelo flanco inimigo, as duas POR
	# FORA do tabuleiro: é o vão que impede o corredor de pisar na zona de
	# construção (ver climb_margin).
	var climb_x: float = -TUNING.climb_margin if blue else last_col + TUNING.climb_margin
	var dive_x: float = last_col + TUNING.dive_margin if blue else -TUNING.dive_margin
	var strip_row: float = _strip_row(game, troop)
	var goal_row: float = _core_row(game, foe)
	# A borda do núcleo que o CORREDOR encara é a de FORA — ele desce pelo
	# flanco e encosta por trás, ao contrário da marcha do campo, que chega
	# pela frente. Daí o `not blue` no lugar do `blue` de TroopPathing.
	var goal_x: float = CoreHitbox.near_edge_column(
		game, foe, not blue, last_col + 0.5 if blue else -0.5
	)
	return [
		Vector2(climb_x, float(troop.get(HOME_ROW, goal_row))),
		Vector2(climb_x, strip_row),
		Vector2(dive_x, strip_row),
		Vector2(dive_x, goal_row),
		Vector2(goal_x, goal_row),
	]


## Altura DESTE corpo dentro da faixa (a folga do jitter já somada).
static func _strip_row(game: Node2D, troop: Dictionary) -> float:
	var comeback = game.comeback_lane_system
	var lane: float = float(troop.get("lane", 0))
	if comeback != null and comeback.active:
		lane = float(comeback.lane_row)
	var span: float = ComebackLaneSystem.LANE_SPAN
	return lane + clampf(TUNING.strip_offset, 0.0, 1.0) * span + float(troop.get(JITTER, 0.0))


## Fileira do centro do núcleo daquele time (ver CoreHitbox), com queda pro
## meio do campo quando a arte ainda não nasceu.
static func _core_row(game: Node2D, team: String) -> float:
	return CoreHitbox.center_row(game, team, TUNING.core_row_fallback)
