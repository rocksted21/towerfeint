extends Node2D
## hero_charm_marks.gd — o que o ENCANTO mostra (2026-09-27): indo, o FIO da Velara até o alvo e
## a MIRA girando nele; encantada, ANEL no chão (por baixo do corpo) e CORAÇÃO flutuando na
## cabeça. Provisório (Kenney) até a arte do PixelLab — tudo troca no Inspector.
## Um nó só (chão) + filho "Top" (por cima das tropas), criados por hero_skill_charm.gd.
## ver docs/notas/heroes__hero_skill_charm.md#visual
const TUNING = preload("res://tuning/hero_skill_tuning.tres")

var game: Node2D
## Tropas encantadas e mirados ({team, target}); renovados a 0,5 s por hero_skill_charm.gd.
var charmed: Array = []
var aims: Array = []
var _top: Node2D = null
var _ring: Texture2D = null
var _aim: Texture2D = null
var _symbol: Texture2D = null


func setup(match_node: Node2D) -> void:
	game = match_node
	# Chão (como o círculo do tambor): o anel fica por baixo do corpo.
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_ring = _load(str(TUNING.charm_ring_texture))
	_aim = _load(str(TUNING.charm_aim_texture))
	_symbol = _load(str(TUNING.charm_symbol_texture))
	_top = Node2D.new()
	_top.name = "Top"
	_top.z_index = 19
	_top.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_top.draw.connect(_draw_top)
	add_child(_top)


func _load(path: String) -> Texture2D:
	return load(path) if path != "" and ResourceLoader.exists(path) else null


func _process(_delta: float) -> void:
	queue_redraw()
	_top.queue_redraw()


## Chão: anel sob cada encantada, enquanto o controle durar.
func _draw() -> void:
	if game == null or _ring == null:
		return
	var ts = game.troop_system
	var t := float(Time.get_ticks_msec()) / 1000.0
	for troop in charmed:
		if not (troop is Dictionary) or ts._group_count(troop) <= 0:
			continue
		var color: Color = TUNING.charm_color
		var side := float(game.CELL) * float(TUNING.charm_ring_cells) * (1.0 + 0.06 * sin(t * TAU * 1.5))
		var at: Vector2 = ts._troop_world_position(troop) + Vector2(0, float(game.CELL) * 0.25)
		draw_texture_rect(_ring, Rect2(at - Vector2(side, side * 0.5) * 0.5, Vector2(side, side * 0.5)), false, color)


## Por cima: fio + mira no alvo; coração na cabeça da encantada.
func _draw_top() -> void:
	if game == null:
		return
	var ts = game.troop_system
	var t := float(Time.get_ticks_msec()) / 1000.0
	var color: Color = TUNING.charm_color
	var cell := float(game.CELL)
	for aim in aims:
		var target: Dictionary = aim.get("target", {})
		if target.is_empty() or ts._group_count(target) <= 0:
			continue
		var at: Vector2 = ts._troop_world_position(target) + Vector2(0, -cell * 0.35)
		var hero_at: Vector2 = game.hero_lane_unit.world_pos(str(aim.get("team", ""))) + Vector2(0, -cell * 0.6)
		var line := color
		line.a *= 0.7
		_top.draw_line(hero_at, at, line, 2.5)
		if _aim != null:
			var side := cell * float(TUNING.charm_aim_cells) * (1.0 + 0.1 * sin(t * TAU * 3.0))
			_top.draw_set_transform(at, t * 2.0, Vector2.ONE)
			_top.draw_texture_rect(_aim, Rect2(Vector2(-side, -side) * 0.5, Vector2(side, side)), false, color)
			_top.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _symbol == null:
		return
	for troop in charmed:
		if not (troop is Dictionary) or ts._group_count(troop) <= 0:
			continue
		var c := color
		var side := cell * float(TUNING.charm_symbol_cells)
		var head: Vector2 = ts._troop_world_position(troop) + Vector2(0, -cell * 1.25 + sin(t * TAU * 1.2) * 3.0)
		_top.draw_texture_rect(_symbol, Rect2(head - Vector2(side, side) * 0.5, Vector2(side, side)), false, c)
