extends Control
class_name FeintLinkArrow
## feint_link_arrow.gd — a SETINHA que liga o botão MENTIR à torre logo ACIMA
## dele no menu de célula vazia (ver TowerBuildIconRow._row).
## ver docs/notas/towers__feint_link_arrow.md#cabecalho

## Cor da máscara do blefe (o ciano do acao_feint.png), pra seta ler como
## "isto é do MENTIR" e não como enfeite do menu.
const INK := Color(0.55, 0.86, 1.0)
const OUTLINE := Color(0, 0, 0, 0.9)

var dimmed: bool = false

## Cria a seta apontando pra cima, centrada em `center_x`, ocupando a faixa
## entre `top` e `bottom` (o vão entre as duas fileiras).
static func spawn(parent: Control, center_x: float, top: float, bottom: float, is_dimmed: bool) -> FeintLinkArrow:
	var arrow := FeintLinkArrow.new()
	arrow.dimmed = is_dimmed
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h: float = maxf(bottom - top, 4.0)
	arrow.size = Vector2(h * 1.1, h)
	arrow.position = Vector2(center_x - arrow.size.x * 0.5, top)
	parent.add_child(arrow)
	return arrow


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var ink: Color = INK if not dimmed else INK.darkened(0.55)
	ink.a = 1.0 if not dimmed else 0.55
	# Cabeça cheia em cima + haste curta: a mesma leitura da SETONA da guia
	# (CoreArrowMarker), no tamanho de um vão de 18px.
	var head_h: float = h * 0.62
	var head := PackedVector2Array([
		Vector2(w * 0.5, 0.0),
		Vector2(0.0, head_h),
		Vector2(w, head_h),
	])
	# Contorno preto por baixo: o menu tem fundo claro em cima da arte da torre.
	var out := PackedVector2Array([
		Vector2(w * 0.5, -2.0),
		Vector2(-2.0, head_h + 2.0),
		Vector2(w + 2.0, head_h + 2.0),
	])
	draw_colored_polygon(out, OUTLINE)
	draw_colored_polygon(head, ink)
	var stem_w: float = w * 0.26
	draw_rect(Rect2(w * 0.5 - stem_w * 0.5 - 2.0, head_h - 1.0, stem_w + 4.0, h - head_h + 2.0), OUTLINE)
	draw_rect(Rect2(w * 0.5 - stem_w * 0.5, head_h, stem_w, h - head_h), ink)
