extends Button
class_name OptionToggle
## option_toggle.gd — a LINHA de liga/desliga das Opções: rótulo grande à
## esquerda, uma CAIXINHA DE TIQUE à direita (ver option_tick.gd), e a LINHA
## INTEIRA é o alvo de toque (dedo, não cursor — ver project_padrao_layout_telas).
##
## O TIQUE substituiu o chip LIGADO/DESLIGADO em 2026-09-12 (pedido do
## usuário). O chip vinha de antes por causa da chave On/Off do pack de UI,
## que foi reprovada em 2026-09-09 ("esse texto não dá pra ler, tá a mesma cor
## do fundo") — o tique resolve os dois problemas de uma vez: lê de longe e
## não gasta 126px de largura com uma palavra comprida, que é o que libera o
## rótulo pra fonte PIXEL do jogo.

const ROW_H := 64.0
## Pixel 16 e não 22: a PressStart2P é quadrada, cada letra ocupa ~1 corpo de
## largura — 22 estouraria "PRIMEIRA PARTIDA" no painel de 560 (ver
## UIKit.pixel_label).
const FONT_SIZE := 16
const PAD_H := 16.0

signal changed(value: bool)

var _tint: Color = UIKit.TINT_IDLE
var _label: Label
var _tick: OptionTick
var _on := false

## `text` curto e em caixa alta (REGRA DE OURO); `value` é o estado inicial.
static func build(text: String, value: bool, on_changed: Callable) -> OptionToggle:
	var b := OptionToggle.new()
	b.custom_minimum_size = Vector2(0.0, ROW_H)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	UISound.wire_button(b, "Selecionar")

	var row := HBoxContainer.new()
	# IGNORE: a linha desenha por cima do Button e engoliria o clique dele.
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = PAD_H
	row.offset_right = -PAD_H
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	b.add_child(row)

	b._label = UIKit.pixel_label(text, FONT_SIZE, b._tint)
	b._label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b._label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b._label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(b._label)

	b._tick = OptionTick.build(value)
	row.add_child(b._tick)

	b.set_on(value)
	if on_changed.is_valid():
		b.changed.connect(on_changed)
	b.pressed.connect(b._flip)
	return b

func is_on() -> bool:
	return _on

## Troca o estado SEM emitir — pra quem muda por fora (ALT+ENTER na tela cheia)
## não virar laço de volta na fonte da verdade.
func set_on(value: bool) -> void:
	_on = value
	if _tick != null:
		_tick.set_on(_on)
	if _label != null:
		_label.add_theme_color_override("font_color", Color.WHITE if _on else _tint)
	_apply_styles()

func _flip() -> void:
	set_on(not _on)
	changed.emit(_on)

## Mesma família do RailButton: moldura da pílula com o canto do kit. A LINHA
## fica no estado apagado sempre — quem conta o estado é o tique; se a linha
## inteira acendesse, o hover perderia a única marca de "onde estou".
func _apply_styles() -> void:
	var box := Vector2(0.0, ROW_H)
	add_theme_stylebox_override("normal", _style(box, UIKit.PILL_NORMAL))
	add_theme_stylebox_override("hover", _style(box, UIKit.PILL_HOVER))
	add_theme_stylebox_override("pressed", _style(box, UIKit.PILL_PRESSED))
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _style(box: Vector2, state: int) -> StyleBoxFlat:
	var sb := UIKit.pill_style(_tint, box, state)
	sb.set_corner_radius_all(UIKit.BLOCK_CORNER)
	return sb
