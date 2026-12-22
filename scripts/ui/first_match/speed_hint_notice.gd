extends "res://scripts/ui/first_match/coach_side_notice.gd"
## speed_hint_notice.gd — TUTORIAL: caixa à esquerda do botão de velocidade
## ("TÁ DEVAGAR? ACELERE AQUI!") no 1º combate, DEPOIS da placa "olhe o
## oponente" (etapa "wait_gold" do FirstMatchCoach). Visual/transição em coach_side_notice.gd.
## Texto em first_match_coach_tuning.tres, grupo "Aviso do 2x". Setinha até o
## raio desde 2026-09-25.


static func build(match_node: Node2D):
	var notice = load("res://scripts/ui/first_match/speed_hint_notice.gd").new()
	notice.game = match_node
	notice._make("SpeedHintNotice", TUNING.speed_hint_text, TUNING.speed_hint_color)
	notice._make_arrow()
	return notice


## Quando a placa "olhe o oponente" saiu (virou "wait_gold"). -1 = ainda não.
var _after_watch_ms := -1


## Nunca junto da placa "olhe o oponente": nasce speed_hint_delay depois que ela
## some (etapa "wait_gold"), ainda no combate, e sai quando a aula do ouro entra.
func _wanted() -> bool:
	if game.first_match_coach == null:
		return false
	var button: Button = game.speed_button
	if button == null or not button.is_visible_in_tree():
		return false
	if game.first_match_coach.raw_stage() != "wait_gold":
		_after_watch_ms = -1
		return false
	if game.turn_phase != null and game.turn_phase.deciding():
		return false
	if _after_watch_ms < 0:
		_after_watch_ms = Time.get_ticks_msec()
	return float(Time.get_ticks_msec() - _after_watch_ms) / 1000.0 >= TUNING.speed_hint_delay


## À esquerda do botão, centrada na altura dele, com o vão da setinha.
func _rest() -> Vector2:
	var button: Button = game.speed_button
	if button == null:
		return _panel.position
	_panel.pivot_offset = Vector2(_panel.size.x, _panel.size.y * 0.5)
	var rect: Rect2 = button.get_global_rect()
	return Vector2(rect.position.x - _arrow_room() - _panel.size.x,
		rect.get_center().y - _panel.size.y * 0.5)


## A ponta bate na borda esquerda do raio.
func _arrow_tip() -> Vector2:
	var button: Button = game.speed_button
	if button == null:
		return NO_TIP
	var rect: Rect2 = button.get_global_rect()
	return Vector2(rect.position.x, rect.get_center().y)
