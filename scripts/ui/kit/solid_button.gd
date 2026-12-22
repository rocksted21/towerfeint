extends RefCounted
class_name SolidButton
## solid_button.gd — o botão PREENCHIDO: miolo na cor cheia, texto escuro e um
## degrau de sombra embaixo.
##
## Por que existe: a pílula do UIKit é sempre CONTORNO com miolo escuro. Numa
## tela com seis delas, nenhuma manda. Este é o botão de UM por tela — o JOGAR
## da ranqueada. Usar em dois lugares da mesma tela desfaz o efeito.
## ver docs/notas/ui__kit__solid_button.md#cabecalho

## O degrau escuro embaixo, em pixels. É ele que dá volume de tecla.
const DEGRAU := 5

static func build(text: String, tint: Color, size: Vector2, font_size: int, on_pressed: Callable, sound: String = "Selecionar") -> Button:
	var b := Button.new()
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_NONE
	b.text = UIKit.fold_accents(text)
	b.add_theme_font_override("font", GameLogo.pixel_font())
	b.add_theme_font_size_override("font_size", font_size)
	# Texto ESCURO em cima da cor cheia: é o contraste que faz o botão pesar.
	var tinta := _ink(tint)
	b.add_theme_color_override("font_color", tinta)
	b.add_theme_color_override("font_hover_color", tinta)
	b.add_theme_color_override("font_pressed_color", tinta)
	b.add_theme_color_override("font_outline_color", Color(tint.r, tint.g, tint.b, 0.0))
	b.add_theme_constant_override("outline_size", 0)
	b.add_theme_stylebox_override("normal", style(tint, 0))
	b.add_theme_stylebox_override("hover", style(tint, 1))
	b.add_theme_stylebox_override("pressed", style(tint, 2))
	b.add_theme_stylebox_override("disabled", style(tint, 3))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(on_pressed)
	UISound.wire_button(b, sound)
	return b

## A PÍLULA ACESA (2026-09-25): o principal no meio de pílulas contornadas
## (título, seleção de herói, sala, conta). O bloco cheio ficava "bufado" ali;
## esta é a pílula do kit com o miolo meio aceso e a borda cheia.
## ver docs/notas/ui__kit__solid_button.md#pill
const PILL_MIX := 0.38

static func pill(text: String, tint: Color, size: Vector2, font_size: int, on_pressed: Callable, sound: String = "Selecionar") -> Button:
	var b := UIKit.pixel_pill_button(text, tint, size, font_size, on_pressed, sound)
	b.add_theme_color_override("font_color", tint.lerp(Color.WHITE, 0.55))
	b.add_theme_stylebox_override("normal", pill_style(tint, size))
	return b

static func pill_style(tint: Color, size: Vector2) -> StyleBoxFlat:
	var sb := UIKit.pill_style(tint, size, UIKit.PILL_NORMAL)
	sb.bg_color = UIKit.FILL_IDLE.lerp(tint, PILL_MIX)
	sb.border_color = tint
	sb.set_border_width_all(3)
	return sb

## 0 parado, 1 mouse em cima, 2 apertado, 3 travado.
static func style(tint: Color, estado: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(UIKit.BLOCK_CORNER + 2)
	sb.bg_color = tint
	sb.border_color = tint.lerp(Color.WHITE, 0.55)
	sb.set_border_width_all(4)
	# A sombra NÃO é borrão: é um degrau da própria cor, escurecido.
	sb.shadow_color = tint.darkened(0.62)
	sb.shadow_size = DEGRAU
	sb.shadow_offset = Vector2(0, DEGRAU)
	match estado:
		1:
			sb.bg_color = tint.lerp(Color.WHITE, 0.18)
			sb.border_color = Color.WHITE
		2:
			# Apertado o degrau some e o botão "afunda" — sem mexer no layout.
			sb.bg_color = tint.lerp(Color.WHITE, 0.3)
			sb.border_color = Color.WHITE
			sb.shadow_size = 1
			sb.shadow_offset = Vector2(0, 1)
		3:
			sb.bg_color = tint.darkened(0.55)
			sb.border_color = tint.darkened(0.35)
			sb.shadow_size = 0
	return sb

## Preto azulado na cor quente, branco na cor fria: o que der mais contraste.
static func _ink(tint: Color) -> Color:
	var luz := tint.r * 0.299 + tint.g * 0.587 + tint.b * 0.114
	return Color(0.12, 0.07, 0.02) if luz > 0.55 else Color(1, 1, 1)
