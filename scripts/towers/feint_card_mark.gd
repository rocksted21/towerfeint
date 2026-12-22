extends RefCounted
class_name FeintCardMark
## feint_card_mark.gd — o CARIMBO que faz um cartão do menu MENTIR parecer a
## mentira DAQUELA torre, e não mais um cartão de loja.
## ver docs/notas/towers__feint_card_mark.md#cabecalho

const MASK_ICON_PATH := TowerUpgradeIconRow.FEINT_ICON_PATH
## Fantasma, não apagado.
## ver docs/notas/towers__feint_card_mark.md#ghost-tint
const GHOST_TINT := Color(0.62, 0.94, 1.0, 0.72)
## A máscara entra no canto de cima, no lugar que era do chip de preço.
const MASK_SIZE := 40.0
const MASK_MARGIN := 5.0

## Veste o botão recém-criado por TowerUpgradeIconRow._dock_button.
static func apply(button: Button) -> void:
	var accent: Color = ActionButtonAccent.color_for("feint")
	var ghosted := false
	for child in button.get_children():
		if child is TextureRect and not ghosted:
			(child as TextureRect).modulate = GHOST_TINT
			ghosted = true
		elif child is Label:
			(child as Label).add_theme_color_override("font_color", accent)
	_stamp_mask(button)
	# O mesmo anel ciano do botão MENTIR do dock: a cor é o fio que liga o
	# botão que ele apertou ao cartão que abriu.
	ActionButtonAccent.apply(button, "feint")


static func _stamp_mask(button: Button) -> void:
	if not ResourceLoader.exists(MASK_ICON_PATH):
		return
	var mask := TextureRect.new()
	mask.texture = load(MASK_ICON_PATH)
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mask.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mask.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	button.add_child(mask)
	mask.position = Vector2(MASK_MARGIN, MASK_MARGIN)
	mask.size = Vector2(MASK_SIZE, MASK_SIZE)
