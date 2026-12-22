extends RefCounted
class_name MetaCardToggle
## meta_card_toggle.gd — o TIQUE do canto direito de um MetaCard: um segundo
## botão dentro do cartão, pra uma escolha que não é "equipar" (2026-09-10).
##
## Hoje só a página HINO usa: o hino continua sendo equipado tocando no cartão
## (selo EQUIPADO), e o tique ULT diz "é ESTA música que toca no meu ultimate"
## — o usuário gravou os hinos com a mesma intro da faixa do golpe, então as
## duas escolhas são independentes e precisavam de dois alvos de toque.
##
## Aceso = ligado. Apagado (cinza de travado) = desligado; nunca some, senão o
## jogador não descobre que a escolha existe.

const BOX := Vector2(76.0, 56.0)
const FONT_SIZE := 15

## `data`: text String (curto — cabe umas 3 letras), on bool, tint Color,
## on_pressed Callable.
static func build(data: Dictionary) -> Control:
	var on := bool(data.get("on", false))
	var tint: Color = data.get("tint", UIKit.TINT_GOLD)
	var face: Color = tint if on else UIKit.TINT_LOCKED

	var button := Button.new()
	button.text = str(data.get("text", ""))
	button.custom_minimum_size = BOX
	button.focus_mode = Control.FOCUS_NONE
	# STOP, e não IGNORE como o resto do conteúdo do cartão: este é o único
	# filho que PRECISA roubar o clique do Button que é o cartão inteiro.
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UIKit.pixel_button_font(button, FONT_SIZE)
	button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	button.add_theme_color_override("font_color",
		Color.WHITE if on else UIKit.TINT_LOCKED.lerp(Color.WHITE, 0.45))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	UIKit.wire_pill(button, face, BOX)
	# Canto de BLOCO, não de pílula: o tique mora dentro do cartão e tem que
	# ser da mesma família dele (ver MetaCard._block_style) — um oval no meio
	# de cantos quadrados lê como peça de outra tela.
	for pair in [["normal", UIKit.PILL_NORMAL], ["hover", UIKit.PILL_HOVER],
			["pressed", UIKit.PILL_PRESSED], ["disabled", UIKit.PILL_DISABLED]]:
		var sb := UIKit.pill_style(face, BOX, int(pair[1]))
		sb.set_corner_radius_all(UIKit.BLOCK_CORNER)
		button.add_theme_stylebox_override(str(pair[0]), sb)
	if on:
		# Mesmo vocabulário do cartão escolhido (ver MetaCard._shell): o halo
		# diz "ligado" e o branco diz "é este".
		var lit := UIKit.pill_style(face, BOX, UIKit.PILL_SELECTED)
		lit.set_corner_radius_all(UIKit.BLOCK_CORNER)
		lit.border_color = Color.WHITE
		lit.set_border_width_all(3)
		button.add_theme_stylebox_override("normal", lit)
	UISound.wire_button(button, "Selecionar")
	var on_pressed: Callable = data.get("on_pressed", Callable())
	if on_pressed.is_valid():
		button.pressed.connect(on_pressed)
	return button
