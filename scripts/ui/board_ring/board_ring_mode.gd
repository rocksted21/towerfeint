extends RefCounted
## board_ring_mode.gd — a pergunta "o anel manda nesta partida?" num arquivo
## só, sem dependência nenhuma: o BoardRing e a base do herói (HeroBase) leem
## daqui sem um puxar o outro.
## ver docs/notas/ui__board_ring__board_ring.md#cabecalho
const TUNING = preload("res://tuning/board_ring_tuning.tres")


## Anel ligado no Inspector e fora da aula (a guia do TUTORIAL aponta pra dock).
static func on() -> bool:
	var in_lesson: bool = MatchConfig.first_match_coached or MatchConfig.teaching_match
	return TUNING.enabled and not (TUNING.dock_in_tutorial and in_lesson)
