extends RefCounted
class_name InfernalTower
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")
## Chicotes 1/2/3 cadenciados da MeleeBase — ver infernal_altar_whips.gd.
const InfernalAltarWhips := preload("res://scripts/towers/infernal_altar_whips.gd")
## infernal_tower.gd — habilidades do Infernal e implementação do Olho do
## Beholder usado pela especial do Vampire, tiradas de tower_system.gd no split de 2026-08-24
## (o arquivo tinha passado de 2200 linhas, ver REFACTOR_NOTES.md).
## ⚠ DONO ATUAL (troca de 2026-08-27, confirmada 2026-09-08): o Olho do
## Beholder deste arquivo (VAMPIRE_BEHOLDER_*, _vampire_beholder_fire) é a
## torre ESPECIAL da **VELARA (vampire)**, não do Infernal. A especial do
## Infernal gera Lich pelo roster; sua implementação visual é o Núcleo de
## Runas, que fica no módulo vampire_tower.gd.
## ver docs/notas/towers__infernal_tower.md#cabecalho
var game: Node2D
var core: TowerSystem
## Efeito de "carregando" (BeholderChargeEffect.tscn) que fica aceso no olho enquanto…
## ver docs/notas/towers__infernal_tower.md#beholder-charge-fx
var _beholder_charge_fx: Dictionary = {}
## Quanto falta pra torre voltar a escanear depois de um cast (acertando ou errando)…
## ver docs/notas/towers__infernal_tower.md#beholder-rest-remaining
var _beholder_rest_remaining: Dictionary = {}
## Busca de alvo do Beholder (independente da fila de disparos das torres).
## ver docs/notas/towers__infernal_tower.md#infernal-beholder-scan
var _beholder_scan_next_at: Dictionary = {}
const VAMPIRE_BEHOLDER_SCAN_INTERVAL := 0.1

## Sopro de dragão do Diabrete (Torre_Infernal_Alcance), ver _infernal_imp_fire…
## ver docs/notas/towers__infernal_tower.md#infernal-dragon-breath-scene
const INFERNAL_DRAGON_BREATH_SCENE := preload("res://scenes/Projectiles/InfernalDragonBreath.tscn")
## Cerimônia das mãos (2026-09-05, arte nova da torre — duas mãos demoníacas em chamas…
## ver docs/notas/towers__infernal_tower.md#infernal-hand-charge-scene
const INFERNAL_HAND_CHARGE_SCENE := preload("res://scenes/effects/InfernalHandCharge.tscn")
const INFERNAL_HAND_CHARGE_TUNING: InfernalHandChargeTuning = preload("res://tuning/infernal_hand_charge_tuning.tres")
const InfernalRangeHandAnimatorRef := preload("res://scripts/towers/infernal_range_hand_animator.gd")
## O dano acerta pouco depois do sopro nascer, não no mesmo frame — dá tempo
## do cone visualmente alcançar o alvo antes do golpe "acontecer", sem impor
## o preço de esperar um projétil inteiro viajar.
const INFERNAL_DRAGON_BREATH_HIT_DELAY := 0.12
## Bola de fogo da Alcance (substituiu o sopro em 2026-09-17; o sopro ficou só no ultimate).
## ver docs/notas/projectiles__infernal_fireball.md
const INFERNAL_FIREBALL_SCENE := preload("res://scenes/Projectiles/Projectile_Infernal_Alcance_Bola.tscn")
const INFERNAL_FIREBALL_TUNING: InfernalFireballTuning = preload("res://tuning/infernal_fireball_tuning.tres")

## Feixe sustentado do Beholder da especial do Vampire (Torre_Vampire_Especial + o kamehameha, ver…
## ver docs/notas/towers__infernal_tower.md#infernal-beholder-beam-ticks-by-level
const VAMPIRE_BEHOLDER_BEAM_TICKS_BY_LEVEL := {1: 3, 2: 6, 3: 9}
## Dano TOTAL do feixe por alvo, por rajada — fatiado entre os ticks acima.
## ver docs/notas/towers__infernal_tower.md#infernal-beholder-beam-total-by-level
const VAMPIRE_BEHOLDER_BEAM_TOTAL_BY_LEVEL := {1: 12, 2: 18, 3: 24}
const VAMPIRE_BEHOLDER_BEAM_TICK_INTERVAL := 0.18
## Quantos kamehamehas a rajada solta por nível (pedido do usuário 2026-09-18:
## "nível 1 solta apenas um kamehameha, nível 2 solta 2, nível 3 solta 3") —
## cada um mira um inimigo diferente (o mais próximo primeiro) e sai em
## CADÊNCIA, não junto (ver VAMPIRE_BEHOLDER_SHOT_STAGGER_INTERVAL).
## ver docs/notas/towers__infernal_tower.md#infernal-beholder-max-targets-by-level
const VAMPIRE_BEHOLDER_MAX_TARGETS_BY_LEVEL := {1: 1, 2: 2, 3: 3}
## Intervalo entre um kamehameha e o próximo da mesma rajada (pedido do
## usuário 2026-09-18: "solta 1, espera meio segundo, solta outro...").
const VAMPIRE_BEHOLDER_SHOT_STAGGER_INTERVAL := 0.5
## A cena de impacto cresce um pouco por nível — mesmo pedido, reforça
## visualmente que o nível 3 é mais "evento" que o nível 1.
const VAMPIRE_BEHOLDER_IMPACT_SCALE_BY_LEVEL := {1: 1.0, 2: 1.25, 3: 1.5}
## Pedido do usuário 2026-08-28: "triplica o dano e triplica o cooldown" do kamehameha…
## ver docs/notas/towers__infernal_tower.md#infernal-beholder-cooldown-multiplier
const VAMPIRE_BEHOLDER_COOLDOWN_MULTIPLIER := 3.0
## A elipse achatada do Olho do Beholder (2026-08-29…
## ver docs/notas/towers__infernal_tower.md#bloco-11

## Bug 2026-08-28 ("o inimigo passou reto e ela nem atirou"): a carga usava o cooldown…
## ver docs/notas/towers__infernal_tower.md#infernal-beholder-cast-duration
const VAMPIRE_BEHOLDER_CAST_DURATION := 1.5
## Cena do olho "carregando" o kamehameha durante o cooldown (novo, 2026-08-28): nasce…
## ver docs/notas/towers__infernal_tower.md#beholder-charge-effect-scene
const BEHOLDER_CHARGE_EFFECT_SCENE := preload("res://scenes/Projectiles/BeholderChargeEffect.tscn")

## Tuning da poça de lava da Fornalha (raio, prazo, aparência, quantos anéis a
## mira procura) — ver res://tuning/infernal_cauldron_pool_tuning.tres.
const POOL_TUNING: InfernalCauldronPoolTuning = preload("res://tuning/infernal_cauldron_pool_tuning.tres")
const CAULDRON_IMPACT := preload("res://scripts/towers/infernal_cauldron_impact.gd")

## As poças de lava vivas no chão (host). Módulo à parte pra não inchar este
## arquivo — ver infernal_cauldron_pools.gd. O passo por frame dele é chamado
## por TowerCombat._update_tower_attacks, ao lado de _update_vampire_beholder_casts.
var cauldron_pools: InfernalCauldronPools
var ranged_hand_animator: InfernalRangeHandAnimator

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system
	cauldron_pools = InfernalCauldronPools.new(match_node, tower_system)
	ranged_hand_animator = InfernalRangeHandAnimatorRef.new()


## De onde o fogo do Diabrete sai de verdade.
## ver docs/notas/towers__infernal_tower.md#infernal-shot-origin
func _infernal_shot_origin(cell: Vector2i, marker_name: String) -> Vector2:
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if tower_node == null:
		return game._cell_to_pos(cell)
	var marker := tower_node.get_node_or_null("torre1/%s" % marker_name) as Node2D
	if marker == null:
		marker = tower_node.get_node_or_null("torre1/Nivel%d/%s" % [core._tower_level(cell), marker_name]) as Node2D
	# As mãos da Torre Infernal de Alcance ficam dentro dos nós laterais do
	# nível (`NivelN/esquerda/MaoEsquerda` e `NivelN/Direita/Mao Direita`).
	# Sem esses caminhos, os dois marcadores falham e retornam o centro da torre;
	# isso fazia o ataque pular a carga visual e a animação das mãos.
	if marker == null:
		var nested_path := ""
		match marker_name:
			"MaoEsquerda":
				nested_path = "torre1/Nivel%d/esquerda/MaoEsquerda" % core._tower_level(cell)
			"Mao Direita":
				nested_path = "torre1/Nivel%d/Direita/Mao Direita" % core._tower_level(cell)
		if not nested_path.is_empty():
			marker = tower_node.get_node_or_null(nested_path) as Node2D
	if marker == null:
		for level in range(1, 4):
			marker = tower_node.get_node_or_null("torre1/Nivel%d/%s" % [level, marker_name]) as Node2D
			if marker != null:
				break
	# Sem "torre1" (2026-08-27, ver Torre_Infernal_MeleeEspecial.tscn — a Fornalha…
	# ver docs/notas/towers__infernal_tower.md#bloco-15
	if marker == null:
		marker = tower_node.get_node_or_null(marker_name) as Node2D
	if marker == null:
		marker = tower_node.get_node_or_null("Nivel%d/%s" % [core._tower_level(cell), marker_name]) as Node2D
	if marker == null:
		for level in range(1, 4):
			marker = tower_node.get_node_or_null("Nivel%d/%s" % [level, marker_name]) as Node2D
			if marker != null:
				break
	if marker == null:
		return game._cell_to_pos(cell)
	for child in marker.get_children():
		var shape := child as CollisionShape2D
		if shape != null:
			return shape.global_position
	return marker.global_position


## Rajada da Fornalha de Ossos (infernal, melee_especial).
## ver docs/notas/towers__infernal_tower.md#infernal-cauldron-fire
func _infernal_cauldron_fire(cell: Vector2i, owner: String) -> void:
	var level_stats: Dictionary = game.INFERNAL_CAULDRON_STATS.get(core._tower_level(cell), game.INFERNAL_CAULDRON_STATS[1])
	var shot_count: int = int(level_stats.get("shots", 1))
	# O LEQUE (2026-09-11): uma borbulha pra CADA inimigo da janela da elite, em
	# vez de um número fixo por nível — ver TowerDamage._elite_targets.
	if TowerDamage.BASELINE.elite_hits_all:
		shot_count = maxi(shot_count, core._elite_targets(cell, owner).size())
	# SALVA CHEIA (ver EliteVolley): o teto do nível sai sempre; o que sobra dos
	# inimigos cai em célula aleatória da própria lane (a poça fere quem pisar).
	if EliteVolley.enabled():
		shot_count = maxi(shot_count, EliteVolley.size_for(core, cell))
	var target_cells := _cauldron_target_cells(cell, owner, shot_count)
	if EliteVolley.enabled():
		for attempt in shot_count * 4:
			if target_cells.size() >= shot_count:
				break
			_cauldron_try_cell(cell, EliteVolley.random_cell(core, cell), target_cells, shot_count, attempt >= shot_count * 3)
	if target_cells.is_empty():
		return
	_infernal_cauldron_cultist_pray(cell)
	# EM LEQUE (ver EliteFanCadence). Era um passo FIXO
	# (INFERNAL_CAULDRON_SHOT_STAGGER, 0,35s), que com o teto de 9 alvos do
	# nível 3 esticava a salva pra 2,8s — mais que a recarga inteira.
	EliteFanCadence.fire(game, core, cell, owner, target_cells, func(target_cell) -> void:
		_infernal_cauldron_shot(cell, owner, target_cell)
	)


## Toca "down_pray" no Cultista do nível visível (se a cena tiver o nó) e agenda a…
## ver docs/notas/towers__infernal_tower.md#infernal-cauldron-cultist-pray
func _infernal_cauldron_cultist_pray(cell: Vector2i) -> void:
	var level_node := core._tower_level_node(cell)
	var cultist := level_node.get_node_or_null("Cultista") as AnimatedSprite2D if level_node != null else null
	if cultist == null or cultist.sprite_frames == null:
		return
	if cultist.sprite_frames.has_animation("down_pray"):
		cultist.frame = 0
		cultist.play("down_pray")
		core._record_tower_attack_animation(cell, cultist, "down_pray", "down_idle")
	var reset_timer := game.get_tree().create_timer(game.INFERNAL_CAULDRON_PRAY_DURATION)
	reset_timer.timeout.connect(func():
		if is_instance_valid(cultist) and cultist.sprite_frames.has_animation("down_idle"):
			cultist.play("down_idle")
	)


## Escolhe ATÉ `count` células DISTINTAS pra rajada alagar, em ordem de prioridade.
## ver docs/notas/towers__infernal_tower.md#cauldron-target-cells
func _cauldron_target_cells(cell: Vector2i, owner: String, count: int) -> Array[Vector2i]:
	var chosen: Array[Vector2i] = []
	if count <= 0:
		return chosen
	var enemies := core._enemy_indices_in_tower_range(cell, owner)
	if enemies.is_empty():
		return chosen
	var anchors: Array[Vector2i] = []
	for index in enemies:
		var troop: Dictionary = game.troops[index]
		var anchor := Vector2i(roundi(float(troop.get("x", 0.0))), roundi(game._troop_visual_row(troop)))
		if not anchors.has(anchor):
			anchors.append(anchor)
		_cauldron_try_cell(cell, anchor, chosen, count)
		if chosen.size() >= count:
			return chosen
	for ring in range(1, maxi(1, POOL_TUNING.spread_search_rings) + 1):
		for anchor in anchors:
			for offset in _cauldron_ring_offsets(ring):
				_cauldron_try_cell(cell, anchor + offset, chosen, count)
				if chosen.size() >= count:
					return chosen
	# ÚLTIMO RECURSO: todo grid ao alcance já está molhado e a torre não achou NENHUM…
	# ver docs/notas/towers__infernal_tower.md#bloco-19
	if chosen.is_empty():
		for anchor in anchors:
			_cauldron_try_cell(cell, anchor, chosen, count, true)
			if chosen.size() >= count:
				break
	return chosen


## Aceita a candidata na lista, ou não faz nada. Todos os "não" desta função
## são o que garante a promessa de célula distinta.
func _cauldron_try_cell(tower_cell: Vector2i, candidate: Vector2i, chosen: Array[Vector2i], count: int, allow_wet: bool = false) -> void:
	if chosen.size() >= count or chosen.has(candidate):
		return
	if not game._valid_cell(candidate):
		return
	# SÓ CHÃO DE ANDAR (2026-09-05, pedido do usuário com print: "faça com que não ataque…
	# ver docs/notas/towers__infernal_tower.md#bloco-20
	if not game._is_lane_row(candidate.y):
		return
	if not core._tower_reaches(tower_cell, game._cell_to_pos(candidate)):
		return
	if not allow_wet and not POOL_TUNING.allow_overlapping_pools and cauldron_pools.has_pool_at(candidate):
		return
	chosen.append(candidate)


## As células a exatamente `ring` de distância de Chebyshev (a "casca" do quadrado)…
## ver docs/notas/towers__infernal_tower.md#cauldron-ring-offsets
func _cauldron_ring_offsets(ring: int) -> Array[Vector2i]:
	var offsets: Array[Vector2i] = []
	for dy in range(-ring, ring + 1):
		for dx in range(-ring, ring + 1):
			if maxi(absi(dx), absi(dy)) == ring:
				offsets.append(Vector2i(dx, dy))
	offsets.sort_custom(func(a, b): return Vector2(a).length_squared() < Vector2(b).length_squared())
	return offsets


## Uma borbulha da rajada, arremessada na CÉLULA escolhida.
## ver docs/notas/towers__infernal_tower.md#infernal-cauldron-shot
func _infernal_cauldron_shot(cell: Vector2i, owner: String, target_cell: Vector2i) -> void:
	if game.towers.get(cell, "neutral") != owner or core._is_tower_disabled(cell):
		return
	var shot_origin: Vector2 = _infernal_shot_origin(cell, "Tiro1")
	core._fire_tower_projectile(
		cell,
		shot_origin,
		game._cell_to_pos(target_cell),
		0,
		game.infernal_cauldron_projectile_scene(),
		_infernal_cauldron_land.bind(cell, owner, target_cell),
	)


## O "plop" da borbulha no chão.
## ver docs/notas/towers__infernal_tower.md#infernal-cauldron-land
func _infernal_cauldron_land(cell: Vector2i, owner: String, target_cell: Vector2i) -> void:
	cauldron_pools.spawn(target_cell, game._cell_to_pos(target_cell), owner, cell)
	var hit := TowerProjectileFlight.hits_someone(game, owner, {}, game._cell_to_pos(target_cell))
	CAULDRON_IMPACT.hit(game, core, cell, owner, target_cell, POOL_TUNING.impact_radius)
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if hit and audio_manager != null and tower_node != null and audio_manager.has_method("play_tower_impact"):
		audio_manager.call("play_tower_impact", str(tower_node.get("tower_audio_id")), core._tower_level(cell))


## "Altar do Demônio" (game.INFERNAL_ALTAR_STATS): melee_base do infernal quando…
## ver docs/notas/towers__infernal_tower.md#infernal-altar-fire
func _infernal_altar_fire(cell: Vector2i, owner: String) -> void:
	# CHICOTES POR NÍVEL (2026-09-16): 1/2/3 golpes cadenciados na recarga,
	# ver infernal_altar_whips.gd.
	InfernalAltarWhips.fire(game, core, cell, owner, _infernal_altar_lash.bind(cell, owner))


## Um golpe do Altar (um chicote). `share` = fatia da pancada da régua.
func _infernal_altar_lash(share: float, cell: Vector2i, owner: String) -> void:
	# _tower_origin e não _cell_to_pos: a torre pode estar marchando (TowerMarch).
	var origin: Vector2 = core._tower_origin(cell)
	# O projétil sai do marcador "Tiro1" desenhado na cena (torre1/NivelX/
	# Tiro1), não do centro da célula — `origin` continua sendo o centro,
	# usado só pra medir alcance/distância acima.
	var shot_origin: Vector2 = core._vampire_marker_position(cell, "Tiro1")
	var level_stats: Dictionary = game.INFERNAL_ALTAR_STATS.get(core._tower_level(cell), game.INFERNAL_ALTAR_STATS[1])
	var candidates: Array[int] = []
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if troop.team == owner or game.troop_system._group_count(troop) <= 0:
			continue
		if str(troop.get("outro", "")) != "":
			continue
		if core._tower_reaches(cell, game.troop_system._troop_world_position(troop)):
			if not TowerVariantEffects.tower_can_target(troop, game.animation_clock):
				continue
			candidates.append(index)
	var best_index := -1
	var best_distance := INF
	for index in core.dmg.prefer_marching(candidates):
		var troop: Dictionary = game.troops[index]
		var troop_position: Vector2 = game.troop_system._troop_world_position(troop)
		var distance := origin.distance_to(troop_position)
		if distance >= best_distance:
			continue
		best_distance = distance
		best_index = index
	if best_index < 0:
		return
	var target: Dictionary = game.troops[best_index]
	# Sem maldição aqui desde 2026-08-24 (pedido do usuário: "ela já está atirando uma…
	# ver docs/notas/towers__infernal_tower.md#projectile
	var projectile := core._fire_tower_projectile(cell, shot_origin, game.troop_system._troop_world_position(target), 0, null, core._apply_tower_hit.bind(target, int(level_stats.damage), cell, share), target)
	if projectile != null:
		PROJECTILE_VISUAL_DEPTH.set_below_actors(projectile)
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if audio_manager != null and tower_node != null and audio_manager.has_method("play_tower_shot"):
		audio_manager.call("play_tower_shot", str(tower_node.get("tower_audio_id")), core._tower_level(cell))

## alcance do infernal ("Diabrete"/Imp): sopro visual, dano em um alvo só…
## ver docs/notas/towers__infernal_tower.md#infernal-imp-fire
func _infernal_imp_fire(cell: Vector2i, owner: String) -> void:
	var origin: Vector2 = game._cell_to_pos(cell)
	var tower_level := core._tower_level(cell)
	var level_stats: Dictionary = game.INFERNAL_IMP_STATS.get(tower_level, game.INFERNAL_IMP_STATS[1])
	# O dano vem INTEIRO da régua do arquétipo (2026-09-11). A metade que ficava
	# aqui compensava o cooldown baixíssimo do sopro — cooldown que a régua
	# aposentou — e era descartada no funil de qualquer jeito.
	## ver docs/notas/towers__infernal_tower.md#infernal-imp-fire
	var damage := maxi(1, int(core._tower_stats(cell).get("damage", 2)))
	# CORREÇÃO 2026-09-02 (o pedido era LARGURA de 2 grids, não alcance — "o range vc…
	# ver docs/notas/towers__infernal_tower.md#found
	var found: Array[Dictionary] = []
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if troop.team == owner or game.troop_system._group_count(troop) <= 0:
			continue
		if str(troop.get("outro", "")) != "":
			continue
		var troop_position: Vector2 = game.troop_system._troop_world_position(troop)
		if not core._tower_reaches(cell, troop_position):
			continue
		if not TowerVariantEffects.tower_can_target(troop, game.animation_clock):
			continue
		found.append({"index": index, "distance": origin.distance_to(troop_position)})
	if found.is_empty():
		return
	var candidate_indices: Array[int] = []
	for entry in found:
		candidate_indices.append(int(entry.index))
	var preferred_indices := core.dmg.prefer_marching(candidate_indices)
	var preferred_lookup: Dictionary = {}
	for index in preferred_indices:
		preferred_lookup[index] = true
	var preferred_found: Array[Dictionary] = []
	for entry in found:
		if preferred_lookup.has(int(entry.index)):
			preferred_found.append(entry)
	preferred_found.sort_custom(func(a, b): return float(a.distance) < float(b.distance))
	# ORDEM DE MIRA da torre (ver TowerAim): quem ela procura primeiro.
	TowerAim.sort_found(game, cell, preferred_found)
	# A torre de alcance usa um alvo por disparo: o mais próximo que passou
	# pela prioridade de tropa marchando.
	var target: Dictionary = game.troops[int(preferred_found[0].index)]
	var aim_position: Vector2 = game.troop_system._troop_world_position(target)
	# Sopro de dragão saindo do "Tiro1", apontado pro inimigo mais próximo — ver…
	# ver docs/notas/towers__infernal_tower.md#breath-origin
	var breath_origin: Vector2 = _infernal_shot_origin(cell, "Centro")
	var hand_left: Vector2 = _infernal_shot_origin(cell, "MaoEsquerda")
	var hand_right: Vector2 = _infernal_shot_origin(cell, "Mao Direita")
	var charge_delay := 0.0
	# Torre sem as mãos desenhadas: _infernal_shot_origin devolve o centro da
	# célula pros três marcadores, então as duas brasas nasceriam uma em cima
	# da outra. Nesse caso pula a cerimônia e dispara na hora, como era antes.
	if hand_left.distance_to(hand_right) > 1.0:
		# converge + a PAUSA depois do estouro (pedido do usuário 2026-09-05:
		# o sopro tem que sair um instante DEPOIS da fagulha, senão os dois
		# nascem no mesmo frame e lêem como uma coisa só).
		charge_delay = INFERNAL_HAND_CHARGE_TUNING.converge_duration \
			+ INFERNAL_HAND_CHARGE_TUNING.flash_to_breath_delay
		ranged_hand_animator.play_attack(game.tower_nodes.get(cell) as Node2D, tower_level, charge_delay, game, cell)
		# spawn_ex já grava o efeito pra rede sozinho (ver hero_ultimate_fx.gd
		# /_record), por isso as mãos vão como offsets LOCAIS: o cliente
		# recria a cena na posição gravada e monta as brasas a partir dela.
		HeroUltimateFx.spawn_ex(game, INFERNAL_HAND_CHARGE_SCENE, breath_origin, {
			"level": tower_level,
			"left_offset": hand_left - breath_origin,
			"right_offset": hand_right - breath_origin,
		}, HeroUltimateFx.Z_HIT)
		game.get_tree().create_timer(charge_delay).timeout.connect(
			_infernal_imp_breathe.bind(cell, owner, breath_origin, aim_position, tower_level)
		)
	else:
		_infernal_imp_breathe(cell, owner, breath_origin, aim_position, tower_level)
	var hit_timer := game.get_tree().create_timer(charge_delay + INFERNAL_FIREBALL_TUNING.travel_time)
	hit_timer.timeout.connect(_infernal_imp_land.bind(cell, owner, target, damage, level_stats))

## Batida 3 da cerimônia: o sopro em si, no instante em que as brasas se encontram no…
## ver docs/notas/towers__infernal_tower.md#infernal-imp-breathe
func _infernal_imp_breathe(
	cell: Vector2i, owner: String, breath_origin: Vector2, aim_position: Vector2, tower_level: int
) -> void:
	if game.towers.get(cell, "neutral") != owner or core._is_tower_disabled(cell):
		return
	# Bola de fogo em sprite no lugar do sopro de partículas (2026-09-17).
	# ver docs/notas/projectiles__infernal_fireball.md
	var ball := INFERNAL_FIREBALL_SCENE.instantiate() as Node2D
	if ball != null:
		ball.set("level", tower_level)
		ball.global_position = breath_origin
		var travel := aim_position - breath_origin
		if not travel.is_zero_approx():
			ball.rotation = travel.angle()
		game.add_child(ball)
		PROJECTILE_VISUAL_DEPTH.set_below_actors(ball)
		game.create_tween().tween_property(ball, "global_position", aim_position, INFERNAL_FIREBALL_TUNING.travel_time)
		if game.net_match != null:
			game.net_match.record_projectile(
				INFERNAL_FIREBALL_SCENE.resource_path, breath_origin, aim_position, tower_level
			)
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if audio_manager != null and tower_node != null and audio_manager.has_method("play_tower_shot"):
		audio_manager.call("play_tower_shot", str(tower_node.get("tower_audio_id")), tower_level)

## Golpe do sopro de dragão do Diabrete (ver INFERNAL_DRAGON_BREATH_HIT_DELAY acima)…
## ver docs/notas/towers__infernal_tower.md#infernal-imp-land
func _infernal_imp_land(cell: Vector2i, owner: String, target: Dictionary, damage: int, level_stats: Dictionary) -> void:
	if game.towers.get(cell, "neutral") != owner or core._is_tower_disabled(cell):
		return
	if target.is_empty() or str(target.get("team", "")) == owner or game.troop_system._group_count(target) <= 0:
		return
	# O impacto chega atrasado; confirma que o alvo travado ainda está na lista
	# para não transferir o golpe a outro grupo se alguém morreu no intervalo.
	var target_is_present := false
	for troop in game.troops:
		if is_same(troop, target):
			target_is_present = true
			break
	if not target_is_present:
		return
	game.troop_system._damage_group(target, game.tower_system._tower_damage(damage, cell))
	# O HIT STOP da agulha — ver TowerDamage._apply_hit_stop. O sopro bate
	# por fora de _apply_tower_hit, então pede o congelamento na mão.
	if game.troop_system._group_count(target) > 0:
		game.tower_system._apply_hit_stop(target, cell)
	if randf() < float(level_stats.curse_chance):
		game.troop_system._apply_status(target, "amaldicoado", float(level_stats.curse_duration))
	core._purge_dead_troops()
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if audio_manager != null and tower_node != null and audio_manager.has_method("play_tower_impact"):
		audio_manager.call("play_tower_impact", str(tower_node.get("tower_audio_id")), core._tower_level(cell))

## especial do vampire ("Olho do Beholder"): usa o mesmo alcance do arquétipo…
## ver docs/notas/towers__infernal_tower.md#bloco-34

## Escaneia sem disparar: só diz se há QUALQUER inimigo vivo no alcance desta torre…
## ver docs/notas/towers__infernal_tower.md#infernal-beholder-scan
func _vampire_beholder_scan(cell: Vector2i, owner: String) -> bool:
	for troop in game.troops:
		if troop.team == owner or game.troop_system._group_count(troop) <= 0:
			continue
		if str(troop.get("outro", "")) != "":
			continue
		if core._tower_reaches(cell, game.troop_system._troop_world_position(troop)):
			if not TowerVariantEffects.tower_can_target(troop, game.animation_clock):
				continue
			return true
	return false

## Chamado por tower_system._update_tower_attacks a cada frame, pra toda cell do Olho…
## ver docs/notas/towers__infernal_tower.md#update-beholder-casts
func _update_vampire_beholder_casts(delta: float) -> void:
	for cell in game.towers:
		var owner: String = game.towers[cell]
		if owner == "neutral" or core._is_tower_disabled(cell) or cell == game.neutral_tower_cell:
			_beholder_scan_next_at.erase(cell)
			continue
		if core._tower_slot(cell) != "especial" or game._hero_id_for_team(owner) != "vampire":
			_beholder_scan_next_at.erase(cell)
			continue
		# APAGÃO deste lado (ver game.blackout_hits / blackout_shield.gd): o
		# cast do olho não começa. Antes quem barrava era o `if not blackout`
		# que envolvia a chamada inteira em TowerCombat._update_tower_attacks.
		if game.blackout_hits(owner):
			_beholder_scan_next_at.erase(cell)
			continue
		if _beholder_charge_fx.has(cell):
			_beholder_scan_next_at.erase(cell)
			continue
		var rest_remaining := float(_beholder_rest_remaining.get(cell, 0.0)) - delta
		if rest_remaining > 0.0:
			_beholder_rest_remaining[cell] = rest_remaining
			_beholder_scan_next_at.erase(cell)
			continue
		_beholder_rest_remaining.erase(cell)
		var now: float = game.animation_clock
		var next_scan_at: float = float(_beholder_scan_next_at.get(cell, -1.0))
		if next_scan_at < 0.0:
			next_scan_at = core.dmg.next_target_scan_at(cell, now, VAMPIRE_BEHOLDER_SCAN_INTERVAL)
		if now < next_scan_at:
			_beholder_scan_next_at[cell] = next_scan_at
			continue
		_beholder_scan_next_at[cell] = next_scan_at + VAMPIRE_BEHOLDER_SCAN_INTERVAL
		if _vampire_beholder_scan(cell, owner):
			_vampire_beholder_start_cast(cell, owner)

## Acende o olho e agenda a liberação pro fim da carga — sempre…
## ver docs/notas/towers__infernal_tower.md#infernal-beholder-start-cast
func _vampire_beholder_start_cast(cell: Vector2i, owner: String) -> void:
	var shot_origin: Vector2 = _infernal_shot_origin(cell, "Tiro1")
	var cast_duration := VAMPIRE_BEHOLDER_CAST_DURATION
	var charge_fx := BEHOLDER_CHARGE_EFFECT_SCENE.instantiate() as Node2D
	game.add_child(charge_fx)
	charge_fx.global_position = shot_origin
	charge_fx.call("charge", cast_duration)
	# ONLINE: sem isto o cliente não via o olho carregando — mesmo buraco do sopro do…
	# ver docs/notas/towers__infernal_tower.md#bloco-38
	if game.net_match != null:
		game.net_match.record_charge(BEHOLDER_CHARGE_EFFECT_SCENE.resource_path, shot_origin, cast_duration, cell)
	_beholder_charge_fx[cell] = charge_fx
	var cast_tween := game.create_tween()
	cast_tween.tween_interval(cast_duration)
	cast_tween.tween_callback(_vampire_beholder_release.bind(cell, owner))

## Fim da carga: estoura o efeito e SÓ ENTÃO resolve o dano de verdade — reconfere…
## ver docs/notas/towers__infernal_tower.md#infernal-beholder-release
func _vampire_beholder_release(cell: Vector2i, owner: String) -> void:
	# NÃO usar `as Node2D` aqui: se o efeito já foi liberado (torre capturada/ destruída…
	# ver docs/notas/towers__infernal_tower.md#charge-fx
	var charge_fx = _beholder_charge_fx.get(cell)
	_beholder_charge_fx.erase(cell)
	if is_instance_valid(charge_fx):
		charge_fx.call("release")
	# Manda estourar a carga no cliente também.
	# ver docs/notas/towers__infernal_tower.md#bloco-41
	if game.net_match != null:
		game.net_match.record_charge_release(cell)
	_beholder_rest_remaining[cell] = float(core._tower_stats(cell).get("cooldown", 2.0))
	if game.towers.get(cell, "neutral") != owner or core._is_tower_disabled(cell):
		return
	var origin: Vector2 = game._cell_to_pos(cell)
	# O projétil sai do marcador "Tiro1" desenhado na cena, não do centro da célula…
	# ver docs/notas/towers__infernal_tower.md#shot-origin
	var shot_origin: Vector2 = _infernal_shot_origin(cell, "Tiro1")
	var level_stats: Dictionary = game.INFERNAL_ALTAR_STATS.get(core._tower_level(cell), game.INFERNAL_ALTAR_STATS[1])
	# Cada inimigo em enemy_indices carrega a distância junto (pra ordenar
	# sem recalcular _troop_world_position de novo depois).
	var enemy_candidates: Array[Dictionary] = []
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if troop.team == owner or game.troop_system._group_count(troop) <= 0:
			continue
		if str(troop.get("outro", "")) != "":
			continue
		var troop_position: Vector2 = game.troop_system._troop_world_position(troop)
		if core._tower_reaches(cell, troop_position):
			if not TowerVariantEffects.tower_can_target(troop, game.animation_clock):
				continue
			enemy_candidates.append({"index": index, "distance": origin.distance_to(troop_position)})
	if enemy_candidates.is_empty():
		# O alvo fugiu durante a carga inteira: o cast erra, sem dano — o
		# efeito já estourou acima do mesmo jeito. Volta a escanear no
		# próximo frame (_update_vampire_beholder_casts).
		return
	var candidate_indices: Array[int] = []
	for candidate in enemy_candidates:
		candidate_indices.append(int(candidate.index))
	var preferred_indices := core.dmg.prefer_marching(candidate_indices)
	var preferred_lookup: Dictionary = {}
	for index in preferred_indices:
		preferred_lookup[index] = true
	var preferred_candidates: Array[Dictionary] = []
	for candidate in enemy_candidates:
		if preferred_lookup.has(int(candidate.index)):
			preferred_candidates.append(candidate)
	enemy_candidates = preferred_candidates
	# Teto de alvos por rajada (pedido do usuário 2026-08-25 — "por que só o Beholder…
	# ver docs/notas/towers__infernal_tower.md#bloco-43
	enemy_candidates.sort_custom(func(a, b): return a.distance < b.distance)
	# ORDEM DE MIRA (ver TowerAim): decide QUEM entra no teto de alvos abaixo.
	TowerAim.sort_found(game, cell, enemy_candidates)
	var tower_level := core._tower_level(cell)
	var max_targets: int = int(VAMPIRE_BEHOLDER_MAX_TARGETS_BY_LEVEL.get(tower_level, 2))
	var enemy_indices: Array[int] = []
	for candidate in enemy_candidates:
		if enemy_indices.size() >= max_targets:
			break
		enemy_indices.append(int(candidate.index))
	# O dano do feixe não sai de uma vez no disparo: ele é fatiado em ticks golpeando…
	# ver docs/notas/towers__infernal_tower.md#beam-ticks
	var beam_ticks: int = int(VAMPIRE_BEHOLDER_BEAM_TICKS_BY_LEVEL.get(tower_level, 3))
	var impact_scale: float = float(VAMPIRE_BEHOLDER_IMPACT_SCALE_BY_LEVEL.get(tower_level, 1.0))
	var beam_total: int = int(VAMPIRE_BEHOLDER_BEAM_TOTAL_BY_LEVEL.get(tower_level, 12))
	var tick_damage := maxi(int(round(float(beam_total) / float(maxi(beam_ticks, 1)))), 1)
	# A FATIA (2026-09-11): com a régua ligada o número acima é descartado no
	# funil, e sem isto CADA tique cobrava a pancada inteira do nível — o feixe
	# de nível 3 (9 tiques) batia ~6x o de nível 1 (3 tiques).
	## ver docs/notas/towers__infernal_tower.md#beam-ticks
	var tick_share := 1.0 / float(maxi(beam_ticks, 1))
	# Cadência (2026-09-18, pedido do usuário: "solta 1, espera meio segundo,
	# solta outro..."): cada kamehameha da rajada sai um depois do outro, não
	# todos no mesmo frame — ver VAMPIRE_BEHOLDER_SHOT_STAGGER_INTERVAL.
	for shot_position in enemy_indices.size():
		var index: int = enemy_indices[shot_position]
		var stagger_delay: float = float(shot_position) * VAMPIRE_BEHOLDER_SHOT_STAGGER_INTERVAL
		if stagger_delay <= 0.0:
			_vampire_beholder_fire_single_shot(cell, owner, index, shot_origin, tower_level, beam_ticks, tick_damage, tick_share, impact_scale, level_stats)
			continue
		var shot_tween := game.create_tween()
		shot_tween.tween_interval(stagger_delay)
		shot_tween.tween_callback(_vampire_beholder_fire_single_shot.bind(cell, owner, index, shot_origin, tower_level, beam_ticks, tick_damage, tick_share, impact_scale, level_stats))
	# Sem reacender o "carregando" aqui: _beholder_rest_remaining (setado no topo desta…
	# ver docs/notas/towers__infernal_tower.md#bloco-46

## Um kamehameha da rajada (1/2/3 deles, um por nível — ver
## VAMPIRE_BEHOLDER_MAX_TARGETS_BY_LEVEL), disparado em cadência por
## _vampire_beholder_release em vez de todos juntos. Reconfere torre e alvo na
## hora do disparo (podem ter caído durante a espera da cadência).
func _vampire_beholder_fire_single_shot(cell: Vector2i, owner: String, target_index: int, shot_origin: Vector2, tower_level: int, beam_ticks: int, tick_damage: int, tick_share: float, impact_scale: float, level_stats: Dictionary) -> void:
	if game.towers.get(cell, "neutral") != owner or core._is_tower_disabled(cell):
		return
	if target_index < 0 or target_index >= game.troops.size():
		return
	var troop: Dictionary = game.troops[target_index]
	if str(troop.team) == owner or game.troop_system._group_count(troop) <= 0:
		return
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if audio_manager != null and tower_node != null and audio_manager.has_method("play_tower_shot"):
		audio_manager.call("play_tower_shot", str(tower_node.get("tower_audio_id")), tower_level)
	var target_position: Vector2 = game.troop_system._troop_world_position(troop)
	var beam := core._fire_tower_projectile(cell, shot_origin, target_position, 0, null, Callable(), troop)
	if beam != null and beam.has_method("sustain"):
		beam.call("sustain", beam_ticks, VAMPIRE_BEHOLDER_BEAM_TICK_INTERVAL, _vampire_beholder_target_tracker(target_index, owner), impact_scale)
	for tick in beam_ticks:
		# Os mesmos tempos que o feixe usa pros estouros de partícula (ver
		# projectile_kamehameha.sustain), somados ao voo, pra cada golpe
		# cair junto com o estouro correspondente.
		var delay: float = game.RANGED_PROJECTILE_TRAVEL_TIME + float(tick) * VAMPIRE_BEHOLDER_BEAM_TICK_INTERVAL
		# A maldição só pega quando o feixe REALMENTE chega (pedido do usuário 2026-08-25…
		# ver docs/notas/towers__infernal_tower.md#tick-curse-duration
		var tick_curse_duration := float(level_stats.curse_duration) if tick == 0 else 0.0
		var tick_tween := game.create_tween()
		tick_tween.tween_interval(delay)
		tick_tween.tween_callback(_vampire_beholder_beam_tick.bind(cell, owner, target_index, tick_damage, tick_curse_duration, tick_share))
	core._purge_dead_troops()

## Como o feixe pergunta, todo frame, onde o alvo está AGORA — pedido do usuário…
## ver docs/notas/towers__infernal_tower.md#infernal-beholder-target-tracker
func _vampire_beholder_target_tracker(target_index: int, owner: String) -> Callable:
	return func():
		if target_index < 0 or target_index >= game.troops.size():
			return null
		var troop: Dictionary = game.troops[target_index]
		if str(troop.team) == owner or game.troop_system._group_count(troop) <= 0:
			return null
		return game.troop_system._troop_world_position(troop)

## Um tick do feixe sustentado.
## ver docs/notas/towers__infernal_tower.md#infernal-beholder-beam-tick
func _vampire_beholder_beam_tick(cell: Vector2i, owner: String, target_index: int, damage: int, curse_duration: float, share: float = 1.0) -> void:
	if game.towers.get(cell, "neutral") != owner or core._is_tower_disabled(cell):
		return
	if target_index < 0 or target_index >= game.troops.size():
		return
	var target: Dictionary = game.troops[target_index]
	if str(target.team) == owner or game.troop_system._group_count(target) <= 0:
		return
	if curse_duration > 0.0:
		game.troop_system._apply_status(target, "amaldicoado", curse_duration)
	game.troop_system._damage_group(target, game.tower_system._tower_damage(damage, cell, share))
	game.troops[target_index] = target
	core._purge_dead_troops()
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if audio_manager != null and tower_node != null and audio_manager.has_method("play_tower_impact"):
		audio_manager.call("play_tower_impact", str(tower_node.get("tower_audio_id")), core._tower_level(cell))

## --- Bloco movido de arcane_feint_match.gd (2026-08-24, ver REFACTOR_NOTES.md):
## suporte de torre (escudo/buff) e utilidades de UI de torre que só este
## arquivo usava, mas tinham ficado esquecidas no arquivo grande.
