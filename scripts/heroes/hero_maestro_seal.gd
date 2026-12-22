extends Node2D
class_name HeroMaestroSeal
## hero_maestro_seal.gd — a plaquinha "DOMINADA" pendurada em cada torre que o
## MAESTRO tomou (2026-09-30): o raio sozinho não ensina nada a quem nunca viu
## o ultimate. Só desenha (retângulo + texto na cor do herói); quem cria, posiciona
## e apaga é HeroMaestro. Nasce com um "pop" curto e fica parada — sem processo
## por quadro.
## ver docs/notas/heroes__hero_maestro.md#selo

var text: String = ""
var tint: Color = Color.WHITE
var font_size: int = 12


func setup(label: String, color: Color, size: int) -> void:
	text = label
	tint = color
	font_size = size
	queue_redraw()


func pop() -> void:
	scale = Vector2(0.4, 0.4)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	if text.is_empty():
		return
	var font: Font = GameLogo.pixel_font()
	var size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pad := Vector2(5.0, 3.0)
	var rect := Rect2(-size * 0.5 - pad, size + pad * 2.0)
	draw_rect(rect, Color(0.03, 0.02, 0.06, 0.9))
	draw_rect(rect, tint, false, 2.0)
	var at := Vector2(-size.x * 0.5, -size.y * 0.5 + font.get_ascent(font_size))
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color("17151a"))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint.lightened(0.35))
