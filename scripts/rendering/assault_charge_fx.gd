extends RefCounted
## assault_charge_fx.gd — o BRILHO do ataque carregado: halo atrás do herói que cresce e
## pulsa cada vez mais rápido, tremor, tinta quente e brasas subindo. Desenho puro, sem estado.
## Preload, não class_name. ver docs/notas/towers__assault_charge.md#brilho
const TUNING = preload("res://tuning/tower_assault_tuning.tres")
const Art = preload("res://scripts/data/hero_avatar_art.gd")
const DEFAULT_COLOR := Color(1.0, 0.7, 0.3)

## A AURA: branco com o alfa caindo do centro pra borda, feita 1x em código. (A PNG de luz
## tinha a cor pré-multiplicada e sujava a borda de preto.)
static var _glow: GradientTexture2D = null


static func glow_texture() -> Texture2D:
	if _glow == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.375, 0.69, 1.0])
		ramp.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.69), Color(1, 1, 1, 0.235), Color(1, 1, 1, 0)])
		_glow = GradientTexture2D.new()
		_glow.gradient = ramp
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128
		_glow.height = 128
	return _glow


static func color(hero_id: String) -> Color:
	var colors: Variant = TUNING.get("charge_colors")
	if colors is Dictionary and colors.has(hero_id):
		return Color(colors[hero_id])
	return DEFAULT_COLOR


## Deslocamento do corpo (pixel inteiro, só na horizontal).
static func shake(pose: Dictionary) -> Vector2:
	var amount: float = float(_num("charge_shake_px", 1.5)) * float(pose.get("charge", 0.0))
	if str(pose.get("phase", "")) == "stop":
		amount = 2.0  # hit stop: treme congelado no contato

	return Vector2(roundf(float(pose.get("shake", 0.0)) * amount), 0.0)


## Tinta do sprite: esquenta junto com o pulso.
static func tint(hero_id: String, pose: Dictionary) -> Color:
	var heat: float = 0.45 * float(pose.get("charge", 0.0)) * float(pose.get("pulse", 0.0))
	return Color.WHITE.lerp(color(hero_id).lightened(0.35), heat)


## Halo atrás do herói (chamar ANTES de desenhar o corpo).
static func draw_back(target: CanvasItem, hero_id: String, center: Vector2, size: Vector2, pose: Dictionary) -> void:
	var charge: float = float(pose.get("charge", 0.0))
	if charge <= 0.01:
		return
	var pulse: float = float(pose.get("pulse", 0.0))
	var c: Color = color(hero_id)
	var grow: float = lerpf(0.7, float(_num("charge_glow_size", 1.5)), charge) * (0.94 + 0.12 * pulse)
	var box: Vector2 = Vector2(size.x, size.x) * grow
	var alpha: float = float(_num("charge_glow_alpha", 0.6)) * charge * (0.6 + 0.4 * pulse)
	var mid: Vector2 = center + Vector2(0.0, -size.y * 0.1)
	target.draw_texture_rect(glow_texture(), Rect2(mid - box * 0.5, box), false, Color(c.r, c.g, c.b, alpha))


## Brasas subindo em volta (chamar DEPOIS do corpo). Só segurando a carga.
static func draw_front(target: CanvasItem, hero_id: String, center: Vector2, size: Vector2, pose: Dictionary, clock: float) -> void:
	var charge: float = float(pose.get("charge", 0.0))
	var count: int = int(_num("charge_embers", 7))
	if charge <= 0.05 or count <= 0 or str(pose.get("phase", "")) != "hold":
		return
	var c: Color = color(hero_id).lightened(0.4)
	for i in count:
		var rise: float = fposmod(clock * 0.9 + float(i) / float(count), 1.0)
		var x: float = center.x + sin(float(i) * 2.39996 + clock * 1.7) * size.x * 0.34 * (1.0 - rise * 0.4)
		var y: float = center.y + size.y * 0.3 - rise * size.y * 0.85
		var side: float = 3.0 if i % 3 == 0 else 2.0
		target.draw_rect(Rect2(Vector2(roundf(x), roundf(y)), Vector2(side, side)), Color(c.r, c.g, c.b, (1.0 - rise) * charge))


## ONDA DE CHÃO (09-29): o martelo bateu em `from` e o impacto corre até `to` (a torre). `t` 0..1.
## Anel achatado no chão onde bateu, frente da onda (arco achatado) com rastro de pedrinhas e a
## rachadura desenhada por trás. Desenho puro. ver docs/notas/towers__assault_charge.md#onda
static func draw_wave(target: CanvasItem, hero_id: String, from: Vector2, to: Vector2, t: float) -> void:
	# Herói com PROJÉTIL em pixel art (Revoada): a folha voa reta do herói até o alvo.
	var sheet: Texture2D = Art.charge_projectile(hero_id)
	if sheet != null:
		var art_angle: Variant = Art.charge_projectile_angle(hero_id)
		var spin: float = 0.0 if art_angle == null else (to - from).angle() - float(art_angle)
		var own: Variant = Art.charge_projectile_scale(hero_id)
		_draw_projectile(target, sheet, from.lerp(to, t), spin, float(own) if own != null else float(_num("projectile_scale", 1.0)))
		return
	var hot: Color = color(hero_id)
	var width: float = float(_num("charge_wave_width", 18.0))
	var dir: Vector2 = (to - from).normalized() if to.distance_to(from) > 1.0 else Vector2.DOWN
	var side := Vector2(-dir.y, dir.x)
	var ease_t: float = 1.0 - (1.0 - t) * (1.0 - t)
	var front: Vector2 = from.lerp(to, ease_t)
	# Onde o martelo bateu: anel de poeira que abre e some.
	_ellipse(target, from, 8.0 + 26.0 * ease_t, Color(1.0, 0.95, 0.85, 0.9 * (1.0 - t)), 3.0)
	# Rachadura: zigue-zague fixo do martelo até a frente.
	var steps := 6
	var crack := PackedVector2Array()
	for i in steps + 1:
		var k: float = float(i) / float(steps)
		var jig: float = (3.0 if i % 2 == 0 else -3.0) if i > 0 and i < steps else 0.0
		crack.append((from.lerp(front, k) + side * jig).round())
	target.draw_polyline(crack, Color(0.08, 0.05, 0.04, 0.9), 5.0)
	target.draw_polyline(crack, Color(hot.lightened(0.3), 1.0), 2.0)
	# Pedrinhas saltando atrás da frente (posições fixas, sem sorteio).
	for i in 5:
		var back: float = float(i + 1) * 0.12
		if ease_t - back <= 0.0:
			continue
		var at: Vector2 = from.lerp(to, ease_t - back) + side * (width * 0.35 * (1.0 if i % 2 == 0 else -1.0))
		var hop: float = sin(clampf((ease_t - back) * PI * 3.0, 0.0, PI)) * 6.0
		target.draw_rect(Rect2((at - Vector2(2.0, 2.0 + hop)).round(), Vector2(4, 4)), Color(0.55, 0.45, 0.35, 1.0 - t * 0.6))
	# A FRENTE: arco achatado largo, branco por dentro e cor do herói por fora.
	var blob := PackedVector2Array()
	for i in 20:
		var a: float = TAU * float(i) / 20.0
		blob.append(front + Vector2(cos(a) * width * 0.55, sin(a) * width * 0.55 * 0.45))
	target.draw_colored_polygon(blob, Color(hot, 0.45))
	_ellipse(target, front, width * 0.55, Color(hot, 1.0), 5.0)
	_ellipse(target, front, width * 0.3, Color(1.0, 1.0, 1.0, 1.0), 3.0)


## Um quadro da folha do projétil (quadros quadrados lado a lado), centrado em `at`.
static func _draw_projectile(target: CanvasItem, sheet: Texture2D, at: Vector2, spin: float, scale: float) -> void:
	var side: float = float(sheet.get_height())
	var count: int = maxi(int(float(sheet.get_width()) / maxf(side, 1.0)), 1)
	var frame: int = int(float(Time.get_ticks_msec()) / 1000.0 * float(_num("projectile_fps", 12.0))) % count
	var drawn: float = side * scale
	# Girado em volta do centro (a corrente aponta pro alvo); os outros com spin 0.
	target.draw_set_transform(at.round(), spin, Vector2.ONE)
	target.draw_texture_rect_region(sheet, Rect2(-Vector2(drawn, drawn) * 0.5, Vector2(drawn, drawn)), Rect2(float(frame) * side, 0.0, side, side))
	target.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Anel achatado (chão em perspectiva: meia altura).
static func _ellipse(target: CanvasItem, center: Vector2, radius: float, tint: Color, line: float) -> void:
	var points := PackedVector2Array()
	for i in 21:
		var a: float = TAU * float(i) / 20.0
		points.append(center + Vector2(cos(a) * radius, sin(a) * radius * 0.45))
	target.draw_polyline(points, tint, line)


static func _num(key: String, fallback: float) -> float:
	var value: Variant = TUNING.get(key)
	return float(value) if value != null else fallback
