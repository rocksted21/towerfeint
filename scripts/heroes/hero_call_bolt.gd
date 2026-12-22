extends Node2D
## hero_call_bolt.gd — a BOLA DE FOGO do CHAMADO (2026-09-28): sai da torre chamada e voa até o
## núcleo; quando chega, a leva nasce. Só desenha — quem move é um tween (host em
## hero_skill_call.gd, cliente pelo "utrv"). Provisório (Kenney), troca no Inspector.
## ver docs/notas/heroes__hero_skill_call.md#bola-de-fogo
const TUNING = preload("res://tuning/hero_skill_tuning.tres")
const TRAIL_POINTS := 10

var _flame: Texture2D = null
var _ring: Texture2D = null
## Rastro em coordenadas de mundo (o nó anda, o rastro fica).
var _trail: Array[Vector2] = []


func _ready() -> void:
	z_index = 20
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_flame = _load(str(TUNING.call_flame_texture))
	_ring = _load(str(TUNING.call_ring_texture))


func _load(path: String) -> Texture2D:
	return load(path) if path != "" and ResourceLoader.exists(path) else null


func _process(_delta: float) -> void:
	_trail.push_front(global_position)
	if _trail.size() > TRAIL_POINTS:
		_trail.pop_back()
	queue_redraw()


func _draw() -> void:
	var color: Color = TUNING.call_color
	var cell_px := 32.0
	var parent := get_parent()
	if parent != null and "CELL" in parent:
		cell_px = float(parent.CELL)
	var r := cell_px * float(TUNING.call_bolt_cells) * 0.5
	# Rastro: bolinhas que encolhem e somem (alpha até 0).
	for i in range(_trail.size() - 1, 0, -1):
		var k := 1.0 - float(i) / float(TRAIL_POINTS)
		var c := color
		c.a *= 0.7 * k
		draw_circle(to_local(_trail[i]), r * (0.3 + 0.6 * k), c)
	var t := float(Time.get_ticks_msec()) / 1000.0
	if _ring != null:
		var glow := color
		glow.a *= 0.6
		var side := r * 3.2 * (1.0 + 0.1 * sin(t * 20.0))
		draw_texture_rect(_ring, Rect2(Vector2(-side, -side) * 0.5, Vector2(side, side)), false, glow)
	if _flame != null:
		var h := r * 2.4
		draw_texture_rect(_flame, Rect2(Vector2(-h * 0.35, -h * 0.75), Vector2(h * 0.7, h)), false, color)
	draw_circle(Vector2.ZERO, r * 0.55, color.lightened(0.6))
