extends RefCounted
class_name NewDot
## new_dot.gd — o pontinho dourado de "tem coisa nova aí dentro" (2026-09-10).
## Vive no canto de cima à direita de um botão que ABRE algo: o BUILDS do card
## de herói e cada categoria da trilha do loadout. Quem diz se ele acende é
## LoadoutNews.
##
## Desenhado com StyleBoxFlat redonda, e não com um glifo: símbolo unicode em
## fonte de pixel vira quadradinho no celular (ver a regra do CLAUDE.md).

const NODE_NAME := "NovoPonto"
const SIZE := 16.0

## Idempotente: pode ser chamada toda vez que a tela recalcula, com o mesmo
## botão. Só cria o nó na primeira vez que precisa acender.
static func attach(host: Control, on: bool) -> void:
	if host == null:
		return
	var dot := host.get_node_or_null(NODE_NAME) as Control
	if dot != null:
		dot.visible = on
		return
	if not on:
		return
	dot = Panel.new()
	dot.name = NODE_NAME
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Meio pra fora do canto: o botão não tem clip_contents (ver RailButton),
	# então o ponto pode transbordar e ficar visível por cima da moldura.
	dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dot.offset_left = -SIZE + 5.0
	dot.offset_top = -5.0
	dot.offset_right = 5.0
	dot.offset_bottom = SIZE - 5.0
	dot.add_theme_stylebox_override("panel", _style())
	host.add_child(dot)

static func _style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = UIKit.TINT_GOLD
	sb.border_color = UIKit.INK
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(SIZE / 2.0))
	sb.shadow_color = Color(UIKit.TINT_GOLD.r, UIKit.TINT_GOLD.g, UIKit.TINT_GOLD.b, 0.6)
	sb.shadow_size = 6
	return sb
