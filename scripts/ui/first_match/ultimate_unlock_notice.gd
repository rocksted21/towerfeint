extends "res://scripts/ui/first_match/coach_side_notice.gd"
## ultimate_unlock_notice.gd — TUTORIAL: no combate da virada em que o ULTIMATE
## destrava (ver tutorial_ultimate_gate.gd), caixa ao lado do botão dizendo que
## é um uso só por partida. Entra/sai em alpha; some ao usar ou quando o combate
## acaba. Texto em first_match_coach_tuning.tres, grupo "Ultimate no tutorial".


static func build(match_node: Node2D):
	var notice = load("res://scripts/ui/first_match/ultimate_unlock_notice.gd").new()
	notice.game = match_node
	notice.soft = true
	notice.fade_in_seconds = TUNING.neutral_tower_hint_fade_in
	notice.fade_out_seconds = TUNING.neutral_tower_hint_fade_out
	notice._make("UltimateUnlockNotice", TUNING.ultimate_unlock_text, LOOK.ultimate_lock_color)
	return notice


func _wanted() -> bool:
	# Só no TUTORIAL: o coach nasce em toda partida, a flag é quem diz.
	if not MatchConfig.first_match_coached or game.first_match_coach == null or game.hero_ultimate_system == null:
		return false
	if int(game.beat) != TUNING.ultimate_unlock_beat:
		return false
	var button: Button = game.hero_skill_button
	if button == null or not button.is_visible_in_tree():
		return false
	if game.turn_phase != null and game.turn_phase.deciding():
		return false
	var team: String = game._local_build_team()
	return not game.hero_ultimate_system.is_used(team) and not game.hero_ultimate_system.is_armed(team)


## À direita do botão (ele mora no canto esquerdo), centrada na altura dele.
func _rest() -> Vector2:
	var button: Button = game.hero_skill_button
	if button == null:
		return _panel.position
	_panel.pivot_offset = Vector2(0.0, _panel.size.y * 0.5)
	var rect: Rect2 = button.get_global_rect()
	return Vector2(rect.end.x + LOOK.interrupt_lock_gap, rect.get_center().y - _panel.size.y * 0.5)
