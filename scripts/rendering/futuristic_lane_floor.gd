@tool
extends Node2D
class_name FuturisticLaneFloor
## futuristic_lane_floor.gd — régua visual temporária do campo largo.
## Desenha o piso futurista sobre a lane central para mostrar claramente as
## células e as quatro faixas de marcha durante os testes de combate.

var game: Node2D

const FLOOR_COLOR := Color(0.035, 0.027, 0.075, 0.72)
const GRID_COLOR := Color(1.0, 0.827, 0.42, 0.22)
const BORDER_COLOR := Color(1.0, 0.827, 0.42, 0.72)

func configure(match_node: Node2D) -> void:
	game = match_node
	queue_redraw()

func _draw() -> void:
	var cell := 32.0
	var left := 0.0
	var top := 32.0
	var width := 11.0 * cell
	var height := 4.0 * cell
	if game != null:
		if not bool(game.wide_central_lane):
			return
		cell = float(game.CELL)
		left = float(game.ORIGIN.x) - cell * 0.5
		top = float(game.ORIGIN.y) + (float(game.FIELD_LANE) - 0.5) * cell
		width = float(game.COLS) * cell
		height = (float(game.FIELD_SPAN) + 1.0) * cell
	var rect := Rect2(left, top, width, height)

	# Piso escuro translúcido: mantém a arte do mapa visível, mas deixa a
	# posição da tropa comparável com as linhas do tabuleiro.
	draw_rect(rect, FLOOR_COLOR, true)
	var columns := int(width / cell)
	var rows := int(height / cell)
	for column in range(columns + 1):
		var x := left + float(column) * cell
		draw_line(Vector2(x, top), Vector2(x, top + height), GRID_COLOR, 1.0, true)
	for row in range(rows + 1):
		var y := top + float(row) * cell
		draw_line(Vector2(left, y), Vector2(left + width, y), GRID_COLOR, 1.0, true)

	draw_rect(rect, BORDER_COLOR, false, 2.0)
