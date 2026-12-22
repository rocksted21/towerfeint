extends "res://scripts/ui/first_match/coach_side_notice.gd"
## interrupt_now_notice.gd — DEPOIS DA AULA (só no tutorial): no DIA, quando ele
## está erguendo alguma coisa e você TEM carga, caixa com setinha no botão
## INTERROMPER — "ELE ESTÁ ERGUENDO! INTERROMPA!". Sem véu, sem parar o tempo.
## Texto no grupo "Depois da aula" do tuning. (2026-09-25)


static func build(match_node: Node2D):
	var notice = load("res://scripts/ui/first_match/interrupt_now_notice.gd").new()
	notice.game = match_node
	notice._make("InterruptNowNotice", TUNING.interrupt_now_hint_text, TUNING.interrupt_now_hint_color)
	notice._make_arrow()
	return notice


func _wanted() -> bool:
	var coach = game.first_match_coach
	if coach == null or not MatchConfig.first_match_coached or not TUNING.post_hints_enabled \
			or not coach.coach_finished():
		return false
	var phase = game.turn_phase
	if phase == null or phase.deciding() or not phase.can_interrupt():
		return false
	if _button() == null:
		return false
	var me: String = game._local_build_team()
	if game.interrupt_charges == null or not game.interrupt_charges.can_spend(me):
		return false
	# Já está indo interromper: o recado foi entendido.
	var active: Dictionary = game.blue_active if me == "blue" else game.red_active
	if str(active.get("type", "")) == "interrupt" or not game.ritual_system._pending_interrupt(me).is_empty():
		return false
	return game.ritual_system.interrupt_default_target(me) != Vector2i(-1, -1)


func _button() -> Button:
	var button = game.buttons.get("interrupt")
	if button == null or not is_instance_valid(button) or not button.is_visible_in_tree():
		return null
	return button


func _arrow_dir() -> float:
	var button: Button = _button()
	if button == null:
		return 1.0
	return 1.0 if button.get_global_rect().get_center().x > _panel.get_viewport_rect().size.x * 0.5 else -1.0


func _rest() -> Vector2:
	var button: Button = _button()
	if button == null:
		return _panel.position
	var rect: Rect2 = button.get_global_rect()
	var cy: float = rect.get_center().y - _panel.size.y * 0.5
	if _arrow_dir() > 0.0:
		_panel.pivot_offset = Vector2(_panel.size.x, _panel.size.y * 0.5)
		return Vector2(rect.position.x - _arrow_room() - _panel.size.x, cy)
	_panel.pivot_offset = Vector2(0.0, _panel.size.y * 0.5)
	return Vector2(rect.end.x + _arrow_room(), cy)


func _arrow_tip() -> Vector2:
	var button: Button = _button()
	if button == null:
		return NO_TIP
	var rect: Rect2 = button.get_global_rect()
	return Vector2(rect.position.x if _arrow_dir() > 0.0 else rect.end.x, rect.get_center().y)
