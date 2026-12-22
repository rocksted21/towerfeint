extends Control
## turn_zero_backdrop.gd — o fundo de RAJADAS do TURNO ZERO (splash, sorteio e
## resultado), 2026-09-03.
## ver docs/notas/ui__turn_zero__turn_zero_backdrop.md#cabecalho

## Inclinação: quantos pixels a linha anda pra esquerda do topo até o rodapé.
## Positivo = tombada pra frente, como nos prints.
const SLANT := 150.0

## Distância horizontal entre uma rajada e a seguinte, no topo da tela.
const STEP := 26.0

## Pixels por segundo que o campo inteiro escorre pra esquerda.
## ver docs/notas/ui__turn_zero__turn_zero_backdrop.md#speed
const SPEED := 60.0

## Cor de fundo e as duas cores de feixe (uma grossa e apagada, uma fina e
## clara) — o par é o que dá profundidade sem precisar de gradiente.
const SKY_TOP := Color(0.06, 0.10, 0.42, 1.0)
const SKY_BOTTOM := Color(0.03, 0.05, 0.22, 1.0)
const BEAM_WIDE := Color(0.25, 0.45, 0.95, 0.55)
const BEAM_THIN := Color(0.62, 0.72, 1.0, 0.85)

## 0..1 — o quanto o fundo inteiro recua. 1 no splash; o sorteio e o resultado
## baixam isto pra os rolos ficarem legíveis por cima (ver TurnZeroScreen).
var intensity := 1.0:
	set(value):
		intensity = clampf(value, 0.0, 1.0)
		queue_redraw()

var _offset := 0.0

func _process(delta: float) -> void:
	# Relógio de PAREDE de propósito: a abertura roda com o resto do jogo
	# parado, e num futuro com Engine.time_scale mexido (botão 1x/3x) o fundo
	# não deve acelerar junto.
	_offset = fposmod(_offset + SPEED * delta, STEP)
	queue_redraw()

func _draw() -> void:
	var box := size
	if box.x <= 0.0 or box.y <= 0.0:
		return
	var fade: float = intensity
	draw_rect(Rect2(Vector2.ZERO, box), Color(SKY_BOTTOM.r, SKY_BOTTOM.g, SKY_BOTTOM.b, fade), true)
	# Faixa de céu mais claro no topo, em três passadas — mais barato que um
	# gradiente e, em pixel art, indistinguível dele.
	for band in 3:
		var t: float = float(band) / 3.0
		var h: float = box.y * (0.5 - t * 0.14)
		var col := SKY_TOP.lerp(SKY_BOTTOM, t)
		draw_rect(Rect2(0.0, 0.0, box.x, h), Color(col.r, col.g, col.b, fade * 0.5), true)
	# As rajadas começam fora da tela à direita (box.x + SLANT) pra a que entra
	# não "nascer" no meio do quadro quando o campo escorre.
	var x: float = -SLANT + _offset
	var i := 0
	while x < box.x + SLANT:
		# Alterna grossa/fina em ritmo irregular (3 em 3) pra o padrão não ler
		# como listra de camiseta.
		var thin: bool = (i % 3) == 0
		var col: Color = BEAM_THIN if thin else BEAM_WIDE
		var width: float = 1.0 if thin else 3.0
		draw_line(
			Vector2(x, -4.0),
			Vector2(x - SLANT, box.y + 4.0),
			Color(col.r, col.g, col.b, col.a * fade),
			width)
		x += STEP
		i += 1
	# Vinheta: dois retângulos escuros nas bordas de cima e de baixo, pra o
	# nome do herói (que cai justamente ali) ter contraste garantido.
	var vig := Color(0.0, 0.0, 0.0, 0.45 * fade)
	draw_rect(Rect2(0.0, 0.0, box.x, box.y * 0.18), vig, true)
	draw_rect(Rect2(0.0, box.y * 0.82, box.x, box.y * 0.18), vig, true)
