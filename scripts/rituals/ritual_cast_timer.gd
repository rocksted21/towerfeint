extends RefCounted
## ritual_cast_timer.gd — OBRA COM TEMPO (2026-09-26, SÓ COMBATE): a barra de
## cast deixa de ser enfeite — o ritual fecha quando ela enche (`cast_seconds`),
## não quando a onda acaba. Chave: turn_phase_tuning.tres -> cast_seconds (0 = antigo).
## Preload, não class_name. ver docs/notas/rituals__ritual_cast_timer.md#cabecalho
const TUNING: TurnPhaseTuning = preload("res://tuning/turn_phase_tuning.tres")

var game: Node2D


func _init(match_node: Node2D) -> void:
	game = match_node


static func enabled() -> bool:
	return TUNING.combat_only and TUNING.cast_seconds > 0.0


## Este ritual enche por tempo? HINO segura viradas e INTERROMPER é investida.
func owns(project: Dictionary) -> bool:
	if not enabled() or project.is_empty():
		return false
	var kind := str(project.get("type", ""))
	return kind != "interrupt" and kind != "hero_anthem"


## HOST, todo quadro de simulação (MatchLoop). No máximo dois rituais: barato.
## ver docs/notas/rituals__ritual_cast_timer.md#tick
func tick(delta: float) -> void:
	if not enabled() or delta <= 0.0 or game.game_over:
		return
	if not game.capture_contest.is_empty():
		return
	var rs = game.ritual_system
	var ticks := float(game.PROJECT_TICKS)
	for team in ["blue", "red"]:
		var project: Dictionary = rs._project(team)
		if not owns(project) or not _casting(team, project):
			continue
		var next: float = float(project.get("progress", 0.0)) + delta / TUNING.cast_seconds * ticks
		# DISPUTA de captura (os dois no mesmo alvo): quem decide é a virada
		# (leilão); a barra para rente ao fim e espera.
		var rival: Dictionary = game.red_project if team == "blue" else game.blue_project
		if game.ritual_contest._is_capture_contest(project, rival):
			next = minf(next, ticks * 0.99)
		project["progress"] = next
		if next >= ticks:
			game.ritual_progress._complete_project(team, project)
		else:
			rs._set_project(team, project)


## Mesma pergunta da virada (RitualProgress._advance_projects): o herói está
## do lado da obra (ou o baú / o herói em campo a segura sozinha)?
func _casting(team: String, project: Dictionary) -> bool:
	if game.hero_field_on():
		return true
	if game.ult_chest != null and game.ult_chest.keeps_casting(team):
		return true
	return game.ritual_system._hero_near(team, project.target, str(project.get("slot", "")))
