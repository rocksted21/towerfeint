extends Node2D
## rune_core_drag_effect.gd — o tentáculo do Núcleo de Runas (torre "especial"
## do herói infernal — a cena é Torre_Infernal_Especial.tscn. Quando o núcleo daria o golpe
## LETAL num inimigo, em vez de matar ele PARALISA (ver _rune_core_capture em
## vampire_tower.gd) e este efeito:
## ver docs/notas/effects__rune_core_drag_effect.md#cabecalho

const EMBER_TEXTURE := preload("res://FX/kenney_particle_pack/circle_05.png")

const REACH_TIME := 0.24   # a corrente saindo do núcleo até o corpo
const SNAP_TIME := 0.22    # flash + recolhe no fim
const CHAIN_LINKS := 9
const CHAIN_WIDTH := 3.0
const HOT := Color(1.0, 0.42, 0.16, 1.0)

var anchor := Vector2.ZERO
var grab := Vector2.ZERO
var tint := Color(0.85, 0.4, 0.3)
var follow_troop: Dictionary = {}
var drag_time := 0.55
var hold_time := 1.0

var _t := 0.0
var _total := 0.0
var _last_victim := Vector2.ZERO
var _embers: CPUParticles2D

func _ready() -> void:
	_last_victim = grab
	_total = maxf(drag_time, REACH_TIME) + hold_time + SNAP_TIME
	_embers = CPUParticles2D.new()
	_embers.texture = EMBER_TEXTURE
	_embers.emitting = false
	_embers.amount = 14
	_embers.lifetime = 0.7
	_embers.local_coords = false
	_embers.direction = Vector2.UP
	_embers.spread = 40.0
	_embers.gravity = Vector2(0.0, -60.0)
	_embers.initial_velocity_min = 20.0
	_embers.initial_velocity_max = 55.0
	# Metade do tamanho de antes (pedido do usuário 2026-08-30).
	_embers.scale_amount_min = 0.02
	_embers.scale_amount_max = 0.05
	# Gradiente com alpha caindo a 0 no fim da vida da partícula — cada faísca
	# some suave em vez de piscar pro nada.
	var ramp := Gradient.new()
	ramp.set_color(0, Color(HOT.r, HOT.g, HOT.b, 0.9))
	ramp.set_color(1, Color(HOT.r, HOT.g, HOT.b, 0.0))
	_embers.color_ramp = ramp
	# O tentáculo acompanha a captura e também precisa passar por cima da face do
	# cliff; o corpo capturado usa o mesmo z absoluto durante o puxão.
	_embers.z_as_relative = false
	_embers.z_index = 1
	add_child(_embers)

func _process(delta: float) -> void:
	_t += delta
	if _t >= _total:
		queue_free()
		return
	var hold_start := maxf(drag_time, REACH_TIME)
	var in_hold := _t >= hold_start and _t < hold_start + hold_time
	if _embers != null:
		_embers.global_position = _victim_pos()
		_embers.emitting = in_hold
	queue_redraw()

## Ponta viva da corrente: a posição do CORPO real da tropa capturada (via
## visual_nodes), com cache pra quando o nó já foi liberado.
func _victim_pos() -> Vector2:
	if not follow_troop.is_empty():
		var hold_end := maxf(drag_time, REACH_TIME) + hold_time
		if _t >= hold_end:
			# Snap final: solta o corpo (que já voltou a marchar) e recolhe a
			# corrente pra dentro da torre.
			_last_victim = _last_victim.lerp(anchor, clampf((_t - hold_end) / SNAP_TIME, 0.0, 1.0))
			return _last_victim
		var vn: Array = follow_troop.get("visual_nodes", [])
		if not vn.is_empty() and is_instance_valid(vn[0]):
			_last_victim = (vn[0] as Node2D).global_position
		return _last_victim
	# Modo autônomo (sem tropa): interpola grab -> meio -> volta.
	var hold_start := maxf(drag_time, REACH_TIME)
	if _t < hold_start:
		return grab.lerp(anchor.lerp(grab, 0.4), clampf(_t / maxf(hold_start, 0.001), 0.0, 1.0))
	if _t < hold_start + hold_time:
		var wob := (_t - hold_start) * 40.0
		return anchor.lerp(grab, 0.4) + Vector2(sin(wob) * 1.6, cos(wob * 1.3) * 1.6)
	var s := (_t - hold_start - hold_time) / SNAP_TIME
	return anchor.lerp(grab, 0.4).lerp(anchor, ease(clampf(s, 0.0, 1.0), 2.0))

func _draw() -> void:
	var a := to_local(anchor)
	var v := to_local(_victim_pos())
	var reach_f := clampf(_t / REACH_TIME, 0.0, 1.0)
	var tip := a.lerp(v, reach_f) if _t < REACH_TIME else v
	_draw_chain(a, tip)
	if _t < REACH_TIME:
		return

	var hold_start := maxf(drag_time, REACH_TIME)
	var snapping := _t >= hold_start + hold_time
	if snapping:
		var flash := 1.0 - clampf((_t - hold_start - hold_time) / SNAP_TIME, 0.0, 1.0)
		draw_circle(v, 10.0 * flash + 3.0, Color(1, 1, 1, flash * 0.9))

	# Modo autônomo desenha uma "vítima"; no modo follow o corpo real é a vítima.
	if follow_troop.is_empty() and not snapping:
		var hold_k := clampf((_t - hold_start) / hold_time, 0.0, 1.0) if _t >= hold_start else 0.0
		var heat := sin(_t * 22.0) * 0.5 + 0.5
		var col := tint.lerp(HOT, hold_k * (0.35 + 0.65 * heat))
		var r := 4.5 + sin(_t * 18.0) * (0.6 + hold_k * 1.4)
		draw_circle(v, r * 1.7, Color(col.r, col.g, col.b, 0.28))
		draw_circle(v, r, col)
		for i in 4:
			var ang := _t * 6.0 + i * TAU / 4.0 + sin(_t * 13.0 + i) * 0.8
			draw_line(v, v + Vector2(cos(ang), sin(ang)) * (r + 3.0 + hold_k * 2.5), Color(col.r, col.g, col.b, 0.85), 1.6)

func _draw_chain(a: Vector2, b: Vector2) -> void:
	var axis := b - a
	var length := axis.length()
	if length < 0.5:
		return
	var perp := axis.orthogonal() / length
	var prev := a
	for i in range(1, CHAIN_LINKS + 1):
		var f := float(i) / float(CHAIN_LINKS)
		var wob := sin(f * PI * 3.0 - _t * 7.0) * 2.4 * sin(f * PI)
		var p := a + axis * f + perp * wob
		draw_line(prev, p, Color(tint.r, tint.g, tint.b, 0.9), CHAIN_WIDTH)
		draw_circle(p, CHAIN_WIDTH * 0.75, Color(0.12, 0.09, 0.12, 0.9))
		prev = p
