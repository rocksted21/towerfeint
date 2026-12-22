extends Node2D
## Rajada de atenção tocada no instante em que uma Célula de Atributo
## (GAME_DESIGN.md §9.2.1, rascunho 2026-08-28) aparece num grid neutro —
## pedido do usuário: "faça o efeito do evento pra chamar a atenção",
## mesmo princípio do congelamento+som da Relíquia (map_event_system.
## _announce_prize), só que aqui é 100% visual e local à célula, sem parar
## ver docs/notas/effects__attribute_cell_spawn_fx.md#cabecalho

@onready var _ring: Sprite2D = $Ring
@onready var _particles: CPUParticles2D = $CPUParticles2D

const EXPAND_TIME := 0.5
const RING_SCALE := 3.0          # raio final do anel (tamanho do Sprite2D)
const START_WIDTH := 0.4         # anel grosso e brilhante no flash inicial
const END_WIDTH := 0.03          # afina até virar uma linha fina, tipo shockwave
const START_GLOW := 3.2
const END_GLOW := 1.2

func apply(color: Color) -> void:
	if _ring != null:
		_ring.material.set_shader_parameter("ring_color", Color(color.r, color.g, color.b, 1.0))
	if _particles != null:
		_particles.color = Color(color.r, color.g, color.b, _particles.color.a)

func _ready() -> void:
	if _particles != null:
		_particles.emitting = true
	if _ring == null or _ring.material == null:
		queue_free()
		return

	_ring.scale = Vector2.ONE * RING_SCALE
	var mat: ShaderMaterial = _ring.material
	mat.set_shader_parameter("progress", 0.0)
	mat.set_shader_parameter("ring_width", START_WIDTH)
	mat.set_shader_parameter("glow", START_GLOW)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_method(_set_progress, 0.0, 1.0, EXPAND_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_method(_set_width, START_WIDTH, END_WIDTH, EXPAND_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_method(_set_glow, START_GLOW, END_GLOW, EXPAND_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)

func _set_progress(v: float) -> void:
	if _ring != null and _ring.material != null:
		_ring.material.set_shader_parameter("progress", v)

func _set_width(v: float) -> void:
	if _ring != null and _ring.material != null:
		_ring.material.set_shader_parameter("ring_width", v)

func _set_glow(v: float) -> void:
	if _ring != null and _ring.material != null:
		_ring.material.set_shader_parameter("glow", v)
