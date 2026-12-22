extends RefCounted
class_name ReligiososTower
## religiosos_tower.gd — as torres dos Religiosos (2026-09-22):
## CAMPANÁRIO (porrada): o monge puxa a corda e a onda do sino acerta todo
##   inimigo no alcance, sem projétil.
## CONFESSIONÁRIO (elite): o cultista sai da cabine e joga a vela — projétil
##   em leque na janela da elite, como o Ferreiro.
## PÚLPITO (alcance): o Padre ergue a mão e o feixe do livro sai no quadro de
##   contato, na maior ameaça do alcance.
## RELICÁRIO (especial): a sacerdotisa abre o baú e a POMBA voa curar o
##   aliado mais ferido no alcance da base (absolve_heal_by_level).
## Nível sem o nó "Torre" (2/3, caixa colorida) solta o golpe na hora.
## ver docs/notas/towers__religiosos_tower.md#cabecalho

const OrcBruteSwingRef := preload("res://scripts/towers/orc_brute_swing.gd")
const BELL_TUNING: OrcBruteSwingTuning = preload("res://tuning/religiosos_bell_tuning.tres")
const CONFESSIONAL_TUNING: OrcBruteSwingTuning = preload("res://tuning/religiosos_confessional_tuning.tres")
const RELIQUARY_TUNING: OrcBruteSwingTuning = preload("res://tuning/religiosos_reliquary_tuning.tres")
const PULPIT_TUNING: OrcBruteSwingTuning = preload("res://tuning/religiosos_pulpit_tuning.tres")
const TUNING: ReligiososTowerTuning = preload("res://tuning/religiosos_tower_tuning.tres")
const EFFECT_SCENES := preload("res://scripts/data/effect_scenes.gd")
const BELL_WAVE_PATH := "res://scenes/effects/ReligiososBellWave.tscn"
## Cruzinhas verdes subindo de quem a pomba curou (2026-09-30).
const HEAL_FX_PATH := "res://scenes/effects/ReligiososHealCross.tscn"
const HEAL_FX_SCENE := preload("res://scenes/effects/ReligiososHealCross.tscn")
const DOVE_SCENE := preload("res://scenes/Projectiles/Projectile_Religiosos_Pomba.tscn")
const DOVE_RED_SCENE := preload("res://scenes/Projectiles/Projectile_Religiosos_PombaVermelha.tscn")

var game: Node2D
var core: TowerSystem
var bell: OrcBruteSwing = OrcBruteSwingRef.new(BELL_TUNING)
var confessional: OrcBruteSwing = OrcBruteSwingRef.new(CONFESSIONAL_TUNING)
var reliquary: OrcBruteSwing = OrcBruteSwingRef.new(RELIQUARY_TUNING)
var pulpit: OrcBruteSwing = OrcBruteSwingRef.new(PULPIT_TUNING)
func _init(match_node: Node2D, tower_system) -> void:
	game = match_node
	core = tower_system


## Inimigos vivos que a torre alcança (mesma peneira da Poça do Slime).
func _enemies_in_reach(cell: Vector2i, owner: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for troop in game.troops:
		if game.troop_system._group_count(troop) <= 0 or troop.team == owner:
			continue
		if str(troop.get("outro", "")) != "":
			continue
		if not core._tower_reaches(cell, game.troop_system._troop_world_position(troop)):
			continue
		if not TowerVariantEffects.tower_can_target(troop, game.animation_clock):
			continue
		out.append(troop)
	return out


func _bell_fire(cell: Vector2i, owner: String) -> void:
	var targets := _enemies_in_reach(cell, owner)
	if targets.is_empty():
		return
	var level := core._tower_level(cell)
	var sprite := _play_facing(bell, cell, level, game.troop_system._troop_world_position(targets[0]))
	bell.await_contact(sprite, _bell_release.bind(cell, targets), game.get_tree(), level)


## SENTIDO (GAMEDESIGN_torres §8.5): ataque virado pro alvo; nível sem aquela
## direção na cena cai no "attack" de frente, como o Caixão do Vampiro.
func _play_facing(swing: OrcBruteSwing, cell: Vector2i, level: int, target_position: Vector2) -> AnimatedSprite2D:
	var level_node := core._tower_level_node(cell)
	var anim := swing.anim_for_target(core._tower_origin(cell), target_position)
	var sprite := swing.play_attack(level_node, game, cell, level, false, anim)
	if sprite == null and anim != "attack":
		sprite = swing.play_attack(level_node, game, cell, level, false, "attack")
	return sprite


func _bell_release(cell: Vector2i, targets: Array[Dictionary]) -> void:
	# A ONDA: um anel dourado saindo da torre, no lugar do projétil que esta
	# torre não tem. Nasce no centro da célula, some sozinho.
	_spawn_bell_wave(game._cell_to_pos(cell))
	# A régua do arquétipo decide o número (ver TowerDamage._baseline_damage);
	# o 1.0 aqui é só o "golpe inteiro".
	var damage := roundi(core._tower_damage(1.0, cell))
	# UM SINO POR ALVO (2026-09-22, ele: "cadê o projétil da torre de base
	# porrada?"): o dano continua sendo em área, mas cada inimigo vê a badalada
	# chegar — sem isso o golpe não lia como ataque.
	var origin: Vector2 = game._cell_to_pos(cell)
	for enemy in targets:
		if game.troop_system._group_count(enemy) <= 0:
			continue
		var target_position: Vector2 = game.troop_system._troop_world_position(enemy)
		core._fire_tower_projectile(cell, origin, target_position, 0, null, core._apply_tower_hit.bind(enemy, damage, cell), enemy)


## A onda do sino no mundo. O CLIENTE também precisa ver: _bell_release só roda
## no host, então o anel vai no retrato como evento "ufx" (record_ultimate_fx,
## o canal genérico de efeito solto — ver net_vfx_replay._replay_ultimate_fx).
## Sem isso era o padrão 4 do checklist do online: nó instanciado direto.
func _spawn_bell_wave(world_position: Vector2) -> void:
	if game.net_match != null and game.net_match.has_method("record_ultimate_fx"):
		game.net_match.record_ultimate_fx(BELL_WAVE_PATH, world_position, HeroUltimateFx.Z_HIT, 1.0)
	var scene: PackedScene = EFFECT_SCENES.scene(&"RELIGIOSOS_BELL_WAVE_SCENE")
	if scene == null:
		return
	var effect := scene.instantiate() as Node2D
	if effect == null:
		return
	effect.position = world_position
	game.add_child(effect)


## ─────────────────────────── CONFESSIONÁRIO ───────────────────────────
func _candle_fire(cell: Vector2i, owner: String) -> void:
	# SALVA CHEIA (ver EliteVolley): sem inimigo a vela cai no chão mesmo.
	var targets: Array = EliteVolley.fill(game, core, cell, core._elite_targets(cell, owner))
	if targets.is_empty():
		return
	var level := core._tower_level(cell)
	var first = targets[0]
	var first_position: Vector2 = first if first is Vector2 else game.troop_system._troop_world_position(first)
	var sprite := _play_facing(confessional, cell, level, first_position)
	confessional.await_contact(sprite, _candle_release.bind(cell, owner, targets), game.get_tree(), level)


func _candle_release(cell: Vector2i, owner: String, targets: Array) -> void:
	var origin: Vector2 = game._cell_to_pos(cell)
	var damage := roundi(core._tower_damage(1.0, cell))
	# Em leque, como a elite do Orc (ver EliteFanCadence). A vela ainda usa o
	# projétil padrão da cena — o recorte da vela da arte é pendência.
	EliteFanCadence.fire(game, core, cell, owner, targets, func(target) -> void:
		if target is Vector2:
			core._fire_tower_projectile(cell, origin, target, 0, null, func() -> void: EliteVolley.ground_hit(game, owner, target, func(troop: Dictionary) -> void: core._apply_tower_hit(troop, damage, cell)))
			return
		if game.troop_system._group_count(target) <= 0:
			return
		var target_position: Vector2 = game.troop_system._troop_world_position(target)
		core._fire_tower_projectile(cell, origin, target_position, 0, null, core._apply_tower_hit.bind(target, damage, cell), target)
	)


## ───────────────────────────── RELICÁRIO ──────────────────────────────
func _allies_in_reach(cell: Vector2i, owner: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for troop in game.troops:
		if game.troop_system._group_count(troop) <= 0 or troop.team != owner:
			continue
		if str(troop.get("outro", "")) != "":
			continue
		if core._tower_reaches(cell, game.troop_system._troop_world_position(troop)):
			out.append(troop)
	return out


func _reliquary_fire(cell: Vector2i, owner: String, damage: int) -> void:
	# 2026-09-30: as DUAS pombas por ciclo, nunca juntas — a vermelha no tempo
	# do ataque (maior ameaça) e a branca no meio do cooldown (aliado mais
	# ferido). Cada uma só sai se tiver alvo.
	# ver docs/notas/towers__religiosos_tower.md#pomba
	var enemy := _biggest_threat(cell, owner)
	if not enemy.is_empty():
		_reliquary_play(cell, _reliquary_strike.bind(cell, enemy, damage))
	var wait := float(core._tower_stats(cell).cooldown) * TUNING.dove_heal_cycle_fraction
	game.get_tree().create_timer(wait, false).timeout.connect(_reliquary_heal_turn.bind(cell, owner))


## Meio do ciclo: a pomba branca, se a torre ainda é do mesmo dono e há ferido.
func _reliquary_heal_turn(cell: Vector2i, owner: String) -> void:
	if str(game.towers.get(cell, "")) != owner or core._is_tower_disabled(cell):
		return
	var ally := _most_wounded_ally(cell, owner)
	if not ally.is_empty():
		_reliquary_play(cell, _reliquary_release.bind(cell, ally))


## O padre abre o baú; a pomba sai no quadro de contato.
func _reliquary_play(cell: Vector2i, release: Callable) -> void:
	var level := core._tower_level(cell)
	var sprite := reliquary.play_attack(core._tower_level_node(cell), game, cell, level, false)
	reliquary.await_contact(sprite, release, game.get_tree(), level)


## Inimigo de mais vida no alcance (mesma mira do Púlpito); vazio se não há.
func _biggest_threat(cell: Vector2i, owner: String) -> Dictionary:
	var best: Dictionary = {}
	for enemy in _enemies_in_reach(cell, owner):
		if best.is_empty() or game.troop_system._group_total_hp(enemy) > game.troop_system._group_total_hp(best):
			best = enemy
	return best


func _reliquary_strike(cell: Vector2i, enemy: Dictionary, damage: int) -> void:
	if game.troop_system._group_count(enemy) <= 0:
		return
	var target_position: Vector2 = game.troop_system._troop_world_position(enemy)
	var shares := TUNING.dove_attack_share_by_level
	var share: float = shares[clampi(core._tower_level(cell), 1, shares.size()) - 1]
	core._fire_tower_projectile(cell, _dove_origin(cell), target_position, 0, DOVE_RED_SCENE, core._apply_tower_hit.bind(enemy, damage, cell, share), enemy)


## Ponto de saída da pomba: o baú de cada nível (dove_spawn_offset_by_level).
func _dove_origin(cell: Vector2i) -> Vector2:
	var level := core._tower_level(cell)
	var offsets := TUNING.dove_spawn_offset_by_level
	return core._tower_origin(cell) + offsets[clampi(level, 1, offsets.size()) - 1]


## Aliado no alcance que mais perdeu vida; vazio se ninguém está ferido.
func _most_wounded_ally(cell: Vector2i, owner: String) -> Dictionary:
	var best: Dictionary = {}
	var best_missing := 0
	for ally in _allies_in_reach(cell, owner):
		var missing: int = game.troop_system._group_max_hp(ally) - game.troop_system._group_total_hp(ally)
		if missing > best_missing:
			best_missing = missing
			best = ally
	return best


func _reliquary_release(cell: Vector2i, ally: Dictionary) -> void:
	if game.troop_system._group_count(ally) <= 0:
		return
	var level := clampi(core._tower_level(cell), 1, TUNING.absolve_heal_by_level.size())
	var heal := int(TUNING.absolve_heal_by_level[level - 1]) * TroopCombatDamage.DAMAGE_SCALE
	var target_position: Vector2 = game.troop_system._troop_world_position(ally)
	core._fire_tower_projectile(cell, _dove_origin(cell), target_position, 0, DOVE_SCENE, _heal_ally.bind(ally, heal), ally)


func _heal_ally(ally: Dictionary, heal: int) -> void:
	if game.troop_system._group_count(ally) <= 0:
		return
	var hp_before := int(ally.get("hp", 0))
	if game.troop_system._heal_group(ally, heal):
		var at: Vector2 = game.troop_system._troop_world_position(ally)
		# Número verde subindo, igual à cura do morcego do Vampiro.
		game.damage_numbers.push_troop(ally, int(ally.get("hp", 0)) - hp_before, DamageNumbers.KIND_CURA)
		ally["heal_flash_until"] = game.animation_clock + TroopCombatDamage.HEAL_FLASH_DURATION
		game.troop_system.combat._spawn_lifesteal_heal_effect(at, HEAL_FX_SCENE)
		# A vida curada viaja no retrato, a FAÍSCA não: o cliente não roda
		# esta cura. Mesmo canal genérico do anel do sino.
		if game.net_match != null and game.net_match.has_method("record_ultimate_fx"):
			game.net_match.record_ultimate_fx(HEAL_FX_PATH, at, HeroUltimateFx.Z_HIT, 1.0)


## ───────────────────────────── PÚLPITO ────────────────────────────────
## ALCANCE: o Padre ergue a mão, e o feixe do livro só sai no quadro de
## contato. Mira igual ao arquétipo (target_mode "highest_hp"): a maior ameaça
## no alcance, um tiro por rajada.
func _pulpit_fire(cell: Vector2i, owner: String, damage: int) -> void:
	var targets := _enemies_in_reach(cell, owner)
	if targets.is_empty():
		return
	var best: Dictionary = targets[0]
	for enemy in targets:
		if game.troop_system._group_total_hp(enemy) > game.troop_system._group_total_hp(best):
			best = enemy
	var level := core._tower_level(cell)
	var sprite := pulpit.play_attack(core._tower_level_node(cell), game, cell, level, false)
	pulpit.await_contact(sprite, _pulpit_release.bind(cell, best, damage), game.get_tree(), level)


func _pulpit_release(cell: Vector2i, enemy: Dictionary, damage: int) -> void:
	if game.troop_system._group_count(enemy) <= 0:
		return
	var origin: Vector2 = game._cell_to_pos(cell)
	var target_position: Vector2 = game.troop_system._troop_world_position(enemy)
	core._fire_tower_projectile(cell, origin, target_position, 0, null, core._apply_tower_hit.bind(enemy, damage, cell), enemy)
