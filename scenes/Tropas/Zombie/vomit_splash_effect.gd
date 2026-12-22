extends Node2D

## Vômito do Zumbi (melee_base) — respingo em leque no instante do golpe
## (7º frame, ver "zombie" em impact_frames.gd), pedido do usuário
## 2026-08-22: "não é uma linha reta, é um leque de 2-3 gotas se
## espalhando" — mesmo o ataque em si continuando corpo a corpo comum em
## linha reta, isto é só o respingo visual do impacto. Sem asset próprio:
## gotas desenhadas na hora (Polygon2D circular), lançadas em ângulos
## diferentes e caindo com um arco curto antes de sumir. Se autodestrói
## sozinho.

const DROP_COLOR := Color(0.35, 0.75, 0.25)
const DROP_RADIUS := 2.2
const DROP_COUNT := 3
const SPREAD_ANGLE := 1.2
const DROP_DISTANCE := 10.0
const DROP_FALL := 5.0
const FLIGHT_DURATION := 0.16
const FADE_DURATION := 0.14

## +1.0 leque abre pra direita (time azul), -1.0 pra esquerda (time
## vermelho) — setado por quem instancia ANTES do add_child (mesma
## convenção de gamma_wave_effect.gd).
var direction_x := 1.0

func _ready() -> void:
	for drop_index in DROP_COUNT:
		_spawn_drop(drop_index)
	await get_tree().create_timer(FLIGHT_DURATION + FADE_DURATION).timeout
	queue_free()

func _spawn_drop(drop_index: int) -> void:
	var drop := Polygon2D.new()
	drop.polygon = _circle_points(DROP_RADIUS)
	drop.color = DROP_COLOR
	add_child(drop)
	# Espalha os pingos num leque: o do meio quase reto, os das pontas abrem
	# pros lados (ver SPREAD_ANGLE).
	var spread_t := (float(drop_index) / float(DROP_COUNT - 1)) - 0.5 if DROP_COUNT > 1 else 0.0
	var angle := spread_t * SPREAD_ANGLE
	var direction := Vector2(cos(angle) * direction_x, -0.4).normalized()
	var target := direction * DROP_DISTANCE + Vector2(0.0, DROP_FALL)
	var tween := create_tween()
	tween.tween_property(drop, "position", target, FLIGHT_DURATION)
	tween.parallel().tween_property(drop, "scale", Vector2(0.6, 0.6), FLIGHT_DURATION)
	tween.tween_property(drop, "modulate:a", 0.0, FADE_DURATION)

func _circle_points(radius: float, segments: int = 8) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in segments:
		var angle := TAU * float(index) / float(segments)
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points
