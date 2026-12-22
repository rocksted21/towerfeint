extends Control
## turn_zero_chest.gd — o BAÚ que sorteia o evento da run, 2026-09-03.
## ver docs/notas/ui__turn_zero__turn_zero_chest.md#cabecalho

const SHEET_PATH := "res://tilesets/treasure-32x32-objects-and-icons-pixel-pack/PNG_n_tiled/chests.png"
const CELL := 32
const FILL_ROWS := 4

## Coluna da folha (qual baú). Escrita pelo sistema a partir do .tres.
var column := 3

## 0..1 — o andamento do sorteio. 0 = baú vazio e tremendo forte; 1 = cheio e
## parado. Quem escreve é TurnZeroSystem, todo frame.
var progress := 0.0

## Ligado na fase de RESULTADO: o baú para de tremer de vez e ganha o brilho.
var settled := false

const GOLD := Color("ffd36b")

var _sheet: Texture2D = null
var _clock := 0.0

func _ready() -> void:
	_sheet = load(SHEET_PATH) as Texture2D
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()

func _draw() -> void:
	if _sheet == null:
		return
	var box := size
	if box.x <= 0.0 or box.y <= 0.0:
		return
	var t: float = clampf(progress, 0.0, 1.0)
	# LINHA da folha = quanto de ouro aparece. Anda junto com o sorteio, então
	# o baú termina cheio exatamente quando a roleta para.
	var row: int = clampi(int(t * float(FILL_ROWS)), 0, FILL_ROWS - 1)
	var region := Rect2(float(column * CELL), float(row * CELL), float(CELL), float(CELL))

	# TREMOR: forte no começo, some no fim. É o que diz "ainda está sorteando"
	# sem precisar de texto nenhum.
	var shake_amp: float = 0.0 if settled else lerpf(3.0, 0.0, t)
	var shake := Vector2(
		sin(_clock * 41.0) * shake_amp,
		sin(_clock * 33.0) * shake_amp * 0.6)
	# RESPIRAÇÃO depois de assentar: o baú cheio pulsa devagar, pra a tela não
	# parecer congelada enquanto o jogador lê a regra.
	var breath: float = 1.0 + (0.04 * sin(_clock * 3.0) if settled else 0.0)

	var draw_box: float = minf(box.x, box.y) * breath
	var at := Vector2((box.x - draw_box) * 0.5, (box.y - draw_box) * 0.5) + shake

	# BRILHO por trás: cresce com o sorteio e estoura quando assenta. Três
	# círculos concêntricos em vez de textura — é um halo, não arte.
	var glow: float = t * (1.0 if not settled else 1.0 + 0.25 * sin(_clock * 3.0))
	var center := Vector2(box.x, box.y) * 0.5
	for ring in 3:
		var radius: float = draw_box * (0.42 + float(ring) * 0.16)
		var alpha: float = (0.20 - float(ring) * 0.05) * glow
		if alpha > 0.0:
			draw_circle(center, radius, Color(GOLD.r, GOLD.g, GOLD.b, alpha))

	draw_texture_rect_region(_sheet, Rect2(at, Vector2(draw_box, draw_box)), region)
