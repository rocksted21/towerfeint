extends RefCounted
class_name TowerFocusHalo
## tower_focus_halo.gd — HALO BRANCO no chão da torre em foco (2026-09-16):
## o overlay laranja mostra o ALCANCE, mas não dizia QUAL torre está sob o
## mouse/selecionada. Mesmo desenho e mesmos números da dica de faixa
## (CellHalo + lane_halo_* em res://tuning/march_band_tuning.tres), só que no
## footprint da torre. Segue as mesmas regras de foco do overlay laranja
## (RenderField._draw_tower_range_overlay).
const TUNING: MarchBandTuning = preload("res://tuning/march_band_tuning.tres")


static func draw(game: Node2D) -> void:
	if not TUNING.lane_halo_enabled or TUNING.lane_halo_alpha <= 0.0 or game.game_over:
		return
	var cell: Vector2i = _focus_cell(game)
	if cell.x < 0:
		return
	# Relógio de PAREDE: a fase de decisão congela o Engine.time_scale.
	var beat: float = 0.5
	if TUNING.lane_halo_pulse_hz > 0.0:
		beat = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 1000.0 * TAU * TUNING.lane_halo_pulse_hz)
	var amount: float = TUNING.lane_halo_alpha * lerpf(0.55, 1.0, beat)
	var cells: Array[Vector2i] = game.tower_system._tower_footprint_cells(cell, game.tower_system._tower_slot(cell))
	if cells.is_empty():
		cells.append(cell)
	# Retângulo que cobre o footprint inteiro: a torre grande vira UMA casa só.
	var size := float(game.CELL)
	var box := Rect2(game._cell_to_pos(cells[0]) - Vector2(size, size) * 0.5, Vector2(size, size))
	for c in cells:
		box = box.merge(Rect2(game._cell_to_pos(c) - Vector2(size, size) * 0.5, Vector2(size, size)))
	CellHalo.draw_cell(game, box, TUNING.lane_halo_color, amount)


## Torre com o menu aberto, senão a torre sob o mouse. {-1,-1} = nenhuma.
static func _focus_cell(game: Node2D) -> Vector2i:
	if game.towers.has(game.tower_menu_target):
		return game.tower_menu_target
	if game.match_ui == null or game.match_ui._mouse_is_over_ui():
		return Vector2i(-1, -1)
	var hovered: Vector2i = game._resolve_cell(game._world_to_cell(game.get_global_mouse_position()))
	if game.towers.has(hovered):
		return hovered
	return Vector2i(-1, -1)
