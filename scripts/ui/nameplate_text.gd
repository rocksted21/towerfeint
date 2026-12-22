extends RefCounted
class_name NameplateText
## nameplate_text.gd — escreve texto na PLACA DE NOME do herói (ver
## scripts/heroes/hero_nameplate_layer.gd) e na linha de ouro/vida embaixo
## dela (hero_status_pip.gd), com a fonte do TÍTULO do jogo.
## ver docs/notas/ui__nameplate_text.md#cabecalho

## `size_px` é o tamanho da fonte, não a altura do glifo — a Press Start 2P
## desenha ligeiramente menor que o corpo pedido, o que é irrelevante aqui
## porque tudo (largura, base, floreio) é medido a partir da própria fonte.
static func font() -> FontFile:
	return GameLogo.pixel_font()

## Largura exata que `draw` vai ocupar. Soma o avanço CARACTERE A CARACTERE,
## a mesma conta que o desenho faz — medir a string inteira de uma vez podia
## divergir por kerning e a palavra sairia descentralizada.
static func measure(text: String, size_px: int) -> float:
	text = Lang.t(text)
	var f := font()
	var total := 0.0
	for i in text.length():
		total += f.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	return total

## Desenha `text` com o canto superior esquerdo em `origin` (draw_string ancora pela…
## ver docs/notas/ui__nameplate_text.md#draw
static func draw(canvas: CanvasItem, text: String, size_px: int, origin: Vector2, color: Color, clock: float = 0.0, wave: float = 0.0, wave_speed: float = 0.0, wave_phase: float = 0.0, ring: float = 0.0) -> void:
	text = Lang.t(text)
	var f := font()
	var baseline: Vector2 = origin + Vector2(0.0, f.get_ascent(size_px))
	var cursor := 0.0
	for i in text.length():
		var glyph := text[i]
		var at: Vector2 = baseline + Vector2(cursor, 0.0)
		if wave > 0.01:
			at.y += sin(clock * wave_speed - float(i) * wave_phase) * wave
		if ring > 0.0:
			for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				canvas.draw_string(f, at + corner * ring, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, color)
		else:
			canvas.draw_string(f, at, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, color)
		cursor += f.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
