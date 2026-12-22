extends RefCounted
class_name VictoryAnthem
## victory_anthem.gd — o HINO DO VENCEDOR na tela de fim de partida (pedido do
## usuário 2026-09-04: "seria legal um efeito quando um player perde... o
## Player vencedor toca o hino dele — dar um motivo a mais ao hino além do
## emote").
## ver docs/notas/ui__victory_anthem.md#cabecalho
static func play(blue_won: bool, is_draw: bool, local_team: String) -> void:
	if is_draw:
		return
	var hero_id := str(MatchConfig.player_hero) if blue_won else str(MatchConfig.ai_hero)
	# ÍNDICE do hino (qual das tomadas gravadas do herói toca).
	# ver docs/notas/ui__victory_anthem.md#winner-team
	var winner_team := "blue" if blue_won else "red"
	var index: int = MatchConfig.player_anthem_index if winner_team == local_team else 0
	var track_name := HeroAnthems.track_for(hero_id, index)
	if track_name.is_empty():
		return
	# Mesmo TimeStop da tomada de trilha no meio da partida — marca o corte
	# entre a música de partida e o hino em vez de um crossfade seco.
	AudioManager.play_ui("TimeStop")
	MusicManager.play_hero_anthem(track_name)
