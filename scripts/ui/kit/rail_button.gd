extends Button
class_name RailButton
## rail_button.gd — o botão de NAVEGAÇÃO do kit: ícone à esquerda, rótulo à
## direita, dentro de um bloco de canto suave (2026-09-08).
## ver docs/notas/ui__kit__rail_button.md#cabecalho

## Canto do bloco: o mesmo do cartão de conteúdo (ver UIKit.BLOCK_CORNER).
## ver docs/notas/ui__kit__rail_button.md#bloco-2

## `data` é o contrato de um botão de navegação — mesmo formato de MetaCard.build…
## ver docs/notas/ui__kit__rail_button.md#build
static func build(data: Dictionary) -> RailButton:
	var b := RailButton.new()
	b._tint = data.get("tint", UIKit.TINT_IDLE)
	b._size = data.get("size", Vector2(200.0, 52.0))
	b._strong = bool(data.get("strong", true))
	b.custom_minimum_size = b._size
	b.focus_mode = Control.FOCUS_NONE
	# Sem `clip_contents`: ele cortaria a SOMBRA colorida da própria stylebox
	# (o halo do estado escolhido), que é justo a marca de onde o jogador
	# está. Quem segura texto comprido é o `text_overrun_behavior` do rótulo.
	b._apply_styles()
	UISound.wire_button(b, "Selecionar")

	var pad: float = float(data.get("pad_h", 14.0))
	var row := HBoxContainer.new()
	# IGNORE: a linha desenha POR CIMA do Button e engoliria o clique dele —
	# mesmo cuidado das tarjas de MatchUI._style_dock_button.
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = pad
	row.offset_right = -pad
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	b.add_child(row)

	var icon_path := str(data.get("icon_path", ""))
	if icon_path != "" and ResourceLoader.exists(icon_path):
		b._icon = UIKit.pixel_icon(icon_path, float(data.get("icon_box", 30.0)))
		b._icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if bool(data.get("tint_icon", true)):
			b._icon.material = UIKit.tint_material(b._tint, 0.2)
			# Ícone de LINHA do pack (vetorial, exportado grande): filtro
			# linear, senão a redução pra 32px serrilha. O NEAREST de
			# UIKit.pixel_icon só serve pra pixel-art de verdade.
			b._icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		row.add_child(b._icon)

	# Fonte do JOGO no rótulo (2026-09-10, ver UIKit.pixel_label): esta peça só
	# vive na janela de BUILDS, que o usuário mandou inteira pra pixel.
	# Sem rótulo = botão só de ÍCONE (a fita de arquétipos de TROPAS): sem esta
	# saída, um Label vazio com EXPAND_FILL empurraria o ícone pro canto.
	var text := str(data.get("text", ""))
	if text == "":
		return b
	b._label = UIKit.pixel_label(text, int(data.get("font_size", 14)), b._tint)
	b._label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b._label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b._label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(b._label)
	return b

var _tint: Color = UIKit.TINT_IDLE
var _size := Vector2.ZERO
var _label: Label
var _icon: TextureRect
var _strong := true
var _selected := false

## O estado LIGADO de repouso — o mesmo raciocínio de UIKit.PILL_SELECTED e de
## LIFT_SELECTED no card de herói: sem um repouso aceso, escolher uma aba e
## tirar o dedo apaga a única marca de onde o jogador está.
func set_selected(value: bool) -> void:
	if _selected == value:
		return
	_selected = value
	_apply_styles()
	if _label != null:
		_label.add_theme_color_override("font_color", Color.WHITE if _selected else _tint)
	if _icon != null and _icon.material != null:
		# O ícone acende junto: sem isto ele fica na cor de repouso enquanto o
		# resto do bloco já mudou, e a aba escolhida sai com duas cores.
		_icon.material = UIKit.tint_material(_tint.lerp(Color.WHITE, 0.45) if _selected else _tint, 0.2)

func is_selected() -> bool:
	return _selected

## Troca o rótulo depois de construído (ex.: toggle "[ ]"/"[X]" da sala online).
## Nunca usar `text` direto — o Button nativo desenharia o texto dele por cima
## do `_label` filho, que é quem realmente aparece (ver build()).
func set_label_text(value: String) -> void:
	if _label != null:
		_label.text = value

func _apply_styles() -> void:
	add_theme_stylebox_override("normal", _style(UIKit.PILL_SELECTED if _selected else UIKit.PILL_NORMAL))
	add_theme_stylebox_override("hover", _style(UIKit.PILL_HOVER))
	add_theme_stylebox_override("pressed", _style(UIKit.PILL_PRESSED))
	add_theme_stylebox_override("disabled", _style(UIKit.PILL_DISABLED))
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())

## As cores vêm inteiras de UIKit.pill_style — só o CANTO muda. É de propósito:
## a peça tem que ser da mesma família (mesmo miolo, mesma borda, mesmo halo),
## senão a janela volta a parecer duas telas coladas.
func _style(state: int) -> StyleBoxFlat:
	var sb := UIKit.pill_style(_tint, _size, state)
	sb.set_corner_radius_all(UIKit.BLOCK_CORNER)
	if state == UIKit.PILL_SELECTED and _strong:
		# Borda branca por cima do halo, igual ao cartão escolhido do MetaCard:
		# o halo diz "ligado", o branco diz "é este".
		sb.border_color = Color.WHITE
		sb.set_border_width_all(3)
	return sb
