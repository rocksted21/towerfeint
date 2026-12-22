extends RefCounted
## hero_home_task_fx.gd — o EFEITO PROVISÓRIO do +MANA/+OURO no herói (2026-10-01, por código
## até a animação do PixelLab): meditando ele FLUTUA, tinge de azul, aura atrás e faíscas
## subindo; minerando ele dá a MARTELADA (afunda e volta) com faísca dourada e pó a cada golpe.
## Só desenho. ver docs/notas/heroes__base__hero_home_task.md#efeito

const TUNING = preload("res://tuning/hero_home_task_tuning.tres")
const MEDITATE := "meditate"
const MINE := "mine"


## Quanto o corpo anda (px de mundo, inteiro pra cair no pixel).
static func body_offset(pose: Dictionary, clock: float) -> Vector2:
	var t: float = float(pose.get("t", 0.0))
	if str(pose.get("kind", "")) == MEDITATE:
		var rise: float = float(TUNING.levitate_px) * smoothstep(0.0, 0.4, t)
		var bob: float = float(TUNING.levitate_bob_px) * sin(TAU * float(TUNING.levitate_bob_hz) * clock)
		return Vector2(0.0, roundf(-rise + bob))
	return Vector2(0.0, roundf(float(TUNING.mine_dip_px) * _strike(t)))


## Tinta do herói: azul respirando meditando; minerando fica a cor de sempre.
static func tint(pose: Dictionary, clock: float) -> Color:
	if str(pose.get("kind", "")) != MEDITATE:
		return Color.WHITE
	var wave: float = 0.5 + 0.5 * sin(TAU * float(TUNING.levitate_bob_hz) * clock)
	return Color.WHITE.lerp(TUNING.meditate_color, 0.3 + 0.15 * wave)


## Atrás do corpo: a aura (meditar) ou o pó no chão (minerar).
static func draw_back(canvas: CanvasItem, center: Vector2, size: Vector2, pose: Dictionary, clock: float) -> void:
	var t: float = float(pose.get("t", 0.0))
	var feet: Vector2 = _ground(center, size, pose, clock)
	if str(pose.get("kind", "")) == MEDITATE:
		var col: Color = TUNING.meditate_color
		var wave: float = 0.5 + 0.5 * sin(TAU * float(TUNING.levitate_bob_hz) * clock)
		var r: float = float(TUNING.aura_radius) * (1.0 + 0.08 * wave) * smoothstep(0.0, 0.3, t)
		# Primeiro quadro: raio zero viraria polígono degenerado (erro de triangulação).
		if r < 1.0:
			return
		for i in 3:
			canvas.draw_circle(center, r * (1.0 - 0.22 * float(i)), Color(col, 0.10 + 0.07 * float(i)))
		# A marca no chão de onde ele subiu.
		_ellipse(canvas, feet, Vector2(r * 0.8, r * 0.25), Color(col, 0.35 + 0.2 * wave))
		return
	var hit: float = _strike(t)
	_ellipse(canvas, feet, Vector2(10.0 + 6.0 * hit, 3.0 + 1.5 * hit), Color(0.25, 0.18, 0.1, 0.35))
	if hit > 0.05:
		_ellipse(canvas, feet, Vector2(8.0 + 14.0 * (1.0 - hit), 3.0 + 3.0 * (1.0 - hit)), Color(0.85, 0.75, 0.6, 0.5 * hit))


## Na frente do corpo: a BARRA DE CAST + faíscas azuis subindo (meditar) ou dourada e
## cascalho no golpe (minerar).
static func draw_front(canvas: CanvasItem, center: Vector2, size: Vector2, pose: Dictionary, clock: float, team: String = "blue") -> void:
	var t: float = float(pose.get("t", 0.0))
	var feet: Vector2 = _ground(center, size, pose, clock)
	draw_cast_bar(canvas, center, size, pose, clock, team)
	if str(pose.get("kind", "")) == MEDITATE:
		var col: Color = TUNING.meditate_color.lightened(0.35)
		var n: int = int(TUNING.meditate_sparks)
		for i in n:
			var k: float = fposmod(clock * 0.6 + float(i) / float(maxi(n, 1)), 1.0)
			var x: float = center.x + (float(i) - float(n - 1) * 0.5) * 5.0 + sin(clock * 3.0 + float(i)) * 1.5
			var p := Vector2(x, feet.y - k * size.y * 0.75)
			canvas.draw_rect(Rect2(p.round() - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), Color(col, 1.0 - k))
		return
	var phase: float = fposmod(t * float(TUNING.mine_strike_hz), 1.0)
	if phase > 0.45:
		return
	var fly: float = phase / 0.45
	var gold: Color = TUNING.mine_color
	var n2: int = int(TUNING.mine_sparks)
	var seed_k: int = int(floor(t * float(TUNING.mine_strike_hz)))
	for i in n2:
		var ang: float = PI + PI * (float(i) + 0.5) / float(maxi(n2, 1)) + float((seed_k * 7 + i * 3) % 5) * 0.06
		var dir := Vector2(cos(ang), sin(ang))
		var p := feet + dir * (4.0 + 14.0 * fly) + Vector2(0.0, 18.0 * fly * fly)
		var c: Color = gold if i % 2 == 0 else Color(0.7, 0.66, 0.6)
		canvas.draw_rect(Rect2(p.round() - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), Color(c, 1.0 - fly))


## BARRA DE CAST (10-01, "com um cast"): quanto falta, à vista dos DOIS — é ela que diz pro rival
## "tá preso meditando" / "tá minerando". Do lado do campo: azul embaixo dos pés, vermelho em
## cima da cabeça (a placa do herói mora do outro lado). ver docs/notas/heroes__base__hero_home_task.md#preso
static func draw_cast_bar(canvas: CanvasItem, center: Vector2, size: Vector2, pose: Dictionary, clock: float, team: String) -> void:
	var bar: Vector2 = TUNING.cast_bar_size
	var base: Vector2 = center - body_offset(pose, clock)
	var y: float = base.y + size.y * 0.3 + float(TUNING.cast_bar_gap) if team == "blue" \
		else base.y - size.y * 0.42 - float(TUNING.cast_bar_gap) - bar.y
	var rect := Rect2(Vector2(roundf(base.x - bar.x * 0.5), roundf(y)), bar)
	var fill: Color = TUNING.meditate_color if str(pose.get("kind", "")) == MEDITATE else TUNING.mine_color
	canvas.draw_rect(rect.grow(1.0), Color(0.05, 0.04, 0.08, 0.9))
	canvas.draw_rect(rect, Color(fill.darkened(0.6), 1.0))
	var k: float = clampf(float(pose.get("k", 0.0)), 0.0, 1.0)
	if k > 0.0:
		canvas.draw_rect(Rect2(rect.position, Vector2(roundf(bar.x * k), bar.y)), fill)
		canvas.draw_rect(Rect2(rect.position, Vector2(roundf(bar.x * k), 1.0)), fill.lightened(0.45))
	_draw_label(canvas, rect, pose, team, fill, clock)


## MEDITANDO (rótulo por tipo, vazio = nada) do lado de fora da barra: embaixo no azul, em
## cima no vermelho. Toque recusado = treme e fica vermelho (`shake`, relógio de parede).
static func _draw_label(canvas: CanvasItem, bar: Rect2, pose: Dictionary, team: String, fill: Color, clock: float = 0.0) -> void:
	var text: String = str(TUNING.meditate_label) if str(pose.get("kind", "")) == MEDITATE else str(TUNING.mine_label)
	if text == "":
		return
	var size_px: int = int(TUNING.label_size)
	var w: float = NameplateText.measure(text, size_px)
	var y: float = bar.end.y + 3.0 if team == "blue" else bar.position.y - 3.0 - float(size_px)
	var shake: float = float(pose.get("shake", 0.0))
	var dx: float = roundf(sin(shake * 40.0) * 3.0 * shake)
	var at := Vector2(roundf(bar.get_center().x - w * 0.5) + dx, roundf(y))
	var ink: Color = fill.lightened(0.35).lerp(TUNING.refuse_color, minf(shake * 1.5, 1.0))
	NameplateText.draw(canvas, text, size_px, at + Vector2(1, 1), Color(0.05, 0.04, 0.08, 0.95))
	NameplateText.draw(canvas, text, size_px, at, ink)


## EXPOSTA Ns em cima de UMA torre de quem medita (só o RIVAL vê; a camada chama torre a torre).
## Caixinha escura + texto piscando entre o vermelho e o branco. ver heroes__base__hero_home_task.md#exposta
static func draw_exposed_tag(canvas: CanvasItem, foot: Vector2, left: float, clock: float) -> void:
	var text: String = Lang.t(str(TUNING.exposed_label)) % ceili(left)
	var size_px: int = int(TUNING.label_size)
	var w: float = NameplateText.measure(text, size_px)
	var at := Vector2(roundf(foot.x - w * 0.5), roundf(foot.y - float(TUNING.exposed_lift) - float(size_px)))
	var wave: float = 0.5 + 0.5 * sin(TAU * float(TUNING.exposed_blink_hz) * clock)
	canvas.draw_rect(Rect2(at - Vector2(3.0, 2.0), Vector2(w + 6.0, float(size_px) + 4.0)), Color(0.05, 0.04, 0.08, 0.8))
	NameplateText.draw(canvas, text, size_px, at + Vector2(1, 1), Color(0.05, 0.04, 0.08, 0.95))
	NameplateText.draw(canvas, text, size_px, at, TUNING.exposed_color.lerp(Color.WHITE, wave * 0.6))


## O chão sob o herói: o centro gravado já vem com a flutuação/martelada, aqui ela sai.
static func _ground(center: Vector2, size: Vector2, pose: Dictionary, clock: float) -> Vector2:
	return Vector2(center.x, center.y - body_offset(pose, clock).y + size.y * 0.3)


## 1 no instante da martelada, 0 no resto do golpe (afunda rápido, volta).
static func _strike(t: float) -> float:
	var phase: float = fposmod(t * float(TUNING.mine_strike_hz), 1.0)
	return maxf(0.0, 1.0 - phase * 4.0)


static func _ellipse(canvas: CanvasItem, c: Vector2, r: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a: float = TAU * float(i) / 20.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	canvas.draw_colored_polygon(pts, color)
