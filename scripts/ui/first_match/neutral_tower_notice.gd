extends "res://scripts/ui/first_match/coach_side_notice.gd"
## neutral_tower_notice.gd — TUTORIAL: no COMBATE da virada seguinte ao fim da
## aula, uma caixa em cima da torre neutra ensina que vale capturar. Entra
## neutral_tower_hint_delay depois do combate abrir, só em alpha, fica
## neutral_tower_hint_hold e sai em alpha. Sem véu e sem parar o mundo.
## Texto/tempos em first_match_coach_tuning.tres, grupo "Aviso da torre neutra".

## Virada em que a aula fechou. -1 = ainda não fechou.
var _done_beat := -1
## Quando o combate da virada seguinte abriu (relógio de parede). -1 = ainda não.
var _combat_ms := -1


static func build(match_node: Node2D):
	var notice = load("res://scripts/ui/first_match/neutral_tower_notice.gd").new()
	notice.game = match_node
	notice.soft = true
	notice.fade_in_seconds = TUNING.neutral_tower_hint_fade_in
	notice.fade_out_seconds = TUNING.neutral_tower_hint_fade_out
	notice._make("NeutralTowerNotice", TUNING.neutral_tower_hint_text, TUNING.neutral_tower_hint_color)
	return notice


func _wanted() -> bool:
	var coach = game.first_match_coach
	if coach == null or not coach.coach_finished():
		return false
	if _done_beat < 0:
		_done_beat = int(game.beat)
	if int(game.beat) != _done_beat + 1 or not game.towers.has(game.neutral_tower_cell):
		return false
	if game.turn_phase != null and game.turn_phase.deciding():
		return false
	if _combat_ms < 0:
		_combat_ms = Time.get_ticks_msec()
	var t: float = float(Time.get_ticks_msec() - _combat_ms) / 1000.0
	var start: float = TUNING.neutral_tower_hint_delay
	return t >= start and t < start + TUNING.neutral_tower_hint_hold


## Centrada em cima da torre neutra (mundo -> tela pela câmera).
func _rest() -> Vector2:
	var world: Vector2 = game._cell_to_pos(game.neutral_tower_cell) + Vector2.ONE * game.CELL * 0.5
	var screen: Vector2 = game.get_global_transform_with_canvas() * world
	_panel.pivot_offset = Vector2(_panel.size.x * 0.5, _panel.size.y)
	return Vector2(screen.x - _panel.size.x * 0.5,
		screen.y - TUNING.neutral_tower_hint_lift - _panel.size.y)
