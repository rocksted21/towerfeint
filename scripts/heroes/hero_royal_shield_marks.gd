extends Node2D
## hero_royal_shield_marks.gd — o que o ESCUDO REAL mostra (2026-10-02): indo, o FIO dourado do
## herói até a aliada; erguido, uma BOLHA dourada em volta da tropa com um escudinho em cima,
## que afina conforme o escudo apanha e pisca no fim. Desenho provisório (sem textura) até ter
## arte. Um nó só, criado e solto por hero_skill_royal_shield.gd.
## ver docs/notas/heroes__hero_skill_royal_shield.md#visual
const TUNING = preload("res://tuning/hero_skill_tuning.tres")
const Shield = preload("res://scripts/troops/royal_shield.gd")
const OUTLINE := Color(0.13, 0.1, 0.06, 1.0)
const BLUE_FIELD := Color(0.2, 0.36, 0.78, 1.0)
const WHITE := Color(1.0, 0.97, 0.86, 1.0)

var game: Node2D
## Protegidas e mirados ({team, target}); renovados a 0,5 s por hero_skill_royal_shield.gd.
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
	var color: Color = TUNING.royal_color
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
	var radius := cell * float(TUNING.royal_ring_cells) * 0.5
	for troop in wearing:
		if not (troop is Dictionary) or ts._group_count(troop) <= 0 or not Shield.wearing(troop, now):
			continue
		var left := float(troop.get(Shield.KEY_UNTIL, now)) - now
		# Últimos 2 s: pisca pra avisar que o escudo vai cair.
		if left < 2.0 and int(now * 6.0) % 2 == 0:
			continue
		var center: Vector2 = ts._troop_world_position(troop) + Vector2(0, -cell * 0.3)
		_draw_bubble(center, radius, color, Shield.fraction(troop))
		_draw_crest(center + Vector2(0, -radius * 0.55 - cell * 0.35))


## Bolha achatada: o contorno engrossa e acende com o que resta do escudo.
func _draw_bubble(center: Vector2, radius: float, color: Color, left: float) -> void:
	var fill := color
	fill.a = 0.12 + 0.18 * left
	var rim := color
	rim.a = 0.45 + 0.5 * left
	draw_set_transform(center, 0.0, Vector2(1.0, 0.62))
	draw_circle(Vector2.ZERO, radius, fill)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, rim, 1.0 + 2.0 * left)
	draw_set_transform(Vector2.ZERO)


## Escudinho de brasão (campo azul, borda dourada, cruz branca) em cima da cabeça.
func _draw_crest(at: Vector2) -> void:
	var gold: Color = TUNING.royal_color
	gold.a = 1.0
	var outer := PackedVector2Array([at + Vector2(-5, -6), at + Vector2(5, -6), at + Vector2(5, 1), at + Vector2(0, 6), at + Vector2(-5, 1)])
	var inner := PackedVector2Array([at + Vector2(-4, -5), at + Vector2(4, -5), at + Vector2(4, 1), at + Vector2(0, 5), at + Vector2(-4, 1)])
	var field := PackedVector2Array([at + Vector2(-3, -4), at + Vector2(3, -4), at + Vector2(3, 0), at + Vector2(0, 4), at + Vector2(-3, 0)])
	draw_colored_polygon(outer, OUTLINE)
	draw_colored_polygon(inner, gold)
	draw_colored_polygon(field, BLUE_FIELD)
	draw_rect(Rect2(at + Vector2(-0.5, -3), Vector2(1, 6)), WHITE)
	draw_rect(Rect2(at + Vector2(-2, -1.5), Vector2(4, 1)), WHITE)
