extends Node2D
## vampire_blood_thread.gd — o FIO DE SANGUE que sai do inimigo sugado e voa
## pra Banheira de Sangue (vampire, "especial", ver vampire_blood_tub.gd).
## Nasce EM CIMA da tropa e olha pra banheira: o fio é a resposta de "quem está
## enchendo aquilo". Vive menos que um gole (drain_interval) de propósito — dois
## goles nunca desenham o mesmo fio duas vezes.
## ver docs/notas/effects__vampire_blood_thread.md#cabecalho

## Ponta de chegada, em coordenada de MUNDO (a banheira). Vem de spawn_ex.
var tub := Vector2.ZERO
var blood_color := Color(0.55, 0.04, 0.08, 1.0)

const LIFE := 0.38
const WIDTH := 2.0
const DROPS := 4
const DROP_RADIUS := 2.2

var _t := 0.0

func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var target := to_local(tub)
	var length := target.length()
	if length <= 0.5:
		return
	# O fio SOME de trás pra frente: a ponta de perto da tropa apaga primeiro,
	# como se o sangue estivesse indo embora pela linha.
	var progress: float = clampf(_t / LIFE, 0.0, 1.0)
	var tail: Vector2 = target * progress
	draw_line(tail, target, Color(blood_color.r, blood_color.g, blood_color.b, 0.75 * (1.0 - progress * 0.5)), WIDTH)
	# Gotas correndo pra banheira, espaçadas na linha.
	for i in DROPS:
		var f: float = fposmod(progress + float(i) / float(DROPS), 1.0)
		var point: Vector2 = target * f
		var radius: float = DROP_RADIUS * (0.5 + 0.5 * sin(f * PI))
		draw_circle(point, radius, Color(blood_color.r, blood_color.g, blood_color.b, 0.9 * (1.0 - progress)))
