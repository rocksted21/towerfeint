extends Node2D
## beholder_eye_shot.gd — bola de energia da "Explosão Ocular", única skill
## de ataque do Beholder Infernal (tropa) — ver _fire_beholder_eye_burst em
## troop_abilities.gd, pedido do usuário 2026-08-25 trocando o campo
## antimagia por dano. Desenhado 100% em código
## (_draw), sem sprite: mesmas cores do olho de verdade da tropa (referência
## do usuário) — anéis creme/marrom/preto ao redor de uma cruz vermelha
## acesa no centro — reduzidos ao tamanho de um projétil. Mesmo padrão de
## instanciação sem cena do ghost_eye.gd (Node2D.new() + set_script, ver
## _fire_beholder_eye_burst em troop_abilities.gd).
##
## blink() é chamado de FORA (troop_abilities.gd) exatamente nos instantes
## em que a explosão estoura — o piscar da pálpebra (achata em Y + clareia)
## é o "aviso" visual de cada golpe, não um idle solto por conta própria.

const RADIUS := 7.0
const COLOR_CREAM := Color(0.85, 0.75, 0.62, 1.0)
const COLOR_TAN := Color(0.72, 0.56, 0.44, 1.0)
const COLOR_MAROON := Color(0.42, 0.2, 0.16, 1.0)
const COLOR_BLACK_RING := Color(0.08, 0.05, 0.05, 1.0)
const COLOR_PUPIL := Color(0.5, 0.07, 0.07, 1.0)
const COLOR_GLINT := Color(0.95, 0.3, 0.15, 1.0)

const BLINK_CLOSE_DURATION := 0.08
const BLINK_OPEN_DURATION := 0.14
const BLINK_FLASH_MODULATE := Color(1.5, 1.35, 1.2, 1.0)
const NORMAL_MODULATE := Color(1.0, 1.0, 1.0, 1.0)
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")

func _ready() -> void:
	PROJECTILE_VISUAL_DEPTH.set_below_actors(self)

func blink() -> void:
	scale.y = 1.0
	modulate = NORMAL_MODULATE
	var flash := create_tween()
	flash.tween_property(self, "scale:y", 0.05, BLINK_CLOSE_DURATION)
	flash.parallel().tween_property(self, "modulate", BLINK_FLASH_MODULATE, BLINK_CLOSE_DURATION)
	flash.tween_property(self, "scale:y", 1.0, BLINK_OPEN_DURATION)
	flash.parallel().tween_property(self, "modulate", NORMAL_MODULATE, BLINK_OPEN_DURATION)

func _draw() -> void:
	draw_circle(Vector2.ZERO, RADIUS, COLOR_CREAM)
	draw_circle(Vector2.ZERO, RADIUS * 0.78, COLOR_TAN)
	draw_circle(Vector2.ZERO, RADIUS * 0.56, COLOR_MAROON)
	draw_circle(Vector2.ZERO, RADIUS * 0.38, COLOR_BLACK_RING)
	draw_circle(Vector2.ZERO, RADIUS * 0.24, COLOR_PUPIL)
	var glint_size := RADIUS * 0.16
	draw_rect(Rect2(-glint_size * 0.5, -glint_size * 1.6, glint_size, glint_size * 3.2), COLOR_GLINT)
	draw_rect(Rect2(-glint_size * 1.6, -glint_size * 0.5, glint_size * 3.2, glint_size), COLOR_GLINT)
