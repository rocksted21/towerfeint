extends RefCounted
class_name RitualLevelPair
## ritual_level_pair.gd — o "1 → 2" da torre em evolução (2026-09-08, desenho
## pedido pelo usuário: "deveria ser assim: 1, setinha, 2, na vertical... e a
## setinha pulsando indicando pro 2").
## ver docs/notas/rendering__ritual_level_pair.md#cabecalho

const RitualStateGlyphRef = preload("res://scripts/rendering/ritual_state_glyph.gd")


## De quantos pra quantos esta torre vai. {} quando o projeto não é evolução ou
## quando não há torre no alvo (ritual de construção mira célula vazia).
static func levels_for(project: Dictionary, game: Node2D) -> Dictionary:
	match str(project.get("type", "")):
		"upgrade", "feint_upgrade":
			pass
		_:
			return {}
	var target: Vector2i = project.get("target", Vector2i(-1, -1))
	if not game.towers.has(target):
		return {}
	# O BLEFE mostra o mesmo par que a evolução de verdade — é literalmente o
	# ponto dele. Ver [[project_cargas_de_interromper]].
	var from: int = game.tower_system._tower_level(target)
	return {"from": from, "to": from + 1}


## Altura total do bloco, pra a pilha do ritual saber quanto avançar antes e
## depois de desenhar. Quem soma é a pilha, não este arquivo.
static func height(tuning: TowerBadgeTuning, progress_ratio: float = 0.0) -> float:
	var progress: float = clampf(progress_ratio, 0.0, 1.0)
	var arrow_scale: float = minf(lerpf(1.0, tuning.ritual_upgrade_arrow_max_scale, progress) * (1.0 + tuning.ritual_upgrade_arrow_pulse_scale * progress), tuning.ritual_upgrade_arrow_max_scale)
	return tuning.ritual_state_icon_size * arrow_scale + 2.0 * (tuning.ritual_level_gap + _digit_height(tuning))


## Desenha o bloco inteiro centrado em (`center_x`, `center_y`): nível novo em
## cima, a seta (que continua balançando sozinha) no meio, nível atual embaixo.
static func draw(canvas: CanvasItem, center_x: float, center_y: float, levels: Dictionary, arrow: Texture2D, tuning: TowerBadgeTuning, alpha: float, renderer, progress_ratio: float = 0.0) -> void:
	var digit_h: float = _digit_height(tuning)
	var half: float = height(tuning, progress_ratio) * 0.5
	_draw_level(canvas, center_x, center_y - half + digit_h * 0.5, int(levels["to"]), tuning, alpha, renderer)
	RitualStateGlyphRef.draw(canvas, center_x, center_y, arrow, tuning, alpha, progress_ratio)
	_draw_level(canvas, center_x, center_y + half - digit_h * 0.5, int(levels["from"]), tuning, alpha, renderer)


## Cor do número pelo nível (frio -> ouro -> brasa -> branco-quente).
## ver docs/notas/rendering__ritual_level_pair.md#level-color
static func level_color(level: int, tuning: TowerBadgeTuning) -> Color:
	var colors: Array[Color] = tuning.level_colors
	if colors.is_empty():
		return Color("fff7df")
	return colors[clampi(level - 1, 0, colors.size() - 1)]


static func _digit_height(tuning: TowerBadgeTuning) -> float:
	return float(tuning.ritual_level_font_size) + tuning.identity_plate_pad.y * 2.0


## Um número na mesma chapa escura da fileira do pé da torre — é o mesmo dado,
## tem que ser o mesmo desenho, senão o jogador lê como duas coisas diferentes.
static func _draw_level(canvas: CanvasItem, center_x: float, center_y: float, level: int, tuning: TowerBadgeTuning, alpha: float, renderer) -> void:
	var font := ThemeDB.fallback_font
	var label := str(level)
	var size: int = tuning.ritual_level_font_size
	var width: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var plate := Rect2(
		Vector2(center_x - width * 0.5, center_y - float(size) * 0.5) - tuning.identity_plate_pad,
		Vector2(width, float(size)) + tuning.identity_plate_pad * 2.0
	)
	var plate_color: Color = tuning.identity_plate_color
	canvas.draw_rect(plate, Color(plate_color.r, plate_color.g, plate_color.b, plate_color.a * alpha), true)
	# Baseline centrada: ascent/descent de verdade, não "+2" no olho.
	var baseline: float = center_y + (font.get_ascent(size) - font.get_descent(size)) * 0.5
	var color: Color = level_color(level, tuning)
	renderer._draw_outlined_text(Vector2(center_x - width * 0.5, baseline), label, size, Color(color.r, color.g, color.b, alpha), canvas)
