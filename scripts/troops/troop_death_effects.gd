extends RefCounted
class_name TroopDeathEffects
## troop_death_effects.gd — o que a tropa faz AO MORRER (quebra de
## troop_abilities.gd, 2026-09-09). Reanimar (esqueleto), explodir (Diabrete e
## a Pólvora), dividir (Slime) e decapitar (Vampiro — a cabeça que voa, o
## corpo que desaba e o pulso do golpe).
## ver docs/notas/troops__troop_death_effects.md#cabecalho
var game: Node2D
var ts: TroopSystem
var core: TroopAbilities
var _pending_death_blasts: Array[Dictionary] = []
var _pending_splits: Array[Dictionary] = []
var _pending_decap_heads: Array[Dictionary] = []

func _init(match_node: Node2D, troop_system: TroopSystem, troop_abilities: TroopAbilities) -> void:
	game = match_node
	ts = troop_system
	core = troop_abilities

## Encaminha pro módulo da Reanimação (ver skeleton_reanimate.gd). Chamado do
## núcleo de dano quando um Osso Amaldiçoado chega a 0 — junto de
## _split_dying_troop / _explode_dying_troop.
func _reanimate_dying_troop(troop: Dictionary) -> void:
	core.reanimate.try_reanimate(troop)

## --- Explosão de morte do Diabrete --------------------------------------- Pedido do…
## ver docs/notas/troops__troop_death_effects.md#explode-dying-troop
func _explode_dying_troop(troop: Dictionary) -> void:
	var stats := ts._troop_stats(troop)
	var polvora := bool(troop.get("polvora_burst", false)) or str(troop.get("variant", "")) == "polvora"
	# PÓLVORA substitui a explosão nativa do arquétipo (incluindo o Diabrete):
	# usa os valores da variante e não deve cair em ImpDeathBlast nem carregar
	# a queimadura da explosão original.
	var blast_damage := int(troop.get("death_blast_damage", stats.get("death_blast_damage", 0))) if polvora else int(stats.get("death_blast_damage", troop.get("death_blast_damage", 0)))
	if blast_damage <= 0:
		return
	var phantom := {"x": float(troop.x), "lane": float(troop.lane), "team": str(troop.team)}
	var world_position := ts._troop_world_position(troop)
	var radius := float(troop.get("death_blast_radius", stats.get("death_blast_radius", 1.0))) if polvora else float(stats.get("death_blast_radius", troop.get("death_blast_radius", 1.0)))
	var burn_duration := 0.0 if polvora else float(stats.get("death_blast_burn", troop.get("death_blast_burn", 0.0)))
	# Diabrete (Zarak): mesma duração única de fogo das outras tropas dele.
	if not polvora and float(stats.get("death_blast_burn", 0.0)) > 0.0:
		burn_duration = TroopCombatFire.zarak_burn_duration(int(troop.get("visual_level", 1)))
	_pending_death_blasts.append({
		"phantom": phantom,
		"world_position": world_position,
		"radius": radius,
		"damage": blast_damage,
		"burn_duration": burn_duration,
		"polvora": polvora,
	})

## Acerta TODO inimigo dentro do raio de uma vez (não escolhe alvo — é uma explosão…
## ver docs/notas/troops__troop_death_effects.md#resolve-death-blast
func _resolve_death_blast(phantom: Dictionary, world_position: Vector2, radius: float, damage: int, burn_duration: float, polvora: bool = false) -> void:
	if polvora:
		AudioManager.play_polvora_explosion()
		_spawn_polvora_burst(world_position)
	else:
		_spawn_imp_death_blast(world_position)
	for index in game.troops.size():
		var other: Dictionary = game.troops[index]
		if ts._group_count(other) <= 0 or other.team == phantom.team:
			continue
		if ts._combat_distance(phantom, other) > radius:
			continue
		# A tabela da PÓLVORA já é vida efetiva; _damage_group multiplica por DAMAGE_SCALE.
		ts._damage_group(other, float(damage) / float(TroopCombatDamage.DAMAGE_SCALE) if polvora else float(damage))
		if burn_duration > 0.0 and ts._group_count(other) > 0:
			ts._apply_burn(other, burn_duration, TroopCombatFire.zarak_burn_damage(), true)
		game.troops[index] = other

## O estouro em si (ver IMP_DEATH_BLAST_SCENE) — nasce solto no nó da partida, não…
## ver docs/notas/troops__troop_death_effects.md#spawn-imp-death-blast
func _spawn_imp_death_blast(world_position: Vector2) -> void:
	var effect := game.IMP_DEATH_BLAST_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.position = world_position
	game.add_child(effect)

## Partículas do estouro da tropa PÓLVORA (PolvoraBurst.tscn).
func _spawn_polvora_burst(world_position: Vector2) -> void:
	var effect := game.POLVORA_BURST_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.position = world_position
	game.add_child(effect)

## Divisão: o membro que acabou de morrer vira "split_on_death" slimes menores (ver…
## ver docs/notas/troops__troop_death_effects.md#split-dying-troop
func _split_dying_troop(troop: Dictionary) -> void:
	# A cria da RAINHA não faz mitose (ver docs/notas/towers__slime_tower.md
	# #slime-core-fire): ela é "queen_cell", contada pelo teto 1/2/3 da torre;
	# sem este corte, um slime_padrao nível 2 (SLIME_CORE_TROOP_LEVEL) se
	# dividia em 2 gerações — até 6 corpos extras por uma litter de 1 — porque
	# o teto de gerações do split é o visual_level, não o nível da torre.
	if troop.get("queen_cell", null) != null:
		return
	var stats := ts._troop_stats(troop)
	# Fallback por-INSTANCIA: variante CISAO da torre ESPECIAL (2026-09-02) se
	# divide sem ser Slime. O teto por geracao logo abaixo continua valendo.
	var split_count := int(stats.get("split_on_death", troop.get("split_on_death", 0)))
	if split_count <= 0:
		return
	# Cascata por nível do reforço (2026-08-28, pedido do usuário): nível 1 só deixa a…
	# ver docs/notas/troops__troop_death_effects.md#generation
	var generation := int(troop.get("slime_generation", 0))
	if generation >= int(troop.get("visual_level", 1)):
		return
	var phantom := {
		"team": str(troop.team),
		"lane": int(round(float(troop.lane))),
		"wide_offset": float(troop.get("wide_offset", 0.0)),
		"x": float(troop.x),
		"type": str(troop.type),
		"visual_level": int(troop.get("visual_level", 1)),
		"generation": generation + 1,
		# Razão elevada à geração (ver comentário de "split_hp_ratio" em troop_registry.gd)…
		# ver docs/notas/troops__troop_death_effects.md#bloco-8
		"hp": maxi(roundi(float(ts._troop_max_hp(troop)) * pow(float(stats.get("split_hp_ratio", troop.get("split_hp_ratio", 0.5))), float(generation + 1))), 1),
		"count": split_count,
	}
	_pending_splits.append(phantom)

func _resolve_slime_split(phantom: Dictionary) -> void:
	var count := int(phantom.get("count", 0))
	for _index in count:
		var spawn_x := clampf(float(phantom.x), 0.0, float(game.COLS))
		# A divisão conserva tanto a lane quanto a faixa interna do slime morto.
		# Espalhar os filhos entre 0 e 1 os fazia parecer nascer nas lanes vizinhas.
		var source_wide_offset := clampf(float(phantom.get("wide_offset", 0.0)), 0.0, 1.0)
		var child := ts._make_troop(str(phantom.team), int(phantom.lane), spawn_x, str(phantom.type), int(phantom.visual_level))
		child["hp"] = int(phantom.hp)
		child["slime_generation"] = int(phantom.get("generation", 1))
		child["wide_offset"] = source_wide_offset
		child["home_band"] = source_wide_offset
		child["wide_drift_target"] = source_wide_offset
		game.troops.append(child)
		var visual_nodes: Array = child.get("visual_nodes", [])
		if not visual_nodes.is_empty() and is_instance_valid(visual_nodes[0]):
			ts._update_troop_visual_node(visual_nodes[0], child)

## O Cuspe Corrosivo do Chefe (a poça que grudava E corroía em volta de onde o tiro…
## ver docs/notas/troops__troop_death_effects.md#bloco-10


## --- Decapitação do Vampiro (2026-08-31) ------------------------------ Skill de…
## ver docs/notas/troops__troop_death_effects.md#decap-seq
var _decap_seq := 0

## Chamado de dentro de TroopCombat._damage_group, no lugar em que o membro chegaria a…
## ver docs/notas/troops__troop_death_effects.md#decapitate-vampire
func _decapitate_vampire(body: Dictionary) -> bool:
	if str(body.get("type", "")) != "vampire":
		return false
	var stats := ts._troop_stats(body)
	if int(body.get("visual_level", 1)) < int(stats.get("decapitate_level", 99)):
		return false
	if bool(body.get("decapitated", false)):
		return false
	_decap_seq += 1
	var id := _decap_seq
	var scale := TroopCombat.DAMAGE_SCALE
	# O grupo vira o corpo sem cabeça NO LUGAR (mesmo Dictionary, mesmo nó de
	# cena — só troca o tipo, e _update_troop_visual_node passa a forçar
	# body_*_lvl3).
	body["type"] = "vampire_body"
	body["visual_level"] = 1
	body["hp"] = int(stats.get("body_hp", 5)) * scale
	body["decapitated"] = true
	body["decap_id"] = id
	body["attack_impact_at"] = -1.0
	body["attack_started"] = -1.0
	ts._arm_attack_clock(body)
	_spawn_decap_pulse(ts._troop_world_position(body))
	AudioManager.play_troop_death("vampire")
	var phantom := {
		"team": str(body.team),
		"lane": int(round(float(body.lane))),
		"wide_offset": float(body.get("wide_offset", 0.0)),
		"x": float(body.x),
		"decap_id": id,
		"head_hp": int(stats.get("head_hp", 4)),
	}
	_pending_decap_heads.append(phantom)
	return true


## Resolve efeitos que nasceram durante o último passo de combate. Isso fica
## fora de Tween de propósito: a borda da virada precisa enxergar os filhotes,
## explosões e cabeças antes de `CombatPhase.field_clear()` e `start_beat()`.
func has_pending_end_of_turn_effects() -> bool:
	return not _pending_death_blasts.is_empty() or not _pending_splits.is_empty() or not _pending_decap_heads.is_empty()


func resolve_pending_end_of_turn_effects() -> void:
	var guard := 0
	while has_pending_end_of_turn_effects() and guard < 128:
		guard += 1
		var blasts := _pending_death_blasts
		_pending_death_blasts = []
		for entry in blasts:
			_resolve_death_blast(
				entry.phantom,
				entry.world_position,
				float(entry.radius),
				int(entry.damage),
				float(entry.burn_duration),
				bool(entry.polvora),
			)
		var splits := _pending_splits
		_pending_splits = []
		for phantom in splits:
			_resolve_slime_split(phantom)
		var heads := _pending_decap_heads
		_pending_decap_heads = []
		for phantom in heads:
			_spawn_decap_head(phantom)


## A recuperação de uma virada travada descarta apenas efeitos diferidos que
## sobreviveram depois que o campo já ficou vazio.
func discard_pending_end_of_turn_effects() -> void:
	_pending_death_blasts.clear()
	_pending_splits.clear()
	_pending_decap_heads.clear()

func _decap_body_by_id(id: int) -> Dictionary:
	if id == 0:
		return {}
	for t in game.troops:
		if str(t.get("type", "")) == "vampire_body" and int(t.get("decap_id", 0)) == id and ts._group_count(t) > 0:
			return t
	return {}

func _spawn_decap_head(phantom: Dictionary) -> void:
	var id := int(phantom.get("decap_id", 0))
	var body := _decap_body_by_id(id)
	if body.is_empty():
		return # o corpo morreu antes da cabeça nascer — decapitação abortada
	var head := ts._make_troop(str(phantom.get("team", "")), int(phantom.get("lane", 0)), float(phantom.get("x", 0.0)), "vampire_head", 1)
	head["hp"] = int(phantom.get("head_hp", 4)) * TroopCombat.DAMAGE_SCALE
	head["decap_id"] = id
	head["decapitated"] = true
	head["wide_offset"] = float(phantom.get("wide_offset", 0.0))
	head["wide_drift_target"] = float(phantom.get("wide_offset", 0.0))
	# Coleira de sangue: reusa o fio fino do Vínculo de Sangue (ver
	# _sync_blood_bond em troop_visuals.gd) ligando a cabeça ao corpo.
	head["blood_bond_ally"] = body
	game.troops.append(head)
	var vn: Array = head.get("visual_nodes", [])
	if not vn.is_empty() and is_instance_valid(vn[0]):
		(vn[0] as Node2D).z_index = 3
		ts._update_troop_visual_node(vn[0], head)

## Cabeça-drone morreu (chamado de TroopCombat._damage_group): o corpo sem
## cabeça cai junto — sem cabeça não há o que recompor.
func _collapse_decapitated_body(head: Dictionary) -> void:
	var body := _decap_body_by_id(int(head.get("decap_id", 0)))
	if body.is_empty():
		return
	body["hp"] = 0
	ts._queue_troop_death(body)

## Fim da virada (chamado de ArcaneFeintMatch._resolve_beat): toda cabeça-drone viva…
## ver docs/notas/troops__troop_death_effects.md#resolve-decapitations
func _resolve_decapitations() -> void:
	var scale := TroopCombat.DAMAGE_SCALE
	for i in game.troops.size():
		var head: Dictionary = game.troops[i]
		if str(head.get("type", "")) != "vampire_head" or ts._group_count(head) <= 0:
			continue
		var body := _decap_body_by_id(int(head.get("decap_id", 0)))
		if body.is_empty():
			continue
		var vstats: Dictionary = game.TROOP_TYPES.get("vampire", {})
		body["type"] = "vampire"
		body["visual_level"] = 3
		body["hp"] = int(vstats.get("recompose_hp", 3)) * scale
		body.erase("decap_id")
		# body["decapitated"] fica true de propósito: uma vez por vida.
		ts._arm_attack_clock(body)
		_spawn_decap_pulse(ts._troop_world_position(body))
		head["hp"] = 0
		ts._queue_troop_death(head)
		game.troops[i] = head

## Pulso roxo (reusa o efeito da suga-vida do Vampiro) no pescoço quando a
## cabeça se solta e quando as metades se reúnem.
func _spawn_decap_pulse(world_position: Vector2) -> void:
	var fx := game.VAMPIRE_DRAIN_HEAL_EFFECT_SCENE.instantiate() as Node2D
	if fx == null:
		return
	fx.position = world_position
	fx.z_index = 3
	game.add_child(fx)
