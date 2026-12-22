extends RefCounted
class_name SlimeTower
## slime_tower.gd — as 4 torres do Slime (2026-08-26), quinto módulo de
## habilidade pendurado no TowerSystem (ver tower_system.gd, mesmo padrão de
## vampire_tower.gd / orc_tower.gd / infernal_tower.gd).
## ver docs/notas/towers__slime_tower.md#cabecalho
const GOO_ZONE_SCENE := preload("res://scenes/Projectiles/ZonaImpactoSlime.tscn")
const OrcBruteSwingRef := preload("res://scripts/towers/orc_brute_swing.gd")
## O Pote da base (arte 2026-09-16) ergue a própria cabeça e a arremessa: o
## tapa de gosma só sai no quadro em que o pote fica sem cabeça — mesmo
## módulo do Ferreiro/Totem do Orc, contato em tuning/slime_head_throw_tuning.tres.
var head_throw: OrcBruteSwing = OrcBruteSwingRef.new(preload("res://tuning/slime_head_throw_tuning.tres"))


var game: Node2D
var core: TowerSystem
## Ninhada da Rainha nesta virada: célula -> {"left": crias que faltam, "wait": s até a próxima}.
var _queen_births: Dictionary = {}
const PULSE_TUNING: TowerPulseTuning = preload("res://tuning/tower_pulse_tuning.tres")

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system


## Todos os índices de tropa de um time dentro do alcance da torre.
## ver docs/notas/towers__slime_tower.md#troop-indices-in-range
func _troop_indices_in_range(cell: Vector2i, team: String, same_team: bool) -> Array[int]:
	var indices: Array[int] = []
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if game.troop_system._group_count(troop) <= 0:
			continue
		if (troop.team == team) != same_team:
			continue
		# Grupo saindo de cena por um "outro" (hoje só a Entrada da Caverna do Orc puxando…
		# ver docs/notas/towers__slime_tower.md#bloco-4
		if str(troop.get("outro", "")) != "":
			continue
		if core._tower_reaches(cell, game.troop_system._troop_world_position(troop)):
			if not TowerVariantEffects.tower_can_target(troop, game.animation_clock):
				continue
			indices.append(index)
	return core.dmg.prefer_marching(indices) if not same_team else indices


## Som da rajada pros pulsos que NÃO disparam projétil (o core._fire_tower_projectile…
## ver docs/notas/towers__slime_tower.md#play-shot
func _play_shot(cell: Vector2i) -> void:
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if audio_manager == null or tower_node == null or not audio_manager.has_method("play_tower_shot"):
		return
	audio_manager.call("play_tower_shot", str(tower_node.get("tower_audio_id")), core._tower_level(cell))


## Limpa os grupos que zeraram nesta rajada. Repetido nas torres que causam
## dano pelo mesmo motivo do resto do arquivo grande: quem morre precisa sair
## de game.troops antes do próximo frame mexer na lista.
func _sweep_dead_troops() -> void:
	var surviving: Array[Dictionary] = []
	for troop in game.troops:
		if game.troop_system._group_count(troop) > 0:
			surviving.append(troop)
	game.troop_system._set_troops(surviving)
	game.troop_system.combat.targeting.invalidate()


## --- Impactos (2026-08-26) -------------------------------------------- As quatro…
## ver docs/notas/towers__slime_tower.md#bloco-6

## Poça Pegajosa: corrói E bate com a pancada da régua (base do arquétipo).
func _apply_pool_acid_on_hit(cell: Vector2i, enemy: Dictionary, damage: int) -> void:
	if game.troop_system._group_count(enemy) <= 0:
		return
	core._apply_tower_hit(enemy, damage, cell)
	if game.troop_system._group_count(enemy) > 0:
		game.troop_system._apply_acid(enemy)


## Cusparada ácida: dano primeiro; aplica corrosão se o alvo sobreviver.
## ver docs/notas/towers__slime_tower.md#apply-acid-on-hit
func _apply_acid_on_hit(cell: Vector2i, target: Dictionary, damage: int) -> void:
	if game.troop_system._group_count(target) <= 0:
		return
	game.troop_system._damage_group(target, game.tower_system._tower_damage(damage, cell))
	if game.troop_system._group_count(target) > 0:
		game.troop_system._apply_acid(target)
	_sweep_dead_troops()


## Catapulta: a zona só é desenhada quando a bola cai, na posição em que ela
## caiu de verdade (relida aqui, não congelada no disparo).
func _apply_catapult_blast(cell: Vector2i, center: Dictionary, owner: String, radius: float, damage: int) -> void:
	if game.troop_system._group_count(center) <= 0:
		return
	_spawn_goo_zone(game.troop_system._troop_world_position(center))
	for index in game.troops.size():
		var other: Dictionary = game.troops[index]
		if game.troop_system._group_count(other) <= 0 or other.team == owner:
			continue
		if game.troop_system._combat_distance(center, other) > radius:
			continue
		game.troop_system._damage_group(other, game.tower_system._tower_damage(damage, cell))
		if game.troop_system._group_count(other) > 0:
			# O HIT STOP da agulha — ver TowerDamage._apply_hit_stop. A bola bate
			# por fora de _apply_tower_hit, então pede o congelamento na mão.
			game.tower_system._apply_hit_stop(other, cell)
	_sweep_dead_troops()


func _slime_pool_fire(cell: Vector2i, owner: String) -> void:
	var enemy_indices := _troop_indices_in_range(cell, owner, false)
	if enemy_indices.is_empty():
		return
	# Cabeça arremessada (2026-09-16): toca o "attack" e o tapa só sai no
	# quadro em que a cabeça deixa o pote — ver orc_brute_swing.gd. Cena sem
	# o nó "Slime" solta na hora, como sempre.
	# UMA CABEÇA POR ARREMESSO (2026-09-17, bug: "torre porrada slime atirando
	# múltiplos projéteis ao mesmo tempo"): o Pote só tem uma cabeça, então o
	# tapa vai no inimigo MAIS PERTO — o mesmo que decide pra onde ele vira.
	# Guarda o DICIONÁRIO da tropa, não o índice: entre erguer e arremessar
	# alguém pode morrer e o índice apontaria pra outra tropa.
	var nearest := _slime_pool_nearest_index(cell, enemy_indices)
	var targets: Array[Dictionary] = [game.troops[nearest]]
	var level := core._tower_level(cell)
	# Vira pro inimigo mais perto (GAMEDESIGN_torres.md §9); cena sem a
	# animação da direção cai no "attack" sul.
	var nearest_only: Array[int] = [nearest]
	var anim := _slime_pool_facing(cell, nearest_only)
	# Sabor de nível (2026-09-18, pedido do usuário): nv2 ataca 2x mais rápido
	# (100% a mais), nv3 3.5x (250% a mais) que o nv1 — mesma proporção do
	# cooldown em SLIME_POOL_STATS. A ANIMAÇÃO acompanha (speed_scale vai pro
	# retrato via record_tower_anim, ver orc_brute_swing.play_attack), senão
	# o pote fica lento na arte e rápido no dano/goo — e o cliente do online
	# veria o golpe na velocidade errada.
	var speed_scale := _pool_attack_speed_scale(level)
	var sprite := head_throw.play_attack(core._tower_level_node(cell), game, cell, level, false, anim, speed_scale)
	if sprite == null and anim != "attack":
		sprite = head_throw.play_attack(core._tower_level_node(cell), game, cell, level, false, "attack", speed_scale)
	head_throw.await_contact(sprite, _slime_pool_release.bind(cell, owner, targets), game.get_tree(), level)

func _pool_attack_speed_scale(level: int) -> float:
	var base_cooldown: float = float(game.SLIME_POOL_STATS[1].get("shot_cooldown", 1.0))
	var level_cooldown: float = float(game.SLIME_POOL_STATS.get(level, game.SLIME_POOL_STATS[1]).get("shot_cooldown", base_cooldown))
	return base_cooldown / maxf(level_cooldown, 0.01)

## O inimigo mais perto do Tiro1 (onde a cabeça senta) — é ele que leva o
## tapa e é pra ele que o Pote vira.
func _slime_pool_nearest_index(cell: Vector2i, enemy_indices: Array[int]) -> int:
	var origin: Vector2 = core._vampire_marker_position(cell, "Tiro1")
	var best := enemy_indices[0]
	var best_distance := INF
	for index in enemy_indices:
		var distance := origin.distance_to(game.troop_system._troop_world_position(game.troops[index]))
		if distance < best_distance:
			best_distance = distance
			best = index
	return best

## Direção do arremesso: "attack"/"attack_up"/"attack_left"/"attack_right"
## pelo inimigo mais perto do Tiro1 (tuning attack_anim_*).
func _slime_pool_facing(cell: Vector2i, enemy_indices: Array[int]) -> String:
	if enemy_indices.is_empty():
		return "attack"
	var origin: Vector2 = core._vampire_marker_position(cell, "Tiro1")
	var best: Vector2 = game.troop_system._troop_world_position(game.troops[_slime_pool_nearest_index(cell, enemy_indices)])
	var anim := head_throw.anim_for_target(origin, best)
	return anim if not anim.is_empty() else "attack"

func _slime_pool_release(cell: Vector2i, _owner: String, targets: Array[Dictionary]) -> void:
	var pool_damage := int(core._tower_stats(cell).get("damage", 0))
	# "Tiro1" fica onde a cabeça senta no idle: o projétil nasce dali.
	var shot_origin: Vector2 = core._vampire_marker_position(cell, "Tiro1")
	for enemy in targets:
		# Quem morreu enquanto a cabeça subia não leva.
		if game.troop_system._group_count(enemy) <= 0:
			continue
		core._fire_tower_projectile(cell, shot_origin, game.troop_system._troop_world_position(enemy), 0, null, _apply_pool_acid_on_hit.bind(cell, enemy, pool_damage), enemy)
	# Sem inimigo no alcance, nenhum projétil sai — e sem projétil, nenhum
	# som (ver core._fire_tower_projectile). Rajada muda, sem alvo.


## Põe a zona de impacto (ZonaImpactoSlime.tscn — puro CPUParticles2D, sem
## script de lógica) no ponto do estouro. O visual inteiro é ajustado no
## editor; aqui só falta posicionar e pendurar.
func _spawn_goo_zone(world_position: Vector2) -> void:
	var zone := GOO_ZONE_SCENE.instantiate() as Node2D
	if zone == null:
		return
	# Posição antes de entrar na árvore, pelo mesmo motivo do splat (ver
	# projectile_slime.gd/play_impact): nó que nasce em (0,0) e só depois é
	# movido chega a aparecer um frame no canto do mapa.
	zone.position = world_position
	game.add_child(zone)


func _slime_acid_fire(cell: Vector2i, owner: String) -> void:
	var level: int = core._tower_level(cell)
	var level_stats: Dictionary = game.SLIME_ACID_STATS.get(level, game.SLIME_ACID_STATS[1])
	# O LEQUE (2026-09-11): a cusparada pega TODOS os da janela da elite, não só
	# o mais perto — ver TowerDamage._elite_targets.
	# SALVA CHEIA (ver EliteVolley): sem inimigo ela cospe no chão mesmo.
	var targets: Array = EliteVolley.fill(game, core, cell, core._elite_targets(cell, owner))
	if targets.is_empty():
		return
	var muzzle: Vector2 = core._vampire_marker_position(cell, "Tiro1")
	var acid_damage := int(level_stats.get("damage", 0))
	# EM LEQUE, não todos no mesmo quadro (ver EliteFanCadence).
	EliteFanCadence.fire(game, core, cell, owner, targets, func(target) -> void:
		if target is Vector2:
			core._fire_tower_projectile(cell, muzzle, target, 0, null, func() -> void: EliteVolley.ground_hit(game, owner, target, func(troop: Dictionary) -> void: _apply_acid_on_hit(cell, troop, acid_damage)))
			return
		if game.troop_system._group_count(target) <= 0:
			return
		# 2026-08-26: a cusparada leva ácido e dano juntos na CHEGADA (ver `on_hit`
		# em core._fire_tower_projectile) — antes os dois entravam no disparo.
		core._fire_tower_projectile(cell, muzzle, game.troop_system._troop_world_position(target), 0, null, _apply_acid_on_hit.bind(cell, target, acid_damage), target)
	)


## --- alcance: Catapulta de Gosma -------------------------------------- A Sentinela…
## ver docs/notas/towers__slime_tower.md#slime-catapult-fire
func _slime_catapult_fire(cell: Vector2i, owner: String) -> void:
	var level_stats: Dictionary = game.SLIME_CATAPULT_STATS.get(core._tower_level(cell), game.SLIME_CATAPULT_STATS[1])
	_play_catapult_arm(cell)
	# A bola sai no quadro em que ela SOLTA da arte, não no quadro 0 (senão a arte e o projétil aparecem juntos).
	game.get_tree().create_timer(_catapult_release_delay(cell)).timeout.connect(_slime_catapult_release.bind(cell, owner, level_stats))


## Quadro do "attack" em que a bola de gosma se solta da cabeça na arte.
const CATAPULT_RELEASE_FRAME := 6

func _catapult_release_delay(cell: Vector2i) -> float:
	var level_node := core._tower_level_node(cell)
	if level_node == null:
		return 0.0
	var sprite := level_node.get_node_or_null("tile_001") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation("attack"):
		return 0.0
	return float(CATAPULT_RELEASE_FRAME) / maxf(sprite.sprite_frames.get_animation_speed("attack") * sprite.speed_scale, 0.01)


func _slime_catapult_release(cell: Vector2i, owner: String, level_stats: Dictionary) -> void:
	if game.towers.get(cell, "neutral") != owner or core._is_tower_disabled(cell):
		return
	_slime_catapult_shot(cell, owner, level_stats, "Tiro1")


## Uma bola só, saindo do marcador `muzzle_name` — mira o grupo de mais HP no
## alcance (leitura do arquétipo, "a ameaça real") e resolve dano + gosma em
## área na QUEDA dela (ver _apply_catapult_blast), não no disparo.
func _slime_catapult_shot(cell: Vector2i, owner: String, level_stats: Dictionary, muzzle_name: String) -> void:
	var enemy_indices := _troop_indices_in_range(cell, owner, false)
	if enemy_indices.is_empty():
		return
	var best_index := enemy_indices[0]
	for index in enemy_indices:
		if game.troop_system._group_total_hp(game.troops[index]) > game.troop_system._group_total_hp(game.troops[best_index]):
			best_index = index
	var center: Dictionary = game.troops[best_index]
	# O raio é medido em GRID a partir do alvo (não em pixel a partir da
	# torre): é onde a bola caiu que importa, igual à zona de impacto do
	# Diabrete (ver TroopCombat._resolve_imp_impact_zone).
	var radius := float(level_stats.get("radius", 1.0))
	# Dano da RÉGUA, igual aos outros 4 heróis (2026-09-26: 1 bola por recarga, sem Tiro2).
	var damage := int(core._tower_stats(cell).get("damage", level_stats.get("damage", 0)))
	var shot_origin := core._vampire_marker_position(cell, muzzle_name)
	core._fire_tower_projectile(cell, shot_origin, game.troop_system._troop_world_position(center), 0, null, _apply_catapult_blast.bind(cell, center, owner, radius, damage), center)


## O BRACO da catapulta (2026-09-13). A torre de alcance tem duas animacoes no
## MESMO AnimatedSprite2D — "default" (parada) e "attack" (desce pra tomar
## impulso, sobe rapido e solta a bola) — em vez de um corpo de atirador
## separado, entao ela nao passa por core._play_tower_shooter_attack. Volta
## sozinha pra parada quando o golpe acaba.
## ver docs/notas/torres__slime_alcance.md#ataque
func _play_catapult_arm(cell: Vector2i) -> void:
	var level_node := core._tower_level_node(cell)
	if level_node == null:
		return
	var sprite := level_node.get_node_or_null("tile_001") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return
	if not sprite.sprite_frames.has_animation("attack"):
		return
	if not sprite.has_meta("catapulta_volta_parada"):
		sprite.set_meta("catapulta_volta_parada", true)
		sprite.animation_finished.connect(_on_catapult_arm_finished.bind(sprite))
	sprite.play("attack")
	# play() com a animacao JA tocando continua de onde estava — o segundo tiro
	# da rajada pularia o impulso. Volta pro quadro 0 sempre.
	sprite.frame = 0
	core._record_tower_attack_animation(cell, sprite, "attack", "default")


func _on_catapult_arm_finished(sprite: AnimatedSprite2D) -> void:
	if sprite == null or not is_instance_valid(sprite) or sprite.sprite_frames == null:
		return
	if sprite.sprite_frames.has_animation("default"):
		sprite.play("default")


## --- especial: a RAINHA --- Um verbo só: ela PARE. Sem projétil, sem dano, sem gosma.
## Pare pela LEVA da virada (queen_wave), uma cria por vez (queen_tick) — nunca pelo relógio de tiro.
## ver docs/notas/towers__slime_tower.md#queen-births
func queen_wave(cell: Vector2i) -> void:
	_queen_births[cell] = {"left": clampi(core._tower_level(cell), 1, 3), "wait": 0.0}


## Relógio de JOGO (mundo parado não pare): uma cria a cada queen_birth_gap.
func queen_tick(delta: float) -> void:
	if _queen_births.is_empty():
		return
	for cell in _queen_births.keys():
		var owner := str(game.towers.get(cell, ""))
		if not _is_queen(cell, owner) or core._is_tower_disabled(cell) or TowerSell.being_sold(game, cell):
			_queen_births.erase(cell)
			continue
		var births: Dictionary = _queen_births[cell]
		births.wait = float(births.wait) - delta
		if float(births.wait) > 0.0:
			continue
		births.left = int(births.left) - 1
		births.wait = PULSE_TUNING.queen_birth_gap
		# Ninhada cheia (cria da virada passada ainda viva) ou lane lotada: o resto não nasce.
		if not _slime_core_fire(cell, owner) or int(births.left) <= 0:
			_queen_births.erase(cell)


func _is_queen(cell: Vector2i, owner: String) -> bool:
	return (owner == "blue" or owner == "red") and core._tower_slot(cell) == "especial" \
		and game._hero_id_for_team(owner) == "slime"


## Uma cria. Teto de VIVAS = nível da torre (1/2/3); false = não nasceu.
## ver docs/notas/towers__slime_tower.md#slime-core-fire
func _slime_core_fire(cell: Vector2i, owner: String) -> bool:
	var tower_level := clampi(core._tower_level(cell), 1, 3)
	if _slime_core_living_child_count(cell, owner) >= tower_level:
		return false
	var level_stats: Dictionary = game.SLIME_CORE_STATS.get(tower_level, game.SLIME_CORE_STATS[1])
	var troop_type := str(level_stats.get("troop", ""))
	if troop_type.is_empty():
		return false
	var tower_node := game.tower_nodes.get(cell) as Node2D
	var spawn_pos: Vector2 = tower_node.global_position if tower_node != null else game._cell_to_pos(cell)
	var target_lane: int = game._nearest_lane(cell.y)
	var before: int = game.troops.size()
	game.troop_system._spawn_reviving_troop(owner, spawn_pos, target_lane, troop_type, 0.0, game.SLIME_CORE_TROOP_LEVEL)
	if game.troops.size() <= before:
		return false
	game.troops[game.troops.size() - 1]["queen_cell"] = cell
	# Nenhum projétil sai desta torre, então nenhum som veio junto (ver
	# core._fire_tower_projectile): cada parto se anuncia sozinho.
	_play_shot(cell)
	return true


func _slime_core_living_child_count(cell: Vector2i, owner: String) -> int:
	var count := 0
	for troop in game.troops:
		if str(troop.get("team", "")) == owner and troop.get("queen_cell", null) == cell and game.troop_system._group_count(troop) > 0:
			count += 1
	return count
