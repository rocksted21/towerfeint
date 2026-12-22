extends Node2D
class_name HeroLootChest
## hero_loot_chest.gd — O BAÚ ARREMESSADO pelo herói rival e recolhido pelo
## SAQUE; depois segue nas costas do herói até ele chegar em casa.
##
## IMPROVISO COMBINADO (2026-09-21): o certo seria um estado novo do herói no
## PixelLab ("carregando o saco"), mas são 4 visuais por herói × 4 heróis = 16
## estados, 320-640 generations, e a conta não fecha neste ciclo. Então o baú
## entra como peça colada: a mesma folha de 32px do Turno Zero
## (`turn_zero_chest.gd`), desenhada acima do ombro dele, balançando no passo.
## Quando os créditos derem, o baú sai e o estado entra — nada além deste
## arquivo muda.
## ver docs/notas/heroes__hero_looter.md#bau

const SHEET_PATH := "res://tilesets/treasure-32x32-objects-and-icons-pixel-pack/PNG_n_tiled/chests.png"
const CELL := 32

## Quem ele segue: Callable() -> Vector2 (mundo). O herói não é nó de cena.
var follow: Callable = Callable()
## Ele morre sozinho neste instante (Time.get_ticks_msec), aconteça o que
## acontecer — regra 9 do CLAUDE.md: nó com _process nasce com prazo.
var die_at_ms := 0

var _sheet: Texture2D = null
var _region := Rect2()
var _size := 20.0
var _offset := Vector2.ZERO
var _bob_px := 2.0
var _bob_speed := 4.0
var _clock := 0.0
var _flight_from := Vector2.ZERO
var _flight_to := Vector2.ZERO
var _flight_started_ms := -1
var _flight_duration := 0.7
var _flight_arc_px := 26.0


func setup(tuning: HeroLooterTuning) -> void:
	_region = Rect2(float(tuning.chest_column * CELL), float(tuning.chest_row * CELL), float(CELL), float(CELL))
	_size = tuning.chest_size_px
	_offset = tuning.chest_offset
	_bob_px = tuning.chest_bob_px
	_bob_speed = tuning.chest_bob_speed
	die_at_ms = Time.get_ticks_msec() + int(tuning.chest_max_seconds * 1000.0)
	_flight_duration = tuning.chest_flight_seconds
	_flight_arc_px = tuning.chest_flight_arc_px


## O baú sai do herói rival, voa até a lane e pousa à espera do SAQUE.
func launch(from: Vector2, to: Vector2) -> void:
	follow = Callable()
	_flight_from = from
	_flight_to = to
	_flight_started_ms = Time.get_ticks_msec()
	global_position = from


func landed() -> bool:
	return _flight_started_ms < 0 or _flight_progress() >= 1.0


## O herói alcançou o baú: agora ele segue nas costas durante a volta.
func carry(hero_follow: Callable) -> void:
	_flight_started_ms = -1
	follow = hero_follow


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 3
	_sheet = load(SHEET_PATH) as Texture2D


func _process(delta: float) -> void:
	if Time.get_ticks_msec() >= die_at_ms:
		queue_free()
		return
	_clock += delta
	if follow.is_valid():
		global_position = follow.call()
	elif _flight_started_ms >= 0:
		var t := _flight_progress()
		global_position = _flight_from.lerp(_flight_to, t) - Vector2(0.0, sin(t * PI) * _flight_arc_px)
	queue_redraw()


func _flight_progress() -> float:
	if _flight_started_ms < 0:
		return 1.0
	return clampf(float(Time.get_ticks_msec() - _flight_started_ms) / (maxf(_flight_duration, 0.01) * 1000.0), 0.0, 1.0)


func _draw() -> void:
	if _sheet == null:
		return
	var carried := follow.is_valid()
	var bob := sin(_clock * TAU * _bob_speed * 0.25) * _bob_px if carried else 0.0
	var offset := _offset if carried else Vector2.ZERO
	var at := offset + Vector2(0.0, bob) - Vector2(_size, _size) * 0.5
	draw_texture_rect_region(_sheet, Rect2(at, Vector2(_size, _size)), _region)


## O baú some com um último pulinho — chamado quando o herói chega em casa.
func land() -> void:
	die_at_ms = mini(die_at_ms, Time.get_ticks_msec() + 200)
