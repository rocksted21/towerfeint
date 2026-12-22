extends RefCounted
class_name HeroStatusPip
## hero_status_pip.gd — o OURO e as CARGAS DE INTERROMPER do dono da placa,
## desenhados logo abaixo do nome do herói.
## ver docs/notas/heroes__hero_status_pip.md#cabecalho

## `layer`: o Node2D da placa (quem tem o material e o _draw aberto).
## ver docs/notas/heroes__hero_status_pip.md#nameplatetext
const NameplateText = preload("res://scripts/ui/nameplate_text.gd")

## `team_color`: a cor do time do DONO da placa — vira a borda da plaquinha.
## ver docs/notas/heroes__hero_status_pip.md#draw-on
static func draw_on(layer: Node2D, tuning: HeroNameplateTuning, gold: int, core_hp: int, center_x: float, top_y: float, heat: float, team_color: Color, charges: int = 0, charge_max: int = 0, beats_done: int = 0, beats_total: int = 0, reel: GoldReel = null, pip_flash: float = 0.0, ready_flash: float = 0.0) -> void:
	if not tuning.status_pip_enabled:
		return
	# Tamanho INTEIRO pelo mesmo motivo do nome (ver hero_nameplate_layer):
	# corpo fracionário borra fonte pixel.
	var size_px: int = maxi(1, roundi(tuning.status_pip_height))
	var text_height: float = float(size_px)
	# SEM maxi(gold, 0): desde a aposta espelhada (scripts/match/feint_stake.gd) o ouro…
	# ver docs/notas/heroes__hero_status_pip.md#gold-text
	var gold_text := "%d" % gold
	var life_text := "%d" % maxi(core_hp, 0)
	var icon: float = tuning.status_pip_icon_size
	var gap: float = tuning.status_pip_spacing
	var show_life: bool = tuning.status_pip_show_life
	# As cargas só ocupam espaço quando existem: com o sistema desligado (ver
	# InterruptChargeTuning.enabled) `charge_max` chega 0 e a plaquinha volta a
	# ter exatamente a largura de antes.
	var show_charges: bool = tuning.status_pip_charges_enabled and charge_max > 0
	var gold_width: float = icon + gap + NameplateText.measure(gold_text, size_px)
	var life_width: float = icon + gap + NameplateText.measure(life_text, size_px)
	var charge_width: float = InterruptChargePips.row_width(charge_max, tuning.status_pip_charge_size, tuning.status_pip_charge_spacing) if show_charges else 0.0
	var total: float = content_width(tuning, gold_text, life_text, charge_max)
	# A CAIXA cresceu com o selo de carga (12px + medidor) — ela não é mais a
	# altura dos dígitos. Os números ficam CENTRADOS nessa caixa maior, senão
	# eles encostariam no topo da plaquinha enquanto os selos ocupam o resto.
	var height: float = content_height(tuning, show_charges)
	var cursor: float = center_x - total * 0.5
	var mid: float = top_y + height * 0.5
	var text_top: float = mid - text_height * 0.5

	if tuning.status_pip_plaque_enabled:
		draw_plaque(layer, tuning, cursor, top_y, total, height, team_color, heat)

	var gold_pos := Vector2(cursor + icon + gap, text_top)
	var gold_icon := Vector2(cursor + icon * 0.5, mid)
	cursor += gold_width
	var life_pos := Vector2(0.0, 0.0)
	var life_icon := Vector2(0.0, 0.0)
	if show_life:
		cursor += tuning.status_pip_group_gap
		life_pos = Vector2(cursor + icon + gap, text_top)
		life_icon = Vector2(cursor + icon * 0.5, mid)
		cursor += life_width
	var charge_left: float = 0.0
	var charge_top: float = 0.0
	if show_charges:
		cursor += tuning.status_pip_group_gap
		charge_left = cursor
		# O bloco de carga (selo + medidor) é mais alto que os dígitos; centra
		# ele na mesma caixa, pra a fileira inteira ficar numa linha só.
		charge_top = mid - InterruptChargePips.row_height(tuning.status_pip_charge_size, tuning.status_pip_charge_meter_height, tuning.status_pip_charge_meter_gap) * 0.5

	# SOMBRA de tudo primeiro, pelo mesmo motivo do nome logo acima (ver
	# _draw em hero_nameplate_layer): esta linha cai em cima da cabeça do
	# herói e de qualquer chão, e sem o contraste os dígitos somem no sprite.
	var shade: Color = tuning.shadow_color
	shade.a *= lerpf(tuning.status_pip_alpha, 1.0, heat)
	var off: Vector2 = tuning.shadow_offset
	layer.draw_circle(gold_icon + off, icon * 0.5, shade)
	# A SOMBRA gira junto (mesmo rolo, mesmo instante, só deslocada e escura).
	# Uma sombra parada atrás de dois números em movimento leria como um
	# terceiro número fantasma.
	if reel != null:
		reel.draw(gold_pos + off, size_px, shade, func(text: String, at: Vector2, color: Color) -> void:
			NameplateText.draw(layer, text, size_px, at, color))
	else:
		NameplateText.draw(layer, gold_text, size_px, gold_pos + off, shade)
	if show_life:
		_draw_heart(layer, life_icon + off, icon, shade)
		NameplateText.draw(layer, life_text, size_px, life_pos + off, shade)
	if show_charges:
		InterruptChargePips.draw_row_shadow(layer, charge_left + off.x, charge_top + off.y, tuning.status_pip_charge_size, tuning.status_pip_charge_spacing, charge_max, shade)

	# DEVENDO = VERMELHO (2026-09-07).
	# ver docs/notas/heroes__hero_status_pip.md#in-debt
	var in_debt: bool = gold < 0
	var base_gold: Color = tuning.status_pip_debt_color if in_debt else tuning.status_pip_gold_color
	# O calor da placa (hino/ultimate) puxa tudo pro dourado do ignite.
	# ver docs/notas/heroes__hero_status_pip.md#gold-color
	var gold_color: Color = base_gold.lerp(tuning.ignite_color, heat * (0.2 if in_debt else 0.6))
	gold_color.a = lerpf(tuning.status_pip_alpha, 1.0, heat)
	# O NÚMERO GIRA quando o ouro salta (ver GoldReel).
	# ver docs/notas/heroes__hero_status_pip.md#coin-color
	var coin_color: Color = gold_color
	if reel != null:
		coin_color = reel.draw(gold_pos, size_px, gold_color, func(text: String, at: Vector2, color: Color) -> void:
			NameplateText.draw(layer, text, size_px, at, color))
	else:
		NameplateText.draw(layer, gold_text, size_px, gold_pos, gold_color)
	layer.draw_circle(gold_icon, icon * 0.5, coin_color)

	if show_life:
		var life_color: Color = tuning.status_pip_life_color.lerp(tuning.ignite_color, heat * 0.6)
		life_color.a = lerpf(tuning.status_pip_alpha, 1.0, heat)
		_draw_heart(layer, life_icon, icon, life_color)
		NameplateText.draw(layer, life_text, size_px, life_pos, life_color)

	if show_charges:
		# A cor vem do BOTÃO do dock (ver InterruptChargePips.mark_color) — é o
		# mesmo vermelho do anel do INTERROMPER, e é ele que amarra o selo da
		# cabeça do herói ao botão que o jogador aperta.
		var mark: Color = InterruptChargePips.mark_color().lerp(tuning.ignite_color, heat * 0.6)
		mark.a = lerpf(tuning.status_pip_alpha, 1.0, heat)
		# MEDIDOR ESPALHADO, igual ao do dock (2026-09-07).
		# ver docs/notas/heroes__hero_status_pip.md#bloco-8
		InterruptChargePips.draw_row(layer, charge_left, charge_top, tuning.status_pip_charge_size, tuning.status_pip_charge_spacing,
			charges, charge_max, beats_done, beats_total, mark, tuning.status_pip_charge_empty_alpha,
			tuning.status_pip_charge_meter_height, tuning.status_pip_charge_meter_gap, mark, true, pip_flash, ready_flash)

## Altura da caixa de conteúdo da plaquinha.
## ver docs/notas/heroes__hero_status_pip.md#content-width
static func content_width(tuning: HeroNameplateTuning, gold_text: String, life_text: String, charge_max: int) -> float:
	var size_px: int = maxi(1, roundi(tuning.status_pip_height))
	var icon: float = tuning.status_pip_icon_size
	var gap: float = tuning.status_pip_spacing
	var total: float = icon + gap + NameplateText.measure(gold_text, size_px)
	if tuning.status_pip_show_life:
		total += tuning.status_pip_group_gap + icon + gap + NameplateText.measure(life_text, size_px)
	if tuning.status_pip_charges_enabled and charge_max > 0:
		total += tuning.status_pip_group_gap + InterruptChargePips.row_width(charge_max, tuning.status_pip_charge_size, tuning.status_pip_charge_spacing)
	return total

static func content_height(tuning: HeroNameplateTuning, show_charges: bool) -> float:
	var text_height: float = float(maxi(1, roundi(tuning.status_pip_height)))
	if not show_charges:
		return text_height
	return maxf(text_height, InterruptChargePips.row_height(tuning.status_pip_charge_size, tuning.status_pip_charge_meter_height, tuning.status_pip_charge_meter_gap))

## Coração de silhueta: dois lóbulos + a ponta.
## ver docs/notas/heroes__hero_status_pip.md#draw-heart
static func _draw_heart(layer: Node2D, center: Vector2, size: float, color: Color) -> void:
	var r: float = size * 0.28
	var top: float = center.y - size * 0.12
	layer.draw_circle(Vector2(center.x - r * 0.85, top), r, color)
	layer.draw_circle(Vector2(center.x + r * 0.85, top), r, color)
	layer.draw_colored_polygon(PackedVector2Array([
		Vector2(center.x - r * 1.7, top),
		Vector2(center.x + r * 1.7, top),
		Vector2(center.x, center.y + size * 0.5),
	]), color)

## A plaquinha: borda na cor do time por baixo, fundo escuro por cima recuado em…
## ver docs/notas/heroes__hero_status_pip.md#draw-plaque
static func draw_plaque(layer: CanvasItem, tuning: HeroNameplateTuning, content_left: float, content_top: float, content_width: float, box_height: float, team_color: Color, heat: float) -> void:
	var pad := Vector2(tuning.status_pip_plaque_pad_x, tuning.status_pip_plaque_pad_y)
	var pos: Vector2 = Vector2(content_left, content_top) - pad
	var size: Vector2 = Vector2(content_width, box_height) + pad * 2.0
	var radius: float = minf(tuning.status_pip_plaque_radius, minf(size.x, size.y) * 0.5)
	var border: Color = team_color.lerp(tuning.ignite_color, heat * 0.7)
	border.a = tuning.status_pip_plaque_border_alpha * lerpf(tuning.status_pip_alpha, 1.0, heat)
	var bg: Color = tuning.status_pip_plaque_bg
	bg.a *= lerpf(tuning.status_pip_alpha, 1.0, heat)
	rounded_rect(layer, pos, size, radius, border)
	var inset: float = tuning.status_pip_plaque_border
	rounded_rect(layer, pos + Vector2.ONE * inset, size - Vector2.ONE * inset * 2.0, maxf(radius - inset, 0.0), bg)

## Retângulo de canto redondo desenhado à mão: uma cruz de dois retângulos +
## um círculo em cada canto. Godot não tem draw_round_rect, e um StyleBoxFlat
## não serve aqui — isto é um Node2D com o shader da placa, não um Control.
static func rounded_rect(layer: CanvasItem, pos: Vector2, size: Vector2, radius: float, color: Color) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if radius <= 0.5:
		layer.draw_rect(Rect2(pos, size), color, true)
		return
	layer.draw_rect(Rect2(pos + Vector2(radius, 0.0), Vector2(size.x - radius * 2.0, size.y)), color, true)
	layer.draw_rect(Rect2(pos + Vector2(0.0, radius), Vector2(size.x, size.y - radius * 2.0)), color, true)
	for corner in [Vector2(radius, radius), Vector2(size.x - radius, radius),
			Vector2(radius, size.y - radius), Vector2(size.x - radius, size.y - radius)]:
		layer.draw_circle(pos + corner, radius, color)
