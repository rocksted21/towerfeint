extends RefCounted
## card_target_trail.gd — TRILHA DE SETAS (2026-09-29): com o ATAQUE escolhido,
## setinhas correm em arco da carta até cada torre marcada (jeito Slay the Spire,
## uma trilha por alvo). Só desenho: quem chama é card_target_marks.gd.
## ver docs/notas/ui__card_hand__card_hand.md#trilha

const TUNING = preload("res://tuning/card_hand_tuning.tres")
const SAMPLES := 40


## Uma trilha de `card` até `box`; `phase` em px anda sozinho (a mão soma a velocidade).
## `tint` (opcional): cor das setas; o herói atacando usa a do time (assault_trail.gd).
static func draw(canvas: CanvasItem, card: Rect2, box: Rect2, phase: float, tint: Color = Color(0, 0, 0, 0)) -> void:
	var goal: Vector2 = box.get_center()
	var from: Vector2 = _card_edge(card, goal)
	var span: float = from.distance_to(goal)
	if span < 8.0:
		return
	var ctrl: Vector2 = from.lerp(goal, 0.5) + Vector2(0.0, -span * float(TUNING.trail_arch))
	# Curva amostrada com o comprimento acumulado; para na borda da torre.
	var pts: Array = []
	var lens: Array = []
	var total := 0.0
	for i in SAMPLES + 1:
		var p: Vector2 = _bezier(from, ctrl, goal, float(i) / SAMPLES)
		if i > 0 and box.has_point(p):
			break
		if i > 0:
			total += p.distance_to(pts[-1])
		pts.append(p)
		lens.append(total)
	if pts.size() < 3:
		return
	var head: float = float(TUNING.trail_head_size)
	var step: float = maxf(float(TUNING.trail_spacing), 6.0)
	var room: float = total - head * 1.2
	var s: float = fposmod(phase, step)
	while s < room:
		var fade: float = clampf(s / (step * 1.5), 0.0, 1.0)
		_chevron(canvas, pts, lens, s, float(TUNING.trail_size), fade, tint)
		s += step
	_chevron(canvas, pts, lens, total - head * 0.5, head, 1.0, tint)


## A borda da carta que olha pro alvo (carta da esquerda sai pela direita).
static func _card_edge(card: Rect2, goal: Vector2) -> Vector2:
	var x: float = card.end.x if goal.x >= card.get_center().x else card.position.x
	return Vector2(x, card.get_center().y)


static func _bezier(a: Vector2, c: Vector2, b: Vector2, t: float) -> Vector2:
	return a.lerp(c, t).lerp(c.lerp(b, t), t)


## Um ">" no ponto `at` (px ao longo da curva), virado pra frente da curva.
static func _chevron(canvas: CanvasItem, pts: Array, lens: Array, at: float, size: float, alpha: float, tint: Color = Color(0, 0, 0, 0)) -> void:
	var i := 1
	while i < lens.size() - 1 and float(lens[i]) < at:
		i += 1
	var a: Vector2 = pts[i - 1]
	var b: Vector2 = pts[i]
	var seg: float = maxf(float(lens[i]) - float(lens[i - 1]), 0.001)
	var p: Vector2 = a.lerp(b, clampf((at - float(lens[i - 1])) / seg, 0.0, 1.0)).round()
	var fwd: Vector2 = (b - a).normalized()
	var side := Vector2(-fwd.y, fwd.x)
	var tip: Vector2 = p + fwd * size * 0.5
	var arm_back: Vector2 = p - fwd * size * 0.5
	var shape := PackedVector2Array([arm_back + side * size * 0.6, tip, arm_back - side * size * 0.6])
	var width: float = maxf(size * 0.34, 3.0)
	var ink: Color = TUNING.trail_outline
	ink.a *= alpha
	var fill: Color = tint if tint.a > 0.0 else TUNING.target_color
	fill.a *= alpha
	canvas.draw_polyline(shape, ink, width + 4.0)
	canvas.draw_polyline(shape, fill, width)
