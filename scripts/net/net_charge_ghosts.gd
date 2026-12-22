extends RefCounted
## (sem class_name de propósito, mesma regra de net_troop_buffer.gd: quem usa
## faz preload.)
## net_charge_ghosts.gd — no CLIENTE, o esqueleto do Caixão elite do vampiro
## termina a corrida sozinho depois que o host já o apagou.
## ver docs/notas/net__net_charge_ghosts.md#cabecalho

## Teto de vida do fantasma: nunca fica preso se o alvo sumir de vez.
const MAX_LIFE_SECONDS := 0.6

## net_id -> tropa local (o mesmo Dictionary que estava em game.troops).
var _ghosts: Dictionary = {}


## A tropa saiu do retrato. true = virou fantasma (não liberar o corpo).
func adopt(id: int, troop: Dictionary) -> bool:
	if str(troop.get("outro", "")) != "charging":
		return false
	troop["_ghost_age"] = 0.0
	_ghosts[id] = troop
	return true


## Fantasmas vivos, pra entrarem no fim de game.troops a cada retrato.
func list() -> Array:
	return _ghosts.values()


## Corre cada fantasma até o alvo DESENHADO; no contato solta os ossos e some.
## ver docs/notas/net__net_charge_ghosts.md#tick
func tick(game: Node2D, troops_by_id: Dictionary, delta: float) -> void:
	if _ghosts.is_empty():
		return
	var ts = game.troop_system
	var done: Array = []
	for id in _ghosts:
		var troop: Dictionary = _ghosts[id]
		troop["_ghost_age"] = float(troop.get("_ghost_age", 0.0)) + delta
		var offset: Vector2 = ts._group_formation_offset(troop)
		var here := Vector2(
			game.ORIGIN.x + float(troop.get("x", 0.0)) * game.CELL,
			game.ORIGIN.y + float(troop.get("charge_row", troop.get("lane", 0.0))) * game.CELL
		) + offset
		var target: Dictionary = troops_by_id.get(int(troop.get("charge_target_id", 0)), {})
		var goal: Vector2
		if not target.is_empty():
			goal = ts._troop_world_position(target)
		else:
			goal = Vector2(
				game.ORIGIN.x + float(troop.get("outro_target_x", troop.get("x", 0.0))) * game.CELL,
				game.ORIGIN.y + float(troop.get("outro_target_lane", troop.get("lane", 0.0))) * game.CELL
			) + offset
		var step: float = float(troop.get("charge_speed", game.TROOP_SPEED * 3.0)) * float(game.CELL) * maxf(delta, 0.0)
		here = here.move_toward(goal, step)
		troop.x = (here.x - game.ORIGIN.x - offset.x) / game.CELL
		troop["charge_row"] = (here.y - game.ORIGIN.y - offset.y) / game.CELL
		if here.distance_to(goal) <= TroopMovement.CHARGE_COLLISION_RADIUS:
			game._spawn_bone_impact_effect(here.lerp(goal, 0.5))
			done.append(id)
		elif float(troop["_ghost_age"]) >= MAX_LIFE_SECONDS:
			done.append(id)
	if done.is_empty():
		return
	for id in done:
		var gone: Dictionary = _ghosts[id]
		ts._free_troop_visual(gone)
		_ghosts.erase(id)
		game.troops.assign(game.troops.filter(func(t): return not is_same(t, gone)))
	ts.combat.targeting.invalidate()
