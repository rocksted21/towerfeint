extends "res://scripts/ui/first_match/coach_side_notice.gd"
## foe_charge_notice.gd — TODA PARTIDA (chave AVISO DE CARGA; no tutorial,
## depois da aula): toda NOITE, até o
## jogador selar a jogada, uma caixa com setinha na plaquinha DELE lembra de
## ler a carga — "CUIDADO! ELE TEM CARGA" ou "SEM CARGA! CONSTRUA". Sem véu,
## sem parar o tempo. Textos no grupo "Depois da aula" do tuning. (2026-09-25)

const CoreLesson = preload("res://scripts/ui/first_match/coach_core_lesson.gd")
const SpectateMatchRef = preload("res://scripts/net/spectate_match.gd")


static func build(match_node: Node2D):
	var notice = load("res://scripts/ui/first_match/foe_charge_notice.gd").new()
	notice.game = match_node
	notice._make("FoeChargeNotice", TUNING.foe_charge_hint_text, TUNING.foe_charge_hint_color)
	notice._make_arrow()
	return notice


func _wanted() -> bool:
	# EM TODA PARTIDA desde 2026-09-26 (chave AVISO DE CARGA nas Opções). No
	# tutorial só depois da aula, pra não pisar nos cartões.
	var coach = game.first_match_coach
	if not HealthBarSettings.show_charge_hint or not TUNING.post_hints_enabled:
		return false
	if MatchConfig.first_match_coached and (coach == null or not coach.coach_finished()):
		return false
	if game.opponent_coach != null and game.opponent_coach.tutorial_input_locked():
		return false
	# PLATEIA (sala de amigo) não joga: sem aviso pra ela.
	if SpectateMatchRef.watching():
		return false
	var phase = game.turn_phase
	if phase == null or not phase.planning_open() or phase.local_committed_this_beat() or game.order_sealed:
		return false
	if _plate().size.x <= 0.0:
		return false
	var ammo = game.interrupt_charges
	if ammo != null and ammo.charges(_foe()) > 0:
		_set_text(TUNING.foe_charge_hint_text, TUNING.foe_charge_hint_color)
	else:
		_set_text(TUNING.foe_empty_hint_text, TUNING.foe_empty_hint_color)
	return true


func _foe() -> String:
	return "red" if game._local_build_team() == "blue" else "blue"


func _plate() -> Rect2:
	return CoreLesson.plate_screen_rect(game, _foe())


## Do lado de DENTRO da tela: plaquinha na direita, caixa à esquerda dela.
func _arrow_dir() -> float:
	return 1.0 if _plate().get_center().x > _panel.get_viewport_rect().size.x * 0.5 else -1.0


func _rest() -> Vector2:
	var plate: Rect2 = _plate()
	var cy: float = plate.get_center().y - _panel.size.y * 0.5
	if _arrow_dir() > 0.0:
		_panel.pivot_offset = Vector2(_panel.size.x, _panel.size.y * 0.5)
		return Vector2(plate.position.x - _arrow_room() - _panel.size.x, cy)
	_panel.pivot_offset = Vector2(0.0, _panel.size.y * 0.5)
	return Vector2(plate.end.x + _arrow_room(), cy)


func _arrow_tip() -> Vector2:
	var plate: Rect2 = _plate()
	if plate.size.x <= 0.0:
		return NO_TIP
	return Vector2(plate.position.x if _arrow_dir() > 0.0 else plate.end.x, plate.get_center().y)
