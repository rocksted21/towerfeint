extends RefCounted
class_name ScrollKit
## scroll_kit.gd — barra de rolagem mais grossa + par de botões PRA CIMA/PRA
## BAIXO pro ScrollContainer. Pedido do usuário 2026-09-11, testando a tela de
## escolha de herói no celular: nem o arrasto nem a rodinha rolavam a lista lá
## — os botões dão um jeito de rolar que não depende de gesto nenhum.
## ver docs/notas/ui__kit__scroll_kit.md#cabecalho

const BAR_WIDTH := 22.0
const ARROW_BOX := Vector2(56, 48)
const ARROW_STEP := 220.0
const ArrowGlyphScript = preload("res://scripts/ui/kit/scroll_arrow_glyph.gd")

## Barra vertical mais grossa e SEMPRE visível — alvo de dedo, não de cursor
## (a fininha padrão do tema quase não aparecia, e some sozinha quando o mouse
## não está em cima, o que não existe no celular).
static func thicken_v_scrollbar(scroll: ScrollContainer) -> void:
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	var bar := scroll.get_v_scroll_bar()
	if bar == null:
		return
	bar.custom_minimum_size.x = BAR_WIDTH
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = UIKit.TINT_IDLE
	grabber.set_corner_radius_all(int(BAR_WIDTH / 2.0))
	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.08)
	track.set_corner_radius_all(int(BAR_WIDTH / 2.0))
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(state, grabber)
	for state in ["scroll", "scroll_focus"]:
		bar.add_theme_stylebox_override(state, track)

## Botões PRA CIMA / PRA BAIXO grudados na borda direita da TELA — entram como
## filho de `root` (a tela inteira), NÃO do ScrollContainer, senão rolariam
## pra fora de vista junto com o resto do conteúdo.
static func add_v_arrows(root: Control, scroll: ScrollContainer) -> Control:
	var holder := VBoxContainer.new()
	holder.name = "ScrollArrows"
	holder.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	holder.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	holder.offset_left = -(ARROW_BOX.x + 8.0)
	holder.offset_right = -8.0
	holder.add_theme_constant_override("separation", 12)
	holder.add_child(_arrow_button(true, scroll))
	holder.add_child(_arrow_button(false, scroll))
	root.add_child(holder)
	return holder

static func _arrow_button(up: bool, scroll: ScrollContainer) -> Button:
	var button := UIKit.ghost_button(ARROW_BOX, "Selecionar")

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.075, 0.06, 0.13, 0.85)
	bg.border_color = UIKit.TINT_IDLE
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(10)
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_theme_stylebox_override("panel", bg)
	button.add_child(panel)

	var glyph := ArrowGlyphScript.new()
	glyph.pointing_up = up
	glyph.glyph_color = UIKit.TINT_IDLE
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
	glyph.offset_left = 14.0
	glyph.offset_right = -14.0
	glyph.offset_top = 10.0
	glyph.offset_bottom = -10.0
	button.add_child(glyph)

	var step := -ARROW_STEP if up else ARROW_STEP
	button.pressed.connect(func():
		var bar := scroll.get_v_scroll_bar()
		var ceiling: float = maxf(bar.max_value - bar.page, 0.0)
		var target := clampf(scroll.scroll_vertical + step, 0.0, ceiling)
		var tween := scroll.create_tween()
		tween.tween_property(scroll, "scroll_vertical", target, 0.18) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	return button
