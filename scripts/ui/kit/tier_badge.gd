extends Control
class_name TierBadge
## tier_badge.gd — o EMBLEMA da faixa da ranqueada (PEDRA a MESTRE).
##
## Mostra a arte 64×64 de cada faixa em res://ui/icones/faixas/.
## As medidas da arte estão em docs/notas/ui__faixas_arte.md#medidas

## Onde a arte mora e como se chama: ui/icones/faixas/<faixa>-v2.png
const ART_DIR := "res://ui/icones/faixas/"
## Cada PNG é quadrado e tem ESTE tamanho em pixels de arte. O badge só
## aceita escala INTEIRA em cima disto (64 -> 128), senão o pixel racha.
const ART_PX := 64
const ART_NAMES := ["pedra-v2", "bronze-v2", "ferro-v2", "ouro-v2", "rubi-v2", "mestre-v2"]

## Escuro (borda), claro (miolo) e gema, por faixa — a mesma ordem de
## RankingTuning.tier_names. ver docs/notas/ui__faixas_arte.md#cores
const TIER_COLORS := [
	[Color("4a4d59"), Color("9aa0b5"), Color("c9cede")],
	[Color("7a4a24"), Color("c87d43"), Color("ffd9a0")],
	[Color("3b4763"), Color("c3cddf"), Color("54c9ff")],
	[Color("a9782c"), Color("ffd36b"), Color("fff1c2")],
	[Color("8a2242"), Color("ff4f7b"), Color("ffd0dc")],
	[Color("5a2c8a"), Color("a86bff"), Color("e6d0ff")],
]

## Silhueta simples de reserva caso algum PNG ainda não tenha sido importado.
const SHIELD := [
	[1, 14], [1, 14], [1, 14], [1, 14], [1, 14], [1, 14], [1, 14], [1, 14],
	[2, 13], [2, 13], [3, 12], [4, 11], [5, 10], [6, 9], [7, 8],
]

var tier := 0
var apagado := false

func _ready() -> void:
	# Mudou de tamanho, redesenha — e só aí (nada por quadro).
	item_rect_changed.connect(queue_redraw)

## O emblema pronto pra pendurar na tela: a arte, se existir; o desenho, se não.
## `box` é o lado do quadrado em pixels de tela.
static func build(tier_index: int, box: float, dim: bool = false) -> Control:
	var art_path := ART_DIR + _art_name(tier_index) + ".png"
	if ResourceLoader.exists(art_path):
		return _art(art_path, box, dim)
	var badge := TierBadge.new()
	badge.tier = tier_index
	badge.apagado = dim
	badge.custom_minimum_size = Vector2(box, box)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return badge

static func _art(path: String, box: float, dim: bool) -> Control:
	var rect := TextureRect.new()
	rect.texture = load(path) as Texture2D
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# Escala INTEIRA: 64 de arte vira 64, 128, 192... nunca 1,5x.
	var passo := maxi(1, int(box / float(ART_PX)))
	rect.custom_minimum_size = Vector2.ONE * float(ART_PX * passo)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if dim:
		rect.modulate = Color(0.45, 0.45, 0.5, 0.75)
	return rect

static func _art_name(tier_index: int) -> String:
	var i := clampi(tier_index, 0, ART_NAMES.size() - 1)
	return str(ART_NAMES[i])

func _draw() -> void:
	var lado := minf(size.x, size.y)
	var px := maxf(1.0, floorf(lado / 16.0))
	var origem := Vector2((size.x - px * 16.0) * 0.5, (size.y - px * 16.0) * 0.5)
	var cores: Array = TIER_COLORS[clampi(tier, 0, TIER_COLORS.size() - 1)]
	var borda: Color = cores[0]
	var miolo: Color = cores[1]
	var gema: Color = cores[2]
	if apagado:
		borda = borda.darkened(0.45)
		miolo = miolo.darkened(0.55)
		gema = gema.darkened(0.55)

	for linha in range(SHIELD.size()):
		var faixa: Array = SHIELD[linha]
		_pixel_row(origem, px, linha, int(faixa[0]), int(faixa[1]), borda)
	# O miolo é a mesma silhueta um pixel pra dentro.
	for linha in range(1, SHIELD.size() - 1):
		var faixa: Array = SHIELD[linha]
		_pixel_row(origem, px, linha, int(faixa[0]) + 1, int(faixa[1]) - 1, miolo)
	# Brilho do topo e gema no meio do peito.
	_pixel_row(origem, px, 1, 2, 13, miolo.lerp(Color.WHITE, 0.45))
	for linha in range(4, 9):
		var meia := absi(linha - 6)
		_pixel_row(origem, px, linha, 6 + meia, 9 - meia, gema)

func _pixel_row(origem: Vector2, px: float, linha: int, x0: int, x1: int, cor: Color) -> void:
	if x1 < x0:
		return
	var canto := origem + Vector2(float(x0) * px, float(linha) * px)
	draw_rect(Rect2(canto, Vector2(float(x1 - x0 + 1) * px, px)), cor, true)
