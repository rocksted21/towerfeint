extends RefCounted
const KillBounty = preload("res://scripts/match/kill_bounty.gd")
const PenanceCross = preload("res://scripts/troops/penance_cross.gd")
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")
const PROJECTILE_FACING := preload("res://scripts/towers/projectile_facing.gd")
const BEHOLDER_BEAM_SCRIPT := preload("res://scenes/Projectiles/beholder_troop_kamehameha.gd")
const BEHOLDER_EYE_SCRIPT := preload("res://scenes/Projectiles/beholder_eye_shot.gd")
const BEHOLDER_EYE_BURST_SCRIPT := preload("res://scenes/Projectiles/beholder_eye_burst.gd")
## net_vfx_replay.gd — reproduz no CLIENTE os efeitos passageiros que o HOST
## registrou desde o retrato anterior (ver net_match.record_projectile /
## record_cone / o campo "vfx" do retrato). O cliente não simula combate
## nenhum, então sem isto ele nunca vê tiro, sopro nem estouro — só as tropas
## perdendo vida do nada.
## ver docs/notas/net__net_vfx_replay.md#cabecalho

## CLIENTE: célula da torre -> nó de carga vivo (tipo "chrg").
var _charges: Dictionary = {}

## CLIENTE: toca a lista inteira de efeitos de um retrato.
func replay(game: Node2D, list: Array) -> void:
	for ev in list:
		if typeof(ev) != TYPE_DICTIONARY:
			continue
		match str(ev.get("k", "")):
			"proj":
				_replay_projectile(game, ev)
			"shot":
				_replay_straight_shot(game, ev)
			"wecho":
				_replay_war_echo(game, ev)
			"bskill":
				_replay_beholder_skill(game, ev)
			"vcan":
				_replay_cannon_aim(game, ev)
			"tanim":
				_replay_tower_anim(game, ev)
			"cone":
				_replay_cone(game, ev)
			"lash":
				_replay_lash(game, ev)
			"chrg":
				_replay_charge(game, ev)
			"chrgx":
				_replay_charge_release(ev)
			"ufx":
				_replay_ultimate_fx(game, ev)
			"utrv":
				_replay_ultimate_travel(game, ev)
			"evgrant":
				_replay_event_grant(game, ev)
			"evlost":
				_replay_event_lost(game)
			"hwv":
				_replay_wave_release(game, ev)
			"skcall":
				if game.hero_skills != null:
					game.hero_skills.callout(str(ev.get("t", "")))
			"atcall":
				if game.tower_assault != null and game.tower_assault.announcer != null:
					game.tower_assault.announcer.pop(str(ev.get("t", "")), int(ev.get("s", 0)) == 1)
			"ulcall":
				if game.hero_ultimate_system != null:
					game.hero_ultimate_system.repeat.pop(str(ev.get("t", "")))
			"xpg":
				if game.hero_xp_fx != null:
					game.hero_xp_fx.popup(str(ev.get("t", "")), int(ev.get("n", 0)), ev.get("at", Vector2.ZERO))
			"pcross":
				PenanceCross.show_at(game, ev.get("at", Vector2.ZERO))
			"kcoin":
				KillBounty.show_coin(game, str(ev.get("t", "")), ev.get("at", Vector2.ZERO), int(ev.get("n", 1)))

## Eco no cliente é só o corpo e sua animação; projéteis chegam por eventos próprios.
## ver docs/notas/net__net_vfx_replay.md#war-echo
func _replay_war_echo(game: Node2D, ev: Dictionary) -> void:
	if game.troop_system == null or game.troop_system.combat == null:
		return
	var raw: Variant = ev.get("visual", {})
	if not raw is Dictionary or str(raw.get("type", "")).is_empty():
		return
	var visual: Dictionary = raw.duplicate(true)
	visual["hp"] = 1
	visual["attack_started"] = -1.0
	visual["marching"] = false
	visual["blocked_visual"] = false
	game.troop_system.combat.vfx._spawn_eco_guerra_hologram(
		visual, Callable(), maxf(float(ev.get("cast", 0.0)), 0.0), maxf(float(ev.get("hold", 0.0)), 0.0))

## Beholder: mesmos scripts e tempos, sem sinal de dano ou varredura de tropas.
## ver docs/notas/net__net_vfx_replay.md#beholder-skills
func _replay_beholder_skill(game: Node2D, ev: Dictionary) -> void:
	var skill := str(ev.get("skill", ""))
	if skill not in ["beam", "eye"]:
		return
	var from: Vector2 = ev.get("from", Vector2.ZERO)
	var to: Vector2 = ev.get("to", from)
	var node := Node2D.new()
	node.set_script(BEHOLDER_BEAM_SCRIPT if skill == "beam" else BEHOLDER_EYE_SCRIPT)
	game.add_child(node)
	node.position = from
	PROJECTILE_VISUAL_DEPTH.set_below_actors(node)
	if skill == "beam":
		var travel := to - from
		if not travel.is_zero_approx():
			node.rotation = travel.angle()
		node.call("fire", travel.length())
		return
	var duration := maxf(float(ev.get("dur", 2.0)), 0.001)
	var blink_count := maxi(int(ev.get("blinks", 4)), 0)
	var flight := game.create_tween()
	flight.tween_property(node, "position", to, duration)
	flight.tween_callback(node.queue_free)
	if blink_count > 0:
		var blinks := game.create_tween()
		var interval := duration / float(blink_count + 1)
		for blink_index in blink_count:
			blinks.tween_interval(interval)
			blinks.tween_callback(_blink_beholder_eye_visual.bind(game, node))

func _blink_beholder_eye_visual(game: Node2D, shot: Node2D) -> void:
	if not is_instance_valid(shot):
		return
	shot.call("blink")
	var burst := Node2D.new()
	burst.set_script(BEHOLDER_EYE_BURST_SCRIPT)
	game.add_child(burst)
	burst.position = shot.position
	PROJECTILE_VISUAL_DEPTH.set_below_actors(burst)

## "hwv" — o baque da leva dobrada saindo (ver MatchEffects.
## spawn_wave_release_shockwave). O cliente não roda conclude_beat, então sem
## isto o exército dobrado apareceria sem nenhum aviso.
func _replay_wave_release(game: Node2D, ev: Dictionary) -> void:
	var node := _instantiate("res://scenes/effects/TowerUpgradeShockwave.tscn")
	if node == null:
		return
	game.add_child(node)
	node.position = ev.get("at", Vector2.ZERO)
	node.z_index = 2
	if node.has_method("apply"):
		node.apply(game.BLUE if str(ev.get("t", "")) == "blue" else game.RED)


## "evgrant"/"evlost" — resultado do evento de mapa (célula/relíquia/ gerador), ver…
## ver docs/notas/net__net_vfx_replay.md#replay-event-grant
func _replay_event_grant(game: Node2D, ev: Dictionary) -> void:
	if game.map_event_system == null:
		return
	game.map_event_system._start_grant_flash(str(ev.get("team", "")))

func _replay_event_lost(game: Node2D) -> void:
	if game.map_event_system == null:
		return
	game.map_event_system._hide_marker()

## Espelha infernal_tower._vampire_beholder_start_cast: add_child ANTES de posicionar…
## ver docs/notas/net__net_vfx_replay.md#replay-charge
func _replay_charge(game: Node2D, ev: Dictionary) -> void:
	var node := _instantiate(str(ev.get("scene", "")))
	if node == null:
		return
	game.add_child(node)
	node.global_position = ev.get("at", Vector2.ZERO)
	if node.has_method("charge"):
		node.call("charge", float(ev.get("d", 1.0)))
	_forget_dead_charges()
	_charges[ev.get("key", Vector2i.ZERO)] = node

func _replay_charge_release(ev: Dictionary) -> void:
	var key: Variant = ev.get("key", Vector2i.ZERO)
	var node: Variant = _charges.get(key)
	_charges.erase(key)
	if is_instance_valid(node) and node.has_method("release"):
		node.call("release")

## A cena de carga se apaga sozinha quando o "estoura agora" não chega (ver…
## ver docs/notas/net__net_vfx_replay.md#forget-dead-charges
func _forget_dead_charges() -> void:
	for key in _charges.keys():
		if not is_instance_valid(_charges[key]):
			_charges.erase(key)

func _replay_projectile(game: Node2D, ev: Dictionary) -> void:
	var scene_path := str(ev.get("scene", ""))
	var node := _instantiate(scene_path)
	if node == null:
		return
	var from: Vector2 = ev.get("from", Vector2.ZERO)
	var to: Vector2 = ev.get("to", Vector2.ZERO)
	node.position = from
	PROJECTILE_VISUAL_DEPTH.set_below_actors(node)
	PROJECTILE_FACING.aim(node, to - from)
	# NÍVEL de quem atirou (ver net_match.record_projectile), ANTES do add_child…
	# ver docs/notas/net__net_vfx_replay.md#bloco-5
	if "level" in node:
		node.set("level", int(ev.get("lv", 1)))
	game.add_child(node)
	var ricochet := bool(ev.get("ricochet", false))
	var heal_return := bool(ev.get("heal_return", false))
	var straight := bool(ev.get("straight", false))
	if heal_return and node.has_method("enter_heal_return"):
		node.call("enter_heal_return")
	# CURVA DO VOO NO CLIENTE (2026-09-05, relato do usuário: "o projétil da torre…
	# ver docs/notas/net__net_vfx_replay.md#homing
	var homing: Dictionary = {}
	var tnid := int(ev.get("tnid", 0))
	if tnid > 0 and game.net_match != null:
		homing = game.net_match._client_troops_by_id.get(tnid, {})
	if not heal_return and not homing.is_empty() and node.has_method("embed_in_target") and game.troop_system != null:
		node.call("embed_in_target", homing, game.troop_system)

	var default_travel_time := float(game.RANGED_PROJECTILE_TRAVEL_TIME) if ricochet else float(node.get_meta("travel_time", game.RANGED_PROJECTILE_TRAVEL_TIME))
	var travel_time := maxf(float(ev.get("dur", default_travel_time)), 0.01)
	var style := "straight" if ricochet or heal_return or straight else TowerProjectileFlight._flight_style_for(node, scene_path)
	var span := from.distance_to(to)
	var arc_height := 0.0
	var wobble_amplitude := 0.0
	var wobble_cycles := 0.0
	var embedded_spear := node.has_method("embed_in_target") and not node.has_meta("travel_arc_height") and not node.has_meta("travel_wobble_amplitude") and not node.has_meta("flight_style")
	if embedded_spear:
		style = "straight"
	if style != "straight":
		arc_height = float(node.get_meta("travel_arc_height", TowerProjectileFlight._style_arc_height(style, span)))
		wobble_amplitude = float(node.get_meta("travel_wobble_amplitude", TowerProjectileFlight._style_wobble_amplitude(style, span)))
		wobble_cycles = float(node.get_meta("travel_wobble_cycles", TowerProjectileFlight._style_wobble_cycles(style)))
	var tween := game.create_tween()
	tween.set_parallel(true)
	if scene_path.contains("Torre_Orc_Base") and scene_path.contains("_shield"):
		# ESCUDO DA ORC BASE (2026-09-28): copia o host — arco limpo sem
		# teleguiado (a posição da tropa no cliente treme e virava zigue-zague)
		# e o escudo gira no ar em vez de apontar pra direção do voo.
		var spin := 1.0 if randf() < 0.5 else -1.0
		tween.tween_method(TowerProjectileFlight._move_projectile_lively.bind(node, from, to, arc_height, 0.0, 0.0), 0.0, 1.0, travel_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(node, "rotation", node.rotation + spin * TAU * float(game.SHIELD_PROJECTILE_SPIN_TURNS), travel_time)
	elif style == "arremesso":
		# ARREMESSO (2026-09-10, caixão do vampiro): o mesmo voo de trambolho do
		# host, parábola + tombo (ver TowerTossFlight). Vem ANTES do teleguiado
		# porque um objeto jogado por cima não corrige a mira no ar.
		var toss_spin := float(node.get_meta("travel_spin", TowerTossFlight.TOSS_SPIN))
		if not homing.is_empty() and TowerProjectileFlight._should_home(node, homing, game):
			tween.tween_method(TowerTossFlight.step_homing.bind(node, from, to, arc_height, toss_spin, homing, game), 0.0, 1.0, travel_time)
		else:
			tween.tween_method(TowerTossFlight.step.bind(node, from, to, arc_height, toss_spin), 0.0, 1.0, travel_time)
	elif not ricochet and TowerProjectileFlight._should_home(node, homing, game):
		tween.tween_method(TowerProjectileFlight._move_projectile_homing_lively.bind(node, from, to, homing, game, arc_height, wobble_amplitude, wobble_cycles), 0.0, 1.0, travel_time)
	elif style == "straight":
		tween.tween_property(node, "position", to, travel_time)
	else:
		# _move_projectile_aimed_lively e não _move_projectile_lively: a MESMA curva, mais a…
		# ver docs/notas/net__net_vfx_replay.md#bloco-7
		tween.tween_method(TowerProjectileFlight._move_projectile_aimed_lively.bind(node, from, to, arc_height, wobble_amplitude, wobble_cycles), 0.0, 1.0, travel_time)
	# ENCOLHER NO VOO (2026-09-09, relato do usuário: "o caixão do vampiro, no cliente…
	# ver docs/notas/net__net_vfx_replay.md#bloco-8
	if node.has_meta("travel_end_scale"):
		var end_scale := float(node.get_meta("travel_end_scale"))
		tween.tween_property(node, "scale", Vector2(end_scale, end_scale), travel_time)
	tween.set_parallel(false)
	# Estouro de impacto na chegada: a MESMA cena de projétil traz o
	# play_impact() (partículas/flash) que o host dispara ao acertar — sem
	# isto o tiro do cliente só sumia sem nenhum efeito no alvo.
	if heal_return and node.has_method("play_heal_arrival"):
		tween.tween_callback(node.play_heal_arrival)
		tween.tween_interval(0.35)
	elif node.has_method("play_impact"):
		tween.tween_callback(node.play_impact)
		tween.tween_interval(0.35)
	tween.tween_callback(node.queue_free)

## Espelha EXATAMENTE a ordem que o host usa em infernal_tower._infernal_imp_fire…
## ver docs/notas/net__net_vfx_replay.md#replay-lash
func _replay_lash(game: Node2D, ev: Dictionary) -> void:
	var tower_node := game.tower_nodes.get(ev.get("cell", Vector2i.ZERO)) as Node2D
	if tower_node == null:
		return
	var own_attack := tower_node.find_child("AtaqueProprio", true, false)
	if own_attack == null or not own_attack.has_method("strike"):
		return
	own_attack.call("strike", ev.get("to", Vector2.ZERO), int(ev.get("lv", 1)))


## CLIENTE: bala reta sem alvo (ver o comentário "shot" no topo).
## ver docs/notas/net__net_vfx_replay.md#replay-straight-shot
func _replay_straight_shot(game: Node2D, ev: Dictionary) -> void:
	var node := _instantiate(str(ev.get("scene", "")))
	if node == null:
		return
	game.add_child(node)
	node.global_position = ev.get("from", Vector2.ZERO)
	node.z_index = 1
	if node.has_method("launch_visual"):
		node.call("launch_visual", ev.get("dir", Vector2.RIGHT))

## CLIENTE: gira o cano do canhão do túmulo e toca a animação de tiro — o
## mesmo ângulo que o host resolveu (ver record_cannon_aim). Sem tween: o
## retrato já chega depois da mira do host, então aqui é só encaixar.
func _replay_cannon_aim(game: Node2D, ev: Dictionary) -> void:
	if game.tower_system == null:
		return
	var level_node: Node2D = game.tower_system._tower_level_node(ev.get("cell", Vector2i.ZERO))
	if level_node == null:
		return
	var cannon := level_node.get_node_or_null("canhao") as AnimatedSprite2D
	if cannon == null:
		return
	cannon.rotation = float(ev.get("rot", 0.0))
	var anim := str(ev.get("anim", ""))
	if cannon.sprite_frames != null and cannon.sprite_frames.has_animation(anim):
		cannon.set_meta("net_tower_anim_event_driven", true)
		cannon.frame = 0
		cannon.play(anim)

## "tanim" — evento único que inicia um golpe de torre no cliente. A animação
## toca localmente até o fim; o snapshot de tower_fx não controla seus quadros.
func _replay_tower_anim(game: Node2D, ev: Dictionary) -> void:
	if game.tower_system == null:
		return
	var level_node: Node2D = game.tower_system._tower_level_node(ev.get("cell", Vector2i.ZERO))
	if level_node == null:
		return
	var sprite := level_node.get_node_or_null(str(ev.get("node", ""))) as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return
	var anim := str(ev.get("anim", ""))
	if not sprite.sprite_frames.has_animation(anim):
		return
	var idle_anim := str(ev.get("idle", "default"))
	sprite.set_meta("net_tower_anim_event_driven", true)
	sprite.set_meta("net_tower_idle_animation", idle_anim)
	sprite.set_meta("net_tower_weapon_node", str(ev.get("wpn", "")))
	if ev.has("fh"):
		sprite.flip_h = bool(ev.get("fh", false))
	if not sprite.has_meta("net_anim_hooked"):
		sprite.set_meta("net_anim_hooked", true)
		sprite.animation_finished.connect(func() -> void:
			if not is_instance_valid(sprite):
				return
			# Idle padrão da torre depois do golpe, com direção e nível recebidos
			# junto do evento. A conexão é única; o meta acompanha ataques futuros.
			sprite.speed_scale = 1.0
			var next_idle := str(sprite.get_meta("net_tower_idle_animation", "default"))
			if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(next_idle):
				sprite.play(next_idle)
			# A arma da bigorna volta junto (ver orc_brute_swing.gd).
			var weapon_name := str(sprite.get_meta("net_tower_weapon_node", ""))
			var arma := level_node.get_node_or_null(weapon_name) as Node2D if weapon_name != "" and is_instance_valid(level_node) else null
			if arma != null:
				arma.visible = true
		)
	# Sabor de nível (2026-09-18, Poça do Slime): o host já manda o golpe mais
	# rápido no cooldown, então o cliente toca a MESMA velocidade — senão o
	# ataque do outro lado da tela parece lento comparado ao dano/goo real.
	sprite.speed_scale = float(ev.get("spd", 1.0))
	sprite.play(anim)
	sprite.frame = 0
	OrcBruteSwing.schedule_idle_fallback(sprite, anim, func() -> void:
		var fallback_idle := str(sprite.get_meta("net_tower_idle_animation", "default"))
		if sprite.sprite_frames.has_animation(fallback_idle):
			sprite.speed_scale = 1.0
			sprite.play(fallback_idle)
	)
	# A arma some no frame de contato, igual ao host — o projétil dela já vem
	# como "proj" no mesmo retrato.
	var wpn := str(ev.get("wpn", ""))
	var contact := int(ev.get("cf", -1))
	if not wpn.is_empty() and contact >= 0:
		var fired := [false]
		var handler: Callable
		handler = func() -> void:
			if fired[0] or not is_instance_valid(sprite) or sprite.frame < contact:
				return
			fired[0] = true
			sprite.frame_changed.disconnect(handler)
			var arma := level_node.get_node_or_null(wpn) as Node2D if is_instance_valid(level_node) else null
			if arma != null:
				arma.visible = false
		sprite.frame_changed.connect(handler)

func _replay_cone(game: Node2D, ev: Dictionary) -> void:
	var node := _instantiate(str(ev.get("scene", "")))
	if node == null:
		return
	if "level" in node:
		node.set("level", int(ev.get("lv", 1)))
	node.global_position = ev.get("from", Vector2.ZERO)
	# "sz"/"z" só vêm no pacote quando o chamador pediu (ver net_match.record_cone) — o…
	# ver docs/notas/net__net_vfx_replay.md#bloco-12
	if ev.has("sz"):
		node.scale = Vector2(ev["sz"], ev["sz"])
	if ev.has("z"):
		node.z_index = int(ev["z"])
	if node.has_method("aim_at"):
		node.call("aim_at", ev.get("to", Vector2.ZERO))
	game.add_child(node)

## ULTIMATE DE HERÓI — ver o comentário "ufx" no topo do arquivo.
## ver docs/notas/net__net_vfx_replay.md#replay-ultimate-fx
func _replay_ultimate_fx(game: Node2D, ev: Dictionary) -> void:
	# Mesmos props e pool no host/cliente; nenhuma decisão de combate no replay.
	if str(ev.get("scene", "")) == ReligiousSkillFx.SCENE_PATH:
		ReligiousSkillFx.emit_fx(game, ev.get("props", {}), false)
		return
	var scene: PackedScene = load(str(ev.get("scene", ""))) as PackedScene
	if scene == null:
		return
	var pos: Vector2 = ev.get("at", Vector2.ZERO)
	var z := int(ev.get("z", HeroUltimateFx.Z_HIT))
	var size := float(ev.get("sz", 1.0))
	var props: Dictionary = ev.get("props", {})
	var apply_color: Color = ev.get("ac", Color(0, 0, 0, 0))
	var delay := float(ev.get("dl", 0.0))
	if delay > 0.0:
		HeroUltimateFx.spawn_after(game, scene, pos, delay, z, size)
	elif props.is_empty():
		HeroUltimateFx.spawn(game, scene, pos, z, size, apply_color)
	else:
		HeroUltimateFx.spawn_ex(game, scene, pos, props, z, size)

## ULTIMATE DE HERÓI — ver o comentário "utrv" no topo do arquivo.
## ver docs/notas/net__net_vfx_replay.md#replay-ultimate-travel
func _replay_ultimate_travel(game: Node2D, ev: Dictionary) -> void:
	var node := _instantiate(str(ev.get("scene", "")))
	if node == null:
		return
	node.position = ev.get("from", Vector2.ZERO)
	if ev.has("z"):
		node.z_index = int(ev["z"])
	var size := float(ev.get("sz", 1.0))
	if not is_equal_approx(size, 1.0):
		node.scale = Vector2(size, size)
	game.add_child(node)
	var tween := game.create_tween()
	tween.tween_property(node, "position", ev.get("to", Vector2.ZERO), float(ev.get("dur", 0.4))) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(node.queue_free)

func _instantiate(scene_path: String) -> Node2D:
	if scene_path.is_empty():
		return null
	var scene: PackedScene = load(scene_path) as PackedScene
	if scene == null:
		return null
	return scene.instantiate() as Node2D
