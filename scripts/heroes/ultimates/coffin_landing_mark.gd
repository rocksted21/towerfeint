extends Node2D
class_name CoffinLandingMark
## coffin_landing_mark.gd — A MARCA NO CHÃO de onde uma coisa pesada vai cair.
## ver docs/notas/heroes__ultimates__coffin_landing_mark.md#cabecalho

## Proporção da elipse (o tabuleiro é visto de cima com uma leve inclinação, a
## mesma achatada que as auras do jogo usam).
const SQUASH := 0.42
## Ela começa larga e FECHA até o tamanho do impacto: é a leitura de algo
## descendo, não de algo crescendo.
const START_SCALE := 1.75
const END_SCALE := 1.0


var _radius := 26.0
var _color := Color.WHITE
var _seconds := 0.4
var _age := 0.0


## Abre a marca em `at` e a fecha sozinha em `seconds`. Devolve o nó pra quem
## quiser matar antes (o caixão morreu no meio do voo, por exemplo).
static func open(game: Node2D, at: Vector2, radius: float, color: Color, seconds: float, z_index_value: int) -> CoffinLandingMark:
	var mark := CoffinLandingMark.new()
	mark._radius = radius
	mark._color = color
	mark._seconds = maxf(seconds, 0.05)
	mark.position = at
	mark.z_index = z_index_value
	game.add_child(mark)
	return mark


func _process(delta: float) -> void:
	_age += delta
	if _age >= _seconds:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_age / _seconds, 0.0, 1.0)
	var scale_now: float = lerpf(START_SCALE, END_SCALE, t)
	var radius: float = _radius * scale_now
	# Escurece conforme aperta: a sombra fica mais densa quanto mais perto a
	# coisa está do chão, que é como sombra se comporta.
	var shade := Color(0.0, 0.0, 0.0, lerpf(0.10, 0.34, t))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, SQUASH))
	# draw_circle com transformada achatada = elipse, sem precisar de polígono.
	draw_circle(Vector2.ZERO, radius, shade)
	var ring := Color(_color.r, _color.g, _color.b, lerpf(0.20, 0.75, t))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, ring, 2.0, true)
	draw_set_transform(Vector2.ZERO)
