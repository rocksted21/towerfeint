extends Node2D
## penance_cross.gd — a CRUZ DE LUZ do soco da Penitência: no quadro do impacto, estrelas douradas
## estouram no corpo da vítima, anel de onda no chão, e uma cruz pixel pequena salta EM CIMA da
## cabeça, sobe e some até alpha 0. Cena: PenanceCrossFX.tscn (partículas no Inspector).
## ver docs/notas/troops__penance_cross.md#cabecalho
const TUNING: MonkPenanceTuning = preload("res://tuning/monk_penance_tuning.tres")
const SCENE_PATH := "res://scenes/effects/PenanceCrossFX.tscn"
const GLOW_PATH := "res://FX/kenney_particle_pack/light_01.png"
## Segundos do salto da cruz (0 -> cross_punch -> 1) e do anel de onda.
const POP_SECONDS := 0.12
const RING_SECONDS := 0.3

var _cell := 32.0
var _age := 0.0
var _glow: Texture2D = null
var _emissores: Array[CPUParticles2D] = []


## HOST (ou solo): solta a cruz em `world_pos` e manda pro cliente.
static func spawn(game: Node2D, world_pos: Vector2) -> void:
	show_at(game, world_pos)
	if game.net_match != null:
		game.net_match.record_penance_cross(world_pos)


## Só o desenho (host e cliente). `world_pos` = centro da vítima (onde o golpe entra).
static func show_at(game: Node2D, world_pos: Vector2) -> void:
	if not TUNING.cross_enabled:
		return
	# load (não preload): a cena aponta pra este script; preload dos dois lados vira ciclo.
	var node = (load(SCENE_PATH) as PackedScene).instantiate()
	node._cell = float(game.CELL)
	node.position = world_pos
	game.add_child(node)


func _ready() -> void:
	z_index = 22
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_glow = load(GLOW_PATH) if ResourceLoader.exists(GLOW_PATH) else null
	var brilho := get_node_or_null("Brilho") as Node2D
	if brilho != null:
		brilho.position = _cross_center()
	for child in get_children():
		var particles := child as CPUParticles2D
		if particles != null:
			_emissores.append(particles)
			particles.emitting = true


func _process(delta: float) -> void:
	_age += delta
	if _age >= TUNING.cross_seconds and not _any_emitting():
		queue_free()
		return
	queue_redraw()


func _any_emitting() -> bool:
	for particles in _emissores:
		if particles.emitting:
			return true
	return false


func _cross_center() -> Vector2:
	return Vector2(0.0, -_cell * TUNING.cross_lift_cells)


func _draw() -> void:
	var life := maxf(TUNING.cross_seconds, 0.05)
	if _age >= life:
		return
	var k := _age / life
	var gold: Color = TUNING.tint_color
	_draw_ring(gold)
	# Cruz sobe ~1/3 de célula enquanto vive e some na segunda metade.
	var rise := 1.0 - pow(1.0 - k, 2.0)
	var center := _cross_center() + Vector2(0.0, -_cell * 0.35 * rise)
	var fade := 1.0 - clampf((k - 0.5) / 0.5, 0.0, 1.0)
	# Salto: 0 -> cross_punch na 1ª metade do POP, volta a 1 na 2ª.
	var p := clampf(_age / POP_SECONDS, 0.0, 1.0)
	var scale_now := lerpf(0.0, TUNING.cross_punch, p / 0.5) if p < 0.5 else lerpf(TUNING.cross_punch, 1.0, (p - 0.5) / 0.5)
	var h := roundf(_cell * TUNING.cross_cells * scale_now)
	if h < 3.0:
		return
	# Clarão curto atrás da cruz.
	var flash := 1.0 - clampf(_age / (POP_SECONDS * 1.5), 0.0, 1.0)
	if flash > 0.0 and _glow != null:
		var side := h * 2.2
		draw_texture_rect(_glow, Rect2(center - Vector2(side, side) * 0.5, Vector2(side, side)), false, Color(1, 0.97, 0.8, flash * 0.85))
	_draw_cross(center.round(), h, gold, fade)


## Anel de onda deitado no chão, no ponto do golpe.
func _draw_ring(gold: Color) -> void:
	var t := _age / RING_SECONDS
	if t >= 1.0:
		return
	var e := 1.0 - pow(1.0 - t, 3.0)
	var ring := gold
	ring.a = (1.0 - t) * 0.9
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_arc(Vector2.ZERO, _cell * (0.15 + 0.6 * e), 0.0, TAU, 24, ring, 3.0 * (1.0 - t) + 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Cruz pixel: contorno escuro de 1px, corpo dourado, miolo claro. Travessa a 30% do topo.
func _draw_cross(c: Vector2, h: float, gold: Color, fade: float) -> void:
	var bar := maxf(2.0, roundf(h * 0.26))
	var arm := roundf(h * 0.72)
	var top := c.y - roundf(h * 0.5)
	var arm_y := top + roundf(h * 0.3) - floorf(bar * 0.5)
	var v := Rect2(c.x - floorf(bar * 0.5), top, bar, h)
	var a := Rect2(c.x - floorf(arm * 0.5), arm_y, arm, bar)
	var outline := Color(0.22, 0.12, 0.03, fade * 0.95)
	var body := gold
	body.a = fade
	draw_rect(v.grow(1.0), outline)
	draw_rect(a.grow(1.0), outline)
	draw_rect(v, body)
	draw_rect(a, body)
	if bar >= 4.0:
		var core := Color(1, 1, 0.9, fade)
		var cw := floorf(bar * 0.4)
		draw_rect(Rect2(c.x - floorf(cw * 0.5), top + 1.0, cw, h - 2.0), core)
		draw_rect(Rect2(a.position.x + 1.0, arm_y + floorf((bar - cw) * 0.5), arm - 2.0, cw), core)
