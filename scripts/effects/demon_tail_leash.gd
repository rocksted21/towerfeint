extends Node2D
## demon_tail_leash.gd — os CHICOTES DE BRASA da Torre Infernal MeleeBase.
##
## O QUE É: cordas de brasa PRESAS na torre, no ponto de tiro ("Tiro1"), com
## uma fagulha na ponta. Sem inimigo, as pontas giram devagar em volta da
## base. Quando a torre atira, UM chicote se encolhe (bote), estica até o
## inimigo, crava e volta pro giro.
##
## QUANTOS (2026-09-16): 1 no nível 1, 2 no nível 2, 3 no nível 3
## (tuning.whips_by_level). Em repouso ficam espalhados por igual no círculo
## (360°/N), então nunca andam um em cima do outro. Cada strike() usa o
## chicote que está há mais tempo parado — quem cadencia a rajada é
## scripts/towers/infernal_altar_whips.gd.
##
## POR QUE PERMANENTE (usuário, 2026-09-05): a primeira versão era PROJÉTIL
## que nascia e morria a cada tiro — "estranho isso sumindo e aparecendo".
## Agora é filho da torre e o tiro só manda um strike().
##
## COMO A TORRE DISPARA ISTO: tower_projectile_flight._fire_tower_projectile
## procura um filho "AtaqueProprio" com `strike` antes de instanciar
## projétil; o dano sai no instante que strike() devolve.

## A corrente e as pontas acompanham o plano Y-sort do corpo da torre. O
## impacto é promovido separadamente para z=2 relativo à torre.
const LEASH_Z_INDEX := 0
const IMPACT_Z_INDEX := 2

@export var tuning: DemonTailLeashTuning
## Sprite animado do corpo da torre. Acionado visualmente junto de strike().
@export var visual_sprite_path: NodePath
## 0 = automático: lê o nível do nó "NivelN" acima e usa tuning.whips_by_level.
@export var whip_count_override: int = 0


## Um chicote. Estado todo interpolado por `lash`: 0 = órbita, 1 = cravado
## no alvo, negativo = recuado (o bote).
class Whip:
	var slot_angle := 0.0
	var phase_offset := 0.0
	var lash := 0.0
	var lash_angle := 0.0
	var lash_distance := 0.0
	var tip := Vector2.ZERO
	var tween: Tween
	var trail: CPUParticles2D
	var last_strike := -INF


## Ângulo do giro em repouso — NUNCA para, nem durante o bote.
var _idle_angle := 0.0
var _phase := 0.0
var _level := 1
var _whips: Array[Whip] = []


func _ready() -> void:
	if tuning == null:
		tuning = DemonTailLeashTuning.new()
	var body_sprite := get_node_or_null(visual_sprite_path) as AnimatedSprite2D
	if body_sprite != null:
		var finished := Callable(self, "_on_body_attack_animation_finished").bind(body_sprite)
		if not body_sprite.animation_finished.is_connected(finished):
			body_sprite.animation_finished.connect(finished)
	# Fase inicial embaralhada: duas torres lado a lado não giram em sincronia.
	_idle_angle = randf() * TAU
	_phase = randf() * 10.0
	_level = _level_from_tree()
	var count := whip_count()
	for i in count:
		var whip := Whip.new()
		whip.slot_angle = TAU * float(i) / float(count)
		whip.phase_offset = float(i) * 1.3
		whip.trail = EmberParticles.make(tuning.trail_amount, 0.4, 10.0, 26.0, tuning.color_core, tuning.color_hot)
		whip.trail.emitting = true
		add_child(whip.trail)
		_whips.append(whip)
	z_as_relative = false
	z_index = LEASH_Z_INDEX


## Quantos chicotes esta torre tem — infernal_altar_whips.gd lê daqui pra
## saber quantos golpes cadenciar por rajada.
func whip_count() -> int:
	if whip_count_override > 0:
		return whip_count_override
	if tuning == null:
		return 1
	return tuning.whips_for_level(_level_from_tree())


## O nível mora no nome do nó de nível (torre1/Nivel2/Tiro1/AtaqueProprio).
func _level_from_tree() -> int:
	var node: Node = get_parent()
	while node != null:
		var node_name := str(node.name)
		if node_name.begins_with("Nivel") and node_name.substr(5).is_valid_int():
			return clampi(int(node_name.substr(5)), 1, 3)
		node = node.get_parent()
	return 1


func _process(delta: float) -> void:
	_phase += delta
	_idle_angle = fposmod(_idle_angle + tuning.idle_speed * delta, TAU)
	for whip in _whips:
		whip.tip = _tip_position(whip)
		if is_instance_valid(whip.trail):
			whip.trail.position = whip.tip
	queue_redraw()


# ── O BOTE ────────────────────────────────────────────────────────────────

## Chamado pelo disparo da torre. Devolve QUANTO TEMPO até a ponta encostar.
func strike(target_global: Vector2, level: int) -> float:
	_level = clampi(level, 1, 3)
	var offset := target_global - global_position
	if offset.is_zero_approx() or _whips.is_empty():
		return 0.0
	_play_body_attack_animation(target_global)
	var whip := _pick_whip()
	whip.last_strike = _phase
	whip.lash_angle = offset.angle()
	whip.lash_distance = minf(offset.length(), tuning.max_reach * _reach_scale())
	var hold: float = tuning.for_level(tuning.level_hold, _level, 0.05)
	if whip.tween != null and whip.tween.is_valid():
		whip.tween.kill()
	var set_lash := func(value: float) -> void: whip.lash = value
	whip.tween = create_tween()
	# Recuo (antecipação) -> bote -> cravada -> volta pro giro.
	whip.tween.tween_method(set_lash, whip.lash, -tuning.windup, tuning.windup_time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	whip.tween.tween_method(set_lash, -tuning.windup, 1.0, tuning.lash_time) \
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	whip.tween.tween_callback(_on_tip_contact.bind(whip))
	if hold > 0.0:
		whip.tween.tween_interval(hold)
	whip.tween.tween_method(set_lash, 1.0, 0.0, tuning.recover_time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tuning.windup_time + tuning.lash_time


## O chicote parado há mais tempo, preferindo quem não está no meio de um bote.
func _pick_whip() -> Whip:
	var best: Whip = null
	for whip in _whips:
		var busy := whip.tween != null and whip.tween.is_valid() and whip.tween.is_running()
		if busy:
			continue
		if best == null or whip.last_strike < best.last_strike:
			best = whip
	if best != null:
		return best
	best = _whips[0]
	for whip in _whips:
		if whip.last_strike < best.last_strike:
			best = whip
	return best


## Só troca a arte do corpo durante o bote; não participa do cálculo do ataque.
func _play_body_attack_animation(target_global: Vector2) -> void:
	var body_sprite := get_node_or_null(visual_sprite_path) as AnimatedSprite2D
	if body_sprite == null or body_sprite.sprite_frames == null:
		return
	if not body_sprite.sprite_frames.has_animation("attack"):
		return
	body_sprite.flip_h = target_global.x < body_sprite.global_position.x
	body_sprite.play("attack")
	body_sprite.frame = 0


func _on_body_attack_animation_finished(body_sprite: AnimatedSprite2D) -> void:
	if body_sprite == null or not is_instance_valid(body_sprite):
		return
	if body_sprite.animation == &"attack" and body_sprite.sprite_frames != null and body_sprite.sprite_frames.has_animation("idle"):
		body_sprite.play("idle")


## Duração total do bote — o cliente do online usa pra não cortar o efeito.
func strike_duration() -> float:
	var hold: float = tuning.for_level(tuning.level_hold, _level, 0.05)
	return tuning.windup_time + tuning.lash_time + hold + tuning.recover_time


## O estouro fica pendurado na CENA, não na ponta: se a torre for vendida no
## meio do golpe, a brasa ainda termina de apagar.
func _on_tip_contact(whip: Whip) -> void:
	var host: Node = self
	var tree := get_tree()
	if tree != null and tree.current_scene != null:
		host = tree.current_scene
	# Dentro de uma vitrine (janela SKINS, SubViewport próprio) a cena atual é
	# o menu, em outro mundo: o dono da vitrine se marca com meta "fx_host".
	var up: Node = get_parent()
	while up != null:
		if up.has_meta("fx_host"):
			host = up
			break
		up = up.get_parent()
	EmberParticles.burst(host, to_global(whip.tip), tuning.burst_amount, 0.5, 26.0, 78.0,
		tuning.color_core, tuning.color_hot, IMPACT_Z_INDEX)


func _size_scale() -> float:
	return tuning.for_level(tuning.level_scale, _level, 1.0)


func _reach_scale() -> float:
	return tuning.for_level(tuning.level_reach, _level, 1.0)


## A ponta é polar em volta da base: cada chicote tem sua fatia do círculo
## (slot_angle) e o bote só puxa aquele par (ângulo, raio) pro alvo.
func _tip_position(whip: Whip) -> Vector2:
	var breath := sin((_phase + whip.phase_offset) * 1.7) * tuning.idle_breath
	var idle_radius: float = maxf((tuning.idle_radius + breath) * _size_scale(), 2.0)
	var rest_angle := _idle_angle + whip.slot_angle
	var angle: float = rest_angle + angle_difference(rest_angle, whip.lash_angle) * whip.lash
	var radius: float = lerpf(idle_radius, whip.lash_distance, whip.lash)
	return Vector2.from_angle(angle) * radius


# ── DESENHO ───────────────────────────────────────────────────────────────

func _draw() -> void:
	for whip in _whips:
		_draw_whip(whip)


func _draw_whip(whip: Whip) -> void:
	var span := whip.tip
	if span.length() < 1.5:
		_draw_tip(whip)
		return
	var phase := _phase + whip.phase_offset
	var perpendicular := span.orthogonal().normalized()
	var links: int = maxi(tuning.rope_links, 4)
	# A onda estoura no auge do bote (o estalo) e fica discreta no giro.
	var gain: float = 1.0 + (tuning.lash_wave_boost - 1.0) * absf(whip.lash)
	var amplitude: float = tuning.wave_amplitude * gain * _size_scale()
	var points := PackedVector2Array()
	for i in range(links + 1):
		var t := float(i) / float(links)
		# Envelope: presa na base e na ponta, solta no meio.
		var envelope := sin(PI * t)
		var wave := sin(t * TAU * tuning.wave_count - phase * tuning.wave_speed) * amplitude * envelope
		points.append(span * t + perpendicular * wave + Vector2.DOWN * (tuning.sag * envelope))
	draw_polyline(points, tuning.color_glow, tuning.rope_glow_width * _size_scale())
	draw_polyline(points, tuning.color_hot, tuning.rope_width * _size_scale())
	# Duas brasinhas correndo da base pra ponta.
	for k in 2:
		var slide: float = fposmod(phase * 0.9 + float(k) * 0.5, 1.0)
		draw_circle(points[clampi(int(slide * float(links)), 0, links)], 1.3, tuning.color_core)
	_draw_tip(whip)


func _draw_tip(whip: Whip) -> void:
	var pulse := 1.0 + sin((_phase + whip.phase_offset) * 16.0) * tuning.tip_pulse
	var size := _size_scale() * pulse
	draw_circle(whip.tip, tuning.tip_glow * size, tuning.color_glow)
	draw_circle(whip.tip, tuning.tip_radius * 1.9 * size, tuning.color_hot)
	draw_circle(whip.tip, tuning.tip_radius * size, tuning.color_core)
