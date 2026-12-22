extends RefCounted
class_name CellHalo
## cell_halo.gd — O HALO DA CASA, tirado de build_zone_relight_layer.gd em
## 2026-09-14 pra ter UM desenho só: o mesmo halo/moldura/cantinhos que acende
## a zona de construção agora marca também a faixa de marcha que a torre
## alimenta (ver scripts/rendering/march_band_troop_hint.gd). Números continuam em
## res://tuning/relight_tuning.tres.
## ver docs/notas/rendering__build_zone_relight_layer.md#draw-halo
const TUNING: RelightTuning = preload("res://tuning/relight_tuning.tres")


## HALO: do maior/mais fraco pro menor/mais forte, todos centrados na célula.
static func draw_halo(canvas: CanvasItem, base: Rect2, color: Color, burst: float) -> void:
	if burst <= 0.005 or TUNING.tile_halo_layers <= 0:
		return
	var step: float = base.size.x * 0.18
	for i in TUNING.tile_halo_layers:
		var inset: float = step * float(TUNING.tile_halo_layers - i)
		var shell: Color = color
		var depth: float = float(i + 1) / float(TUNING.tile_halo_layers)
		shell.a = TUNING.tile_halo_alpha * burst * depth * depth
		canvas.draw_rect(base.grow(inset), shell, true)


## A MOLDURA da célula — só existe no grid parado.
static func draw_grid(canvas: CanvasItem, base: Rect2, color: Color, hold: float) -> void:
	var amount: float = hold * TUNING.tile_hold_grid
	if amount <= 0.004 or TUNING.tile_hold_grid_width <= 0.0:
		return
	var line: Color = color
	line.a = amount
	canvas.draw_rect(base.grow(-TUNING.tile_hold_grid_width * 0.5), line, false, TUNING.tile_hold_grid_width)


## Quatro Ls, um por canto, apontando pra dentro.
static func draw_corners(canvas: CanvasItem, base: Rect2, color: Color, amount: float) -> void:
	if amount <= 0.004 or TUNING.tile_corner_length <= 0.0:
		return
	var mark: Color = color
	mark.a = amount
	var length: float = minf(TUNING.tile_corner_length, base.size.x * 0.45)
	var w: float = TUNING.tile_corner_width
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var p := base.get_center() + Vector2(base.size.x * 0.5 * corner.x, base.size.y * 0.5 * corner.y)
		canvas.draw_line(p, p - Vector2(length * corner.x, 0.0), mark, w)
		canvas.draw_line(p, p - Vector2(0.0, length * corner.y), mark, w)


## A casa inteira num volume só — halo + moldura + cantinhos no mesmo `amount`,
## na proporção que a zona de construção usa (tile_hold_halo).
static func draw_cell(canvas: CanvasItem, base: Rect2, color: Color, amount: float) -> void:
	draw_halo(canvas, base, color, amount * TUNING.tile_hold_halo)
	draw_grid(canvas, base, color, amount)
	draw_corners(canvas, base, color, amount)
