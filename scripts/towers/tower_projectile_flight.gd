extends RefCounted
class_name TowerProjectileFlight
## tower_projectile_flight.gd — o VOO do projétil de torre, tirado de
## tower_system.gd em 2026-08-31 (mesma leva de tower_combat/tower_ghost;
## só reorganização, nenhum comportamento mudou).
## ver docs/notas/towers__tower_projectile_flight.md#cabecalho
var game: Node2D
var core: TowerSystem
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")
const PROJECTILE_FACING := preload("res://scripts/towers/projectile_facing.gd")
const HOMING_POSITION_REFRESH_USEC := 200000
const HOMING_ALIVE_REFRESH_USEC := 300000
const HOMING_STATE_META: StringName = &"_flight_homing_state"

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system

## shot_index (0-based) só importa pra torres com mais de um ponto de disparo na mesma…
## ver docs/notas/towers__tower_projectile_flight.md#fire-tower-projectile
func _fire_tower_projectile(cell: Vector2i, source_position: Vector2, target_position: Vector2, shot_index: int = 0, scene_override: PackedScene = null, on_hit: Callable = Callable(), target_troop: Dictionary = {}) -> Node2D:
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if tower_node == null or not tower_node.has_method("get_projectile_scene"):
		core._resolve_projectile_hit(on_hit)
		return null
	var tower_level := core._tower_level(cell)
	# ATAQUE PRÓPRIO (2026-09-05): torre cujo golpe é um efeito PERMANENTE preso nela, e…
	# ver docs/notas/towers__tower_projectile_flight.md#own-attack
	var own_attack := _tower_own_attack(tower_node)
	if own_attack != null:
		_fire_tower_own_attack(cell, tower_node, own_attack, target_position, tower_level, on_hit)
		return null
	# "tower_special" separa a TORRE ESPECIAL (slot "especial": kamehameha,
	# Lich, Gnoll…) dos 3 níveis comuns nos presets de luz do LightManager.
	var projectile_scene: PackedScene = scene_override
	if projectile_scene == null:
		if shot_index > 0 and tower_node.has_method("get_projectile_scene_for_shot"):
			projectile_scene = tower_node.call("get_projectile_scene_for_shot", tower_level, shot_index) as PackedScene
		else:
			projectile_scene = tower_node.call("get_projectile_scene", tower_level) as PackedScene
	if projectile_scene == null:
		core._resolve_projectile_hit(on_hit)
		return null
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	var tower_audio_id := str(tower_node.get("tower_audio_id"))
	if audio_manager != null and audio_manager.has_method("play_tower_shot"):
		audio_manager.call("play_tower_shot", tower_audio_id, tower_level)
	var projectile := projectile_scene.instantiate() as Node2D
	if projectile == null:
		core._resolve_projectile_hit(on_hit)
		return null
	# Posição e z ANTES do add_child: vários projéteis têm emissor de espaço global…
	# ver docs/notas/towers__tower_projectile_flight.md#bloco-4
	projectile.position = source_position
	# Mesmo plano para todos os projéteis de torre, impactos e resíduos.
	PROJECTILE_VISUAL_DEPTH.set_below_actors(projectile)
	game.add_child(projectile)
	# TEMPO DE VOO PRÓPRIO (2026-09-05, queixa do usuário sobre a borbulha da Fornalha…
	# ver docs/notas/towers__tower_projectile_flight.md#travel-time
	var travel_time := float(projectile.get_meta("travel_time", game.RANGED_PROJECTILE_TRAVEL_TIME))
	if game.net_match != null:
		# net_id do alvo (quando houve teleguiado) pro cliente refazer a mira na tropa que…
		# ver docs/notas/towers__tower_projectile_flight.md#target-net-id
		var target_net_id: int = int(target_troop.get("net_id", 0)) if not target_troop.is_empty() else 0
		# `level` fica em 1 (o padrão de sempre deste caminho): o host não seta
		# `.level` no projétil de torre, quem usa o campo `lv` é o rojão/filhote
		# que passam por record_projectile direto. Só o net_id do alvo é novo.
		game.net_match.record_projectile(projectile_scene.resource_path, source_position, target_position, 1, target_net_id)
	# Rotação inicial: a arte de cada cena (lança, flecha...) nasce apontando pra DIREITA…
	# ver docs/notas/towers__tower_projectile_flight.md#travel-direction
	var travel_direction := target_position - source_position
	PROJECTILE_FACING.aim(projectile, travel_direction)
	var tween: Tween = game.create_tween()
	tween.set_parallel(true)
	# ── TRAJETÓRIA COM VIDA + TELEGUIADO (2026-08-31) ────────────────────── Pedido do…
	# ver docs/notas/towers__tower_projectile_flight.md#is-slime-projectile
	var is_slime_projectile: bool = projectile.get_script() == core.SLIME_PROJECTILE_SCRIPT
	var is_beam: bool = projectile.has_method("sustain")
	var follows_target := _should_home(projectile, target_troop, game)
	if is_slime_projectile or is_beam:
		if projectile.has_meta("travel_arc_height") or projectile.has_meta("travel_wobble_amplitude") or projectile.has_meta("flight_style"):
			var style := str(projectile.get_meta("flight_style", ""))
			var span := source_position.distance_to(target_position)
			var default_arc := _style_arc_height(style, span) if not style.is_empty() else 0.0
			var default_wobble := _style_wobble_amplitude(style, span) if not style.is_empty() else 0.0
			var default_cycles := _style_wobble_cycles(style) if not style.is_empty() else 2.0
			var arc_height := float(projectile.get_meta("travel_arc_height", default_arc))
			var wobble_amplitude := float(projectile.get_meta("travel_wobble_amplitude", default_wobble))
			var wobble_cycles := float(projectile.get_meta("travel_wobble_cycles", default_cycles))
			if follows_target:
				tween.tween_method(_move_projectile_homing_lively.bind(projectile, source_position, target_position, target_troop, game, arc_height, wobble_amplitude, wobble_cycles), 0.0, 1.0, travel_time)
			else:
				tween.tween_method(_move_projectile_lively.bind(projectile, source_position, target_position, arc_height, wobble_amplitude, wobble_cycles), 0.0, 1.0, travel_time)
		elif follows_target:
			tween.tween_method(_move_projectile_homing_lively.bind(projectile, source_position, target_position, target_troop, game, 0.0, 0.0, 0.0), 0.0, 1.0, travel_time)
		else:
			tween.tween_property(projectile, "position", target_position, travel_time)
	else:
		var style := _flight_style_for(projectile, projectile_scene.resource_path)
		if style == "straight":
			if follows_target:
				tween.tween_method(_move_projectile_homing_lively.bind(projectile, source_position, target_position, target_troop, game, 0.0, 0.0, 0.0), 0.0, 1.0, travel_time)
			else:
				tween.tween_property(projectile, "position", target_position, travel_time)
		elif style == "arremesso":
			# ARREMESSO (2026-09-10): parábola + tombo, e o pouso quica (ver
			# TowerTossFlight). Não é teleguiado de propósito — trambolho
			# jogado por cima não corrige a mira no ar — EXCETO quando quem atira
			# passa o alvo (caixão do Coveiro, 2026-09-24): aí a chegada segue ele.
			var span := source_position.distance_to(target_position)
			var toss_arc := float(projectile.get_meta("travel_arc_height", TowerTossFlight.toss_arc_height(span)))
			var toss_spin := float(projectile.get_meta("travel_spin", TowerTossFlight.TOSS_SPIN))
			if follows_target:
				tween.tween_method(TowerTossFlight.step_homing.bind(projectile, source_position, target_position, toss_arc, toss_spin, target_troop, game), 0.0, 1.0, travel_time)
			else:
				tween.tween_method(TowerTossFlight.step.bind(projectile, source_position, target_position, toss_arc, toss_spin), 0.0, 1.0, travel_time)
		else:
			var span := source_position.distance_to(target_position)
			var arc_height := float(projectile.get_meta("travel_arc_height", _style_arc_height(style, span)))
			var wobble_amplitude := float(projectile.get_meta("travel_wobble_amplitude", _style_wobble_amplitude(style, span)))
			var wobble_cycles := float(projectile.get_meta("travel_wobble_cycles", _style_wobble_cycles(style)))
			if follows_target:
				tween.tween_method(_move_projectile_homing_lively.bind(projectile, source_position, target_position, target_troop, game, arc_height, wobble_amplitude, wobble_cycles), 0.0, 1.0, travel_time)
			else:
				tween.tween_method(_move_projectile_aimed_lively.bind(projectile, source_position, target_position, arc_height, wobble_amplitude, wobble_cycles), 0.0, 1.0, travel_time)
	# Opt-in (2026-08-26, caixão do vampiro à distância: nasce grande demais perto das…
	# ver docs/notas/towers__tower_projectile_flight.md#bloco-10
	if projectile.has_meta("travel_end_scale"):
		var end_scale := float(projectile.get_meta("travel_end_scale"))
		tween.tween_property(projectile, "scale", Vector2(end_scale, end_scale), travel_time)
	tween.set_parallel(false)
	# O GOLPE, no instante em que o projétil encosta — antes do som de impacto
	# só pra o dano e o "toc" saírem no mesmo frame, na ordem de leitura.
	# 2026-09-28: o "toc" só sai se o projétil ACERTOU alguém (ver _land).
	tween.tween_callback(_land.bind(cell, on_hit, target_troop, projectile, target_position, tower_audio_id, tower_level))
	# Opt-in (2026-08-23, ver Projectile_AltarDemonio.gd/play_impact): um projétil que…
	# ver docs/notas/towers__tower_projectile_flight.md#bloco-12
	if projectile.has_method("play_impact"):
		tween.tween_callback(Callable(projectile, "play_impact"))
	else:
		tween.tween_callback(_retire_projectile.bind(projectile))
	return projectile

## O nó de ataque próprio da torre, se existir: um filho chamado "AtaqueProprio" que…
## ver docs/notas/towers__tower_projectile_flight.md#tower-own-attack
func _tower_own_attack(tower_node: Node2D) -> Node:
	var node := tower_node.find_child("AtaqueProprio", true, false)
	if node == null or not node.has_method("strike"):
		return null
	return node


## O disparo de uma torre de ataque próprio.
## ver docs/notas/towers__tower_projectile_flight.md#fire-tower-own-attack
func _fire_tower_own_attack(cell: Vector2i, tower_node: Node2D, own_attack: Node, target_position: Vector2, tower_level: int, on_hit: Callable) -> void:
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	var tower_audio_id := str(tower_node.get("tower_audio_id"))
	if audio_manager != null and audio_manager.has_method("play_tower_shot"):
		audio_manager.call("play_tower_shot", tower_audio_id, tower_level)
	var hit_delay := float(own_attack.call("strike", target_position, tower_level))
	# O cliente não simula combate: sem isto o rabo dele nunca dá o bote (ver
	# net_match.record_lash / net_vfx_replay._replay_lash).
	if game.net_match != null and game.net_match.has_method("record_lash"):
		game.net_match.record_lash(cell, target_position, tower_level)
	var strike := game.create_tween()
	strike.tween_interval(maxf(hit_delay, 0.0))
	strike.tween_callback(_land.bind(cell, on_hit, {}, null, target_position, tower_audio_id, tower_level))


## O pouso: o golpe e, SÓ SE ACERTOU ALGUÉM, o som de impacto (2026-09-28 —
## o tiro que cai no chão vazio, como a salva cheia da elite, fica mudo).
## A pergunta vem ANTES do golpe: o golpe que mata também é acerto.
func _land(cell: Vector2i, on_hit: Callable, target_troop: Dictionary, projectile: Node2D, fallback: Vector2, audio_id: String, level: int) -> void:
	var landing: Vector2 = projectile.global_position if is_instance_valid(projectile) else fallback
	var hit := hits_someone(game, str(game.towers.get(cell, "")), target_troop, landing)
	if on_hit.is_valid():
		on_hit.call()
	if hit:
		var audio_manager := game.get_node_or_null("/root/AudioManager")
		if audio_manager != null and audio_manager.has_method("play_tower_impact"):
			audio_manager.call("play_tower_impact", audio_id, level)


## Alvo marcado vivo, ou (tiro sem alvo) algum inimigo perto de onde caiu.
static func hits_someone(match_node: Node2D, owner: String, target_troop: Dictionary, landing: Vector2) -> bool:
	if not target_troop.is_empty():
		return match_node.troop_system._group_count(target_troop) > 0
	var radius: float = maxf(EliteVolley.BASELINE.elite_ground_hit_radius, 0.6) * float(match_node.CELL)
	for troop in match_node.troops:
		if str(troop.get("team", "")) == owner or match_node.troop_system._group_count(troop) <= 0:
			continue
		if match_node.troop_system._troop_world_position(troop).distance_to(landing) <= radius:
			return true
	return false


## Sumico natural do projétil (2026-08-30, pedido do usuário: "de o tempo do…
## ver docs/notas/towers__tower_projectile_flight.md#projectile-retire-fade-duration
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


## Um passo do voo com arco e/ou serpenteio (ver "travel_arc_height"/…
## ver docs/notas/towers__tower_projectile_flight.md#move-projectile-lively
static func _move_projectile_lively(t: float, projectile: Node2D, from_position: Vector2, to_position: Vector2, arc_height: float, wobble_amplitude: float, wobble_cycles: float) -> void:
	if not is_instance_valid(projectile):
		return
	var straight := to_position - from_position
	var perpendicular := Vector2.ZERO
	if not is_zero_approx(wobble_amplitude) and not straight.is_zero_approx():
		perpendicular = straight.orthogonal().normalized()
	projectile.position = _lively_flight_point(from_position, to_position, perpendicular, t, arc_height, wobble_amplitude, wobble_cycles)

## Voo com vida PADRÃO de toda torre não-Slime (2026-08-31).
## ver docs/notas/towers__tower_projectile_flight.md#move-projectile-homing-lively
static func _should_home(projectile: Node2D, homing_troop: Dictionary, match_node: Node2D) -> bool:
	if homing_troop.is_empty() or match_node == null or match_node.troop_system == null:
		return false
	if projectile.has_meta("travel_homing") and not bool(projectile.get_meta("travel_homing")):
		return false
	var troop_system: TroopSystem = match_node.troop_system
	if troop_system._group_count(homing_troop) <= 0:
		return false
	# Guarda a identidade e a posição inicial uma vez no lançamento. Durante o
	# voo, o alvo só é relido em intervalos curtos, sem varrer tropas.
	var now_usec := Time.get_ticks_usec()
	projectile.set_meta(HOMING_STATE_META, {
		"position": troop_system._troop_world_position(homing_troop),
		"next_position_usec": now_usec + HOMING_POSITION_REFRESH_USEC,
		"alive": true,
		"next_alive_usec": now_usec + HOMING_ALIVE_REFRESH_USEC,
	})
	return true

## Posição em cache do alvo. Atualiza sua posição a 5 Hz e confirma se ainda
## está vivo a cada 0,3 s; o Tween continua movendo o projétil suavemente.
static func _homing_target_position(projectile: Node2D, fallback_position: Vector2, homing_troop: Dictionary, troop_system: TroopSystem, force_refresh: bool = false) -> Vector2:
	if not is_instance_valid(projectile) or homing_troop.is_empty() or troop_system == null:
		return fallback_position
	var now_usec := Time.get_ticks_usec()
	var state: Dictionary = projectile.get_meta(HOMING_STATE_META, {})
	if state.is_empty():
		if troop_system._group_count(homing_troop) <= 0:
			return fallback_position
		state = {
			"position": troop_system._troop_world_position(homing_troop),
			"next_position_usec": now_usec + HOMING_POSITION_REFRESH_USEC,
			"alive": true,
			"next_alive_usec": now_usec + HOMING_ALIVE_REFRESH_USEC,
		}
		projectile.set_meta(HOMING_STATE_META, state)
	if now_usec >= int(state.get("next_alive_usec", 0)):
		state["alive"] = troop_system._group_count(homing_troop) > 0
		state["next_alive_usec"] = now_usec + HOMING_ALIVE_REFRESH_USEC
		projectile.set_meta(HOMING_STATE_META, state)
	var cached_position: Vector2 = state.get("position", fallback_position)
	if not bool(state.get("alive", false)):
		return cached_position
	if force_refresh or now_usec >= int(state.get("next_position_usec", 0)):
		cached_position = troop_system._troop_world_position(homing_troop)
		state["position"] = cached_position
		state["next_position_usec"] = now_usec + HOMING_POSITION_REFRESH_USEC
		projectile.set_meta(HOMING_STATE_META, state)
	return cached_position

## Mantém o voo suave e atualiza a mira da tropa em intervalos curtos.
## ver docs/notas/towers__tower_projectile_flight.md#move-projectile-homing-lively
static func _move_projectile_homing_lively(t: float, projectile: Node2D, from_position: Vector2, to_position: Vector2, homing_troop: Dictionary, match_node: Node2D, arc_height: float, wobble_amplitude: float, wobble_cycles: float, rotate_to_heading: bool = true) -> void:
	if not is_instance_valid(projectile):
		return
	# Teleguiado: segue a posição ATUAL da tropa.
	# ver docs/notas/towers__tower_projectile_flight.md#aim
	var troop_system: TroopSystem = match_node.troop_system if match_node != null else null
	var aim := _homing_target_position(projectile, to_position, homing_troop, troop_system, t >= 1.0)
	var offset := aim - from_position
	var perpendicular := Vector2.ZERO
	if not is_zero_approx(wobble_amplitude) and not offset.is_zero_approx():
		perpendicular = offset.orthogonal().normalized()
	var here := _lively_flight_point(from_position, aim, perpendicular, t, arc_height, wobble_amplitude, wobble_cycles)
	projectile.position = here
	# upright (pomba de perfil) só espelha no lançamento; o arco não a inclina.
	if rotate_to_heading and not projectile.has_meta("upright"):
		# Tangente analítica do arco: evita calcular um segundo ponto de curva
		# (e várias funções trigonométricas extras) em todo frame do projétil.
		var heading := offset
		if not is_zero_approx(arc_height):
			heading.y -= arc_height * PI * cos(PI * t)
		if not is_zero_approx(wobble_amplitude) and not is_zero_approx(wobble_cycles):
			heading += perpendicular * wobble_amplitude * TAU * wobble_cycles * cos(t * TAU * wobble_cycles)
		if not heading.is_zero_approx():
			projectile.rotation = heading.angle()

## Mesmo passo do voo com vida acima, mas com a mira FIXA (sem tropa pra perseguir)…
## ver docs/notas/towers__tower_projectile_flight.md#move-projectile-aimed-lively
static func _move_projectile_aimed_lively(t: float, projectile: Node2D, from_position: Vector2, aim: Vector2, arc_height: float, wobble_amplitude: float, wobble_cycles: float) -> void:
	if not is_instance_valid(projectile):
		return
	var offset := aim - from_position
	var perpendicular := Vector2.ZERO
	if not is_zero_approx(wobble_amplitude) and not offset.is_zero_approx():
		perpendicular = offset.orthogonal().normalized()
	var here := _lively_flight_point(from_position, aim, perpendicular, t, arc_height, wobble_amplitude, wobble_cycles)
	projectile.position = here
	if projectile.has_meta("upright"):
		return
	var heading := offset
	if not is_zero_approx(arc_height):
		heading.y -= arc_height * PI * cos(PI * t)
	if not is_zero_approx(wobble_amplitude) and not is_zero_approx(wobble_cycles):
		heading += perpendicular * wobble_amplitude * TAU * wobble_cycles * cos(t * TAU * wobble_cycles)
	if not heading.is_zero_approx():
		projectile.rotation = heading.angle()

## Um ponto do trajeto com vida em `t` (0..1): reta origem->mira, menos o seno de ARCO…
## ver docs/notas/towers__tower_projectile_flight.md#lively-flight-point
static func _lively_flight_point(from_position: Vector2, aim: Vector2, perpendicular: Vector2, t: float, arc_height: float, wobble_amplitude: float, wobble_cycles: float) -> Vector2:
	var p := from_position.lerp(aim, t)
	if not is_zero_approx(arc_height):
		p.y -= arc_height * sin(PI * t)
	if not is_zero_approx(wobble_amplitude) and not is_zero_approx(wobble_cycles):
		p += perpendicular * wobble_amplitude * sin(t * TAU * wobble_cycles)
	return p

## Estilo de voo de um projétil de torre (2026-08-31).
## ver docs/notas/towers__tower_projectile_flight.md#flight-styles
const _FLIGHT_STYLES := ["arc", "curva", "scurve", "lob"]
## "arremesso" NÃO entra no sorteio acima — é opt-in pela cena
## (metadata/flight_style), pros projéteis que são trambolho (o caixão).

static func _flight_style_for(projectile: Node2D, scene_path: String) -> String:
	# Os três escudos da base Orc sempre fazem um arco simples. Mantê-los fora
	# do sorteio de estilos evita que recebam curva em S/zigue-zague.
	if scene_path in [
		"res://scenes/Projectiles/Projectile_Torre_Orc_Base1_shield.tscn",
		"res://scenes/Projectiles/Projectile_Torre_Orc_Base2_shield.tscn",
		"res://scenes/Projectiles/Projectile_Torre_Orc_Base3_shield.tscn",
	]:
		return "arc"
	if projectile.has_meta("flight_style"):
		return str(projectile.get_meta("flight_style"))
	# Cena que só traz travel_arc_height (sem wobble) já pediu "arco" na marra.
	if projectile.has_meta("travel_arc_height") and not projectile.has_meta("travel_wobble_amplitude"):
		return "arc"
	if scene_path.is_empty():
		return "arc"
	return _FLIGHT_STYLES[abs(hash(scene_path)) % _FLIGHT_STYLES.size()]

## Altura do arco (px) por estilo, escalada pela distância do tiro e limitada
## pra não virar lua nem sumir em tiros curtos. Os estilos laterais ganham um
## arquinho de brinde pra também subir um cadinho, não só deslizar.
static func _style_arc_height(style: String, span: float) -> float:
	if style == "arremesso":
		return TowerTossFlight.toss_arc_height(span)
	# CHAFARIZ: altura MAIOR que a distância (1.1x), que é o contrário de todos os outros…
	# ver docs/notas/towers__tower_projectile_flight.md#bloco-22
	if style == "chafariz":
		return clampf(span * 1.1, 64.0, 150.0)
	if style == "lob":
		return clampf(span * 0.45, 40.0, 96.0)
	if style == "arc":
		return clampf(span * 0.28, 22.0, 64.0)
	if style == "curva" or style == "scurve" or style == "zigzag":
		return clampf(span * 0.10, 6.0, 20.0)
	return 0.0

## Amplitude lateral (px) por estilo — 0 pros que só arqueiam.
static func _style_wobble_amplitude(style: String, span: float) -> float:
	if style == "curva" or style == "scurve":
		return clampf(span * 0.22, 16.0, 52.0)
	if style == "zigzag":
		return clampf(span * 0.16, 12.0, 36.0)
	return 0.0

## Quantas voltas de seno o desvio lateral dá ao longo do trajeto. Os ciclos
## usados aqui terminam com desvio zero exatamente na chegada.
static func _style_wobble_cycles(style: String) -> float:
	if style == "curva":
		return 0.5
	if style == "scurve":
		return 1.0
	if style == "zigzag":
		return 3.0
	return 0.0
