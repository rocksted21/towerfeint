extends RefCounted
## hero_nameplate_fold.gd — o NOME DO HERÓI SE RECOLHENDO enquanto ele age.
## ver docs/notas/heroes__hero_nameplate_fold.md#cabecalho

const NameplateText = preload("res://scripts/ui/nameplate_text.gd")

## Curva do recolhimento como um todo — o valor cru anda linear (move_toward
## no layer), o S vem daqui pra começar e terminar macio.
static func ease(fold: float) -> float:
	return smoothstep(0.0, 1.0, clampf(fold, 0.0, 1.0))

## O quanto ESTA letra já se recolheu, 0 a 1.
## ver docs/notas/heroes__hero_nameplate_fold.md#letter-progress
static func letter_progress(d: float, fold: float, stagger: float) -> float:
	var start: float = (1.0 - d) * clampf(stagger, 0.0, 0.9)
	var span: float = maxf(0.001, 1.0 - clampf(stagger, 0.0, 0.9))
	return smoothstep(0.0, 1.0, clampf((fold - start) / span, 0.0, 1.0))

## Desenha a palavra levando o recolhimento em conta.
## ver docs/notas/heroes__hero_nameplate_fold.md#draw-word
static func draw_word(canvas: CanvasItem, text: String, size_px: int, origin: Vector2, width: float,
		color: Color, clock: float, wave: float, wave_speed: float, wave_phase: float, ring: float,
		fold: float, tuning: HeroNameplateTuning) -> void:
	if fold <= 0.001:
		NameplateText.draw(canvas, text, size_px, origin, color, clock, wave, wave_speed, wave_phase, ring)
		return
	if fold >= 0.999:
		return
	var count: int = text.length()
	if count <= 0:
		return
	var center_x: float = origin.x + width * 0.5
	# Meio da palavra em ÍNDICE (e não em pixel) porque a distância que escalona o atraso…
	# ver docs/notas/heroes__hero_nameplate_fold.md#middle
	var middle: float = float(count - 1) * 0.5
	var cursor := 0.0
	for i in count:
		var glyph: String = text[i]
		var glyph_w: float = NameplateText.measure(glyph, size_px)
		var d: float = 1.0 if middle <= 0.0 else absf(float(i) - middle) / middle
		var p: float = letter_progress(d, fold, tuning.fold_stagger)
		if p >= 0.999:
			cursor += glyph_w
			continue
		var at := Vector2(origin.x + cursor, origin.y)
		# PUXA pro meio, AFUNDA na direção do floreio e APAGA. O alvo do puxão
		# é o centro da palavra menos meia letra: assim a última sobrevivente
		# morre centralizada em cima da plaquinha, e não meia letra à direita.
		at.x = lerpf(at.x, center_x - glyph_w * 0.5, p * tuning.fold_pull)
		at.y += p * tuning.fold_sink
		if wave > 0.01:
			at.y += sin(clock * wave_speed - float(i) * wave_phase) * wave
		var ink := color
		# Expoente > 1: a letra segura a opacidade no começo do movimento e só
		# apaga de vez no fim — sem isso ela some antes de andar e o
		# recolhimento não é visto, só o sumiço.
		ink.a = color.a * pow(1.0 - p, tuning.fold_fade_bias)
		if ink.a <= 0.004:
			cursor += glyph_w
			continue
		# `wave` já foi aplicada acima com a fase certa desta letra — daqui pra
		# baixo é uma letra sozinha, então a onda do NameplateText (que
		# contaria índice 0) sairia fora de fase com as vizinhas.
		NameplateText.draw(canvas, glyph, size_px, at, ink, clock, 0.0, 0.0, 0.0, ring)
		cursor += glyph_w
