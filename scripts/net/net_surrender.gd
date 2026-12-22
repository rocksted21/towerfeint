extends RefCounted
## (sem class_name de propósito, igual net_pause_guard/net_stream_debug: quem
## usa faz preload — ver os consumidores em net_match.gd, options_screen.gd e
## MatchUI.gd.)
## net_surrender.gd — DESISTIR de uma partida online.
## ver docs/notas/net__net_surrender.md#cabecalho

const CoreDeath = preload("res://scripts/match/core_death_sequence.gd")
const SpectateMatch = preload("res://scripts/net/spectate_match.gd")

## Dá pra desistir? Só numa partida online que ainda está de pé.
static func available(game: Node2D) -> bool:
	return (
		MatchConfig.online_active
		and game != null
		and game.net_match != null
		and game.net_match.active()
		and not game.game_over
	)

## Chamado pelo VOLTAR do menu de pausa. Devolve false quando não era uma
## partida online (aí quem chamou faz a troca de cena de sempre).
static func request(game: Node2D) -> bool:
	if not available(game):
		return false
	if game.net_match.is_host():
		apply(game, "blue")
	else:
		# O cliente NÃO antecipa nada na tela dele: quem decide o fim é o
		# host, e o retrato que volta já traz game_over + os núcleos. Assim os
		# dois lados veem a mesma explosão no mesmo instante.
		NetManager.send_order({"action": "surrender"})
	return true

## HOST: `team` ("blue"/"red") jogou a toalha.
## ver docs/notas/net__net_surrender.md#apply
static func apply(game: Node2D, team: String, reason: String = "quit") -> void:
	if game == null or game.game_over:
		return
	game.surrender_team = team
	game.surrender_reason = reason
	if team == "blue":
		game.blue_core = 0
	else:
		game.red_core = 0
	game.game_over = true
	if game.match_ended_ms == 0:
		game.match_ended_ms = Time.get_ticks_msec()
	if game.tower_system != null:
		game.tower_system._clear_tower_ghost()
	var blue_won: bool = team == "red"
	game.status = "%s DESISTIU — %s venceu." % [
		"VERMELHO" if blue_won else "AZUL",
		"AZUL" if blue_won else "VERMELHO",
	]
	CoreDeath.play(game, blue_won)

## Frase do subtítulo da tela de fim quando a partida acabou por desistência
## (ver MatchUI._show_game_over_screen). Vazia = não foi desistência.
static func subtitle(game: Node2D) -> String:
	var team := str(game.surrender_team)
	if team.is_empty():
		return ""
	if SpectateMatch.watching():
		return SpectateMatch.surrender_line(team, str(game.surrender_reason))
	if team == game._local_build_team():
		if str(game.surrender_reason) == "tutorial_timeout":
			return "A primeira torre não saiu a tempo — DERROTA."
		if str(game.surrender_reason) == "lost":
			return "Sua conexão caiu (%d) — DERROTA." % NetManager.local_drop_code()
		return "Você desistiu da partida — DERROTA."
	if str(game.surrender_reason) == "tutorial_timeout":
		return "A primeira torre não saiu a tempo — VITÓRIA sua."
	if str(game.surrender_reason) == "lost":
		return "O outro jogador desconectou — VITÓRIA sua."
	return "O outro jogador desistiu — VITÓRIA sua."
