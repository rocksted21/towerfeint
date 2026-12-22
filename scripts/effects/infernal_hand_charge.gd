extends Node2D
## infernal_hand_charge.gd — a cerimônia de 3 batidas da Torre Infernal
## Alcance (Diabrete), pedida pelo usuário 2026-09-05 junto com a arte nova
## da torre (duas mãos demoníacas em chamas, dois tiles de largura):
## ver docs/notas/effects__infernal_hand_charge.md#cabecalho
const TUNING: InfernalHandChargeTuning = preload("res://tuning/infernal_hand_charge_tuning.tres")

## Nível da torre (1..3) — escolhe os degraus de tamanho/redemoinho/fagulhas
## nas tabelas do tuning. Setado por spawn_ex ANTES do add_child, então já
## vale quando _ready roda.
@export var level: int = 1
## Onde nasce a brasa esquerda, em coordenadas LOCAIS (relativas ao Centro).
@export var left_offset: Vector2 = Vector2(-16.0, 0.0)
## Onde nasce a brasa direita, em coordenadas LOCAIS (relativas ao Centro).
@export var right_offset: Vector2 = Vector2(16.0, 0.0)

var _ember_left: Node2D
var _ember_right: Node2D
var _flash: Sprite2D
var _burst: CPUParticles2D
## Deslocamento perpendicular do arco de cada brasa, em pixels — guardado no
## _ready pra _converge_step não reler a tabela do tuning 60x por segundo.
var _swirl: float = 0.0
## Escala que o clarão tem NA CENA — o multiplicador do tuning entra em cima
## dela, não no lugar dela. Sem isto o tween escreveria 0.9..1.55 direto no
## scale de um Sprite2D de 512px e o clarão cobriria meia tela.
var _flash_base_scale: Vector2 = Vector2.ONE

func _ready() -> void:
	_ember_left = get_node_or_null("EmberLeft") as Node2D
	_ember_right = get_node_or_null("EmberRight") as Node2D
	_flash = get_node_or_null("Flash") as Sprite2D
	_burst = get_node_or_null("Burst") as CPUParticles2D
	if _ember_left == null or _ember_right == null:
		queue_free()
		return

	var ember_scale := _level_float(TUNING.ember_scale_by_level, 1.0)
	_swirl = _level_float(TUNING.swirl_px_by_level, 0.0)
	_setup_ember(_ember_left, left_offset, ember_scale)
	_setup_ember(_ember_right, right_offset, ember_scale)

	if _flash != null:
		_flash_base_scale = _flash.scale
		_flash.modulate = Color(TUNING.flash_color.r, TUNING.flash_color.g, TUNING.flash_color.b, 0.0)
		_flash.scale = Vector2.ZERO
	if _burst != null:
		_burst.emitting = false
		_burst.amount = maxi(1, _level_int(TUNING.burst_amount_by_level, 8))

	# tween_method num float 0->1 em vez de dois tweens de posição: as duas brasas…
	# ver docs/notas/effects__infernal_hand_charge.md#tween
	var tween := create_tween()
	tween.tween_method(_converge_step, 0.0, 1.0, maxf(0.01, TUNING.converge_duration)) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_callback(_collide)

## Prepara uma brasa: leva pro ponto de partida (a mão), liga o rastro e pinta o miolo…
## ver docs/notas/effects__infernal_hand_charge.md#setup-ember
func _setup_ember(ember: Node2D, offset: Vector2, ember_scale: float) -> void:
	ember.position = offset
	ember.scale = Vector2(ember_scale, ember_scale)
	var core := ember.get_node_or_null("Core") as Sprite2D
	if core != null:
		core.modulate = TUNING.ember_color
	var trail := ember.get_node_or_null("Trail") as CPUParticles2D
	if trail != null:
		trail.emitting = true
	# O halo ("Glow") acompanha a brasa (local_coords padrão), o rastro fica
	# pra trás (local_coords = false) — são dois nós justamente por isso.
	var glow := ember.get_node_or_null("Glow") as CPUParticles2D
	if glow != null:
		glow.emitting = true

## Um passo da convergência, 0 = na mão, 1 = no Centro.
## ver docs/notas/effects__infernal_hand_charge.md#converge-step
func _converge_step(t: float) -> void:
	_ember_left.position = _arc_position(left_offset, t)
	_ember_right.position = _arc_position(right_offset, t)

func _arc_position(start: Vector2, t: float) -> Vector2:
	var straight: Vector2 = start.lerp(Vector2.ZERO, t)
	if is_zero_approx(_swirl) or start.is_zero_approx():
		return straight
	var perpendicular: Vector2 = (Vector2.ZERO - start).normalized().orthogonal()
	return straight + perpendicular * _swirl * sin(t * PI)

## Batida 3: as brasas se encontram, somem, e o Centro estoura. O sopro sai
## deste mesmo instante, mas quem o dispara é InfernalTower (ver o cabeçalho).
func _collide() -> void:
	_hide_ember(_ember_left)
	_hide_ember(_ember_right)
	if _burst != null:
		_burst.emitting = true
	var flash_duration: float = maxf(0.01, TUNING.flash_duration)
	# A PAUSA antes do sopro (ver flash_to_breath_delay no tuning): o clarão tem que…
	# ver docs/notas/effects__infernal_hand_charge.md#hold
	var hold: float = maxf(0.0, TUNING.flash_to_breath_delay)
	if _flash != null:
		var flash_scale := _level_float(TUNING.flash_scale_by_level, 1.0)
		var tween := create_tween()
		tween.set_parallel(true)
		# Cresce depressa, segura, e só então cai: o pico cobre a pausa
		# inteira e o sopro nasce ainda dentro dele.
		tween.tween_property(_flash, "scale", _flash_base_scale * flash_scale, flash_duration * 0.35) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(_flash, "modulate:a", TUNING.flash_color.a, flash_duration * 0.25)
		tween.tween_property(_flash, "modulate:a", 0.0, flash_duration * 0.75) \
			.set_delay(flash_duration * 0.25 + hold)
	# Espera o clarão E as fagulhas terminarem — a fagulha nasce no estouro
	# mas vive o próprio lifetime depois dele, e sumir com o nó no meio disso
	# corta o rastro na tela (mesmo cuidado de infernal_dragon_breath.gd).
	var alive: float = flash_duration + hold
	if _burst != null:
		alive = maxf(alive, _burst.lifetime)
	await get_tree().create_timer(alive * 1.3 + 0.1).timeout
	queue_free()

## Some com o miolo da brasa mas DEIXA o rastro terminar sozinho: ele está em
## coordenadas de mundo e já é a fumaça que a brasa deixou pra trás — apagar
## junto arrancaria metade do caminho da tela.
func _hide_ember(ember: Node2D) -> void:
	var core := ember.get_node_or_null("Core") as Sprite2D
	if core != null:
		core.visible = false
	var trail := ember.get_node_or_null("Trail") as CPUParticles2D
	if trail != null:
		trail.emitting = false
	var glow := ember.get_node_or_null("Glow") as CPUParticles2D
	if glow != null:
		glow.emitting = false

func _level_float(table: PackedFloat32Array, fallback: float) -> float:
	var index := clampi(level, 1, 3) - 1
	if index < table.size():
		return table[index]
	return fallback

func _level_int(table: PackedInt32Array, fallback: int) -> int:
	var index := clampi(level, 1, 3) - 1
	if index < table.size():
		return table[index]
	return fallback
