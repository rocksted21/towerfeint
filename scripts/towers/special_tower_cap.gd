extends RefCounted
## special_tower_cap.gd — UMA TORRE ESPECIAL POR HERÓI (2026-09-28). Conta a
## especial em pé + a obra/ordem de especial a caminho; o anel, o commit e o
## host online perguntam por aqui. Preload, não class_name.
## ver docs/notas/towers__special_tower_cap.md#cabecalho

const SLOT := "especial"
const ECONOMY: EconomyTuning = preload("res://tuning/economy_tuning.tres")


## `team` pode começar uma torre `slot` agora? Só a especial tem teto.
static func allows(game: Node2D, team: String, slot: String) -> bool:
	if slot != SLOT:
		return true
	var limit: int = int(ECONOMY.special_tower_limit)
	if limit <= 0:
		return true
	return count(game, team) < limit


## A ordem inteira passa na trava? (só "tower" com slot especial é barrada)
static func allows_order(game: Node2D, team: String, order: Dictionary) -> bool:
	if str(order.get("type", "")) != "tower":
		return true
	return allows(game, team, str(order.get("slot", "")))


## Especiais de `team`: em pé no tabuleiro + obra (ativa ou pausada) + herói a caminho.
## A ordem ainda na fila (queued_order) NÃO entra: é ela que está sendo julgada.
static func count(game: Node2D, team: String) -> int:
	var total := 0
	for cell in game.towers:
		if str(game.towers[cell]) == team and str(game.tower_archetypes.get(cell, "")) == SLOT:
			total += 1
	var rs = game.ritual_system
	var pending: Array = [rs._project(team), rs._paused_project(team)]
	pending.append(game.blue_active if team == "blue" else game.red_active)
	pending.append(game.blue_arrived_order if team == "blue" else game.red_arrived_order)
	for order in pending:
		if _is_special_build(order):
			total += 1
	return total


static func _is_special_build(order: Dictionary) -> bool:
	return not order.is_empty() and str(order.get("type", "")) == "tower" and str(order.get("slot", "")) == SLOT
