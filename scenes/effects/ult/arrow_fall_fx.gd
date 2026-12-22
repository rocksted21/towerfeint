extends Node2D
## arrow_fall_fx.gd — FLECHA caindo da CHUVA DE FLECHAS dos ARQUEIROS (Aldran, 2026-10-05).
## Quem move é o tween de quem a criou (host ou replay do cliente); ela só aponta pra onde
## anda e se desenha. Desenho na unha (provisório). ver docs/notas/heroes__ult_strikes.md#arqueiros

@export var length_px := 14.0
@export var shaft := Color(0.55, 0.38, 0.2)
@export var head := Color(0.85, 0.87, 0.9)
@export var fletch := Color(0.95, 0.95, 0.95)
@export var outline := Color(0.1, 0.08, 0.07)
## Prazo de segurança: se ninguém a apagar, some sozinha.
@export var max_life := 2.0

var _last := Vector2.INF
var _life := 0.0


func _process(delta: float) -> void:
	_life += delta
	if _life >= max_life:
		queue_free()
		return
	if _last != Vector2.INF and position.distance_squared_to(_last) > 0.01:
		rotation = (position - _last).angle()
	_last = position


func _draw() -> void:
	# Desenhada apontando pra +x (a rotação acompanha o voo).
	var l := length_px
	draw_rect(Rect2(-l * 0.5 - 1.0, -1.5, l + 1.0, 3.0), outline)
	draw_rect(Rect2(-l * 0.5, -0.5, l, 1.0), shaft)
	draw_colored_polygon(PackedVector2Array([Vector2(l * 0.5 - 1.0, -3.0), Vector2(l * 0.5 + 4.0, 0.0), Vector2(l * 0.5 - 1.0, 3.0)]), outline)
	draw_colored_polygon(PackedVector2Array([Vector2(l * 0.5, -2.0), Vector2(l * 0.5 + 3.0, 0.0), Vector2(l * 0.5, 2.0)]), head)
	draw_rect(Rect2(-l * 0.5, -2.5, 3.0, 1.5), fletch)
	draw_rect(Rect2(-l * 0.5, 1.0, 3.0, 1.5), fletch)
