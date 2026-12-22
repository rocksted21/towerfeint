extends RefCounted
class_name SkinShopRow
## skin_shop_row.gd — as duas peças que toda página da janela SKINS repete
## (2026-09-19): o BOTÃO DE ITEM da lista (nome + preço/EQUIPADA, bloco de
## canto suave como o MetaCard, sem descrição — a vitrine ao lado é a
## descrição) e o BOTÃO DE AÇÃO embaixo da vitrine (COMPRAR/EQUIPAR/EQUIPADA
## num lugar só, o texto muda com o estado). Um jeito só de comprar em
## todas as páginas: quem aprende numa aprende nas outras.
## ver docs/notas/ui__hero_select__skins__skin_shop_row.md#cabecalho

const ITEM_H := 56.0
const ITEM_FONT := 16
const ACTION_SIZE := Vector2(0.0, 46.0)
const ACTION_FONT := 16
const EQUIPPED_COLOR := Color("54c9ff")

## Um item da lista. `state`: "equipped" / "owned" / "shop".
## `selected` = é o que a vitrine está mostrando (borda branca).
static func item(label: String, tint: Color, price: int, state: String, selected: bool, on_pressed: Callable) -> Button:
	var box := Vector2(0.0, ITEM_H)
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = box
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIKit.wire_pill(button, tint, box)
	for pair in [["normal", UIKit.PILL_NORMAL], ["hover", UIKit.PILL_HOVER],
			["pressed", UIKit.PILL_PRESSED], ["disabled", UIKit.PILL_DISABLED]]:
		button.add_theme_stylebox_override(str(pair[0]), _block_style(tint, box, int(pair[1])))
	if selected:
		var chosen := _block_style(tint, box, UIKit.PILL_SELECTED)
		chosen.border_color = Color.WHITE
		chosen.set_border_width_all(3)
		button.add_theme_stylebox_override("normal", chosen)
	UISound.wire_button(button, "Selecionar")
	button.pressed.connect(on_pressed)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14.0
	row.offset_right = -14.0
	row.add_theme_constant_override("separation", 8)
	button.add_child(row)
	var name_label := UIKit.pixel_label(label, ITEM_FONT, tint)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(name_label)
	match state:
		"equipped":
			var badge := UIKit.pixel_label("EQUIPADA", 13, EQUIPPED_COLOR, HORIZONTAL_ALIGNMENT_RIGHT)
			badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(badge)
		"shop":
			var tag := MetaCard.price_tag(price)
			tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(tag)
	return button

static func _block_style(tint: Color, box: Vector2, state: int) -> StyleBoxFlat:
	var sb := UIKit.pill_style(tint, box, state)
	sb.set_corner_radius_all(UIKit.BLOCK_CORNER)
	return sb

## O botão de ação do item que a vitrine mostra. Devolve o botão já no
## estado certo; `on_pressed` só é ligado quando há o que fazer. `on_short`
## (válido) faz o FALTAM abrir a LOJA na aba CRISTAIS em vez de ficar apagado.
static func action(state: String, price: int, crystals: int, on_pressed: Callable, on_short: Callable = Callable()) -> Button:
	var button: Button
	# pill_button liga o Callable sem checar; o estado sem ação leva um vazio.
	var nothing := func() -> void: pass
	match state:
		"equipped":
			button = UIKit.pixel_pill_button("EQUIPADA", EQUIPPED_COLOR, ACTION_SIZE, ACTION_FONT, nothing)
			button.disabled = true
		"owned":
			button = UIKit.pixel_pill_button("EQUIPAR", EQUIPPED_COLOR, ACTION_SIZE, ACTION_FONT, on_pressed)
		_:
			var enough := crystals >= price
			var short_action: Callable = on_short if on_short.is_valid() else nothing
			button = UIKit.pixel_pill_button(
				("COMPRAR %d" % price) if enough else ("FALTAM %d" % (price - crystals)),
				UIKit.TINT_GOLD, ACTION_SIZE, ACTION_FONT, on_pressed if enough else short_action)
			button.disabled = not enough and not on_short.is_valid()
			button.icon = load(MetaCard.CRYSTAL_ICON) as Texture2D
			button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			button.expand_icon = false
			button.add_theme_constant_override("icon_max_width", 24)
			button.add_theme_color_override("icon_normal_color", UIKit.TINT_GOLD)
			button.add_theme_color_override("icon_disabled_color", Color(UIKit.TINT_GOLD, 0.5))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button
