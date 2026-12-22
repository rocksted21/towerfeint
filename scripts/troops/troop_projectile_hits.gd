extends RefCounted
class_name TroopProjectileHits
## troop_projectile_hits.gd — VOO e IMPACTO genéricos de projétil de tropa
## (quebra de troop_abilities.gd, 2026-09-09). O que não é de nenhum herói em
## particular: mover o projétil com vida, aposentá-lo com fade, o pouso em
## arco do Diabrete, o respingo em área, o empurrão do pulo da onda, a vítima
## do respingo central, o inimigo mais perto de um PONTO e os marcadores de
## ver docs/notas/troops__troop_projectile_hits.md#cabecalho
var game: Node2D
var ts: TroopSystem
var core: TroopAbilities
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")

func _init(match_node: Node2D, troop_system: TroopSystem, troop_abilities: TroopAbilities) -> void:
	game = match_node
	ts = troop_system
	core = troop_abilities

## Índice do inimigo mais perto de `position` (dentro de `radius`) — usado como PLANO…
## ver docs/notas/troops__troop_projectile_hits.md#nearest-enemy-index-at-position
func _nearest_enemy_index_at_position(troop: Dictionary, position: Vector2, radius: float = 20.0) -> int:
	var best_index := -1
	var best_distance := radius
	for index in game.troops.size():
		var other: Dictionary = game.troops[index]
		if ts._group_count(other) <= 0 or other.team == troop.team or not ts._shares_combat_band(troop, other):
			continue
		var distance := ts._troop_world_position(other).distance_to(position)
		if distance <= best_distance:
			best_distance = distance
			best_index = index
	return best_index

## Posição global de um marcador Area2D desenhado pelo usuário dentro do corpo visual…
## ver docs/notas/troops__troop_projectile_hits.md#troop-marker-position
func _troop_marker_position(troop: Dictionary, node_name: String) -> Vector2:
	var visual_nodes: Array = troop.get("visual_nodes", [])
	# is_instance_valid ANTES do "as Node2D" — castear uma referência já
	# liberada lança "trying to cast a freed object" (ver
	# _attach_lich_missile_to_target, mesmo bug 2026-08-22).
	if visual_nodes.is_empty() or not is_instance_valid(visual_nodes[0]):
		return ts._troop_world_position(troop)
	var body: Node2D = visual_nodes[0]
	var marker := body.get_node_or_null(node_name) as Node2D
	return marker.global_position if marker != null else ts._troop_world_position(troop)

## Igual a _troop_marker_position, mas espelha o eixo X do deslocamento local quando o…
## ver docs/notas/troops__troop_projectile_hits.md#flip-aware-marker-position
func _flip_aware_marker_position(troop: Dictionary, node_name: String) -> Vector2:
	var visual_nodes: Array = troop.get("visual_nodes", [])
	if visual_nodes.is_empty() or not is_instance_valid(visual_nodes[0]):
		return ts._troop_world_position(troop)
	var body: Node2D = visual_nodes[0]
	var marker := body.get_node_or_null(node_name) as Node2D
	if marker == null:
		return ts._troop_world_position(troop)
	var sprite := body.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	var local_offset: Vector2 = marker.position
	if sprite != null and sprite.flip_h:
		local_offset.x = -local_offset.x
	return body.global_position + local_offset * body.global_scale

## Reserva UMA vaga de "lança cravada" pro `spear` neste `target` — pedido do usuário…
## ver docs/notas/troops__troop_projectile_hits.md#bloco-5

## Empurrãozinho visual (px) no sentido da onda que a crista dá em quem ela joga pra…
## ver docs/notas/troops__troop_projectile_hits.md#wave-hop-shove
const WAVE_HOP_SHOVE := 7.0

## Slam em área (Gnoll de Pedra, ver "splash" em troop_registry.gd) — em vez de…
## ver docs/notas/troops__troop_projectile_hits.md#resolve-splash-impact
func _resolve_splash_impact(index: int, troop: Dictionary) -> void:
	var forward_sign := 1.0 if troop.team == "blue" else -1.0
	var gnoll_pos := ts._troop_world_position(troop)
	var splash_reach := ts._troop_attack_reach(troop)
	# Raio da área em volta do alvo; sem "splash_radius" é o próprio alcance (MORTEIRO).
	var splash_radius := float(ts._troop_stats(troop).get("splash_radius", splash_reach))
	var central_index := _central_splash_victim(index, troop, splash_reach)
	var locked_primary: Variant = troop.get("attack_locked_enemy", {})
	var has_locked_primary: bool = locked_primary is Dictionary and not locked_primary.is_empty()
	var impact_center: Dictionary = game.troops[central_index] if central_index >= 0 else (locked_primary if has_locked_primary else troop)
	if central_index >= 0:
		ts.combat._land_weapon_attack(troop, game.troops[central_index])
	# Direção da onda: aponta pro inimigo mais perto no alcance.
	# ver docs/notas/troops__troop_projectile_hits.md#aim
	var aim := Vector2(forward_sign, 0.0)
	var focus: Dictionary = impact_center if central_index >= 0 else ({} if has_locked_primary else ts._nearest_enemy_within(troop, splash_reach))
	if not focus.is_empty():
		var to_target: Vector2 = ts._troop_world_position(focus) - gnoll_pos
		to_target.x = absf(to_target.x) * forward_sign
		if to_target.length() > 1.0:
			var tilt := clampf(aim.angle_to(to_target), -deg_to_rad(55.0), deg_to_rad(55.0))
			aim = aim.rotated(tilt)
	# Som dedicado (ver AudioManager.play_gnoll_slam) além do "Ataque" genérico já tocado…
	# ver docs/notas/troops__troop_projectile_hits.md#bloco-9
	AudioManager.play_gnoll_slam()
	core.boulder._spawn_gamma_wave_effect(gnoll_pos, aim)
	# Onda Dupla (ver "double_wave_level" em troop_registry.gd): no nível 3 a crista sai…
	# ver docs/notas/troops__troop_projectile_hits.md#double-wave
	var double_wave := int(troop.get("visual_level", 1)) >= int(ts._troop_stats(troop).get("double_wave_level", 99))
	if double_wave:
		var fan := deg_to_rad(40.0)
		var base := Vector2(forward_sign, 0.0)
		core.boulder._spawn_gamma_wave_effect(gnoll_pos, base.rotated(fan))
		core.boulder._spawn_gamma_wave_effect(gnoll_pos, base.rotated(-fan))
	for other_index in game.troops.size():
		if other_index == index:
			continue
		var other: Dictionary = game.troops[other_index]
		if ts._group_count(other) <= 0 or other.team == troop.team:
			continue
		if not double_wave and not ts._shares_combat_band(troop, other):
			continue
		if ts._combat_distance(impact_center, other) > splash_radius:
			continue
		var splash_damage := ts._troop_damage_roll(troop, other)
		if other_index != central_index:
			splash_damage *= core.DOUBLE_WAVE_SPLASH_FALLOFF if double_wave else core.SPLASH_FALLOFF
		ts._damage_group(other, splash_damage, true, DamageNumbers.KIND_HIT, troop)
		if game.war_hero != null:
			game.war_hero.note_blow(troop, other, true)
		# Pulinho pra cima de quem foi pego pelo slam — ver "hit_hop_started" em…
		# ver docs/notas/troops__troop_projectile_hits.md#hop-delay
		var hop_delay := _wave_hop_delay(gnoll_pos, ts._troop_world_position(other))
		other["hit_hop_started"] = game.animation_clock + hop_delay
		other["hit_hop_shove"] = aim * WAVE_HOP_SHOVE
		game.troops[other_index] = other
		ts._apply_lifesteal(troop, splash_damage)

## Quanto tempo depois do golpe a PLACA daquele degrau chega na posição do alvo (ver…
## ver docs/notas/troops__troop_projectile_hits.md#wave-hop-delay
func _wave_hop_delay(gnoll_pos: Vector2, target_pos: Vector2) -> float:
	var pixel_distance := gnoll_pos.distance_to(target_pos)
	var progress := clampf(pixel_distance / core.GammaWaveEffect.WAVE_MAX_DISTANCE, 0.0, 1.0)
	var step_index := clampi(ceili(progress * core.GammaWaveEffect.STEP_COUNT) - 1, 0, core.GammaWaveEffect.STEP_COUNT - 1)
	return float(step_index) * core.GammaWaveEffect.STEP_STAGGER

## Índice do grupo inimigo mais perto (mesma banda de lane, dentro de `reach`)
## — o "alvo central" do golpe em área. Ele leva o dano cheio; quem só pega o
## respingo ao redor sofre SPLASH_FALLOFF. -1 quando não há ninguém no alcance.
func _central_splash_victim(index: int, troop: Dictionary, reach: float) -> int:
	# Para especiais com golpe em área, o grupo travado no início do golpe é o
	# centro da explosão. Só cai no mais próximo como fallback para efeitos
	# antigos que não possuem alvo reservado.
	var locked: Variant = troop.get("attack_locked_enemy", {})
	if locked is Dictionary and not locked.is_empty():
		for locked_index in game.troops.size():
			var locked_candidate: Dictionary = game.troops[locked_index]
			if locked_candidate.team == troop.team or ts._group_count(locked_candidate) <= 0:
				continue
			if is_same(locked_candidate, locked) or (locked_candidate.has("combat_debug_id") and locked.has("combat_debug_id") and locked_candidate.get("combat_debug_id") == locked.get("combat_debug_id")):
				if ts._combat_distance(troop, locked_candidate) <= reach:
					return locked_index
		# Havia um alvo reservado, mas ele morreu durante o atraso do golpe.
		# Não substitua esse centro por outro inimigo; o efeito pode terminar sem
		# vítima central, mas nunca deve criar um novo engajamento.
		return -1
	var best_index := -1
	var best_distance := INF
	for other_index in game.troops.size():
		if other_index == index:
			continue
		var other: Dictionary = game.troops[other_index]
		if ts._group_count(other) <= 0 or other.team == troop.team or not ts._shares_combat_band(troop, other):
			continue
		var distance := ts._combat_distance(troop, other)
		if distance > reach or distance >= best_distance:
			continue
		best_distance = distance
		best_index = other_index
	return best_index

## Sumico natural do projétil de TROPA (2026-08-30) — mesmo motivo e mesma regra de…
## ver docs/notas/troops__troop_projectile_hits.md#projectile-retire-fade-duration
const PROJECTILE_RETIRE_FADE_DURATION := 0.18

func _retire_projectile(projectile: Node2D) -> void:
	if not is_instance_valid(projectile):
		return
	for child in projectile.get_children():
		var particles := child as CPUParticles2D
		if particles != null:
			particles.emitting = false
	var fade := game.create_tween()
	fade.tween_property(projectile, "modulate:a", 0.0, PROJECTILE_RETIRE_FADE_DURATION)
	fade.tween_callback(projectile.queue_free)

## Um passo do voo com arco e/ou serpenteio — mesma função de…
## ver docs/notas/troops__troop_projectile_hits.md#move-projectile-lively
func _move_projectile_lively(t: float, projectile: Node2D, from_position: Vector2, to_position: Vector2, arc_height: float, wobble_amplitude: float, wobble_cycles: float) -> void:
	if not is_instance_valid(projectile):
		return
	var straight := to_position - from_position
	var perpendicular := straight.orthogonal().normalized() if not straight.is_zero_approx() else Vector2.ZERO
	var position := from_position.lerp(to_position, t)
	position -= Vector2(0.0, arc_height * sin(PI * t))
	position += perpendicular * wobble_amplitude * sin(t * TAU * wobble_cycles)
	projectile.position = position

## Altura do arco da bola de fogo do Diabrete nível 3 (ver launch() acima) — mesma…
## ver docs/notas/troops__troop_projectile_hits.md#imp-arc-height
const IMP_ARC_HEIGHT := 30.0

## Chegada da bola de fogo (ver "landed" acima) — a cena já se autodestrói sozinha ao…
## ver docs/notas/troops__troop_projectile_hits.md#on-imp-arc-landed
func _on_imp_arc_landed(projectile: Node2D) -> void:
	if not is_instance_valid(projectile):
		return
	AudioManager.play_imp_rojao_impact()
	var landing_position := projectile.global_position
	var pierce := game.IMP_PIERCE_BURST_SCENE.instantiate() as Node2D
	if pierce != null:
		pierce.position = landing_position
		PROJECTILE_VISUAL_DEPTH.set_below_actors(pierce)
		game.add_child(pierce)
	var blast := game.IMP_DEATH_BLAST_SCENE.instantiate() as Node2D
	if blast == null:
		return
	blast.position = landing_position
	PROJECTILE_VISUAL_DEPTH.set_below_actors(blast)
	game.add_child(blast)
