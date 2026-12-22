extends Node2D
## vampire_blood_tub_meter.gd — o QUANTO FALTA PRA TRANSBORDAR desenhado na
## própria banheira (vampire, "especial", ver vampire_blood_tub.gd).
##
## A arte já nasce com a banheira quase cheia, então "sangue subindo" não tinha
## 4 pixels de curso pra ser lido num celular. O medidor é o INCHAÇO: o sangue
## faz uma barriga acima da borda, cada vez mais alta e mais viva, até ela se
## jogar dentro e estourar. Cheia = quase escorrendo.
##
## Quem empurra o valor é a torre (VampireBloodTub._sync_meter); este nó só
## desenha — e por isso fica parado quando a partida pausa.
## ver docs/notas/towers__vampire_blood_tub.md#medidor

## A SUPERFÍCIE de sangue da arte, em pixels, medida do pivô do sprite. Vem
## medida do próprio PNG por tools/monta_torre_vamp_banheira.py.
@export var basin_offset := Vector2(-18.0, -9.0)
@export var basin_size := Vector2(38.0, 10.0)
## Quanto a barriga sobe acima da superfície com a banheira cheia.
@export var bulge_max := 7.0
@export var blood_color := Color(0.55, 0.04, 0.08, 1.0)
## A crista viva em cima — é ela que dá a leitura de longe.
@export var crest_color := Color(0.86, 0.2, 0.22, 1.0)
## Sobe/desce com folga em vez de saltar: o número chega de 0,5 em 0,5s.
@export var ease_speed := 2.0

var fill := 0.0
var _shown := 0.0

func _process(delta: float) -> void:
	if is_equal_approx(_shown, fill):
		return
	_shown = move_toward(_shown, fill, delta * maxf(ease_speed, 0.1))
	queue_redraw()

func _draw() -> void:
	var ratio: float = clampf(_shown, 0.0, 1.0)
	if ratio <= 0.04:
		return
	# A barriga: uma cúpula sobre a superfície pintada, largura da bacia.
	var half: float = basin_size.x * 0.5
	var center_x: float = basin_offset.x + half
	var surface_y: float = basin_offset.y + basin_size.y * 0.35
	var height: float = bulge_max * ratio
	const STEPS := 16
	var dome := PackedVector2Array()
	for i in STEPS + 1:
		var t: float = float(i) / float(STEPS)
		var x: float = center_x - half + basin_size.x * t
		dome.append(Vector2(x, surface_y - sin(t * PI) * height))
	# Fecha a barriga na linha da superfície: o que se pinta é só o que SOBROU
	# acima do sangue que já está desenhado na arte.
	var body := PackedVector2Array(dome)
	body.append(Vector2(center_x + half, surface_y))
	body.append(Vector2(center_x - half, surface_y))
	draw_colored_polygon(body, blood_color)
	# A crista clareia junto com o enchimento: cheia, ela quase brilha.
	var crest := Color(crest_color.r, crest_color.g, crest_color.b, 0.35 + 0.65 * ratio)
	for i in STEPS:
		draw_line(dome[i], dome[i + 1], crest, 1.0)
