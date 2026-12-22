extends Node2D
## hero_bark_marks.gd — o que a CASCA mostra (2026-10-02): indo, o FIO verde da Guardiã até a
## aliada; vestida, PLACAS DE CASCA com espinhos em volta da tropa, piscando no fim. Desenho
## provisório (sem textura) até ter arte. Um nó só, criado e solto por hero_skill_bark.gd.
## ver docs/notas/heroes__hero_skill_bark.md#visual
const TUNING = preload("res://tuning/hero_skill_tuning.tres")
const Thorns = preload("res://scripts/troops/bark_thorns.gd")
const BARK_DARK := Color(0.23, 0.15, 0.08, 1.0)
const BARK_LIGHT := Color(0.52, 0.35, 0.18, 1.0)
const THORN := Color(0.86, 0.8, 0.55, 1.0)

var game: Node2D
## Encascadas e mirados ({team, target}); renovados a 0,5 s por hero_skill_bark.gd.
var wearing: Array = []
var aims: Array = []


func setup(match_node: Node2D) -> void:
	game = match_node
	z_index = 19


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	var ts = game.troop_system
	var cell := float(game.CELL)
	var color: Color = TUNING.bark_color
	for aim in aims:
		var target: Dictionary = aim.get("target", {})
		if target.is_empty() or ts._group_count(target) <= 0:
			continue
		var at: Vector2 = ts._troop_world_position(target) + Vector2(0, -cell * 0.35)
		var hero_at: Vector2 = game.hero_lane_unit.world_pos(str(aim.get("team", ""))) + Vector2(0, -cell * 0.6)
		var line := color
		line.a *= 0.6
		draw_line(hero_at, at, line, 2.0)
	var now := float(game.animation_clock)
	var radius := cell * float(TUNING.bark_ring_cells) * 0.5
	for troop in wearing:
		if not (troop is Dictionary) or ts._group_count(troop) <= 0:
			continue
		var left := float(troop.get(Thorns.KEY_UNTIL, now)) - now
		# Últimos 2 s: pisca pra avisar que a casca vai cair.
		if left < 2.0 and int(now * 6.0) % 2 == 0:
			continue
		var center: Vector2 = ts._troop_world_position(troop) + Vector2(0, -cell * 0.3)
		_draw_bark(center, radius)
		var shield_max := int(troop.get(Thorns.KEY_MAX, 0))
		var shield_hp := int(troop.get(Thorns.KEY_HP, 0))
		if shield_hp > 0 and shield_max > 0:
			var bar := Rect2(center + Vector2(-radius, -radius * 0.7 - 4.0), Vector2(radius * 2.0, 3.0))
			draw_rect(bar, BARK_DARK)
			bar.size.x *= clampf(float(shield_hp) / float(shield_max), 0.0, 1.0)
			draw_rect(bar, color)


## Anel achatado de 8 placas de casca, cada uma com um espinho apontando pra fora.
func _draw_bark(center: Vector2, radius: float) -> void:
	for i in 8:
		var angle := TAU * float(i) / 8.0
		var dir := Vector2(cos(angle), sin(angle) * 0.55)
		var at := center + dir * radius
		draw_rect(Rect2(at - Vector2(3, 2), Vector2(6, 4)), BARK_DARK)
		draw_rect(Rect2(at - Vector2(2, 1), Vector2(4, 2)), BARK_LIGHT)
		var tip := at + dir.normalized() * 4.0
		draw_line(at + dir.normalized() * 2.0, tip, THORN, 1.0)
