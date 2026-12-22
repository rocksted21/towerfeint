extends RefCounted
class_name EmberParticles
## ember_particles.gd — fábrica de CPUParticles2D de brasa.
## ver docs/notas/effects__ember_particles.md#cabecalho

const EMBER_TEXTURE := preload("res://FX/kenney_particle_pack/circle_05.png")


## Gradiente padrão da brasa: nasce clara, esquenta, morre transparente.
## `core` é o começo (o miolo branco-quente), `hot` o meio (o laranja).
static func fade_gradient(core: Color, hot: Color) -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gradient.colors = PackedColorArray([
		Color(core.r, core.g, core.b, 1.0),
		Color(hot.r, hot.g, hot.b, 0.75),
		Color(hot.r, hot.g, hot.b, 0.0),
	])
	return gradient


## Curva de escala: a brasa também MINGUA enquanto apaga. Sem isso o grão
## some do tamanho que nasceu, e a dissipação lê pior do que deveria.
static func shrink_curve() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	return curve


## O emissor pronto. `local_coords` fica FALSO: a brasa que já saiu tem que
## ficar pra trás no mundo, não ser rebocada pelo nó que a soltou.
static func make(amount: int, lifetime: float, speed_min: float, speed_max: float, core: Color, hot: Color) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.texture = EMBER_TEXTURE
	particles.emitting = false
	particles.amount = maxi(amount, 1)
	particles.lifetime = maxf(lifetime, 0.05)
	particles.local_coords = false
	particles.direction = Vector2.UP
	particles.spread = 45.0
	particles.gravity = Vector2(0.0, -50.0)
	particles.initial_velocity_min = speed_min
	particles.initial_velocity_max = speed_max
	particles.scale_amount_min = 0.03
	particles.scale_amount_max = 0.07
	particles.scale_amount_curve = shrink_curve()
	particles.color_ramp = fade_gradient(core, hot)
	return particles


## Sopro de uma vez só, largado no mundo em `at` (global). Se autolibera
## depois do último grão morrer — não pode depender de quem o criou continuar
## vivo, senão a brasa some no ar junto com o dono.
static func burst(parent: Node, at: Vector2, amount: int, lifetime: float, speed_min: float, speed_max: float, core: Color, hot: Color, z: int = 0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var particles := make(amount, lifetime, speed_min, speed_max, core, hot)
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.z_as_relative = false
	particles.z_index = z
	parent.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	var reaper := particles.create_tween()
	reaper.tween_interval(lifetime + 0.25)
	reaper.tween_callback(particles.queue_free)
