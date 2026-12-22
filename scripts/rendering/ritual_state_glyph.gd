extends RefCounted
class_name RitualStateGlyph
## ritual_state_glyph.gd — o SELO DE ESTADO do ritual sobre a torre: EVOLUIR
## tem seta pra cima e CONSTRUIR tem martelo (2026-09-16), os dois dourados,
## SUBINDO E DESCENDO sozinhos. É o
## movimento que diz "está subindo de nível"; a seta parada some no meio do
## resto do bloco.
## ver docs/notas/rendering__ritual_state_glyph.md#cabecalho

static var _icon_cache: Dictionary = {}

static func release_cache() -> void:
	_icon_cache.clear()

## Textura do selo pra este projeto, ou null se o tipo não tem selo de estado.
static func texture_for(project: Dictionary, tuning: TowerBadgeTuning) -> Texture2D:
	match str(project.get("type", "")):
		"upgrade", "feint_upgrade":
			return tuning.ritual_state_evolve_icon
		"build", "feint_build":
			return tuning.ritual_state_build_icon
		"send", "feint_send":
			return tuning.ritual_state_send_icon
	return null

## Deslocamento vertical do balanço, em px, pro instante atual.
## ver docs/notas/rendering__ritual_state_glyph.md#bob-offset
static func _bob_offset(tuning: TowerBadgeTuning) -> float:
	var period: float = maxf(0.05, tuning.ritual_state_bob_period)
	var phase: float = fmod(float(Time.get_ticks_msec()) / 1000.0, period) / period
	return -sin(phase * TAU) * tuning.ritual_state_bob_amplitude

## Tamanho sem o pulso, no progresso dado: o selo parado que a cena do
## cancelamento racha (ver CancelGlyphBreak).
static func steady_size(tuning: TowerBadgeTuning, progress_ratio: float, base_size_override: float = -1.0) -> float:
	var base_size: float = base_size_override if base_size_override > 0.0 else tuning.ritual_state_icon_size
	return minf(base_size * lerpf(1.0, tuning.ritual_upgrade_arrow_max_scale, clampf(progress_ratio, 0.0, 1.0)), base_size * tuning.ritual_upgrade_arrow_max_scale)

## Desenha o selo centrado em (`center_x`, `center_y`) — mesmo contorno de 8
## direções do RitualTypeGlyph, pra ler sobre arte clara e escura da torre. O
## centro recebe o balanço antes de virar retângulo, então a sombra sobe junto.
## `base_size` > 0 troca o tamanho base (o ícone de captura usa, ver CaptureProgressGlyph).
static func draw(canvas: CanvasItem, center_x: float, center_y: float, tex: Texture2D, tuning: TowerBadgeTuning, alpha: float, progress_ratio: float = 0.0, base_size_override: float = -1.0) -> void:
	if tex == null:
		return
	var progress: float = clampf(progress_ratio, 0.0, 1.0)
	var late_threshold: float = clampf(tuning.ritual_upgrade_arrow_late_threshold, 0.0, 0.99)
	var late_progress: float = clampf((progress - late_threshold) / (1.0 - late_threshold), 0.0, 1.0)
	var pulse_hz: float = lerpf(tuning.ritual_upgrade_arrow_pulse_hz, tuning.ritual_upgrade_arrow_late_pulse_hz, late_progress)
	var pulse_wave: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 1000.0 * TAU * pulse_hz)
	# Acima de 70%, o ciclo fica mais curto e o clarão mais concentrado.
	var pulse: float = pow(pulse_wave, lerpf(1.0, 2.0, late_progress))
	var base_size: float = base_size_override if base_size_override > 0.0 else tuning.ritual_state_icon_size
	var max_size: float = base_size * tuning.ritual_upgrade_arrow_max_scale
	var size: float = minf(base_size * lerpf(1.0, tuning.ritual_upgrade_arrow_max_scale, progress) * (1.0 + tuning.ritual_upgrade_arrow_pulse_scale * progress * pulse), max_size)
	var bob_y: float = center_y + _bob_offset(tuning)
	var rect := Rect2(center_x - size * 0.5, bob_y - size * 0.5, size, size)
	# A intensidade > 1 vai direto na cor RGB (canal I); não limitar ao HDR 2D.
	# A partir de 70%, um clarão por cima garante contraste forte em LDR/mobile.
	var early_dim: float = lerpf(1.0, tuning.ritual_upgrade_arrow_min_intensity, progress)
	var dim_intensity: float = lerpf(early_dim, tuning.ritual_upgrade_arrow_late_min_intensity, late_progress)
	var peak_intensity: float = lerpf(1.0, tuning.ritual_upgrade_arrow_peak_intensity, late_progress)
	var intensity: float = lerpf(dim_intensity, peak_intensity, pulse)
	var shadow := Color(0.04, 0.03, 0.02, 0.7 * alpha)
	for off in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
		canvas.draw_texture_rect(tex, Rect2(rect.position + off, rect.size), false, shadow)
	var flash_strength: float = late_progress * pulse * tuning.ritual_upgrade_arrow_late_flash_alpha
	var flash_brightness: float = maxf(1.0, intensity)
	if flash_strength > 0.01:
		var halo_size: float = size * 1.14
		var halo_rect := Rect2(center_x - halo_size * 0.5, bob_y - halo_size * 0.5, halo_size, halo_size)
		canvas.draw_texture_rect(tex, halo_rect, false, Color(flash_brightness, flash_brightness * 0.88, flash_brightness * 0.48, flash_strength * 0.38))
	canvas.draw_texture_rect(tex, rect, false, Color(intensity, intensity, intensity, alpha))
	if flash_strength > 0.01:
		# Overlay claro no topo da seta: reforça o clarão nos ciclos LDR também.
		canvas.draw_texture_rect(tex, rect, false, Color(flash_brightness, flash_brightness * 0.98, flash_brightness * 0.78, flash_strength))
