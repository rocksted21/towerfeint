extends Node2D
## hero_martyr_marks.gd — o que o MÁRTIR mostra (2026-09-30): indo, o FIO dourado do Vossan até a
## aliada; ungida, a AURÉOLA girando em cima da cabeça; morrendo, a COLUNA DE LUZ que desce no
## corpo enquanto ele levanta. Provisório (Kenney + desenho) até a arte do PixelLab — troca no
## Inspector. Um nó só (por cima das tropas), criado por hero_skill_martyr.gd.
## ver docs/notas/heroes__hero_skill_martyr.md#visual
const TUNING = preload("res://tuning/hero_skill_tuning.tres")

var game: Node2D
## Ungidas e mirados ({team, target}); renovados a 0,5 s por hero_skill_martyr.gd.
var blessed: Array = []
var aims: Array = []
## Colunas no ar: {pos, born} (born = relógio de parede, s).
var _pillars: Array = []
## net_id de quem já ganhou coluna (cliente), pra não repetir a cada varredura.
var _seen := {}
var _light: Texture2D = null
var _halo: Texture2D = null


func setup(match_node: Node2D) -> void:
	game = match_node
	z_index = 19
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_light = _load(str(TUNING.martyr_pillar_texture))
	_halo = _load(str(TUNING.martyr_halo_texture))


func _load(path: String) -> Texture2D:
	return load(path) if path != "" and ResourceLoader.exists(path) else null


func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


## Ainda tem coluna no ar? (a camada não pode sumir no meio dela)
func busy() -> bool:
	var life := float(TUNING.martyr_pillar_seconds)
	for p in _pillars:
		if _now() - float(p.born) < life:
			return true
	return false


func pillar_at(world_pos: Vector2) -> void:
	_pillars.append({"pos": world_pos, "born": _now()})


## Cliente: a tropa levantada chegou no retrato — uma coluna por corpo.
func pillar_on(troop: Dictionary) -> void:
	var id := int(troop.get("net_id", 0))
	if _seen.has(id):
		return
	_seen[id] = true
	pillar_at(game.troop_system._troop_world_position(troop))


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	var ts = game.troop_system
	var t := _now()
	var cell := float(game.CELL)
	var color: Color = TUNING.martyr_color
	# Fio: do Vossan até a aliada que ele vai ungir.
	for aim in aims:
		var target: Dictionary = aim.get("target", {})
		if target.is_empty() or ts._group_count(target) <= 0:
			continue
		var at: Vector2 = ts._troop_world_position(target) + Vector2(0, -cell * 0.35)
		var hero_at: Vector2 = game.hero_lane_unit.world_pos(str(aim.get("team", ""))) + Vector2(0, -cell * 0.6)
		var line := color
		line.a *= 0.6
		draw_line(hero_at, at, line, 2.0)
	# Auréola: anel achatado girando em cima da cabeça.
	var w := cell * float(TUNING.martyr_halo_cells)
	for troop in blessed:
		if not (troop is Dictionary) or ts._group_count(troop) <= 0:
			continue
		var head: Vector2 = ts._troop_world_position(troop) + Vector2(0, -cell * float(TUNING.martyr_halo_lift_cells) + sin(t * TAU * 0.8) * 2.0)
		var c := color
		c.a *= 0.85 + 0.15 * sin(t * TAU * 1.5)
		if _halo != null:
			draw_texture_rect(_halo, Rect2(head - Vector2(w, w * 0.35) * 0.5, Vector2(w, w * 0.35)), false, c)
		else:
			draw_set_transform(head, 0.0, Vector2(1.0, 0.35))
			draw_arc(Vector2.ZERO, w * 0.5, 0.0, TAU, 24, c, 3.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Coluna de luz: desce rápido, fica, e some até alpha 0.
	var life := maxf(float(TUNING.martyr_pillar_seconds), 0.05)
	var alive: Array = []
	for p in _pillars:
		var k := (t - float(p.born)) / life
		if k >= 1.0:
			continue
		alive.append(p)
		var drop := clampf(k / 0.2, 0.0, 1.0)
		var fade := 1.0 - clampf((k - 0.6) / 0.4, 0.0, 1.0)
		var height := cell * float(TUNING.martyr_pillar_cells) * drop
		var width := cell * 0.9
		var foot: Vector2 = p.pos + Vector2(0, cell * 0.2)
		var c := color
		c.a = fade * 0.8
		var rect := Rect2(foot.x - width * 0.5, foot.y - height, width, height)
		if _light != null:
			draw_texture_rect(_light, rect, false, c)
		else:
			draw_rect(rect, c)
		var core := Color(1, 1, 1, fade * 0.7)
		draw_rect(Rect2(foot.x - width * 0.12, foot.y - height, width * 0.24, height), core)
	_pillars = alive
