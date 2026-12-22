extends RefCounted
class_name InterruptChargePips
## interrupt_charge_pips.gd — O SELO DA CARGA DE INTERROMPER, desenhado do mesmo
## jeito nos DOIS lugares em que ele aparece: no botão INTERROMPER do dock e na
## plaquinha acima da cabeça dos dois heróis.
## ver docs/notas/ui__interrupt_charge_pips.md#cabecalho
const ACTION_TUNING: ActionButtonTuning = preload("res://tuning/action_button_tuning.tres")
## O MESMO arquivo que o botão INTERROMPER do dock usa como ícone — lido de
## TowerStats.ACTION_ICONS, e não escrito à mão aqui, pra o dia em que a arte do
## botão for trocada o selo trocar junto sozinho.
const MARK_TEXTURE: Texture2D = preload("res://ui/icones/botoes_ui/acao_interromper.png")

## A cor do recurso, em UMA fonte só: a mesma que pinta o anel e o nome do botão
## INTERROMPER. Ver a decisão 2 no cabeçalho.
static func mark_color() -> Color:
	return ACTION_TUNING.interrupt_color

## Largura de uma fileira com `slots` selos. Quem posiciona (a plaquinha da
## placa, o botão do dock) precisa do MESMO número que o desenho usa — duas
## contas iguais escritas em dois lugares descolam no primeiro ajuste.
static func row_width(slots: int, size: float, spacing: float) -> float:
	if slots <= 0:
		return 0.0
	return float(slots) * size + float(slots - 1) * spacing

## Altura total ocupada: os selos mais o medidor de recarga embaixo.
static func row_height(size: float, meter_height: float, meter_gap: float) -> float:
	return size + meter_gap + meter_height

## Desenha a fileira inteira.
## ver docs/notas/ui__interrupt_charge_pips.md#draw-row
static func draw_row(canvas: CanvasItem, left: float, top: float, size: float, spacing: float, charges: int, slots: int, beats_done: int, beats_total: int, tint: Color, dim_alpha: float, meter_height: float, meter_gap: float, meter_color: Color = Color(0, 0, 0, 0), meter_spans_row: bool = false, pip_flash: float = 0.0, ready_flash: float = 0.0) -> void:
	if slots <= 0:
		return
	var step: float = size + spacing
	var dim: Color = tint
	dim.a *= dim_alpha
	var on: Color = meter_color if meter_color.a > 0.0 else mark_color()
	on.a *= tint.a
	var off: Color = on
	off.a *= dim_alpha
	# Com o medidor espalhado pela fileira (meter_spans_row) ele não pertence mais a um…
	# ver docs/notas/ui__interrupt_charge_pips.md#bloco-3
	if meter_spans_row and beats_total > 0 and meter_height > 0.0:
		_draw_meter(canvas, left, top + size + meter_gap, row_width(slots, size, spacing), meter_height, beats_done, beats_total, on, off, pip_flash, ready_flash)
	for i in slots:
		var center := Vector2(left + step * float(i) + size * 0.5, top + size * 0.5)
		var mark_tint: Color = tint if i < charges else dim
		if ready_flash > 0.0 and i == charges - 1:
			var ready_halo: Color = tint.lerp(Color.WHITE, 0.8)
			ready_halo.a = tint.a * 0.72 * ready_flash
			canvas.draw_circle(center, size * (0.72 + 0.28 * (1.0 - ready_flash)), ready_halo)
			mark_tint = tint.lerp(Color.WHITE, 0.9 * ready_flash)
		elif pip_flash > 0.0 and i == charges and charges < slots:
			var pip_halo: Color = on.lerp(Color.WHITE, 0.75)
			pip_halo.a = tint.a * 0.58 * pip_flash
			canvas.draw_circle(center, size * (0.68 + 0.24 * (1.0 - pip_flash)), pip_halo)
		draw_mark(canvas, center, size * (1.0 + 0.14 * ready_flash if i == charges - 1 else 1.0), mark_tint)
		# O medidor só existe embaixo do PRIMEIRO selo vazio, e só quando há recarga andando.
		# ver docs/notas/ui__interrupt_charge_pips.md#bloco-4
		if not meter_spans_row and i == charges and beats_total > 0 and meter_height > 0.0:
			_draw_meter(canvas, left + step * float(i), top + size + meter_gap, size, meter_height, beats_done, beats_total, on, off, pip_flash, ready_flash)

## SOMBRA da fileira: os selos todos CHEIOS, na cor da sombra.
## ver docs/notas/ui__interrupt_charge_pips.md#draw-row-shadow
static func draw_row_shadow(canvas: CanvasItem, left: float, top: float, size: float, spacing: float, slots: int, shade: Color) -> void:
	var step: float = size + spacing
	for i in slots:
		draw_mark(canvas, Vector2(left + step * float(i) + size * 0.5, top + size * 0.5), size, shade)

## O selo: o ícone do botão INTERROMPER desenhado no tamanho do pip (ver a decisão 3…
## ver docs/notas/ui__interrupt_charge_pips.md#draw-mark
static func draw_mark(canvas: CanvasItem, center: Vector2, size: float, color: Color) -> void:
	canvas.draw_texture_rect(MARK_TEXTURE, Rect2(center - Vector2(size, size) * 0.5, Vector2(size, size)), false, color)

## O medidor de recarga: `total` bloquinhos, `done` acesos, da esquerda pra direita.
## ver docs/notas/ui__interrupt_charge_pips.md#draw-meter
static func draw_meter(canvas: CanvasItem, left: float, top: float, width: float, height: float, done: int, total: int, on: Color, off: Color, pip_flash: float = 0.0, ready_flash: float = 0.0) -> void:
	_draw_meter(canvas, left, top, width, height, done, total, on, off, pip_flash, ready_flash)

static func _draw_meter(canvas: CanvasItem, left: float, top: float, width: float, height: float, done: int, total: int, on: Color, off: Color, pip_flash: float = 0.0, ready_flash: float = 0.0) -> void:
	if total <= 0:
		return
	# A folga entre bloquinhos é proporcional à largura, com piso de 1px (a separação É a…
	# ver docs/notas/ui__interrupt_charge_pips.md#gap
	var gap: float = clampf(width * 0.08, 1.0, 6.0)
	var block: float = (width - gap * float(total - 1)) / float(total)
	if block <= 0.5:
		return
	for i in total:
		var x: float = left + (block + gap) * float(i)
		var color: Color = on if i < done else off
		if pip_flash > 0.0 and done > 0 and i == done - 1:
			color = color.lerp(Color.WHITE, 0.82 * pip_flash)
		elif ready_flash > 0.0 and done == 0:
			color = color.lerp(Color.WHITE, 0.65 * ready_flash)
		canvas.draw_rect(Rect2(Vector2(x, top), Vector2(block, height)), color, true)
	if ready_flash > 0.0:
		var outline: Color = on.lerp(Color.WHITE, 0.8)
		outline.a = maxf(on.a, off.a) * 0.75 * ready_flash
		canvas.draw_rect(Rect2(Vector2(left - 1.0, top - 1.0), Vector2(width + 2.0, height + 2.0)), outline, false, 1.0)
