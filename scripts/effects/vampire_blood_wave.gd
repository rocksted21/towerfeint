extends Node2D
## vampire_blood_wave.gd — o TRANSBORDO da Banheira de Sangue (vampire,
## "especial", ver vampire_blood_tub.gd): ela se joga dentro e o sangue corre
## pela faixa de marcha da torre. Nasce NA FAIXA (não na banheira, que mora lá
## em cima na zona de construção — ver VampireBloodTub._wave_position) e abre
## pros dois lados no eixo da marcha. `band` chega só pro registro do retrato.
## ver docs/notas/effects__vampire_blood_wave.md#cabecalho

var blood_color := Color(0.55, 0.04, 0.08, 1.0)
## Faixa de marcha (0..1) ou -1 quando não há campo único.
var band := -1.0

const LIFE := 0.55
const REACH := 460.0
const CREST_HEIGHT := 22.0
const RINGS := 3

var _t := 0.0

func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var progress: float = clampf(_t / LIFE, 0.0, 1.0)
	# Sobe rápido e desce devagar: o estouro tem que chegar antes do dano sumir.
	var alpha: float = (1.0 - progress) * (1.0 - progress)
	# Sem inclinação: o nó já nasce na altura certa da faixa.
	var lean := 0.0
	for ring in RINGS:
		var delay: float = float(ring) * 0.12
		var f: float = clampf((progress - delay) / maxf(1.0 - delay, 0.01), 0.0, 1.0)
		if f <= 0.0:
			continue
		var width: float = REACH * f
		var height: float = CREST_HEIGHT * (1.0 - f * 0.35)
		var ring_alpha: float = alpha * (1.0 - float(ring) / float(RINGS + 1))
		_draw_crest(width, height, lean, Color(blood_color.r, blood_color.g, blood_color.b, ring_alpha))

## Uma crista: duas curvas abrindo pra esquerda e pra direita a partir da
## banheira, desenhadas em segmentos (Godot não tem elipse achatada de graça).
func _draw_crest(width: float, height: float, lean: float, color: Color) -> void:
	const STEPS := 18
	var previous := Vector2(-width, lean)
	for i in range(1, STEPS + 1):
		var t: float = float(i) / float(STEPS)
		var x: float = lerpf(-width, width, t)
		var y: float = lean - sin(t * PI) * height
		var point := Vector2(x, y)
		draw_line(previous, point, color, 3.0)
		previous = point
	# O rastro embaixo, mais fraco: molha o chão em vez de flutuar.
	draw_line(Vector2(-width, lean + 2.0), Vector2(width, lean + 2.0), Color(color.r, color.g, color.b, color.a * 0.45), 5.0)
