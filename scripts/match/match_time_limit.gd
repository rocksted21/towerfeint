extends RefCounted
class_name MatchTimeLimit
## match_time_limit.gd — TETO DE TEMPO da partida (2026-09-01, pedido do
## usuário depois de testar a faixa de virada: "só vamos colocar uma trava no
## turno do minuto 15:00 — quem tiver mais pontos vence, ou dá empate se
## estiver com o mesmo número de vida no núcleo").
## ver docs/notas/match__match_time_limit.md#cabecalho
const TUNING: ComebackLaneTuning = preload("res://tuning/comeback_lane_tuning.tres")

var game: Node2D


func _init(match_node: Node2D) -> void:
	game = match_node


## Chamado 1x por frame do arcane_feint_match._process, junto do tick da faixa
## de virada e pelo mesmo motivo: é relógio de parede, tem que correr mesmo
## numa batida que está demorando.
func tick() -> void:
	if game.game_over:
		return
	# Evento da faixa de virada com o mundo parado: espera ele terminar. Encerrar
	# a partida com o modal/câmera no meio do movimento deixaria a tela de fim
	# nascer por cima de uma pausa que ninguém devolveu.
	if game.comeback_lane_system != null and game.comeback_lane_system.holding_time():
		return
	# FIM POR VIRADA ligado (2026-09-16, ver CombatPhaseTuning.match_turn_limit):
	# o relógio de parede deixou de mandar — quem decide é a borda da virada no
	# MatchLoop (turn_limit_reached / finish_by_turns).
	if turn_limit_active():
		return
	if game._match_elapsed_seconds() < TUNING.match_time_limit_seconds:
		return
	_finish_by_points("TEMPO ESGOTADO")


## A partida acaba por NÚMERO DE VIRADAS, não por relógio?
func turn_limit_active() -> bool:
	return game.combat_phase != null and game.combat_phase.turn_limit_active()


func turn_limit() -> int:
	return game.combat_phase.turn_limit() if turn_limit_active() else 0


## O combate da última virada fechou? (MatchLoop pergunta na borda da virada.)
func turn_limit_reached() -> bool:
	return turn_limit_active() and game.beat >= turn_limit()


func finish_by_turns() -> void:
	if game.game_over:
		return
	_finish_by_points("ÚLTIMA VIRADA")


func _finish_by_time() -> void:
	_finish_by_points("TEMPO ESGOTADO")


## Quem tem mais vida no núcleo vence; empate se igual. `reason` só muda o texto.
func _finish_by_points(reason: String) -> void:
	game.game_over = true
	if game.match_ended_ms == 0:
		game.match_ended_ms = Time.get_ticks_msec()
	game.tower_system._clear_tower_ghost()
	var blue: int = int(game.blue_core)
	var red: int = int(game.red_core)
	if blue == red:
		game.status = "%s — EMPATE (%d x %d)." % [reason, blue, red]
		game.match_ui._show_game_over_screen(false, true)
		return
	var blue_won: bool = blue > red
	game.status = "%s — %s venceu por pontos (%d x %d)." % [
		reason, "AZUL" if blue_won else "VERMELHO", blue, red
	]
	game.match_ui._show_game_over_screen(blue_won)
