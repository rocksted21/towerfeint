extends Node2D
## beholder_troop_kamehameha.gd — feixe de energia do Beholder Infernal
## (TROPA), refeito do ZERO em 2026-08-25 (pedido do usuário: "refaça a
## skill do kamehameha, não reaproveite nada anterior"). Script e visual
## próprios desta skill — nenhuma peça da Torre Vampire Especial entra
## aqui; projectile_kamehameha.gd/KamehamehaImpact.tscn continuam intactos
## e exclusivos da torre Vampire Especial (ver infernal_tower.gd). Desenhado 100% em código
## (_draw), sem sprite, mesmo padrão sem-cena de ghost_eye.gd/
## beholder_eye_shot.gd (Node2D.new() + set_script, ver
## _fire_beholder_kamehameha em troop_abilities.gd).
##
## O feixe nasce na origem (rotation já aponta pro alvo, definida por quem
## chama) e CRESCE em linha reta ao longo do eixo +X local até cobrir a
## distância até o alvo (fire()), fica esticado um instante e se apaga.

const BEAM_WIDTH := 5.0
const CORE_WIDTH := 2.2
const TIP_RADIUS := 6.0
const COLOR_OUTER := Color(0.95, 0.35, 0.15, 0.85)
const COLOR_CORE := Color(1.0, 0.85, 0.55, 0.95)
const COLOR_TIP := Color(1.0, 0.55, 0.25, 0.9)
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")

## Emitido no instante em que a PONTA do feixe alcança o alvo (fim do
## crescimento, ver fire) — é onde o golpe entra desde 2026-08-26. Antes o
## dano saía no mesmo frame em que o feixe nascia, com ele ainda com 0 de
## comprimento.
signal landed

const GROW_DURATION := 0.16
const HOLD_DURATION := 0.12
const FADE_DURATION := 0.16

var _length := 0.0

func _ready() -> void:
	PROJECTILE_VISUAL_DEPTH.set_below_actors(self)

func _draw() -> void:
	if _length <= 0.0:
		return
	draw_line(Vector2.ZERO, Vector2(_length, 0.0), COLOR_OUTER, BEAM_WIDTH)
	draw_line(Vector2.ZERO, Vector2(_length, 0.0), COLOR_CORE, CORE_WIDTH)
	draw_circle(Vector2(_length, 0.0), TIP_RADIUS, COLOR_TIP)

## Chamado por quem instancia (troop_abilities.gd) já com a raiz posicionada
## na origem e rotacionada em direção ao alvo — `target_length` é só a
## distância a percorrer no eixo local +X. Cresce, segura, apaga e se
## autodestrói sozinho (queue_free no fim do tween).
func fire(target_length: float) -> void:
	var beam_tween := create_tween()
	beam_tween.tween_method(_set_length, 0.0, target_length, GROW_DURATION)
	beam_tween.tween_callback(landed.emit)
	beam_tween.tween_interval(HOLD_DURATION)
	beam_tween.tween_property(self, "modulate:a", 0.0, FADE_DURATION)
	beam_tween.tween_callback(queue_free)

func _set_length(value: float) -> void:
	_length = value
	queue_redraw()
