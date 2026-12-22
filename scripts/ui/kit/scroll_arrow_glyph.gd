extends Control
class_name ScrollArrowGlyph
## scroll_arrow_glyph.gd — seta PRA CIMA/PRA BAIXO desenhada em `_draw()`, sem
## caractere unicode nenhum (ver feedback_no_unicode_symbols_in_pixel_font na
## memória do usuário: seta de fonte vira tofu no celular). Peça muda, só
## desenha um triângulo — quem monta o botão em volta é ScrollKit.
## ver docs/notas/ui__kit__scroll_kit.md#glyph

var pointing_up := true
var glyph_color := Color.WHITE

func _draw() -> void:
	var w := size.x
	var h := size.y
	var tip := Vector2(w * 0.5, 0.0 if pointing_up else h)
	var base_a := Vector2(w * 0.1, h if pointing_up else 0.0)
	var base_b := Vector2(w * 0.9, h if pointing_up else 0.0)
	draw_colored_polygon(PackedVector2Array([tip, base_a, base_b]), glyph_color)
