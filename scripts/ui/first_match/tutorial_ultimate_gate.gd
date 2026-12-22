extends RefCounted
## tutorial_ultimate_gate.gd — TUTORIAL: o ULTIMATE do jogador fica apagado até
## o combate da virada ultimate_unlock_beat (first_match_coach_tuning.tres).
## Lido por TurnPhase.can_use_ultimate, então botão e clique obedecem juntos.
## Fora do tutorial nunca trava — o coach nasce em TODA partida, então o teste
## é a flag do tutorial (MatchConfig.first_match_coached). Só o time local.
const TUNING: FirstMatchCoachTuning = preload("res://tuning/first_match_coach_tuning.tres")


static func locked(game: Node2D, team: String) -> bool:
	if not MatchConfig.first_match_coached or game.first_match_coach == null or team != game._local_build_team():
		return false
	return int(game.beat) < TUNING.ultimate_unlock_beat
