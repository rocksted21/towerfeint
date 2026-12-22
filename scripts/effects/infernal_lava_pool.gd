extends Node2D
## infernal_lava_pool.gd — a POÇA DE LAVA que a borbulha da Fornalha de Ossos
## deixa onde pousa (infernal, melee_especial, 2026-09-05, pedido do usuário:
## "talvez o projétil onde estacionar deixe essa lava... e ficaria legal o
## efeito no chão do jogo e os inimigos passando em cima e pegando fogo").
## ver docs/notas/effects__infernal_lava_pool.md#cabecalho

const TUNING: InfernalCauldronPoolTuning = preload("res://tuning/infernal_cauldron_pool_tuning.tres")

## Segundos que a poça fica no chão. Sobrescrito por quem a cria (o valor de
## verdade é pool_duration no .tres).
var duration: float = 8.0
## Semente do desencontro de fase. Quem cria manda a mesma pros dois lados da
## rede, pra host e cliente verem a mesma poça.
var variant_seed: int = 0

var _elapsed: float = 0.0


func _ready() -> void:
	z_index = TUNING.pool_z_index
	modulate.a = 0.0
	_stagger_bubbles()


## Cada bolha começa num quadro diferente, e cada POÇA começa diferente da vizinha.
## ver docs/notas/effects__infernal_lava_pool.md#stagger-bubbles
func _stagger_bubbles() -> void:
	var bubbles := get_node_or_null("Bolhas")
	if bubbles == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = variant_seed
	for child in bubbles.get_children():
		var sprite := child as AnimatedSprite2D
		if sprite == null or sprite.sprite_frames == null:
			continue
		var count := sprite.sprite_frames.get_frame_count(sprite.animation)
		if count > 1:
			sprite.frame = rng.randi_range(0, count - 1)


## Entra, fica, sai e se apaga sozinha — mesmo contrato de toda cena de VFX do projeto…
## ver docs/notas/effects__infernal_lava_pool.md#process
func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= duration:
		queue_free()
		return
	var fade_in: float = maxf(0.001, TUNING.fade_in)
	var fade_out: float = maxf(0.001, TUNING.fade_out)
	var alpha := 1.0
	if _elapsed < fade_in:
		alpha = _elapsed / fade_in
	var left := duration - _elapsed
	if left < fade_out:
		alpha = minf(alpha, left / fade_out)
	modulate.a = clampf(alpha, 0.0, 1.0)
