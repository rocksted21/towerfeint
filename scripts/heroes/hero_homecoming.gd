extends RefCounted
class_name HeroHomecoming
## hero_homecoming.gd — a VOLTA PRO CANTINHO ACONTECE NA FASE DE DECISÃO
## (2026-09-06, pedido do usuário: "início de segundo turno os dois heróis
## ficam presos ali paralisados... faz eles voltarem pra base e ficarem em
## idle down").
## ver docs/notas/heroes__hero_homecoming.md#cabecalho

var game: Node2D

## Quem está voltando nesta janela — pra carimbar a pose de chegada quando o
## caminho acaba. Desde 2026-09-17 a janela não para o mundo: quem dá o passo é
## RitualOrders.move_heroes, este módulo só manda o caminho e acerta a pose.
var _homing := {}


func _init(match_node: Node2D) -> void:
	game = match_node


func tick(_delta: float) -> void:
	# CLIENTE online: quem anda é o herói do host, e o retrato traz a posição
	# pronta. Simular aqui brigaria com o snapshot.
	if game.net_match != null and game.net_match.is_client():
		return
	# Só a janela de decisão. Cancelamento, investida, relíquia e comemoração
	# são CENAS — o herói tem que ficar parado nelas.
	if game.freeze_until_ms == 0 or game.freeze_kind != "reveal":
		_homing.clear()
		return
	if not game.capture_contest.is_empty():
		return
	for team in ["blue", "red"]:
		# Um herói ainda implantado (inclusive no retorno visual de uma skill) é
		# movido pelo HeroLaneUnit. Não crie um segundo caminho de células em paralelo.
		if game.hero_lane_unit != null and game.hero_lane_unit.deployed(team):
			_homing.erase(team)
			continue
		# A pose de quem já chegou (ver _settle_pose) — antes das travas abaixo,
		# porque quem chegou está justamente ocioso e sai por um `continue`.
		_settle_pose(team)
		# ATORDOADO FICA ONDE CAIU (2026-09-07, pedido do usuário: "quando ocorrer a animação…
		# ver docs/notas/heroes__hero_homecoming.md#bloco-4
		if game.hero_stun != null and (game.hero_stun.stunned(team) or game.hero_stun.celebrating(team)):
			continue
		# QUEM PEGOU O EVENTO DANÇA ATÉ O FIM DA VIRADA (2026-09-07, mesmo pedido do stun…
		# ver docs/notas/heroes__hero_homecoming.md#bloco-5
		if EventGrab.is_celebrating(game, team) or EventGrab.is_claiming(game, team):
			continue
		if _going_home(team):
			_homing[team] = true
			continue
		if _homing.has(team):
			_homing.erase(team)
			if _hero_path(team).is_empty() and game._hero_cell(team) == game.ritual_system._hero_home(team):
				_settle_at_home(team)
			continue
		# ignore_freeze: o guarda de congelamento de _send_idle_hero_home é
		# exatamente o que este arquivo existe pra abrir mão — as OUTRAS
		# travas dele (relíquia, ultimate, ordem, ritual) continuam valendo.
		game.ritual_system._send_idle_hero_home(team, true)
		if _going_home(team):
			_homing[team] = true


## Este herói está no meio da volta pra casa? Ordem ativa vazia + caminho que
## termina no cantinho dele. Um caminho de ORDEM (ir construir, ir capturar)
## nunca passa por aqui.
func _going_home(team: String) -> bool:
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	if not active.is_empty():
		return false
	var path := _hero_path(team)
	if path.is_empty():
		return false
	return path[path.size() - 1] == game.ritual_system._hero_home(team)


func _hero_path(team: String) -> Array[Vector2i]:
	return game.blue_path if team == "blue" else game.red_path


## Chegou. Encerra a pose de caminhada na mão porque _update_hero_animation_modes…
## ver docs/notas/heroes__hero_homecoming.md#settle-at-home
func _settle_at_home(team: String) -> void:
	var state: Dictionary = game.hero_animation.get(team, {}).duplicate()
	state.facing = "down"
	state.settle_pose_at = float(state.get("walk_until", game.animation_clock))
	game.hero_animation[team] = state


## Vira a pose pra idle quando o passo de chegada acaba.
## ver docs/notas/heroes__hero_homecoming.md#settle-pose
func _settle_pose(team: String) -> void:
	var state: Dictionary = game.hero_animation.get(team, {})
	if not state.has("settle_pose_at"):
		return
	if game.animation_clock < float(state.settle_pose_at):
		return
	var next: Dictionary = state.duplicate()
	next.erase("settle_pose_at")
	next.mode = "idle"
	next.mode_started = game.animation_clock
	next.facing = "down"
	game.hero_animation[team] = next
