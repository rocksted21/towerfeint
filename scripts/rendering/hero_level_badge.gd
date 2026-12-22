extends RefCounted
class_name HeroLevelBadge
## hero_level_badge.gd — o SELO DE NÍVEL do herói em campo (2026-09-23): um
## escudinho de moldura dourada, colado à esquerda da barra de vida, só com o
## número do nível dentro (sem texto). Quem chama é RenderTroops; desde 10-01 a
## placa de nível da base também (draw_centered).
## ver docs/notas/heroes__hero_lane_unit.md#nivel-pela-virada

const NUMBER_COLOR := Color("fff6e0")


## `bar_anchor` = canto esquerdo da moldura da barra, na altura do MEIO dela.
static func draw(canvas: CanvasItem, bar_anchor: Vector2, level: int, tuning: HeroLaneUnitTuning, frame_color: Color, fill_color: Color) -> void:
	if tuning == null or not tuning.level_badge_enabled:
		return
	var size_px: int = tuning.level_badge_font_size
	var side: float = side_for(size_px)
	var x0: float = roundf(bar_anchor.x - tuning.level_badge_gap_px) - side
	var y0: float = roundf(bar_anchor.y - side / 2.0)
	_draw_shield(canvas, x0, y0, size_px, level, frame_color, fill_color)


## O mesmo selo centrado em `center` (meio do quadrado; a ponta sai embaixo dele). `alpha` apaga o número junto.
static func draw_centered(canvas: CanvasItem, center: Vector2, level: int, size_px: int, frame_color: Color, fill_color: Color, alpha: float = 1.0) -> void:
	var side: float = side_for(size_px)
	_draw_shield(canvas, roundf(center.x - side / 2.0), roundf(center.y - side / 2.0), size_px, level, frame_color, fill_color, alpha)


## Lado do quadrado do selo pra um corpo de fonte `size_px` (a ponta fica fora dele).
static func side_for(size_px: int) -> float:
	return roundf(float(size_px) * 0.875) + 6.0


static func _draw_shield(canvas: CanvasItem, x0: float, y0: float, size_px: int, level: int, frame_color: Color, fill_color: Color, alpha: float = 1.0) -> void:
	var text := str(clampi(level, 1, 9))
	var cap: float = roundf(float(size_px) * 0.875)
	var side: float = cap + 6.0
	var tip: float = roundf(side * 0.3)
	var x1: float = x0 + side
	var y1: float = y0 + side
	var cx: float = x0 + side / 2.0
	# Moldura dourada (a mesma da barra especial) e miolo escuro por dentro.
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(cx, y1 + tip), Vector2(x0, y1),
	]), frame_color)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(x0 + 1.0, y0 + 1.0), Vector2(x1 - 1.0, y0 + 1.0), Vector2(x1 - 1.0, y1 - 0.5),
		Vector2(cx, y1 + tip - 1.5), Vector2(x0 + 1.0, y1 - 0.5),
	]), fill_color)
	# A Press Start 2P deixa a última coluna do avanço vazia: meio pixel a mais
	# à direita centraliza o glifo de verdade.
	var font := NameplateText.font()
	var text_w: float = NameplateText.measure(text, size_px)
	var baseline := Vector2(roundf(cx - text_w / 2.0 + float(size_px) / 16.0), roundf(y0 + side / 2.0 + cap / 2.0))
	canvas.draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color(NUMBER_COLOR, NUMBER_COLOR.a * alpha))
