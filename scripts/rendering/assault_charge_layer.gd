extends Node2D
## assault_charge_layer.gd — onde o BRILHO do ataque carregado é desenhado: canvas SEM o shader
## de contorno do herói (desenhado junto com ele, o halo virava um quadrado na cor do time).
## Duas na HeroLayer: a de trás (aura, onda) e a da frente (partículas + o ESTOURO da rebatida de
## quem defende em pessoa, tower_guard.gd). ver docs/notas/towers__assault_charge.md#camada
const ChargeFx = preload("res://scripts/rendering/assault_charge_fx.gd")
const TUNING = preload("res://tuning/tower_assault_tuning.tres")
const LazyArt = preload("res://scripts/data/lazy_art.gd")

var match_node: Node2D = null
## true = partículas e escudo (na frente do herói); false = aura (atrás dele).
var front := false


func _draw() -> void:
	if match_node == null or match_node.renderer == null or match_node.tower_assault == null:
		return
	var heroes = match_node.renderer.heroes
	# Onde o herói foi desenhado com carga (render_heroes grava a cada desenho dele).
	var spots: Dictionary = heroes.charge_fx
	for team in spots.keys():
		# Carga acabou (ou o herói saiu de cena): a marca velha não desenha mais nada.
		if match_node.tower_assault.charge_pose(team).is_empty():
			spots.erase(team)
			continue
		var spot: Dictionary = spots[team]
		if front:
			ChargeFx.draw_front(self, str(spot.hero), spot.center, spot.size, spot.pose, float(match_node.animation_clock))
		else:
			ChargeFx.draw_back(self, str(spot.hero), spot.center, spot.size, spot.pose)
	# ONDA no chão (ataque à distância): na camada de trás, por baixo dos heróis.
	if not front:
		for team in ["blue", "red"]:
			var wave: Dictionary = match_node.tower_assault.wave_of(team)
			if not wave.is_empty():
				ChargeFx.draw_wave(self, str(wave.hero), wave.from, wave.to, float(wave.t))
	_draw_guards(heroes.guard_fx)


## De guarda: SEM placa desenhada (09-29, "tira todo colorrect") — a defesa é a pose do herói.
## Aqui só o ESTOURO quando a pancada bate nele, durante o hit stop inteiro.
func _draw_guards(guards: Dictionary) -> void:
	var guard = match_node.tower_health.guard if match_node.tower_health != null else null
	for team in guards.keys():
		if guard == null or guard.pose(team).is_empty():
			guards.erase(team)
			continue
		var spot: Dictionary = guards[team]
		var toward: Vector2 = spot.toward
		var size: Vector2 = spot.size
		var center: Vector2 = spot.center + toward * (size.x * 0.26) + Vector2(0.0, size.y * 0.06)
		var age: float = guard.block_age(team)
		var span: float = guard.block_span()
		if age < span:
			center += Vector2(roundf(sin(age * TAU * 22.0) * 2.0 * (1.0 - age / span)), 0.0)
			var rim: Color = match_node.BLUE if team == "blue" else match_node.RED
			var sheet: Texture2D = _block_sheet()
			if sheet != null:
				if front:
					_draw_block_sprite(sheet, center, age)
			elif front:
				_draw_block_burst(center, toward, age, span, rim)
			else:
				_draw_block_glow(center, age, span, rim)


## Luz da rebatida, ATRÁS do defensor (a pose dele fica à vista): halo na cor do time + miolo branco.
func _draw_block_glow(center: Vector2, age: float, span: float, rim: Color) -> void:
	var t: float = clampf(age / span, 0.0, 1.0)
	var fade: float = 1.0 - t
	var glow: Texture2D = ChargeFx.glow_texture()
	var pulse: float = 0.85 + 0.15 * sin(age * TAU * 10.0)
	var halo: float = (70.0 + 40.0 * (1.0 - fade * fade)) * pulse
	draw_texture_rect(glow, Rect2(center - Vector2(halo, halo), Vector2(halo, halo) * 2.0), false, Color(rim.lightened(0.3), 0.9 * fade))
	var core: float = 40.0 * pulse
	draw_texture_rect(glow, Rect2(center - Vector2(core, core), Vector2(core, core) * 2.0), false, Color(1.0, 1.0, 1.0, fade))


## ESTOURO DA REBATIDA (1 s de hit stop, "tem que ser ÉPICO"): clarão branco, halo grande na
## cor do time pulsando, dois anéis de choque e 12 raios dourados pro lado do rival.
func _draw_block_burst(center: Vector2, toward: Vector2, age: float, span: float, rim: Color) -> void:
	var t: float = clampf(age / span, 0.0, 1.0)
	var fade: float = 1.0 - t
	var ease_out: float = 1.0 - (1.0 - t) * (1.0 - t)
	if age < 0.08:
		draw_circle(center, 18.0, Color(1.0, 1.0, 1.0, 0.9))
	draw_arc(center, 8.0 + 60.0 * ease_out, 0.0, TAU, 36, Color(1.0, 1.0, 1.0, 0.95 * fade), 4.0 * fade + 1.0)
	var t2: float = clampf((age - 0.15) / maxf(span - 0.15, 0.01), 0.0, 1.0)
	if t2 > 0.0:
		var e2: float = 1.0 - (1.0 - t2) * (1.0 - t2)
		draw_arc(center, 6.0 + 44.0 * e2, 0.0, TAU, 32, Color(rim, 0.9 * (1.0 - t2)), 3.0)
	# Raios dourados do lado da pancada (de frente pro rival), ângulos fixos: sem sorteio.
	var base_angle: float = toward.angle()
	for i in 12:
		var a: float = base_angle + (float(i) - 5.5) * 0.26
		var dir := Vector2.from_angle(a)
		var from: Vector2 = center + dir * (10.0 + 40.0 * ease_out)
		draw_line(from, from + dir * 14.0 * fade, Color(1.0, 0.92, 0.55, fade), 3.0)


## A REBATIDA em pixel art (PixelLab): folha horizontal, toca 1x em `block_fx_seconds`.
func _draw_block_sprite(sheet: Texture2D, center: Vector2, age: float) -> void:
	var side: float = float(sheet.get_height())
	var count: int = maxi(int(float(sheet.get_width()) / maxf(side, 1.0)), 1)
	var span: float = maxf(float(TUNING.get("block_fx_seconds") if TUNING.get("block_fx_seconds") != null else 0.6), 0.05)
	if age >= span:
		return
	var frame: int = clampi(int(age / span * float(count)), 0, count - 1)
	var drawn: float = side * float(TUNING.get("block_fx_scale") if TUNING.get("block_fx_scale") != null else 2.0)
	var box := Rect2((center - Vector2(drawn, drawn) * 0.5).round(), Vector2(drawn, drawn))
	draw_texture_rect_region(sheet, box, Rect2(float(frame) * side, 0.0, side, side))


func _block_sheet() -> Texture2D:
	var path: Variant = TUNING.get("block_fx_sheet")
	return LazyArt.texture(str(path)) if path != null and str(path) != "" else null
