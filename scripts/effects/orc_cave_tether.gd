extends Node2D
## orc_cave_tether.gd — a CORRENTE de pedra + o CAMINHO iluminado que ligam a
## boca da Caverna do Orc ("especial" do Orc, ver _orc_cave_fire em
## orc_tower.gd) ao inimigo que ela agarrou. Pendurado no CORPO da tropa puxada
## por _sync_cave_tether (troop_visuals.gd), igual ao RastroCaverna — mas em vez
## de só poeira, DESENHA a linha inteira: dá pra ver QUAL tropa foi escolhida
## ver docs/notas/effects__orc_cave_tether.md#cabecalho

var mouth := Vector2.ZERO
var from_pos := Vector2.ZERO
var team_color := Color(0.85, 0.72, 0.5)

const CHAIN_SEGMENTS := 10
const CHAIN_WIDTH := 3.0
const CHAIN_ZIGZAG := 2.8
const CHAIN_FLOW_SPEED := 6.0
const PATH_DASH := 5.0
const PATH_GAP := 4.0
const MARK_HALF := 6.0

var _t := 0.0
var _fade := 1.0
var _dying := false

func _process(delta: float) -> void:
	_t += delta
	if _dying:
		_fade = maxf(_fade - delta * 4.5, 0.0)
		if _fade <= 0.0:
			queue_free()
			return
	# Contra-escala: o corpo da tropa é reescrito com escala < 1 TODO frame (ver…
	# ver docs/notas/effects__orc_cave_tether.md#parent
	var parent := get_parent() as Node2D
	if parent != null and parent.scale.x != 0.0 and parent.scale.y != 0.0:
		scale = Vector2(1.0 / parent.scale.x, 1.0 / parent.scale.y)
	queue_redraw()

func extinguish() -> void:
	_dying = true

func _draw() -> void:
	var troop_local := Vector2.ZERO           # este nó == corpo da tropa agarrada
	var mouth_local := to_local(mouth)
	var from_local := to_local(from_pos)
	var alpha := _fade
	var tc := team_color

	# 1) CAMINHO — rota completa (ponto onde foi pega -> boca), tracejada e
	#    fraca: a "estrada" por onde a tropa está sendo arrastada.
	_draw_dashed(from_local, mouth_local, Color(tc.r, tc.g, tc.b, 0.30 * alpha), 1.5)

	# 2) CORRENTE — da tropa até a boca, grossa, em elos de ziguezague que
	#    "correm" pra dentro (fase anima com _t) e clareiam perto da boca.
	var axis := mouth_local - troop_local
	var length := axis.length()
	if length > 0.5:
		var perp := axis.orthogonal() / length
		var prev := troop_local
		for i in range(1, CHAIN_SEGMENTS + 1):
			var f := float(i) / float(CHAIN_SEGMENTS)
			var wobble := sin(f * PI * 3.0 - _t * CHAIN_FLOW_SPEED) * CHAIN_ZIGZAG * sin(f * PI)
			var point := troop_local + axis * f + perp * wobble
			var seg_a := lerpf(0.5, 0.95, f) * alpha
			draw_line(prev, point, Color(tc.r, tc.g, tc.b, seg_a), CHAIN_WIDTH)
			draw_circle(point, CHAIN_WIDTH * 0.8, Color(0.18, 0.13, 0.09, seg_a))
			prev = point
		draw_line(prev, mouth_local, Color(tc.r, tc.g, tc.b, 0.95 * alpha), CHAIN_WIDTH)

	# 3) COLCHETE na tropa agarrada — 4 cantos que pulsam: "é ESTA".
	var pulse := MARK_HALF + sin(_t * 12.0) * 1.4
	var mark_a := (0.55 + 0.35 * sin(_t * 12.0)) * alpha
	var mc := Color(tc.r, tc.g, tc.b, mark_a)
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var c: Vector2 = corner * pulse
		draw_line(c, c - Vector2(corner.x * 3.5, 0.0), mc, 1.6)
		draw_line(c, c - Vector2(0.0, corner.y * 3.5), mc, 1.6)

func _draw_dashed(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	var total := a.distance_to(b)
	if total <= 0.01:
		return
	var dir := (b - a) / total
	var pos := 0.0
	while pos < total:
		var seg_end := minf(pos + PATH_DASH, total)
		draw_line(a + dir * pos, a + dir * seg_end, col, w)
		pos = seg_end + PATH_GAP
