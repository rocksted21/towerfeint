extends Control
## assault_trail.gd — o CAMINHO DO ATAQUE (2026-09-29): no lugar do tracejado fininho,
## as setinhas da carta ATAQUE correm do herói até a torre e cantos pulsam em volta
## dela, na cor de quem ataca. Setas enquanto ele vem (aviso + caminhada); cantos até o
## ataque acabar. Estado a 20 Hz; desenho por quadro só com ataque vivo.
## ver docs/notas/towers__tower_assault_call.md#caminho

const TUNING = preload("res://tuning/tower_assault_tuning.tres")
const CardTuning = preload("res://tuning/card_hand_tuning.tres")
const Trail = preload("res://scripts/ui/card_hand/card_target_trail.gd")
const Marks = preload("res://scripts/ui/card_hand/card_target_marks.gd")
const NONE := Vector2i(-1, -1)

var game: Node2D
## time -> {"cell": torre alvo, "coming": herói ainda indo (setas)}.
var _shown := {}
var _refresh := UiRefresh.new()
var _phase := 0.0
var _clock := 0.0
var _last_ms := 0


static func build(match_node: Node2D) -> Control:
	var node = new()
	node.name = "AssaultTrail"
	node.game = match_node
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	match_node.hud.add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node._last_ms = Time.get_ticks_msec()
	return node


# Relógio de PAREDE: a pausa dramática não congela o aviso.
func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	var dt: float = clampf(float(now - _last_ms) / 1000.0, 0.0, 0.1)
	_last_ms = now
	if _refresh.due():
		_evaluate()
	if _shown.is_empty():
		return
	_clock += dt
	_phase += float(CardTuning.trail_speed) * dt
	queue_redraw()


func _evaluate() -> void:
	var had: bool = not _shown.is_empty()
	_shown = {}
	if bool(TUNING.trail_enabled) and game.tower_assault != null and not game.game_over:
		for team in ["blue", "red"]:
			var active: Dictionary = game.blue_active if team == "blue" else game.red_active
			var coming: bool = str(active.get("type", "")) == "assault"
			var cell: Vector2i = _as_cell(active.get("target", NONE)) if coming else game.tower_assault.target(team)
			if cell != NONE and game.towers.has(cell):
				_shown[team] = {"cell": cell, "coming": coming}
	if had and _shown.is_empty():
		queue_redraw()


static func _as_cell(value: Variant) -> Vector2i:
	if value is Vector2i:
		return value
	if value is Array and value.size() >= 2:
		return Vector2i(int(value[0]), int(value[1]))
	return NONE


func _draw() -> void:
	var xform: Transform2D = game.get_global_transform_with_canvas()
	var pulse: float = 0.55 + 0.45 * (0.5 + 0.5 * sin(TAU * 2.0 * _clock))
	for team in _shown:
		var cell: Vector2i = _shown[team].cell
		var box: Rect2 = _tower_box(cell).grow(4.0)
		var color: Color = game.BLUE if team == "blue" else game.RED
		var corner := Color(color, pulse)
		Marks.corners(self, box, corner, 0.22 * pulse)
		if bool(_shown[team].coming):
			var hero: Vector2 = xform * HeroMotion.draw_pos(game, team)
			Trail.draw(self, Rect2(hero - Vector2(12.0, 12.0), Vector2(24.0, 24.0)), box, _phase, color)


## A torre inteira na tela (o mesmo retângulo dos alvos da carta ATAQUE).
func _tower_box(cell: Vector2i) -> Rect2:
	if game.board_ring != null:
		return game.board_ring._tower_rect(cell)
	var xform: Transform2D = game.get_global_transform_with_canvas()
	var half := Vector2(game.CELL, game.CELL) * 0.5
	return Rect2(xform * (game._cell_to_pos(cell) - half), Vector2(game.CELL, game.CELL) * xform.get_scale().abs())
