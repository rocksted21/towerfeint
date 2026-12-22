extends Node2D
## Anel + barra que aparece sobre uma torre enquanto um herói sustenta um
## ritual (castar torre / capturar / evoluir / profanar / feint). ANTES era
## desenho procedural em MatchRenderer._draw_project (game.draw_arc de raio 20
## + dois draw_rect da barra); virou CENA a pedido do usuário 2026-08-27 pra
## poder ser editada no editor (scenes/effects/CastRing.tscn).
## ver docs/notas/effects__cast_ring.md#cabecalho

@onready var _ring: Line2D = get_node_or_null("Ring")
@onready var _bar_bg: ColorRect = get_node_or_null("BarBg")
@onready var _bar_fill: ColorRect = get_node_or_null("BarFill")
@onready var _particles: CPUParticles2D = get_node_or_null("CPUParticles2D")

## Largura cheia da barra — lida do BarBg no _ready (o que estiver no editor
## manda), com este valor só de reserva caso o nó não exista.
var _bar_full_width := 36.0
## Y AUTORADO da barra na cena (o lado "de cima", padrão).
## ver docs/notas/effects__cast_ring.md#bar-home-y
var _bar_home_y := -34.0
## Barra recriada por código quando a cena não tem BarBg/BarFill (sumiram da cena em
## 2026-09-13). ver docs/notas/effects__cast_ring.md#barra-por-codigo
@export var fallback_bar_size: Vector2 = Vector2(40.0, 7.0)
@export var fallback_bar_y: float = -38.0
@export var fallback_bar_bg: Color = Color("201827")

func _ready() -> void:
	if _bar_bg == null or _bar_fill == null:
		_build_fallback_bar()
	if _bar_bg != null:
		_bar_full_width = _bar_bg.size.x
		_bar_home_y = _bar_bg.position.y
	# 2026-09-06, pedido do usuário ("sai esse castring feio"): o rodamoinho de…
	# ver docs/notas/effects__cast_ring.md#bloco-3
	set_particles_active(false)

func _build_fallback_bar() -> void:
	var origin := Vector2(-fallback_bar_size.x * 0.5, fallback_bar_y)
	_bar_bg = ColorRect.new()
	_bar_bg.name = "BarBg"
	_bar_bg.color = fallback_bar_bg
	_bar_bg.position = origin
	_bar_bg.size = fallback_bar_size
	_bar_bg.z_index = 9
	_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar_bg)
	_bar_fill = ColorRect.new()
	_bar_fill.name = "BarFill"
	_bar_fill.position = origin
	_bar_fill.size = Vector2(0.0, fallback_bar_size.y)
	_bar_fill.z_index = 10
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar_fill)

## Liga/desliga o rodamoinho de partículas (mesma cena, dois usos: ritual de
## torre fica sempre desligado; marcação de célula de evento liga).
func set_particles_active(active: bool) -> void:
	if _particles != null:
		_particles.emitting = active
		_particles.visible = active

## De que LADO da torre o bloco palavra+barra fica (2026-09-05, print do usuário com o…
## ver docs/notas/effects__cast_ring.md#place-block
func place_block(below: bool, below_y: float) -> void:
	var y: float = below_y if below else _bar_home_y
	if _bar_bg != null:
		_bar_bg.position.y = y
	if _bar_fill != null:
		_bar_fill.position.y = y

## color   = cor do time (já vem com alfa menor quando o ritual está esmaecido)
## ratio   = 0..1 do progresso do ritual
## interrupt = barra cheia e dourada (cancelamento) em vez de progresso
func apply(color: Color, ratio: float, interrupt: bool) -> void:
	if _ring != null:
		_ring.default_color = color
	if _bar_bg != null:
		_bar_bg.visible = true
	if _bar_fill != null:
		_bar_fill.visible = true
		_bar_fill.color = Color(0.98, 0.82, 0.42, color.a) if interrupt else color
		var frac := 1.0 if interrupt else clampf(ratio, 0.0, 1.0)
		_bar_fill.size.x = _bar_full_width * frac
	# Tinge as partículas com a cor do time (o color_ramp do editor continua
	# valendo — CPUParticles2D multiplica .color pelo ramp). Mantém o alfa do
	# .color do editor pra não estourar o brilho.
	if _particles != null:
		_particles.color = Color(color.r, color.g, color.b, _particles.color.a)
