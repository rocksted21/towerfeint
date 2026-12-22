extends Node2D
## hero_fuse_marks.gd — o que a FUSÃO mostra enquanto a Lumali vai (2026-09-27): um ANEL verde
## pulsando no chão de cada tropa do grupo, pra ler "essas viram uma só". O resto (gosma voando,
## a que fica inchando e crescendo) é a fusão das slimes, reaproveitada. Provisório (Kenney) até
## a arte do PixelLab. Um nó por time, criado por hero_skill_fuse.gd.
## ver docs/notas/heroes__hero_skill_fuse.md#visual
const TUNING = preload("res://tuning/hero_skill_tuning.tres")

var game: Node2D
## A slime-alvo; renovada todo quadro por hero_skill_fuse.gd.
var group: Array = []
var _ring: Texture2D = null


func setup(match_node: Node2D) -> void:
	game = match_node
	# Chão (como o círculo do tambor): o anel fica por baixo do corpo.
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var path := str(TUNING.fuse_ring_texture)
	if path != "" and ResourceLoader.exists(path):
		_ring = load(path)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if game == null or _ring == null:
		return
	var ts = game.troop_system
	var t := float(Time.get_ticks_msec()) / 1000.0
	var cell := float(game.CELL)
	for i in group.size():
		var troop: Variant = group[i]
		if not (troop is Dictionary) or ts._group_count(troop) <= 0:
			continue
		# A que fica pulsa maior; as que vão ser engolidas, menores e fora de fase.
		var size := cell * float(TUNING.fuse_ring_cells) * (1.25 if i == 0 else 1.0) * (1.0 + 0.1 * sin(t * TAU * 2.5 + float(i)))
		var at: Vector2 = ts._troop_world_position(troop) + Vector2(0, cell * 0.25)
		draw_texture_rect(_ring, Rect2(at - Vector2(size, size * 0.5) * 0.5, Vector2(size, size * 0.5)), false, TUNING.fuse_color)
