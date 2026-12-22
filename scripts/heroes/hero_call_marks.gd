extends Node2D
## hero_call_marks.gd — o que o CHAMADO mostra (2026-09-27): um CÍRCULO DE FOGO no chão da torre
## chamada (fraco e pulsando enquanto o Zarak desce; cresce e acende quando ele conjura), CHAMAS
## subindo em volta e um RAIO do Zarak até a torre. Provisório (Kenney) até a arte do PixelLab —
## troca no Inspector. Um nó por time, criado por hero_skill_call.gd.
## ver docs/notas/heroes__hero_skill_call.md#visual
const TUNING = preload("res://tuning/hero_skill_tuning.tres")

var game: Node2D
var team := ""
var cell := Vector2i(-1, -1)
var _ring: Texture2D = null
var _flame: Texture2D = null
## Relógio de parede em que o herói começou a conjurar (-1 = ainda descendo).
var _cast_from := -1.0


func setup(match_node: Node2D, side: String, tower: Vector2i) -> void:
	game = match_node
	team = side
	cell = tower
	# Por cima das tropas: o raio e as chamas têm que aparecer sobre a torre.
	z_index = 20
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_ring = _load(str(TUNING.call_ring_texture))
	_flame = _load(str(TUNING.call_flame_texture))


func _load(path: String) -> Texture2D:
	return load(path) if path != "" and ResourceLoader.exists(path) else null


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	var hero: Dictionary = game.hero_lane_unit.unit(team)
	var casting: bool = bool(hero.get("hero_skill_cast", false))
	var t := float(Time.get_ticks_msec()) / 1000.0
	if casting and _cast_from < 0.0:
		_cast_from = t
	# 0 descendo; sobe até 1 ao longo da conjuração.
	var charge := 0.0 if _cast_from < 0.0 else clampf((t - _cast_from) / maxf(float(TUNING.call_cast_seconds), 0.1), 0.0, 1.0)
	var at: Vector2 = game.ritual_system._project_footprint_center({"target": cell})
	var color: Color = TUNING.call_color
	var cell_px := float(game.CELL)
	if _ring != null:
		var side := cell_px * float(TUNING.call_ring_cells) * (0.7 + 0.5 * charge) * (1.0 + 0.08 * sin(t * TAU * (1.5 + 3.0 * charge)))
		var ring := color
		ring.a *= 0.45 + 0.55 * charge
		draw_texture_rect(_ring, Rect2(at + Vector2(0, cell_px * 0.3) - Vector2(side, side * 0.5) * 0.5, Vector2(side, side * 0.5)), false, ring)
	if charge <= 0.0:
		return
	var hero_at: Vector2 = game.hero_lane_unit.world_pos(team) + Vector2(0, -cell_px * 0.5)
	var beam := color
	beam.a *= 0.4 + 0.6 * charge
	draw_line(hero_at, at, beam, 2.0 + 3.0 * charge)
	if _flame == null:
		return
	# Chamas em volta da torre, subindo e crescendo com a conjuração.
	for i in 5:
		var angle := TAU * float(i) / 5.0 + t * 0.8
		var base := at + Vector2(cos(angle) * cell_px * 0.8, cell_px * 0.3 + sin(angle) * cell_px * 0.35)
		var h := cell_px * (0.6 + 0.5 * charge) * (0.85 + 0.15 * sin(t * 9.0 + float(i)))
		var flame := color
		flame.a *= charge
		draw_texture_rect(_flame, Rect2(base - Vector2(h * 0.5, h), Vector2(h * 0.6, h)), false, flame)
