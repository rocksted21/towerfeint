extends Node2D
class_name UltChestNode
## ult_chest_node.gd — o DESENHO do baú da ultimate na célula de evento (ver
## scripts/events/ult_chest.gd). Só lê o que o módulo manda: anéis de quem foi
## buscar, a tremida do toque recusado e a tampa abrindo quando alguém leva.
## Mesma folha de 32px do SAQUE e do Turno Zero, outra coluna.
## ver docs/notas/events__ult_chest.md#desenho

const SHEET_PATH := "res://tilesets/treasure-32x32-objects-and-icons-pixel-pack/PNG_n_tiled/chests.png"
const CELL := 32
## Rede de segurança (regra 9 do CLAUDE.md): nó com _process nasce com prazo.
const MAX_LIFE_MS := 600000

var tuning: UltChestTuning
var blue_color := Color.CORNFLOWER_BLUE
var red_color := Color.INDIAN_RED
var claim_blue := false
var claim_red := false

var _sheet: Texture2D = null
var _clock := 0.0
var _die_at_ms := 0
var _shake_until_ms := 0
## -1 = fechado; senão o instante (relógio de parede) em que a tampa começou a abrir.
var _open_started_ms := -1
## Segundos que ele fica ABERTO antes de sumir (o caça-níquel roda em cima).
var _linger := 0.0


func setup(chest_tuning: UltChestTuning, world_position: Vector2, blue: Color, red: Color) -> void:
	tuning = chest_tuning
	position = world_position
	blue_color = blue
	red_color = red
	_die_at_ms = Time.get_ticks_msec() + MAX_LIFE_MS


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sheet = load(SHEET_PATH) as Texture2D


## Toque recusado ("ou blefa, ou baú"): o baú treme no lugar.
func shake() -> void:
	_shake_until_ms = Time.get_ticks_msec() + int(tuning.shake_seconds * 1000.0)


## A surpresa começou: a tampa abre, fica aberta `linger` segundos (o sorteio roda
## em cima), some sozinha e o nó se solta.
func play_open(linger: float = 0.0) -> void:
	if _open_started_ms >= 0:
		return
	_open_started_ms = Time.get_ticks_msec()
	_linger = maxf(linger, tuning.open_seconds)
	var total_ms := int((_linger + tuning.fade_seconds) * 1000.0)
	_die_at_ms = mini(_die_at_ms, _open_started_ms + total_ms + 50)


func opening() -> bool:
	return _open_started_ms >= 0


func _process(delta: float) -> void:
	if Time.get_ticks_msec() >= _die_at_ms:
		queue_free()
		return
	# Relógio de parede no balanço: o combate pode estar congelado (leilão) e o
	# baú não pode virar foto.
	_clock += maxf(delta, 1.0 / 60.0) if Engine.time_scale <= 0.0 else delta
	queue_redraw()


func _draw() -> void:
	if _sheet == null or tuning == null:
		return
	var now := Time.get_ticks_msec()
	var row := 0
	var alpha := 1.0
	if _open_started_ms >= 0:
		var t := float(now - _open_started_ms) / 1000.0
		row = clampi(1 + int(t / maxf(tuning.open_seconds, 0.05) * 3.0), 1, 3)
		if t > _linger:
			alpha = clampf(1.0 - (t - _linger) / maxf(tuning.fade_seconds, 0.05), 0.0, 1.0)
	var bob := sin(_clock * TAU * tuning.bob_hz) * tuning.bob_px if _open_started_ms < 0 else 0.0
	var shake_x := 0.0
	if now < _shake_until_ms:
		shake_x = sin(float(now) * 0.09) * tuning.shake_px
	# Anéis de quem mandou buscar: um de cada cor, lado a lado quando são dois.
	if _open_started_ms < 0:
		var ring_center := Vector2(0.0, tuning.chest_size_px * 0.35)
		var spread := tuning.claim_ring_radius * 0.55 if (claim_blue and claim_red) else 0.0
		if claim_blue:
			_ring(ring_center + Vector2(-spread, 0.0), blue_color)
		if claim_red:
			_ring(ring_center + Vector2(spread, 0.0), red_color)
	var size := Vector2(tuning.chest_size_px, tuning.chest_size_px)
	var at := tuning.chest_offset + Vector2(shake_x, bob) - size * 0.5
	var region := Rect2(float(tuning.chest_column * CELL), float(row * CELL), float(CELL), float(CELL))
	draw_texture_rect_region(_sheet, Rect2(at, size), region, Color(1, 1, 1, alpha))


func _ring(center: Vector2, color: Color) -> void:
	# Achatado (elipse no chão) com draw_set_transform: um arco só por anel.
	draw_set_transform(center, 0.0, Vector2(1.0, 0.45))
	draw_arc(Vector2.ZERO, tuning.claim_ring_radius, 0.0, TAU, 28, color, tuning.claim_ring_width, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
