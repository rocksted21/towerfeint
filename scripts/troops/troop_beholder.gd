extends RefCounted
class_name TroopBeholder
## troop_beholder.gd — os tiros do BEHOLDER (quebra de troop_abilities.gd,
## 2026-09-09). De onde sai o disparo, o kamehameha, a rajada de olhos e o
## piscar de cada um, o despacho por tipo de projétil e a reserva de vaga de
## lança no alvo (pra duas lanças não empilharem no mesmo corpo).
## ver docs/notas/troops__troop_beholder.md#cabecalho
var game: Node2D
var ts: TroopSystem
var core: TroopAbilities

func _init(match_node: Node2D, troop_system: TroopSystem, troop_abilities: TroopAbilities) -> void:
	game = match_node
	ts = troop_system
	core = troop_abilities

func _claim_spear_slot(target: Dictionary, spear: Node2D) -> void:
	var kept: Array = []
	var same_target: Array = []
	for entry in core._target_spears:
		# BUG 2026-09-04 (o jogo fechava na 2ª lança, "Trying to assign invalid previously…
		# ver docs/notas/troops__troop_beholder.md#entry-spear
		var entry_spear = entry.get("spear")
		if not is_instance_valid(entry_spear):
			continue
		var entry_target: Dictionary = entry.get("target", {})
		if is_same(entry_target, target):
			same_target.append(entry)
			continue
		kept.append(entry)
	# same_target vem na ordem de chegada (append), então o começo do array
	# é sempre o mais ANTIGO — corta por ali até abrir vaga pra nova lança.
	while same_target.size() >= core.MAX_SPEARS_PER_TARGET:
		var oldest: Dictionary = same_target.pop_front()
		var oldest_spear = oldest.get("spear")
		if is_instance_valid(oldest_spear) and oldest_spear.has_method("retire_now"):
			oldest_spear.retire_now()
	kept.append_array(same_target)
	kept.append({"target": target, "spear": spear})
	core._target_spears = kept

## Origem da explosão ocular do Beholder Infernal — reescrita do zero, ISOLADA de…
## ver docs/notas/troops__troop_beholder.md#beholder-shot-origin
func _beholder_shot_origin(source: Dictionary) -> Vector2:
	var visual_nodes: Array = source.get("visual_nodes", [])
	if visual_nodes.is_empty() or not is_instance_valid(visual_nodes[0]):
		print("[beholder eye] sem visual_nodes — atirando do centro da célula")
		return ts._troop_world_position(source)
	var body: Node2D = visual_nodes[0]
	var marker := body.get_node_or_null("Tiro1") as Node2D
	if marker == null:
		print("[beholder eye] Tiro1 não encontrado em %s — atirando do centro da célula" % body.get_path())
		return ts._troop_world_position(source)
	var sprite := body.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	var flipped := sprite != null and sprite.flip_h
	var local_offset: Vector2 = marker.position
	if flipped:
		local_offset.x = -local_offset.x
	var origin := body.global_position + local_offset * body.global_scale
	print("[beholder eye] body=%s tiro1_local=%s flip_h=%s origin=%s" % [body.global_position, marker.position, flipped, origin])
	return origin

## Origem do kamehameha do Beholder Infernal (TROPA) — Area2D "Tiro_posicao_ up_down"…
## ver docs/notas/troops__troop_beholder.md#beholder-kamehameha-origin
func _beholder_kamehameha_origin(source: Dictionary) -> Vector2:
	var visual_nodes: Array = source.get("visual_nodes", [])
	if visual_nodes.is_empty() or not is_instance_valid(visual_nodes[0]):
		return ts._troop_world_position(source)
	var body: Node2D = visual_nodes[0]
	var marker := body.get_node_or_null("Tiro_posicao_up_down") as Node2D
	if marker == null:
		return ts._troop_world_position(source)
	var sprite := body.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	var flipped := sprite != null and sprite.flip_h
	var local_offset: Vector2 = marker.position
	if flipped:
		local_offset.x = -local_offset.x
	return body.global_position + local_offset * body.global_scale

## Kamehameha do Beholder Infernal (TROPA) — refeito do ZERO 2026-08-25 (pedido do…
## ver docs/notas/troops__troop_beholder.md#beholder-troop-kamehameha-script
const BEHOLDER_TROOP_KAMEHAMEHA_SCRIPT := preload("res://scenes/Projectiles/beholder_troop_kamehameha.gd")
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")
const TOWER_PROJECTILE_FLIGHT := preload("res://scripts/towers/tower_projectile_flight.gd")

## `on_hit` (2026-08-26): o golpe do feixe, pendurado no `landed` do próprio
## feixe — ele leva GROW_DURATION pra esticar até o alvo, e o dano saía antes
## disso, no frame em que o beam nascia com comprimento zero.
func _fire_beholder_kamehameha(source: Dictionary, target: Dictionary, on_hit: Callable = Callable()) -> void:
	var source_position := _beholder_kamehameha_origin(source)
	var target_position := ts._troop_world_position(target)
	var kame_team := str(source.get("team", "blue"))
	var beam := Node2D.new()
	beam.set_script(BEHOLDER_TROOP_KAMEHAMEHA_SCRIPT)
	game.add_child(beam)
	beam.position = source_position
	PROJECTILE_VISUAL_DEPTH.set_below_actors(beam)
	var travel_vector := target_position - source_position
	if not travel_vector.is_zero_approx():
		beam.rotation = travel_vector.angle()
	if on_hit.is_valid():
		beam.connect("landed", on_hit, CONNECT_ONE_SHOT)
	beam.call("fire", travel_vector.length())
	if game.net_match != null:
		game.net_match.record_beholder_skill("beam", source_position, target_position)

## "Explosão Ocular" do Beholder Infernal (TROPA) — segunda skill, alternando com o…
## ver docs/notas/troops__troop_beholder.md#beholder-eye-shot-script
const BEHOLDER_EYE_SHOT_SCRIPT := preload("res://scenes/Projectiles/beholder_eye_shot.gd")
const BEHOLDER_EYE_BURST_SCRIPT := preload("res://scenes/Projectiles/beholder_eye_burst.gd")
const BEHOLDER_EYE_TRAVEL_TIME := 2.0
const BEHOLDER_EYE_BLINK_COUNT := 4
const BEHOLDER_EYE_SPLASH_RADIUS := 48.0
## Cada piscada machuca todo mundo perto — reduzido em relação ao dano
## cheio pra não virar 4x o dano de um golpe só em quem fica parado no
## caminho inteiro.
const BEHOLDER_EYE_BLINK_DAMAGE_MULT := 0.5

func _fire_beholder_eye_burst(source: Dictionary, target_index: int) -> void:
	if target_index < 0 or target_index >= game.troops.size():
		return
	var target: Dictionary = game.troops[target_index]
	var source_position := _beholder_shot_origin(source)
	var target_position := ts._troop_world_position(target)
	var shot := Node2D.new()
	shot.set_script(BEHOLDER_EYE_SHOT_SCRIPT)
	game.add_child(shot)
	# Luz de trajeto da Explosão Ocular do Beholder Infernal (elite).
	shot.position = source_position
	PROJECTILE_VISUAL_DEPTH.set_below_actors(shot)
	if game.net_match != null:
		game.net_match.record_beholder_skill("eye", source_position, target_position, BEHOLDER_EYE_TRAVEL_TIME, BEHOLDER_EYE_BLINK_COUNT)
	var move_tween := game.create_tween()
	move_tween.tween_property(shot, "position", target_position, BEHOLDER_EYE_TRAVEL_TIME)
	move_tween.tween_callback(shot.queue_free)
	# Piscadas espaçadas em N+1 fatias do voo (1/(N+1), 2/(N+1)...N/(N+1)) —
	# a última cai ANTES do fim (nunca em cima do queue_free acima), então a
	# bola sempre está viva quando pisca.
	var blink_tween := game.create_tween()
	var blink_interval := BEHOLDER_EYE_TRAVEL_TIME / float(BEHOLDER_EYE_BLINK_COUNT + 1)
	for blink_index in BEHOLDER_EYE_BLINK_COUNT:
		blink_tween.tween_interval(blink_interval)
		blink_tween.tween_callback(_blink_beholder_eye.bind(shot, source))

## Uma piscada da bola de energia em voo (ver acima) — revê a fonte do zero (o…
## ver docs/notas/troops__troop_beholder.md#blink-beholder-eye
func _blink_beholder_eye(shot: Node2D, source: Dictionary) -> void:
	if not is_instance_valid(shot):
		return
	if shot.has_method("blink"):
		shot.call("blink")
	var blink_position: Vector2 = shot.position
	# Flash de impacto a cada piscada da bola (elite).
	var burst := Node2D.new()
	burst.set_script(BEHOLDER_EYE_BURST_SCRIPT)
	game.add_child(burst)
	burst.position = blink_position
	PROJECTILE_VISUAL_DEPTH.set_below_actors(burst)
	if ts._group_count(source) <= 0:
		return
	for other_index in game.troops.size():
		var other: Dictionary = game.troops[other_index]
		if ts._group_count(other) <= 0 or other.team == source.team or not ts._shares_combat_band(source, other):
			continue
		if blink_position.distance_to(ts._troop_world_position(other)) > BEHOLDER_EYE_SPLASH_RADIUS:
			continue
		var blink_damage := maxf(1.0, ts._troop_damage_roll(source, other) * BEHOLDER_EYE_BLINK_DAMAGE_MULT)
		ts._damage_group(other, blink_damage, true, DamageNumbers.KIND_HIT, source)
		# Fogo (ver "fireball_*" em troop_registry.gd) — a Explosão Ocular é a OUTRA skill do…
		# ver docs/notas/troops__troop_beholder.md#stats
		var stats := ts._troop_stats(source)
		ts._apply_burn(other, float(stats.get("fireball_burn_duration", 0.0)), int(stats.get("fireball_burn_damage", 0)), true)
		game.troops[other_index] = other
		ts._apply_lifesteal(source, blink_damage)

## Devolve a cena de projétil desta tropa: primeiro pergunta ao autoload…
## ver docs/notas/troops__troop_beholder.md#troop-projectile-scene

func _troop_projectile_scene(troop_type: String) -> PackedScene:
	if game.troop_projectile_scenes.has(troop_type):
		return game.troop_projectile_scenes[troop_type]
	var scene: PackedScene = TroopProjectiles.get_projectile_scene(troop_type)
	if scene == null:
		var behavior := core._troop_behavior(troop_type)
		scene = behavior.get_projectile_scene() if behavior != null else null
	if scene == null:
		if game.beholder_projectile_scene == null:
			var beholder_config: Node = game.beholder_config_scene().instantiate()
			game.beholder_projectile_scene = beholder_config.get("projectile_scene") as PackedScene
			beholder_config.free()
		scene = game.beholder_projectile_scene
	game.troop_projectile_scenes[troop_type] = scene
	return scene

## `on_hit` (2026-08-26, pedido do usuário: "o dano só pode ser aplicado quando o…
## ver docs/notas/troops__troop_beholder.md#fire-beholder-projectiles
func _fire_beholder_projectiles(source: Dictionary, target: Dictionary, scene_override: PackedScene = null, on_hit: Callable = Callable()) -> void:
	# Cada membro do grupo lança seu próprio projétil.
	# ver docs/notas/troops__troop_beholder.md#projectile-scene
	var projectile_scene: PackedScene = scene_override if scene_override != null else _troop_projectile_scene(str(source.get("type", "")))
	if projectile_scene == null:
		if on_hit.is_valid():
			on_hit.call()
		return
	# Usa o marcador de saída da própria tropa quando a cena define um (ver…
	# ver docs/notas/troops__troop_beholder.md#source-position
	var source_position := core.projectiles._flip_aware_marker_position(source, "Tiro1")
	var target_position := ts._troop_world_position(target)
	var behavior := core._troop_behavior(str(source.get("type", "")))
	var extra_shot_chance := behavior.get_extra_shot_chance() if behavior != null else 0.0
	# Nível do pelotão que atirou — só chega até aqui pra que o PROJÉTIL possa
	# mostrar o nível na tela (ver "level" em projectile_imp_rojao.gd, pedido
	# do usuário 2026-08-25). Projétil que não expõe `level` ignora o valor.
	var source_level := int(source.get("visual_level", 1))
	# Time do atirador -> cor do flash de impacto (P1/P2, ver impact_flash_pool.gd).
	var source_team := str(source.get("team", "neutral"))
	# Grupo sem nenhum membro vivo não dispara nada — o golpe ainda assim não
	# pode evaporar (quem chamou já contou com ele).
	var member_count := ts._group_count(source)
	if member_count <= 0:
		if on_hit.is_valid():
			on_hit.call()
		return
	for member_index in member_count:
		var launch_delay: float = float(member_index) * game.RANGED_GROUP_PROJECTILE_STAGGER
		# Só o primeiro projétil carrega o golpe (ver `on_hit` acima): os
		# outros são a cascata visual do resto do pelotão.
		var shot_hit: Callable = on_hit if member_index == 0 else Callable()
		_queue_beholder_shot(projectile_scene, source_position, target_position, launch_delay, source_level, target, shot_hit, source_team)
		# Arremesso duplo (Goblin Lanceiro, ver orc_hunter_behavior.gd): a
		# segunda lança nasce com um pequeno deslocamento vertical pra não
		# ficar perfeitamente sobreposta à primeira e sumir visualmente.
		if extra_shot_chance > 0.0 and randf() < extra_shot_chance:
			_queue_beholder_shot(projectile_scene, source_position + game.DOUBLE_THROW_OFFSET, target_position + game.DOUBLE_THROW_OFFSET, launch_delay + game.DOUBLE_THROW_STAGGER, source_level, target, Callable(), source_team)

func _queue_beholder_shot(projectile_scene: PackedScene, source_position: Vector2, target_position: Vector2, launch_delay: float, level: int = 1, target_troop: Dictionary = {}, on_hit: Callable = Callable(), shooter_team: String = "neutral") -> void:
	if is_zero_approx(launch_delay):
		_launch_beholder_projectile(projectile_scene, source_position, target_position, level, target_troop, on_hit, shooter_team)
		return
	var launch_tween := game.create_tween()
	launch_tween.tween_interval(launch_delay)
	launch_tween.tween_callback(_launch_beholder_projectile.bind(projectile_scene, source_position, target_position, level, target_troop, on_hit, shooter_team))

## z do projétil DURANTE o voo: a camada dos corpos é z 2, quem fica em 1 voa ATRÁS…
## ver docs/notas/troops__troop_beholder.md#projectile-flight-z-index
func _projectile_flight_z_index(projectile: Node2D) -> int:
	if "flight_z_index" in projectile:
		return int(projectile.get("flight_z_index"))
	return 0 if projectile.get_script() == core.SLIME_PROJECTILE_SCRIPT else 1

## `travel_time`: OPCIONAL (2026-09-05, nasceu pro Quique do Slime à Distância — ver…
## ver docs/notas/troops__troop_beholder.md#launch-beholder-projectile
func _launch_beholder_projectile(projectile_scene: PackedScene, source_position: Vector2, target_position: Vector2, level: int = 1, target_troop: Dictionary = {}, on_hit: Callable = Callable(), shooter_team: String = "neutral", travel_time: float = -1.0) -> void:
	var projectile := projectile_scene.instantiate() as Node2D
	if projectile == null:
		if on_hit.is_valid():
			on_hit.call()
		return
	game.add_child(projectile)
	var flight_time := travel_time if travel_time > 0.0 else float(game.RANGED_PROJECTILE_TRAVEL_TIME)
	# aqui, antes de qualquer ramo de voo (serpenteante/arco/reto), pega todos.
	projectile.position = source_position
	# z_index 0 pros projéteis de TROPA do Slime (Alcance/Chefe, 2026-08-30, pedido do…
	# ver docs/notas/troops__troop_beholder.md#bloco-14
	projectile.z_index = _projectile_flight_z_index(projectile)
	# `level` no evento de rede (2026-09-05): o cliente instancia a mesma cena, e…
	# ver docs/notas/troops__troop_beholder.md#bloco-15
	if game.net_match != null:
		var target_net_id := int(target_troop.get("net_id", 0)) if not target_troop.is_empty() else 0
		game.net_match.record_projectile(projectile_scene.resource_path, source_position, target_position, level, target_net_id)
	var travel_direction := target_position - source_position
	if not travel_direction.is_zero_approx():
		projectile.rotation = travel_direction.angle()
	# Projétil com voo PRÓPRIO (o rojão serpenteante do Diabrete, ver…
	# ver docs/notas/troops__troop_beholder.md#bloco-16
	if "level" in projectile:
		projectile.set("level", level)
	# Lança do Caçador Orc (ver projectile_spear.gd/embed_in_target, 2026-09-04, pedido…
	# ver docs/notas/troops__troop_beholder.md#bloco-17
	if projectile.has_method("embed_in_target"):
		projectile.embed_in_target(target_troop, ts)
	if projectile.has_method("launch_serpentine"):
		# Correção 2026-08-25 (usuário: "ainda está atravessando o inimigo sem explodir"…
		# ver docs/notas/troops__troop_beholder.md#bloco-18
		if on_hit.is_valid():
			if projectile.has_signal("landed"):
				projectile.landed.connect(on_hit, CONNECT_ONE_SHOT)
			else:
				# Projétil serpenteante futuro que não avise a chegada: o golpe
				# não pode sumir, então cai no tempo de voo nominal.
				var fallback := game.create_tween()
				fallback.tween_interval(flight_time)
				fallback.tween_callback(on_hit)
		projectile.launch_serpentine(target_position, flight_time, target_troop, game.troop_system)
		return
	# Bola em arco (ver Projectile_infernal_alcance.tscn/projectile_infernal_alcance.gd…
	# ver docs/notas/troops__troop_beholder.md#bloco-19
	if projectile.has_method("launch") and projectile.has_signal("landed"):
		projectile.landed.connect(core.projectiles._on_imp_arc_landed.bind(projectile))
		if on_hit.is_valid():
			projectile.landed.connect(on_hit, CONNECT_ONE_SHOT)
		if TOWER_PROJECTILE_FLIGHT._should_home(projectile, target_troop, game):
			projectile.launch(target_position, flight_time, core.projectiles.IMP_ARC_HEIGHT, target_troop, game.troop_system)
		else:
			projectile.launch(target_position, flight_time, core.projectiles.IMP_ARC_HEIGHT)
		return
	var tween := game.create_tween()
	var follows_target := TOWER_PROJECTILE_FLIGHT._should_home(projectile, target_troop, game)
	# ARCO/SERPENTEIO opt-in (2026-08-30, mesmo mecanismo e mesmo motivo de…
	# ver docs/notas/troops__troop_beholder.md#bloco-20
	if projectile.has_meta("travel_arc_height") or projectile.has_meta("travel_wobble_amplitude"):
		var arc_height := float(projectile.get_meta("travel_arc_height", 0.0))
		var wobble_amplitude := float(projectile.get_meta("travel_wobble_amplitude", 0.0))
		var wobble_cycles := float(projectile.get_meta("travel_wobble_cycles", 2.0))
		if follows_target:
			tween.tween_method(TOWER_PROJECTILE_FLIGHT._move_projectile_homing_lively.bind(projectile, source_position, target_position, target_troop, game, arc_height, wobble_amplitude, wobble_cycles), 0.0, 1.0, flight_time)
		else:
			tween.tween_method(core.projectiles._move_projectile_lively.bind(projectile, source_position, target_position, arc_height, wobble_amplitude, wobble_cycles), 0.0, 1.0, flight_time)
	elif follows_target:
		tween.tween_method(TOWER_PROJECTILE_FLIGHT._move_projectile_homing_lively.bind(projectile, source_position, target_position, target_troop, game, 0.0, 0.0, 0.0), 0.0, 1.0, flight_time)
	else:
		tween.tween_property(projectile, "position", target_position, flight_time)
	# O impacto pode devolver um destino de ricochete. O handler só aposenta o
	# projétil depois do último trecho de voo; isso mantém o mesmo nó e posterga
	# play_impact() para o inimigo da outra grid.
	if on_hit.is_valid():
		tween.tween_callback(_resolve_projectile_arrival.bind(projectile, on_hit))
	else:
		tween.tween_callback(_finish_projectile_impact.bind(projectile))


func _resolve_projectile_arrival(projectile: Node2D, on_hit: Callable) -> void:
	var impact_result: Variant = on_hit.call()
	if impact_result is Dictionary and _continue_ricochet(projectile, impact_result):
		return
	_finish_projectile_impact(projectile)


## Redireciona o mesmo projétil e registra o novo trecho para o replay online.
## ver docs/notas/troops__troop_beholder.md#continue-ricochet
func _continue_ricochet(projectile: Node2D, result: Dictionary) -> bool:
	var target: Dictionary = result.get("target", {})
	var on_hit: Callable = result.get("on_hit", Callable())
	if target.is_empty() or ts._group_count(target) <= 0 or not on_hit.is_valid():
		return false
	var destination := ts._troop_world_position(target)
	var direction := destination - projectile.position
	if direction.is_zero_approx():
		return false
	# Atualiza o alvo visual antes do voo final: projectile_spear.gd usa esse
	# registro somente em play_impact(), assim não chega a cravar no primeiro.
	if projectile.has_method("embed_in_target"):
		projectile.embed_in_target(target, ts)
	projectile.rotation = direction.angle()
	if game.net_match != null:
		var level := int(projectile.get("level")) if "level" in projectile else 1
		game.net_match.record_projectile(
			projectile.get_scene_file_path(), projectile.position, destination,
			level, int(target.get("net_id", 0)), true
		)
	var tween := game.create_tween()
	tween.tween_property(projectile, "position", destination, float(game.RANGED_PROJECTILE_TRAVEL_TIME))
	tween.tween_callback(_resolve_ricochet_arrival.bind(projectile, on_hit))
	return true


func _resolve_ricochet_arrival(projectile: Node2D, on_hit: Callable) -> void:
	if on_hit.is_valid():
		on_hit.call()
	_finish_projectile_impact(projectile)


func _finish_projectile_impact(projectile: Node2D) -> void:
	if not is_instance_valid(projectile):
		return
	# Projéteis com impacto próprio cuidam da cravada/fade/estouro; os demais
	# somem como antes ao final do último voo.
	if projectile.has_method("play_impact"):
		projectile.call("play_impact")
	else:
		core.projectiles._retire_projectile(projectile)
