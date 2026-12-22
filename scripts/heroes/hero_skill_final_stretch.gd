extends RefCounted
## hero_skill_final_stretch.gd — o CHAMADO FECHA NA RETA FINAL (2026-10-01): quando toda tropa
## da leva normal está a até `call_final_stretch_cells` da linha do núcleo, ninguém chama mais
## nesta virada (pros dois); abre de novo na seguinte. Mesmo molde da reta final do INTERROMPER.
## Preload, não class_name. ver docs/notas/heroes__hero_skill_final_stretch.md#cabecalho
const TUNING = preload("res://tuning/hero_skill_tuning.tres")
## Na tropa: nasceu de um CHAMADO (não é leva normal, não conta pra reta final).
const KEY_CALLED := "skill_call"
const SCAN_SECONDS := 0.5
## Começo do combate: a leva ainda está saindo da fila, campo vazio não é "fim".
const MIN_COMBAT_SECONDS := 1.0

var game: Node2D
## Virada em que fechou (-1 = aberta). Vai no retrato pro cliente.
var _closed_beat := -1
var _next_scan := 0.0


func _init(match_node: Node2D) -> void:
	game = match_node


## Fechado nesta virada? Vira falso sozinho quando a virada muda (host e cliente).
func closed() -> bool:
	return _closed_beat >= 0 and _closed_beat == int(game.beat)


## HOST, todo quadro de simulação: olha o campo a cada 0,5 s de JOGO, nunca por quadro.
func tick() -> void:
	if float(TUNING.call_final_stretch_cells) <= 0.0 or closed():
		return
	if game.net_match != null and game.net_match.is_client():
		return
	var phase = game.combat_phase
	if phase == null or not phase.running() or phase.settling() or phase.elapsed() < MIN_COMBAT_SECONDS:
		return
	var now := float(game.animation_clock)
	if now < _next_scan:
		return
	_next_scan = now + SCAN_SECONDS
	if _field_on_final_stretch():
		_closed_beat = int(game.beat)


## Toda tropa da leva normal já está na reta final (ou nenhuma sobrou)? Herói em campo e
## tropa do CHAMADO não contam. Fila de nascimento ou efeito de fim de turno = ainda não.
func _field_on_final_stretch() -> bool:
	if not game.pending_troop_spawns.is_empty():
		for pending in game.pending_troop_spawns:
			if not bool(pending.get(KEY_CALLED, false)):
				return false
	if game.troop_system._has_pending_end_of_turn_effects():
		return false
	var limit := float(TUNING.call_final_stretch_cells)
	for troop in game.troops:
		if troop.has("hero_lane_team") or bool(troop.get(KEY_CALLED, false)):
			continue
		if game.troop_system._group_count(troop) <= 0:
			continue
		var blue: bool = str(troop.get("team", "")) == "blue"
		var goal: float = game.troop_system.movement._score_goal_x(troop, blue)
		var left: float = goal - float(troop.x) if blue else float(troop.x) - goal
		# Sai na primeira longe: no combate quase sempre é a primeira da lista.
		if left > limit:
			return false
	return true


## ONLINE: só a virada em que fechou (o cliente compara com a dele).
func net_state() -> Dictionary:
	return {"hsfs_beat": _closed_beat}


func load_net_state(snap: Dictionary) -> void:
	_closed_beat = int(snap.get("hsfs_beat", _closed_beat))
