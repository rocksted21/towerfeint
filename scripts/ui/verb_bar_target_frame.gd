extends Control
## verb_bar_target_frame.gd — os quatro CANTOS em volta da torre que a barra do
## meio vai afetar (2026-09-23). Mora na HUD, então fica por cima de tudo, até
## das torres que o holofote da mira sobe acima do véu.
## ver docs/notas/ui__verb_bar.md#moldura
const TUNING: TouchAimTuning = preload("res://tuning/touch_aim_tuning.tres")

var game: Node2D
## Torre marcada agora ({-1,-1} = nenhuma) e o retângulo dela no MUNDO, medido
## uma vez por troca de alvo — a câmera muda, o chão da torre não.
var _cell := Vector2i(-1, -1)
var _world := Rect2()
## Portão de cadência do redesenho (ver ui_refresh.gd): o pulso é relógio de
## parede e redesenha a 20 Hz, nunca por quadro.
var _refresh := UiRefresh.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Chamado pela VerbBar a cada _update_ui. `cell` {-1,-1} apaga.
func show_cell(cell: Vector2i) -> void:
	if cell != _cell:
		_cell = cell
		_world = _measure(cell) if cell.x >= 0 else Rect2()
		queue_redraw()
	visible = _cell.x >= 0
	if visible and _refresh.due():
		queue_redraw()


## Chão da torre (todas as células do footprint dela) mais a subida do corpo.
func _measure(anchor: Vector2i) -> Rect2:
	var half := Vector2(game.CELL, game.CELL) * 0.5
	var box := Rect2(game._cell_to_pos(anchor) - half, half * 2.0)
	for c in game.tower_footprint_owner:
		if game.tower_footprint_owner[c] == anchor:
			box = box.merge(Rect2(game._cell_to_pos(c) - half, half * 2.0))
	var rise: float = TUNING.target_frame_rise_cells * float(game.CELL)
	box.position.y -= rise
	box.size.y += rise
	return box


func _draw() -> void:
	if _cell.x < 0 or game == null:
		return
	var xform: Transform2D = game.get_global_transform_with_canvas()
	var rect := Rect2(xform * _world.position, _world.size * xform.get_scale().abs()).grow(TUNING.target_frame_pad)
	var pulse: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 1000.0 * 4.0)
	var color: Color = TUNING.target_frame_color
	color.a = lerpf(0.7, 1.0, pulse)
	var w: float = TUNING.target_frame_width
	var arm: float = minf(rect.size.x, rect.size.y) * TUNING.target_frame_corner
	var p := rect.position
	var q := rect.end
	for corner in [[p, Vector2(1, 1)], [Vector2(q.x, p.y), Vector2(-1, 1)], [Vector2(p.x, q.y), Vector2(1, -1)], [q, Vector2(-1, -1)]]:
		var o: Vector2 = corner[0]
		var d: Vector2 = corner[1]
		draw_line(o, o + Vector2(arm * d.x, 0.0), color, w)
		draw_line(o, o + Vector2(0.0, arm * d.y), color, w)
