extends VBoxContainer
class_name OptionSlider
## option_slider.gd — a LINHA de volume das Opções: rótulo + o valor em % na
## mesma linha, e a barra larga embaixo.
##
## A barra é desenhada com StyleBoxFlat na linguagem do kit (miolo escuro,
## borda roxa, preenchimento ciano com halo) — as peças `Sliders/` do pack
## foram tentadas em 2026-09-09 e reprovadas: o trilho é cinza-escuro sobre
## painel quase preto (some) e o preenchimento é LARANJA, fora da paleta. Do
## pack sobrou só o POLEGAR, reduzido e retingido na cor do jogo.

const THUMB := "res://ui/mobile-ui/Textures/Sliders/Slider_Horizontal_Thumb.png"

## Pixel (ver UIKit.pixel_label): quadrada, então o corpo é menor que o 22 da
## fonte proporcional que ele substituiu.
const LABEL_FONT_SIZE := 16
const TRACK_H := 16.0
const THUMB_H := 40.0
const STEP := 0.05

var _value_label: Label
var _slider: HSlider
var _on_changed: Callable

static func build(text: String, value: float, on_changed: Callable) -> OptionSlider:
	var root := OptionSlider.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 2)
	root._on_changed = on_changed

	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(head)
	var name_label := UIKit.pixel_label(text, LABEL_FONT_SIZE, UIKit.TINT_IDLE)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)
	root._value_label = UIKit.pixel_label("", LABEL_FONT_SIZE, UIKit.TINT_SELECTED, HORIZONTAL_ALIGNMENT_RIGHT)
	head.add_child(root._value_label)

	root._slider = HSlider.new()
	root._slider.custom_minimum_size = Vector2(0.0, THUMB_H)
	root._slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root._slider.focus_mode = Control.FOCUS_NONE
	root._slider.max_value = 1.0
	root._slider.step = STEP
	root._slider.value = value
	root._skin()
	root._slider.value_changed.connect(root._on_value)
	root.add_child(root._slider)

	root._paint_value(value)
	return root

func value() -> float:
	return _slider.value

func _on_value(v: float) -> void:
	_paint_value(v)
	if _on_changed.is_valid():
		_on_changed.call(v)

func _paint_value(v: float) -> void:
	_value_label.text = "%d%%" % int(round(v * 100.0))

## O HSlider desenha a altura do TRILHO a partir do stylebox (mínimo + miolo),
## então a altura mora no `content_margin` — sem ele o trilho sai com 0px e
## some (foi o que aconteceu na primeira versão).
func _skin() -> void:
	_slider.add_theme_stylebox_override("slider", _track())
	_slider.add_theme_stylebox_override("grabber_area", _fill())
	_slider.add_theme_stylebox_override("grabber_area_highlight", _fill())
	var thumb := _thumb()
	_slider.add_theme_icon_override("grabber", thumb)
	_slider.add_theme_icon_override("grabber_highlight", thumb)
	_slider.add_theme_icon_override("grabber_disabled", thumb)

func _track() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = UIKit.FILL_IDLE
	sb.border_color = Color(UIKit.TINT_IDLE.r, UIKit.TINT_IDLE.g, UIKit.TINT_IDLE.b, 0.75)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(TRACK_H / 2.0))
	sb.content_margin_top = TRACK_H / 2.0
	sb.content_margin_bottom = TRACK_H / 2.0
	return sb

func _fill() -> StyleBoxFlat:
	var tint := UIKit.TINT_SELECTED
	var sb := StyleBoxFlat.new()
	sb.bg_color = UIKit.FILL_IDLE.lerp(tint, 0.85)
	sb.border_color = tint.lerp(Color.WHITE, 0.25)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(TRACK_H / 2.0))
	sb.content_margin_top = TRACK_H / 2.0
	sb.content_margin_bottom = TRACK_H / 2.0
	sb.shadow_color = Color(tint.r, tint.g, tint.b, 0.55)
	sb.shadow_size = 8
	return sb

## O polegar do pack, reduzido pra THUMB_H e retingido na cor do jogo (ver
## OptionIcon — ícone de tema não aceita material, a tinta tem que estar na
## imagem).
static func _thumb() -> ImageTexture:
	return OptionIcon.tinted(THUMB, UIKit.TINT_SELECTED, THUMB_H, 1.35)
