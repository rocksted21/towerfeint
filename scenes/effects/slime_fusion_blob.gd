extends Node2D
## slime_fusion_blob.gd — a gosma da slime que morreu voando até a aliada
## (FUSÃO, ver scripts/troops/slime_fusion.gd). Só visual: a vida já entrou
## no funil de dano; aqui, na CHEGADA, a aliada cresce, incha e mostra a cura.
## ver docs/notas/troops__slime_fusion.md#visual

const TUNING: SlimeFusionTuning = preload("res://tuning/slime_fusion_tuning.tres")
## Mesma chave do SCALE_KEY de slime_fusion.gd — escrita à mão pra não fechar
## ciclo de preload (slime_fusion.gd já pré-carrega esta cena).
const SCALE_KEY := "fusion_scale"

var _game
var _ts
var _target: Dictionary
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _healed := 0
var _t := 0.0
var _done := false


## Chamado ANTES do add_child (a posição inicial entra antes do _ready).
func launch(game, ts, target: Dictionary, from: Vector2, healed: int) -> void:
	_game = game
	_ts = ts
	_target = target
	_from = from
	_to = ts._troop_world_position(target)
	_healed = healed
	position = from
	scale = Vector2.ZERO


func _process(delta: float) -> void:
	# No CLIENTE online a cena nasce pelo replay (net_vfx_replay, "utrv"), sem
	# launch(): quem move é o tween do replay e o retrato traz vida/tamanho.
	if _done or _ts == null:
		return
	_t = minf(_t + delta / maxf(TUNING.blob_seconds, 0.05), 1.0)
	# Persegue a aliada enquanto ela está viva; morta, cai no último ponto.
	if _ts._group_count(_target) > 0:
		_to = _ts._troop_world_position(_target)
	var eased := ease(_t, -1.8)
	var hop := 4.0 * _t * (1.0 - _t) * TUNING.blob_arc_height
	position = _from.lerp(_to, eased) - Vector2(0.0, hop)
	# Brota do corpo morto (0 → 1) e estica na metade do voo.
	var grow := minf(_t / 0.2, 1.0)
	var stretch := 1.0 + 0.35 * sin(_t * PI)
	scale = Vector2(stretch, 1.0 / stretch) * grow
	if _t >= 1.0:
		_arrive()


func _arrive() -> void:
	_done = true
	if _ts._group_count(_target) > 0:
		_target[SCALE_KEY] = minf(float(_target.get(SCALE_KEY, 1.0)) + TUNING.scale_per_fusion, TUNING.max_scale)
		_target["devour_bulge_until"] = maxf(float(_target.get("devour_bulge_until", 0.0)), _game.animation_clock + TUNING.gulp_seconds)
		if _healed > 0 and _game.damage_numbers != null:
			_game.damage_numbers.push_troop(_target, _healed, DamageNumbers.KIND_CURA)
		_ts.combat._spawn_lifesteal_heal_effect(_to, _game.LIFESTEAL_HEAL_EFFECT_SCENE)
	# Rastro para de nascer e dissipa; o nó some junto (sem corte seco).
	for child in get_children():
		var particles := child as CPUParticles2D
		if particles != null:
			particles.emitting = false
	var fade := create_tween()
	fade.tween_property($Bola, "scale", Vector2(1.6, 0.4), 0.12)
	fade.parallel().tween_property($Bola, "modulate:a", 0.0, 0.12)
	fade.tween_interval(0.4)
	fade.tween_callback(queue_free)
