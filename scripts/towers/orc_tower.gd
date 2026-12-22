extends RefCounted
class_name OrcTower
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")
const TOWER_PROJECTILE_FLIGHT := preload("res://scripts/towers/tower_projectile_flight.gd")
## orc_tower.gd — as habilidades do Orc (arma do Furioso/soco/Caverna que puxa inimigos), tirado de tower_system.gd no split de 2026-08-24
## (o arquivo tinha passado de 2200 linhas, ver REFACTOR_NOTES.md).
## ver docs/notas/towers__orc_tower.md#cabecalho
var game: Node2D
var core: TowerSystem
## Puff de poeira/pedra na boca da caverna quando ela agarra alguém — pedido
## do usuário 2026-08-28, ver _orc_cave_pull_one e orc_cave_suction_effect.gd.
const ORC_CAVE_SUCTION_EFFECT_SCENE := preload("res://scenes/effects/OrcCaveSuctionEffect.tscn")
## Varrida do cutelo da arte nova do Brutamontes (2026-09-16), ver orc_brute_swing.gd.
const OrcBruteSwingRef := preload("res://scripts/towers/orc_brute_swing.gd")
var brute_swing: OrcBruteSwing = OrcBruteSwingRef.new()
## Arremesso do escudo do Totem (base, 2026-09-16): mesmo módulo, quadro de
## contato próprio em tuning/orc_totem_throw_tuning.tres.
var totem_throw: OrcBruteSwing = OrcBruteSwingRef.new(preload("res://tuning/orc_totem_throw_tuning.tres"))
## Bolha do guarda-costas (2026-09-16): substitui a armadura em rodízio, ver orc_bastion_guard.gd.
const OrcBastionGuardRef := preload("res://scripts/towers/orc_bastion_guard.gd")
var guard
## Stagger do escudo do Bastião (2026-09-18): trava escudo + alvo pelo mesmo…
## ver docs/notas/towers__orc_tower.md#orc-bastion-stagger
const ORC_BASTION_STAGGER_TUNING := preload("res://tuning/orc_bastion_stagger_tuning.tres")
## Cargas de puxão da Entrada da Caverna, por CÉLULA e por VIRADA — zera
## sozinho quando "beat" muda (ver _orc_cave_charge_state em _orc_cave_fire).
## cell -> {"beat": int, "used": int, "next_at": float}
var _cave_charge_state: Dictionary = {}

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system
	guard = OrcBastionGuardRef.new(match_node, tower_system)


## Suporte (melee_base/melee_especial, ver game.TOWER_SUPPORT_STATS): em vez de mirar…
## ver docs/notas/towers__orc_tower.md#orc-weapon-charge-targets
func _orc_weapon_charge_targets(origin: Vector2, candidates: Array[int], count: int) -> Array[int]:
	var sorted_candidates := candidates.duplicate()
	sorted_candidates.sort_custom(func(a: int, b: int) -> bool:
		var distance_a := origin.distance_to(game.troop_system._troop_world_position(game.troops[a]))
		var distance_b := origin.distance_to(game.troop_system._troop_world_position(game.troops[b]))
		return distance_a < distance_b
	)
	return sorted_candidates.slice(0, count)

## Brutamontes do Orc (2026-08-22, pedido do usuário: "só Orc e Vampire" — ver…
## ver docs/notas/towers__orc_tower.md#orc-brute-punch
func _orc_brute_punch(cell: Vector2i, origin: Vector2, owner: String) -> void:
	var brute_stats: Dictionary = game.ORC_BRUTE_STATS.get(core._tower_level(cell), game.ORC_BRUTE_STATS[1])
	var damage := int(brute_stats.get("damage", 0))
	if damage <= 0:
		return
	# O LEQUE (2026-09-11): o soco pega TODOS os da janela da elite, não só o
	# mais perto — ver TowerDamage._elite_targets.
	# SALVA CHEIA (ver EliteVolley): sem inimigo ela solta no chão mesmo.
	var targets: Array = EliteVolley.fill(game, core, cell, core._elite_targets(cell, owner))
	if targets.is_empty():
		return
	# Arte nova (2026-09-16): o orc puxa o cutelo e o soco só sai no frame em
	# que a lâmina toca — ver orc_brute_swing.gd. Cena sem o orc animado
	# (níveis 2/3 ainda na caixa antiga) solta na hora, como sempre.
	var level := core._tower_level(cell)
	var sprite := brute_swing.play_attack(core._tower_level_node(cell), game, cell, level)
	brute_swing.await_contact(sprite, _orc_brute_punch_release.bind(cell, origin, owner, targets, damage), game.get_tree(), level)


func _orc_brute_punch_release(cell: Vector2i, origin: Vector2, owner: String, targets: Array, damage: int) -> void:
	# A arma deitada na bigorna É o projétil: nasce dali e some da torre.
	var level_node := core._tower_level_node(cell)
	origin = brute_swing.weapon_origin(level_node, origin)
	brute_swing.hide_weapon(level_node)
	# EM LEQUE, não todos no mesmo quadro (ver EliteFanCadence).
	EliteFanCadence.fire(game, core, cell, owner, targets, func(target) -> void:
		if target is Vector2:
			core._fire_tower_projectile(cell, origin, target, 0, null, func() -> void: EliteVolley.ground_hit(game, owner, target, func(troop: Dictionary) -> void: core._apply_tower_hit(troop, damage, cell)))
			return
		# Quem morreu enquanto o cutelo subia não leva o golpe.
		if game.troop_system._group_count(target) <= 0:
			return
		var target_position: Vector2 = game.troop_system._troop_world_position(target)
		# Golpe na CHEGADA do projétil. A elite causa dano, mas não aplica
		# stagger/empurrão na tropa atingida.
		core._fire_tower_projectile(cell, origin, target_position, 0, null, core._apply_tower_hit.bind(target, damage, cell), target)
	)
	var surviving_troops: Array[Dictionary] = []
	for troop in game.troops:
		if game.troop_system._group_count(troop) > 0:
			surviving_troops.append(troop)
	game.troop_system._set_troops(surviving_troops)
	game.troop_system.combat.targeting.invalidate()
	# Salva só no chão (ver EliteVolley): sem o "toc" de impacto.
	var any_troop := targets.any(func(target) -> bool: return target is Dictionary)
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if any_troop and audio_manager != null and tower_node != null and audio_manager.has_method("play_tower_impact"):
		audio_manager.call("play_tower_impact", str(tower_node.get("tower_audio_id")), core._tower_level(cell))


## Trilha que a tropa agarrada percorre até sumir: o Path2D que o usuário desenhou…
## ver docs/notas/towers__orc_tower.md#bloco-5

## especial do orc ("Entrada da Caverna"): CARGAS por virada, não cooldown
## repetindo a partida inteira (pedido do usuário 2026-09-18). Chamada num
## ritmo de varredura curto (ORC_CAVE_SCAN_INTERVAL, ver tower_state.gd) —
## quem decide se puxa de verdade é o estado de carga abaixo, não o "cooldown"
## que o despacho genérico usa só pra saber quando checar de novo.
## ver docs/notas/towers__orc_tower.md#orc-cave-fire
func _orc_cave_fire(cell: Vector2i, owner: String) -> void:
	var level := core._tower_level(cell)
	var max_charges := int(game.ORC_CAVE_STATS.get(level, game.ORC_CAVE_STATS[1]).get("charges", 1))
	var state: Dictionary = _cave_charge_state.get(cell, {})
	if int(state.get("beat", -1)) != int(game.beat):
		# Virada nova: as cargas recarregam do zero, sem esperar respiro
		# nenhum pra 1ª (pedido do usuário: "no nível 1 não existe cooldown").
		state = {"beat": game.beat, "used": 0, "next_at": 0.0}
	if int(state.get("used", 0)) >= max_charges:
		_cave_charge_state[cell] = state
		return
	if float(game.animation_clock) < float(state.get("next_at", 0.0)):
		_cave_charge_state[cell] = state
		return
	if not _orc_cave_pull_one(cell, owner):
		_cave_charge_state[cell] = state
		return
	state["used"] = int(state.get("used", 0)) + 1
	# Só a PRÓXIMA carga (se sobrar alguma neste nível) espera o respiro —
	# a que acabou de sair não esperou nada.
	state["next_at"] = float(game.animation_clock) + game.ORC_CAVE_SECOND_PULL_DELAY
	_cave_charge_state[cell] = state


## Um puxão: separa UMA tropa do grupo inimigo mais perto da boca e a manda
## pra dentro. Devolve false quando não tinha ninguém no alcance (a rajada
## inteira é abortada nesse caso, incluindo o som e a provocação).
func _orc_cave_pull_one(cell: Vector2i, owner: String) -> bool:
	# A torre pode ter sido destruída/capturada entre um puxão e o outro (o
	# segundo é agendado por tween, ver _orc_cave_fire).
	if game.towers.get(cell, "neutral") != owner or core._is_tower_disabled(cell):
		return false
	var tower_level := core._tower_level(cell)
	# "mouth" = a portinha da caverna: o ÚLTIMO ponto da trilha desenhada na cena (ver…
	# ver docs/notas/towers__orc_tower.md#tower-node-for-path
	var tower_node_for_path := game.tower_nodes.get(cell) as Node2D
	var mouth := OrcCavePath.mouth_position(
		tower_node_for_path, core._tower_root_marker_position(cell, "ENTRADA_CAVE")
	)
	var candidate_indices: Array[int] = []
	for index in game.troops.size():
		var candidate: Dictionary = game.troops[index]
		if candidate.team == owner or game.troop_system._group_count(candidate) <= 0:
			continue
		# A Entrada da Caverna não pode engolir a tropa especial: ela é o
		# bloqueador principal da lane e perder o grupo inteiro para a sucção
		# torna o confronto desproporcional.
		if game.troop_system._troop_slot_of_type(str(candidate.get("type", ""))) == "especial":
			continue
		# A Caverna só agarra tropas do mesmo nível da torre especial.
		if int(candidate.get("visual_level", 1)) != tower_level:
			continue
		if str(candidate.get("outro", "")) != "":
			# Já está sendo puxado por outra rajada (ou por esta mesma célula
			# há pouco) — não rouba o grupo de outra caverna no meio da
			# caminhada.
			continue
		var candidate_pos: Vector2 = game.troop_system._troop_world_position(candidate)
		# O ANEL, não o quadrado cheio (2026-09-11): a caverna é "especial" e
		# nasce CEGA no grid 1, igual às especiais dos outros 3 heróis. Era o
		# único gatilho que ainda media o retângulo inteiro e agarrava tropa
		# colada na boca.
		## ver docs/notas/towers__tower_range_shape.md#cabecalho
		if not core._tower_reaches(cell, candidate_pos):
			continue
		if not TowerVariantEffects.tower_can_target(candidate, game.animation_clock):
			continue
		candidate_indices.append(index)
	var target_index := -1
	var target_distance := INF
	for index in core.dmg.prefer_marching(candidate_indices):
		var candidate_pos: Vector2 = game.troop_system._troop_world_position(game.troops[index])
		var distance := mouth.distance_to(candidate_pos)
		if distance < target_distance:
			target_distance = distance
			target_index = index
	if target_index < 0:
		return false
	# Puff de poeira/pedra na boca — a pista visual IMEDIATA de que a caverna agarrou…
	# ver docs/notas/towers__orc_tower.md#suction
	var suction := ORC_CAVE_SUCTION_EFFECT_SCENE.instantiate() as Node2D
	game.add_child(suction)
	suction.global_position = mouth
	var pulled: Dictionary = game.troops[target_index]
	# Fotografa a posição VISUAL antes de marcar a tropa como entrando na
	# caverna. Em uma lane larga, `lane` é só o id lógico (a altura real mora
	# em `wide_offset`); depois que `outro` recebe "entering_cave", o
	# renderizador passa a usar `lane` diretamente. Se a leitura acontecer
	# depois dessa troca, a tropa salta para o topo da faixa antes de começar
	# o trajeto.
	var from_world: Vector2 = game.troop_system._troop_world_position(pulled)
	var from_cell := Vector2(float(pulled.x), game._troop_visual_row(pulled))
	pulled["outro"] = "entering_cave"
	pulled["outro_started"] = game.animation_clock
	pulled["outro_from_x"] = pulled.x
	pulled["outro_from_lane"] = from_cell.y
	# A tropa não é puxada em linha reta: ela ANDA pela trilha (Path2D) que o usuário…
	# ver docs/notas/towers__orc_tower.md#from-cell
	var curve := OrcCavePath.pull_curve(game, tower_node_for_path, from_cell, from_world)
	if curve == null:
		curve = Curve2D.new()
		curve.bake_interval = 0.05
		curve.add_point(from_cell)
		curve.add_point(Vector2(
			clampf((mouth.x - game.ORIGIN.x) / game.CELL, 0.0, float(game.COLS)),
			(mouth.y - game.ORIGIN.y) / game.CELL,
		))
	pulled["outro_curve"] = curve
	# _move_troops amostra a curva com sample_baked(dist), que anda em VELOCIDADE…
	# ver docs/notas/towers__orc_tower.md#last-point
	var last_point: Vector2 = curve.get_point_position(curve.point_count - 1)
	pulled["outro_target_x"] = last_point.x
	pulled["outro_target_lane"] = last_point.y
	# Duração = COMPRIMENTO da curva / velocidade de marcha (bug 2026-08-21
	# "parece aspirador": tempo fixo virava puxão instantâneo pra quem estava
	# longe). Anda no mesmo TROOP_SPEED da marcha normal.
	pulled["outro_duration"] = maxf(curve.get_baked_length() / game.TROOP_SPEED, 0.001)
	# Sem write-back por índice de propósito: "pulled" é a MESMA referência que já está…
	# ver docs/notas/towers__orc_tower.md#taunt
	var taunt: String = game._pick_taunt(game.ORC_CAVE_TAUNTS, game.last_orc_cave_taunt)
	game.last_orc_cave_taunt = taunt
	game.world_taunts.append({
		"pos": mouth + Vector2(0.0, -20.0),
		"text": taunt,
		"color": game.BLUE if owner == "blue" else game.RED,
		"age": game.HERO_TAUNT_DURATION + game.HERO_TAUNT_DELAY,
	})
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if audio_manager != null and tower_node != null and audio_manager.has_method("play_tower_shot"):
		audio_manager.call("play_tower_shot", str(tower_node.get("tower_audio_id")), core._tower_level(cell))
	return true


## --- Bastião do Orc (melee_base) -------------------------------------- MUDANÇA DE…
## ver docs/notas/towers__orc_tower.md#orc-bastion-fire
func _orc_bastion_fire(cell: Vector2i, owner: String) -> void:
	var level := core._tower_level(cell)
	# Bolha do guarda-costas sai JÁ, na cadência normal da torre (2026-09-18,
	# pedido do usuário: "ta demorando pra dar o buff") — antes só saía dentro
	# de _orc_bastion_release, ou seja, só DEPOIS do windup do escudo terminar
	# E só se houvesse inimigo no alcance pra atacar (`first < 0` abaixo
	# aborta tudo o resto). O próprio try_throw já se protege (1x por virada,
	# scan_interval), então chamar aqui não repete o arremesso.
	# Bolha de guarda-costas DESLIGADA (2026-09-26, pedido do usuário): sem buff no aliado.
	# Totem com braços (2026-09-16): toca o "attack" e o escudo só sai no
	# quadro do arremesso — ver orc_brute_swing.gd. Nível sem o nó "Orc" solta
	# na hora, como sempre.
	# Vira pro inimigo que vai levar o escudo (arte por direção, N1).
	var origin := _orc_bastion_node_origin(cell, level, "Shield")
	var first := _orc_bastion_first_target(cell, owner, origin)
	# Sem alvo no alcance, sem ataque — senão ela fica posando de "attack" pro
	# nada sem parar e nunca descansa em "default" (mesma guarda do soco, ver
	# _orc_brute_punch).
	if first < 0:
		return
	var anim := totem_throw.anim_for_target(origin, game.troop_system._troop_world_position(game.troops[first]))
	var sprite := totem_throw.play_attack(core._tower_level_node(cell), game, cell, level, false, anim)
	totem_throw.await_contact(sprite, _orc_bastion_release.bind(cell, owner, level), game.get_tree(), level)

func _orc_bastion_release(cell: Vector2i, owner: String, level: int) -> void:
	var support_stats: Dictionary = game.TOWER_SUPPORT_STATS.get("melee_base", {}).get(level, {})
	# Um escudo de ataque em todos os níveis. O próprio escudo faz os saltos
	# adicionais definidos em ORC_BASTION_STATS. O escudo está DESENHADO na
	# arte: o "attack" já mostra ele saindo da mão no quadro de contato, e o
	# projétil nasce no marcador "Shield" nesse quadro.
	_orc_bastion_attack(cell, owner, level, support_stats, "Shield")

## Resolve a posição de onde um projétil desta torre deve nascer: o node Area2D…
## ver docs/notas/towers__orc_tower.md#orc-bastion-node-origin
func _orc_bastion_node_origin(cell: Vector2i, level: int, node_name: String) -> Vector2:
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if tower_node == null:
		return game._cell_to_pos(cell)
	var marker := tower_node.get_node_or_null("torre1/Nivel%d/%s" % [level, node_name])
	if marker == null:
		return game._cell_to_pos(cell)
	return (marker as Node2D).global_position

## Ato de DEFESA: veste UM aliado (o do rodízio, ver…
## ver docs/notas/towers__orc_tower.md#orc-bastion-shield
func _orc_bastion_shield(cell: Vector2i, owner: String, level: int, support_stats: Dictionary) -> bool:
	var ally_indices: Array[int] = []
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if troop.team != owner or game.troop_system._group_count(troop) <= 0:
			continue
		if core._tower_reaches(cell, game.troop_system._troop_world_position(troop)):
			ally_indices.append(index)
	if ally_indices.is_empty():
		return false
	var target_index: int = core.support._pick_round_robin_ally(cell, ally_indices)
	var ally: Dictionary = game.troops[target_index]
	core.support._apply_armor_buff(ally, support_stats, cell)
	game.troops[target_index] = ally
	var ally_position: Vector2 = game.troop_system._troop_world_position(ally)
	var origin := _orc_bastion_node_origin(cell, level, "Armor")
	# _fire_armor_toss_projectile (2026-09-02, não o _fire_shield_projectile
	# genérico) — pedido do usuário: a armadura é ARREMESSADA (arco + tumba
	# leve), não gira que nem o escudo.
	core.support._fire_armor_toss_projectile(cell, origin, ally_position, true, Callable(), _orc_bastion_support_scene(cell, level))
	return true

## A skin do armor vem do Inspector da torre, UMA POR NÍVEL…
## ver docs/notas/towers__orc_tower.md#orc-bastion-support-scene
func _orc_bastion_support_scene(cell: Vector2i, level: int) -> PackedScene:
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if tower_node == null:
		return null
	var per_level := tower_node.get("support_projectile_scene_level_%d" % level) as PackedScene
	if per_level != null:
		return per_level
	return tower_node.get("support_projectile_scene") as PackedScene

## Quem leva o primeiro escudo: o inimigo mais perto de `origin` no alcance
## (marchando primeiro), ou -1. Usado pelo disparo (virar a arte) e pelo golpe.
func _orc_bastion_first_target(cell: Vector2i, owner: String, origin: Vector2) -> int:
	var first_candidates: Array[int] = []
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if troop.team == owner or game.troop_system._group_count(troop) <= 0:
			continue
		if str(troop.get("outro", "")) != "":
			continue
		if not core._tower_reaches(cell, game.troop_system._troop_world_position(troop)):
			continue
		if not TowerVariantEffects.tower_can_target(troop, game.animation_clock):
			continue
		first_candidates.append(index)
	var first_index := -1
	var first_distance := INF
	for index in core.dmg.prefer_marching(first_candidates):
		var distance := origin.distance_to(game.troop_system._troop_world_position(game.troops[index]))
		if distance < first_distance:
			first_distance = distance
			first_index = index
	return first_index

## Ato de ATAQUE: acha o inimigo mais perto no alcance da torre (a partir do node…
## ver docs/notas/towers__orc_tower.md#orc-bastion-attack
func _orc_bastion_attack(cell: Vector2i, owner: String, level: int, support_stats: Dictionary, shield_node: String) -> bool:
	# O dano do Bastião do Orc vem de game.ORC_BASTION_STATS (2026-08-30) e só cai no…
	# ver docs/notas/towers__orc_tower.md#bastion-stats
	var bastion_stats: Dictionary = game.ORC_BASTION_STATS.get(level, game.ORC_BASTION_STATS[1])
	var damage := int(bastion_stats.get("ricochet_damage", support_stats.get("ricochet_damage", 0)))
	var origin := _orc_bastion_node_origin(cell, level, shield_node)
	var first_index := _orc_bastion_first_target(cell, owner, origin)
	if first_index < 0:
		return false
	var ricochets := int(bastion_stats.get("ricochets", 1))
	# Alcance do salto por nível (2026-09-18, pedido do usuário: "range mto
	# curto") — cresce 1 grid por nível a partir do 2 (ver ORC_BASTION_STATS).
	var ricochet_range: float = float(bastion_stats.get("ricochet_range", 1.0)) * game.CELL
	var chain: Array[int] = [first_index]
	# Cada salto parte de ONDE O ESCUDO PAROU, não da torre: só entra na conta quem está…
	# ver docs/notas/towers__orc_tower.md#bloco-19
	for _hop in ricochets:
		var last_position: Vector2 = game.troop_system._troop_world_position(game.troops[chain[chain.size() - 1]])
		var candidates: Array[int] = []
		for index in game.troops.size():
			var troop: Dictionary = game.troops[index]
			if troop.team == owner or game.troop_system._group_count(troop) <= 0 or chain.has(index):
				continue
			if last_position.distance_to(game.troop_system._troop_world_position(troop)) <= ricochet_range:
				candidates.append(index)
		if candidates.is_empty():
			break
		candidates = core.dmg.prefer_marching(candidates)
		# Prefere o mais DISTANTE de onde o escudo pousou (2026-09-18, pedido do
		# usuário: "dar preferência a inimigos distantes invés de perto") — o
		# salto espalha o golpe pelo grupo em vez de bater sempre no vizinho.
		var farthest_index := candidates[0]
		var farthest_distance := -1.0
		for index in candidates:
			var distance := last_position.distance_to(game.troop_system._troop_world_position(game.troops[index]))
			if distance > farthest_distance:
				farthest_distance = distance
				farthest_index = index
		chain.append(farthest_index)
	# Posições capturadas antes do dano: um grupo que morre no primeiro salto
	# some de game.troops e o voo dos saltos seguintes ficaria sem de onde
	# partir.
	var hop_positions: Array[Vector2] = []
	# As VÍTIMAS de cada salto, na mesma ordem das posições.
	# ver docs/notas/towers__orc_tower.md#hop-victims
	var hop_victims: Array[Dictionary] = []
	for index in chain:
		hop_positions.append(game.troop_system._troop_world_position(game.troops[index]))
		hop_victims.append(game.troops[index])
	_orc_bastion_fly(cell, origin, hop_positions, hop_victims, damage, 0, _orc_bastion_shield_scene(cell, shield_node))
	return true

## A cena do escudo de ATAQUE vem do Inspector da torre (ver tower.gd): "Shield" usa o…
## ver docs/notas/towers__orc_tower.md#orc-bastion-shield-scene
func _orc_bastion_shield_scene(cell: Vector2i, shield_node: String) -> PackedScene:
	if shield_node != "Shield2":
		return null
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if tower_node == null:
		return null
	return tower_node.get("level_3_projectile_scene_2") as PackedScene

## Anima uma perna do voo e agenda a próxima pro momento em que esta pousar (mesmo…
## ver docs/notas/towers__orc_tower.md#orc-bastion-fly
func _orc_bastion_fly(cell: Vector2i, source_position: Vector2, hop_positions: Array[Vector2], hop_victims: Array[Dictionary], damage: int, hop_index: int, scene_override: PackedScene = null) -> void:
	if hop_index >= hop_positions.size():
		return
	var target_position: Vector2 = hop_positions[hop_index]
	var target_troop: Dictionary = hop_victims[hop_index] if hop_index < hop_victims.size() else {}
	# O alvo pode entrar ou sair de combate enquanto o escudo voa. A decisão
	# do stagger é feita no impacto e compartilhada com o visual que roda logo
	# depois, mantendo os dois sincronizados.
	var impact_state := {"stagger_seconds": 0.0}
	var on_arrival := Callable(self, "_orc_bastion_land").bind(cell, target_position, target_troop, hop_positions, hop_victims, damage, hop_index, scene_override, impact_state)
	var on_landed_visual := Callable(self, "_orc_bastion_shield_glow_hold").bind(impact_state)
	core.support._fire_shield_projectile(cell, source_position, target_position, hop_index == 0, on_arrival, scene_override, target_troop, on_landed_visual)


## Pouso de uma perna: o golpe daquele salto + a partida da perna seguinte.

func _orc_bastion_land(cell: Vector2i, landing_position: Vector2, target_troop: Dictionary, hop_positions: Array[Vector2], hop_victims: Array[Dictionary], damage: int, hop_index: int, scene_override: PackedScene = null, impact_state: Dictionary = {}) -> void:
	if not target_troop.is_empty() and game.troop_system._group_count(target_troop) > 0:
		landing_position = game.troop_system._troop_world_position(target_troop)
	if hop_index < hop_victims.size():
		var victim: Dictionary = hop_victims[hop_index]
		core._apply_tower_hit(victim, damage, cell)
		# STAGGER: só fora de combate e contra alvo do mesmo nível da torre ou mais…
		# ver docs/notas/towers__orc_tower.md#orc-bastion-stagger
		var stagger_seconds := _orc_bastion_stagger_seconds(cell, victim)
		impact_state["stagger_seconds"] = stagger_seconds
		if stagger_seconds > 0.0 and game.troop_system._group_count(victim) > 0:
			TroopHitStop.freeze(victim, game.animation_clock, stagger_seconds)
	_orc_bastion_fly(cell, landing_position, hop_positions, hop_victims, damage, hop_index + 1, scene_override)

## Em combate ou com nível maior que o da torre: sem stagger, só o hurt de sempre.
## ver docs/notas/towers__orc_tower.md#orc-bastion-stagger
func _orc_bastion_stagger_seconds(cell: Vector2i, target_troop: Dictionary) -> float:
	if target_troop.is_empty() or game.troop_system._group_count(target_troop) <= 0:
		return 0.0
	# Não interrompe o ataque de uma tropa presa num 1x1. _is_pinned usa o
	# carimbo refreshed pela marcha e uma pequena tolerância ao fim da briga.
	if core.dmg._is_pinned(target_troop):
		return 0.0
	var level := core._tower_level(cell)
	if int(target_troop.get("visual_level", 1)) > level:
		return 0.0
	return ORC_BASTION_STAGGER_TUNING.seconds_for_level(level)

## O escudo já chegou (a viagem terminou): em vez de sumir na hora, ele acende…
## ver docs/notas/towers__orc_tower.md#orc-bastion-stagger
func _orc_bastion_shield_glow_hold(projectile: Node2D, impact_state: Dictionary) -> void:
	if not is_instance_valid(projectile):
		return
	var hold_seconds := float(impact_state.get("stagger_seconds", 0.0))
	if hold_seconds <= 0.0:
		projectile.queue_free()
		return
	var base_modulate: Color = projectile.modulate
	var glow := base_modulate * ORC_BASTION_STAGGER_TUNING.glow_intensity
	glow.a = base_modulate.a
	projectile.modulate = glow
	var tween := game.create_tween()
	tween.tween_property(projectile, "modulate", base_modulate, hold_seconds)
	tween.tween_callback(projectile.queue_free)


## --- Alcance do Orc (Gnoll de Pedra) ----------------------------------- Pedido do…
## ver docs/notas/towers__orc_tower.md#orc-boulder-scene
const ORC_BOULDER_SCENE := preload("res://scenes/Projectiles/Projectile_Pedregulho.tscn")
const ORC_BOULDER_TRAVEL_TIME := 0.6
const ORC_BOULDER_ARC_HEIGHT := 40.0
## Marcador ÚNICO de onde a pedra sai, em torre1/NivelX (2026-09-14: um pedregulho só…
## ver docs/notas/towers__orc_tower.md#orc-boulder-marker-name
const ORC_BOULDER_MARKER_NAME := "Tiro_Esquerda"
## "Só lança quando o Golem tiver no sétimo frame de animação" (pedido do usuário)…
## ver docs/notas/towers__orc_tower.md#orc-boulder-release-frame
const ORC_BOULDER_RELEASE_FRAME := 6
## Se por algum motivo o frame 6 nunca disparar (animação sem esse frame, sprite sem…
## ver docs/notas/towers__orc_tower.md#orc-boulder-release-timeout
const ORC_BOULDER_RELEASE_TIMEOUT := 1.2
## 2026-08-31: a Torre_Orc_Alcance voltou a ser SINGLE-TARGET (usuário achou o dano em…
## ver docs/notas/towers__orc_tower.md#bloco-27

## Dano CHEIO da tabela genérica de torre "alcance" na única pedra (ver nota).
## ver docs/notas/towers__orc_tower.md#orc-boulder-damage-per-rock
func _orc_boulder_damage_per_rock(cell: Vector2i) -> int:
	return int(core._tower_stats(cell).get("damage", 1))

func _orc_boulder_fire(cell: Vector2i, owner: String) -> void:
	var origin: Vector2 = game._cell_to_pos(cell)
	var damage := _orc_boulder_damage_per_rock(cell)
	var target := _orc_boulder_target(cell, origin, owner)
	if target.is_empty():
		return
	var level_node := core._tower_level_node(cell)
	var marker: Node2D = null
	if level_node != null:
		# Sem o marcador na cena a pedra cai no centro da célula (ver shot_origin).
		marker = level_node.get_node_or_null(ORC_BOULDER_MARKER_NAME) as Node2D
	var shooter := core._tower_take_shooter(cell)
	var aim_position: Vector2 = game.troop_system._troop_world_position(target)
	core._play_tower_shooter_attack(shooter, aim_position, core._tower_level(cell), cell)
	var body := shooter.get("body") as Node2D
	var sprite: AnimatedSprite2D = null
	if body != null:
		sprite = body.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	# Passe o instance_id em vez do nó: Callable.bind mantém uma referência tipada,
	# e o callback pode falhar antes de entrar na função se a torre for destruída.
	var marker_id := marker.get_instance_id() if is_instance_valid(marker) else 0
	var release := Callable(self, "_orc_boulder_release").bind(cell, origin, marker_id, target, damage, owner)
	_orc_boulder_await_release_frame(sprite, release)

## Espera o Golem chegar no frame 6 (7º) da animação de ataque que…
## ver docs/notas/towers__orc_tower.md#orc-boulder-await-release-frame
func _orc_boulder_await_release_frame(sprite: AnimatedSprite2D, release: Callable) -> void:
	if sprite == null or sprite.sprite_frames == null:
		release.call()
		return
	if sprite.frame >= ORC_BOULDER_RELEASE_FRAME:
		release.call()
		return
	var handler: Callable
	var timeout: SceneTreeTimer = game.get_tree().create_timer(ORC_BOULDER_RELEASE_TIMEOUT)
	var fired := [false]
	handler = func() -> void:
		if fired[0]:
			return
		# O sprite pode ter sido liberado no meio da animacao (torre destruida,
		# nivel trocado) — no Godot 4 a referencia vira null. Solta o pedregulho
		# na hora em vez de estourar em `sprite.frame_changed`.
		if not is_instance_valid(sprite):
			fired[0] = true
			release.call()
			return
		if sprite.frame < ORC_BOULDER_RELEASE_FRAME:
			return
		fired[0] = true
		if sprite.frame_changed.is_connected(handler):
			sprite.frame_changed.disconnect(handler)
		release.call()
	sprite.frame_changed.connect(handler)
	timeout.timeout.connect(func() -> void:
		if fired[0]:
			return
		fired[0] = true
		if is_instance_valid(sprite) and sprite.frame_changed.is_connected(handler):
			sprite.frame_changed.disconnect(handler)
		release.call()
	)

## UM alvo: o inimigo mais perto no alcance (2026-09-14, pedido do usuário "tem q ser…
## ver docs/notas/towers__orc_tower.md#orc-boulder-target
func _orc_boulder_target(cell: Vector2i, origin: Vector2, owner: String) -> Dictionary:
	var candidates: Array[Dictionary] = []
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if troop.team == owner or game.troop_system._group_count(troop) <= 0:
			continue
		# Sendo puxado pra dentro da Entrada da Caverna (ver _orc_cave_pull_one…
		# ver docs/notas/towers__orc_tower.md#bloco-30
		if str(troop.get("outro", "")) != "":
			continue
		if not core._tower_reaches(cell, game.troop_system._troop_world_position(troop)):
			continue
		if not TowerVariantEffects.tower_can_target(troop, game.animation_clock):
			continue
		candidates.append(troop)
	candidates = core.dmg.prefer_marching_troops(candidates)
	var best: Dictionary = {}
	var best_distance := INF
	for troop in candidates:
		var troop_position: Vector2 = game.troop_system._troop_world_position(troop)
		var distance := origin.distance_to(troop_position)
		if distance < best_distance:
			best_distance = distance
			best = troop
	return best

## O soltar de verdade: UM pedregulho, do marcador (ou do centro da célula quando a
## cena não tem o nó), mirando o alvo escolhido no disparo.
func _orc_boulder_release(cell: Vector2i, origin: Vector2, marker_id: int, target: Dictionary, damage: int, owner: String) -> void:
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_gnoll_boulder_throw"):
		audio_manager.call("play_gnoll_boulder_throw")
	# O marcador pode ter sido liberado entre o disparo e o frame de soltura
	# (torre destruída/nível trocado no meio da animação).
	var marker := instance_from_id(marker_id) as Node2D if marker_id != 0 else null
	var shot_origin: Vector2 = marker.global_position if is_instance_valid(marker) else origin
	var target_position: Vector2 = game.troop_system._troop_world_position(target)
	var projectile := ORC_BOULDER_SCENE.instantiate() as Node2D
	if projectile == null:
		_apply_orc_boulder_hit(cell, target, damage, owner)
		return
	projectile.position = shot_origin
	PROJECTILE_VISUAL_DEPTH.set_below_actors(projectile)
	game.add_child(projectile)
	if game.net_match != null:
		game.net_match.record_projectile(ORC_BOULDER_SCENE.resource_path, shot_origin, target_position, 1, int(target.get("net_id", 0)))
	var tween := game.create_tween()
	if TOWER_PROJECTILE_FLIGHT._should_home(projectile, target, game):
		tween.tween_method(_step_orc_boulder_homing.bind(projectile, shot_origin, target_position, target), 0.0, 1.0, ORC_BOULDER_TRAVEL_TIME)
	else:
		tween.tween_method(_step_orc_boulder_arc.bind(projectile, shot_origin, target_position), 0.0, 1.0, ORC_BOULDER_TRAVEL_TIME)
	tween.tween_callback(_land_orc_boulder.bind(cell, projectile, target, damage, owner))

## Mesma curva de _step_boulder_arc (troop_abilities.gd): reto no chão (lerp)
## + arco de seno por cima, girando no ar.
func _step_orc_boulder_arc(t: float, projectile: Node2D, source_position: Vector2, target_position: Vector2) -> void:
	if not is_instance_valid(projectile):
		return
	var flat := source_position.lerp(target_position, t)
	var arc := sin(t * PI) * ORC_BOULDER_ARC_HEIGHT
	projectile.position = flat - Vector2(0.0, arc)
	projectile.rotation = t * TAU * 2.0

func _step_orc_boulder_homing(t: float, projectile: Node2D, source_position: Vector2, fallback_position: Vector2, target: Dictionary) -> void:
	if not is_instance_valid(projectile):
		return
	var target_position := TOWER_PROJECTILE_FLIGHT._homing_target_position(projectile, fallback_position, target, game.troop_system, t >= 1.0)
	var flat := source_position.lerp(target_position, t)
	projectile.position = flat - Vector2(0.0, sin(t * PI) * ORC_BOULDER_ARC_HEIGHT)
	projectile.rotation = t * TAU * 2.0

## Pouso: a pedra some, estoura a terra (game.ORC_BOULDER_IMPACT_SCENE), toca o baque…
## ver docs/notas/towers__orc_tower.md#land-orc-boulder
func _land_orc_boulder(cell: Vector2i, projectile: Node2D, target: Dictionary, damage: int, owner: String) -> void:
	if is_instance_valid(projectile):
		var effect := game.ORC_BOULDER_IMPACT_SCENE.instantiate() as Node2D
		if effect != null:
			effect.position = projectile.position
			effect.z_index = 1
			game.add_child(effect)
		projectile.queue_free()
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_gnoll_boulder_impact"):
		audio_manager.call("play_gnoll_boulder_impact")
	_apply_orc_boulder_hit(cell, target, damage, owner)

## Golpe do pedregulho: só o grupo mirado leva o dano (single-target desde
## 2026-08-31). `owner`/`landing_position` já não são usados, mas a assinatura
## fica simples e o alvo é revalidado por core._apply_tower_hit.
func _apply_orc_boulder_hit(cell: Vector2i, target: Dictionary, damage: int, owner: String) -> void:
	if game.troop_system._group_count(target) <= 0 or target.get("team", "") == owner:
		return
	core._apply_tower_hit(target, damage, cell)
