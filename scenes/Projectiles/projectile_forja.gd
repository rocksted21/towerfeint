extends Node2D
## projectile_forja.gd — fagulha em brasa da Torre Neutra Forja (a martelada
## do ferreiro). TowerSystem._forge_launch_cinder dispara isto no 5º frame de
## `martelando` e faz o ARCO da viagem no próprio tween; aqui só o giro da
## bola de fogo, o pulso do halo e a poeira de brasa que dissipa no impacto.

@onready var _glow: Sprite2D = $Glow
@onready var _head: Sprite2D = $Head
@onready var _core: CPUParticles2D = $Core
@onready var _trail: CPUParticles2D = $Trail

var _t := 0.0
## Escala que a CENA definiu pro halo — o pulso multiplica em cima dela, nunca
## escreve um valor absoluto (senão ignora o tamanho ajustado no .tscn).
@onready var _glow_base: Vector2 = _glow.scale if _glow != null else Vector2.ONE

func _process(delta: float) -> void:
	_t += delta
	if _head != null:
		_head.rotation += delta * 16.0
	if _glow != null:
		_glow.scale = _glow_base * (1.0 + sin(_t * 22.0) * 0.2)

## Gancho no fim da viagem (o launcher chama isto em vez de queue_free direto).
func play_impact() -> void:
	if _head != null:
		_head.visible = false
	if _glow != null:
		_glow.visible = false
	if _core != null:
		_core.emitting = false
	var settle := 0.0
	if _trail != null:
		_trail.emitting = true
		settle = float(_trail.lifetime)
	if _core != null:
		settle = maxf(settle, float(_core.lifetime))
	await get_tree().create_timer(maxf(settle, 0.3)).timeout
	queue_free()
