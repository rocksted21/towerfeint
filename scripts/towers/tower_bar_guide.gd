@tool
extends Node2D
## tower_bar_guide.gd — barra de vida DE MENTIRA, só no editor (pedido 2026-09-28):
## mostra onde a barra real (tower_health_layer.gd) vai cair pra alinhar a arte.
## No jogo se apaga no _ready. ver docs/notas/towers__tower_bar_guide.md
const TUNING = preload("res://tuning/tower_assault_tuning.tres")

## Onde o nó "torre1" fica na cena BASE. Só as cenas _Nivel2/_Nivel3 e as de
## skin precisam disso (elas nascem dentro do torre1); na cena base fica zero.
@export var torre1_offset := Vector2.ZERO:
	set(value):
		torre1_offset = value
		queue_redraw()

## Exceções de arte podem colocar a guia na mesma altura da barra real.
@export var use_custom_bar_offset := false:
	set(value):
		use_custom_bar_offset = value
		queue_redraw()
@export var custom_bar_offset := Vector2.ZERO:
	set(value):
		custom_bar_offset = value
		queue_redraw()
@export var bar_offset_delta := Vector2.ZERO:
	set(value):
		bar_offset_delta = value
		queue_redraw()


func _ready() -> void:
	if not Engine.is_editor_hint():
		queue_free()
		return
	z_index = 100
	z_as_relative = false
	queue_redraw()


func _draw() -> void:
	var w: float = _knob("bar_width", 36.0)
	var h: float = _knob("bar_height", 7.0)
	var offset: Vector2 = custom_bar_offset if use_custom_bar_offset else _knob("bar_offset", Vector2(0.0, -2.0)) + bar_offset_delta
	# Desenha no espaço do "mundo" do editor: nas cenas de nível, a origem do
	# editor é o torre1, então a raiz da torre está em -torre1_offset.
	draw_set_transform_matrix(get_global_transform().affine_inverse())
	var at := -torre1_offset + offset
	var origin := at - Vector2(w * 0.5, h * 0.5)
	draw_rect(Rect2(origin - Vector2(2, 2), Vector2(w + 4, h + 4)), Color(0.05, 0.03, 0.08, 0.95), true)
	draw_rect(Rect2(origin, Vector2(w, h)), Color(0.3, 0.6, 1.0), true)
	# Cruz no pé da torre (raiz), o ponto que o jogo posiciona.
	var foot := -torre1_offset
	draw_line(foot + Vector2(-4, 0), foot + Vector2(4, 0), Color.YELLOW, 1.0)
	draw_line(foot + Vector2(0, -4), foot + Vector2(0, 4), Color.YELLOW, 1.0)


func _knob(key: String, fallback: Variant) -> Variant:
	var value: Variant = TUNING.get(key) if TUNING != null else null
	return fallback if value == null else value
