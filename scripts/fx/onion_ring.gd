extends RefCounted
class_name OnionRing
## onion_ring.gd — as CASCAS: retângulos de cantos arredondados desenhados
## concêntricos, cada um um pouco maior e mais fraco que o anterior.
## ver docs/notas/fx__onion_ring.md#cabecalho

## Pontos do contorno de `rect` com cantos de raio `radius`, fechado (o último
## ponto repete o primeiro, pra draw_polyline não deixar o canto aberto).
static func outline(rect: Rect2, radius: float, corner_steps: int = 4) -> PackedVector2Array:
	var r: float = clampf(radius, 0.0, minf(rect.size.x, rect.size.y) * 0.5)
	var left: float = rect.position.x
	var top: float = rect.position.y
	var right: float = rect.end.x
	var bottom: float = rect.end.y
	var points := PackedVector2Array()
	points.append(Vector2(left + r, top))
	points.append(Vector2(right - r, top))
	_corner(points, Vector2(right - r, top + r), r, -PI * 0.5, 0.0, corner_steps)
	points.append(Vector2(right, bottom - r))
	_corner(points, Vector2(right - r, bottom - r), r, 0.0, PI * 0.5, corner_steps)
	points.append(Vector2(left + r, bottom))
	_corner(points, Vector2(left + r, bottom - r), r, PI * 0.5, PI, corner_steps)
	points.append(Vector2(left, top + r))
	_corner(points, Vector2(left + r, top + r), r, PI, PI * 1.5, corner_steps)
	return points


static func _corner(points: PackedVector2Array, center: Vector2, radius: float, from_angle: float, to_angle: float, steps: int) -> void:
	if radius <= 0.0:
		return
	for step in range(1, steps + 1):
		var angle: float = lerpf(from_angle, to_angle, float(step) / float(steps))
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)


## As cascas de uma vez.
## ver docs/notas/fx__onion_ring.md#draw-burst
static func draw_burst(canvas: CanvasItem, rect: Rect2, color: Color, amount: float, count: int, spread: float, width: float, radius: float) -> void:
	if amount <= 0.001 or count <= 0:
		return
	for i in count:
		var step: float = float(i + 1)
		var grow: float = spread * step * amount
		var shell: Color = color
		# A casca de fora nasce mais fraca que a de dentro, e todas somem
		# junto com o `amount` — sem isso a última fica pendurada na tela.
		shell.a = color.a * amount * (1.0 - float(i) / float(count + 1))
		if shell.a <= 0.004:
			continue
		canvas.draw_polyline(outline(rect.grow(grow), radius + grow * 0.5), shell, width)
