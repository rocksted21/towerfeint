extends RefCounted
class_name CaptureProgressGlyph
## capture_progress_glyph.gd — o ÍCONE DE CAPTURA embaixo da seta de posse da
## relíquia, só enquanto alguém está capturando (real ou blefe, iguais).
## ver docs/notas/rendering__capture_progress_glyph.md#cabecalho

const TUNING: TowerBadgeTuning = preload("res://tuning/tower_badge_tuning.tres")


## `arrow_center` = onde a seta mora (âncora do selo); `progress_ratio` = barra
## da captura. Anima igual à seta de evoluir (RitualStateGlyph.draw).
static func draw(canvas: CanvasItem, arrow_center: Vector2, progress_ratio: float) -> void:
	if not enabled():
		return
	var at: Vector2 = center(arrow_center)
	RitualStateGlyph.draw(canvas, at.x, at.y, TUNING.capture_glyph_icon, TUNING, 1.0, progress_ratio, TUNING.capture_glyph_size)


static func enabled() -> bool:
	return TUNING.capture_glyph_enabled and TUNING.capture_glyph_icon != null


## Centro do ícone (sem o balanço), a partir da âncora da seta de posse.
static func center(arrow_center: Vector2) -> Vector2:
	# Reserva o tamanho MÁXIMO (fim da captura) pra o ícone crescer sem subir na seta.
	var max_size: float = TUNING.capture_glyph_size * TUNING.ritual_upgrade_arrow_max_scale
	var top: float = arrow_center.y + TUNING.forge_arrow_offset.y + TUNING.forge_arrow_height * 0.5 + TUNING.forge_arrow_outline + TUNING.capture_glyph_gap
	return Vector2(arrow_center.x + TUNING.forge_arrow_offset.x, top + max_size * 0.5)
