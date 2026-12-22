extends RefCounted
class_name FloatingIconButton
## floating_icon_button.gd — o vestuário dos botões que flutuam FORA dos docks
## (SPEED2X à direita, VENDER à esquerda): sem caixa, sem tarja, sem texto —
## só o ícone com uma sombra atrás.
##
## ESCALA 1.0, REGRA DURA (2026-09-18, pedido do usuário: "eu não quero ícones
## redimensionados!! eu quero eles na nossa resolução!!! em escala 1.0"): o
## ícone é desenhado no tamanho NATIVO do PNG, centralizado
## (STRETCH_KEEP_CENTERED). Por isso o botão tem que ser MAIOR que a arte —
## ver ICON_SIDE/BUTTON_H.
## ver docs/notas/ui__floating_icon_button.md#cabecalho

## A arte destes botões é 64×64 (a família ui/icones/botoes_ui/acao_*.png).
const ICON_SIDE := 64.0
## 64 da arte + 3px de folga em cima e embaixo. Mudou a arte, muda isto — e não
## o contrário: nunca encolher o ícone pra caber num botão.
const BUTTON_H := 70.0
const BUTTON_W := 100.0


## Veste o botão e devolve ele mesmo. `icon_path` é o PNG em tamanho nativo.
static func dress(btn: Button, icon_path: String) -> Button:
	btn.size = Vector2(BUTTON_W, BUTTON_H)
	btn.custom_minimum_size = btn.size
	btn.clip_contents = false
	# Sem caixa em nenhum estado: estes dois são os únicos botões da HUD que
	# flutuam sobre o tabuleiro, e a moldura do tema virava um retângulo solto.
	var empty_style := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
		btn.add_theme_stylebox_override(state, empty_style)
	# Nada de rótulo: o ícone fala sozinho (pedido do usuário, "sem o texto
	# vender... tem q ser intuitivo").
	for child in btn.get_children():
		var label := child as Label
		if label != null:
			label.visible = false
	var icon := btn.get_node_or_null("IconFace") as TextureRect
	if icon == null:
		icon = TextureRect.new()
		icon.name = "IconFace"
		btn.add_child(icon)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# EXPAND_KEEP_SIZE + KEEP_CENTERED = pixel por pixel, sem reamostragem.
	icon.expand_mode = TextureRect.EXPAND_KEEP_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 0
	icon.offset_top = 0
	icon.offset_right = 0
	icon.offset_bottom = 0
	if icon_path != "" and ResourceLoader.exists(icon_path):
		icon.texture = load(icon_path)
	btn.move_child(icon, 0)
	_add_shadow(btn, icon)
	return btn


## A cópia preta do ícone, 3px pra direita e 4 pra baixo — é o que segura a
## arte contra o tabuleiro, já que o botão não tem fundo.
static func _add_shadow(btn: Button, icon: TextureRect) -> void:
	var shadow := btn.get_node_or_null("IconShadow") as TextureRect
	if shadow == null:
		shadow = TextureRect.new()
		shadow.name = "IconShadow"
		btn.add_child(shadow)
	shadow.texture = icon.texture
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shadow.expand_mode = icon.expand_mode
	shadow.stretch_mode = icon.stretch_mode
	shadow.set_anchors_preset(Control.PRESET_FULL_RECT)
	shadow.offset_left = 3
	shadow.offset_top = 4
	shadow.offset_right = 3
	shadow.offset_bottom = 4
	shadow.modulate = Color(0, 0, 0, 0.35)
	btn.move_child(shadow, 0)
