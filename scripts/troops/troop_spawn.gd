extends RefCounted
class_name TroopSpawn
## troop_spawn.gd — NASCER e MORRER (quebra de troop_movement.gd,
## 2026-09-09). O ciclo de vida da tropa fora da marcha: montar o Dictionary
## da tropa, instanciar o corpo visual, a fila de nascimento por lane, a onda
## paga, o revive e a carga do Caixão, e a morte. O PELOTÃO (fusão de dois
## grupos, "members", corpos extras) foi REMOVIDO em 2026-09-17: toda tropa
## é única, com um corpo e uma vida (`hp`).
## ver docs/notas/troops__troop_spawn.md#cabecalho
const WinRush = preload("res://scripts/troops/troop_win_rush.gd")
var game: Node2D
var ts: TroopSystem
var core: TroopMovement

func _init(match_node: Node2D, troop_system: TroopSystem, troop_movement: TroopMovement) -> void:
	game = match_node
	ts = troop_system
	core = troop_movement

## Instancia mais um corpo (AnimatedSprite2D dentro da cena própria do tipo, ver…
## ver docs/notas/troops__troop_spawn.md#instantiate-troop-body

func _instantiate_troop_body(troop_type: String) -> Node2D:
	var probe: bool = MemProbe.is_enabled()
	var started_us: int = Time.get_ticks_usec() if probe else 0
	var body_scene: PackedScene = game.troop_body_scene(troop_type)
	if body_scene == null:
		return null
	var scene_done_us: int = Time.get_ticks_usec() if probe else 0
	var node := body_scene.instantiate() as Node2D
	var instantiate_done_us: int = Time.get_ticks_usec() if probe else 0
	node.scale = Vector2(game.TROOP_VISUAL_SCALE, game.TROOP_VISUAL_SCALE)
	# Brasa permanente de quem é do exército Infernal (ver "infernal_ember_aura" em…
	# ver docs/notas/troops__troop_spawn.md#bloco-3
	if bool(game.TROOP_TYPES.get(troop_type, {}).get("infernal_ember_aura", false)):
		var ember := game.INFERNAL_EMBER_AURA_SCENE.instantiate() as CPUParticles2D
		if ember != null:
			ember.name = "InfernalEmberAura"
			ember.z_index = -1
			# Tropa "especial" (Beholder Infernal, ver ts._troop_slot_of_type) já nasce em…
			# ver docs/notas/troops__troop_spawn.md#bloco-4
			if ts._troop_slot_of_type(troop_type) == "especial":
				ember.scale_amount_min = 2.5
				ember.scale_amount_max = 3.5
			node.add_child(ember)
	# Corpo vivo entra na camada Y-ordenada (ver game.troop_body_layer) — a de baixo na…
	# ver docs/notas/troops__troop_spawn.md#body-parent
	var body_parent: Node = game.troop_body_layer if game.troop_body_layer != null else game
	# O invólucro fica na posição de chão e participa do Y-sort. A cena da tropa
	# continua intacta como filha, podendo subir visualmente sem mudar sua ordem.
	var sort_anchor := Node2D.new()
	sort_anchor.name = "TroopSortAnchor"
	sort_anchor.set_meta(TROOP_SORT_ANCHOR_META, true)
	sort_anchor.z_as_relative = true
	sort_anchor.z_index = 0
	node.z_as_relative = true
	node.z_index = 0
	sort_anchor.add_child(node)
	var before_add_us: int = Time.get_ticks_usec() if probe else 0
	body_parent.add_child(sort_anchor)
	if probe:
		var finished_us: int = Time.get_ticks_usec()
		var total_us: int = finished_us - started_us
		# Só imprime o tipo investigado ou uma criação realmente lenta. Não vira
		# log por frame: este método só roda quando nasce um corpo visual.
		if troop_type == "vampire" or total_us >= 2000:
			print("[TroopSpawnPerf] tipo=%s load=%.2fms instantiate=%.2fms setup=%.2fms add_child=%.2fms total=%.2fms" % [
				troop_type,
				float(scene_done_us - started_us) / 1000.0,
				float(instantiate_done_us - scene_done_us) / 1000.0,
				float(before_add_us - instantiate_done_us) / 1000.0,
				float(finished_us - before_add_us) / 1000.0,
				float(total_us) / 1000.0,
			])
	return node

## Teto de corpos VIVOS por time e por lane (2026-08-29, depois de ver a partida…
## ver docs/notas/troops__troop_spawn.md#lane-cap-enabled
const LANE_CAP_ENABLED := false
const MAX_LIVE_TROOPS_PER_LANE := 8

## Teto da RESERVA (game.pending_troop_spawns).
## ver docs/notas/troops__troop_spawn.md#max-pending-troops-per-lane
const MAX_PENDING_TROOPS_PER_LANE := 10
const TROOP_SORT_ANCHOR_META := &"troop_y_sort_anchor"

func _live_troop_count(team: String, lane: int) -> int:
	var total := 0
	for troop in game.troops:
		if str(troop.get("team", "")) == team and int(troop.get("lane", -1)) == lane and ts._group_count(troop) > 0:
			total += 1
	return total

## A tropa "especial" passa por cima do teto de proposito.
## ver docs/notas/troops__troop_spawn.md#lane-is-full
func _lane_is_full(team: String, lane: int, troop_type: String = "") -> bool:
	if not LANE_CAP_ENABLED:
		return false
	if troop_type != "" and ts._troop_slot_of_type(troop_type) == "especial":
		return false
	return _live_troop_count(team, lane) >= MAX_LIVE_TROOPS_PER_LANE

func _make_troop(team: String, lane: int, spawn_x: float, troop_type: String = "skeleton", visual_level: int = 1, wide_offset_hint: float = -1.0, forge_troop: bool = false) -> Dictionary:
	var stats: Dictionary = game.TROOP_TYPES.get(troop_type, game.TROOP_TYPES.get("skeleton", {}))
	# Essa variação nasce junto com o soldado e permanece estável. Ela quebra a
	# fila perfeita sem fazer a unidade "tremer" ou trocar de posição a cada frame.
	var visual_offset := Vector2(randf_range(-2.8, 2.8), randf_range(-1.8, 1.8))
	var visual_phase := randi_range(0, ts._animation_frame_count(troop_type, "walk") - 1)
	# Desmanchar o "compasso de metrônomo" (queixa de 2026-08-21, o pelotão inteiro…
	# ver docs/notas/troops__troop_spawn.md#recovery-scale
	var recovery_scale := randf_range(0.85, 1.15)
	# Mesma ideia do respiro acima, agora pra MARCHA (pedido do usuário 2026-08-27…
	# ver docs/notas/troops__troop_spawn.md#move-speed-scale
	var move_speed_scale := randf_range(0.92, 1.08)
	# Folga própria na convergência de altura (ver _wide_converge_offset abaixo, mesmo…
	# ver docs/notas/troops__troop_spawn.md#converge-jitter
	var converge_jitter := randf_range(-0.06, 0.06)
	# Folga própria no alcance de engajamento — espalha o encontro em X.
	# ver docs/notas/troops__troop_reach.md#reach-jitter
	var reach_jitter := randf_range(-0.25, 0.25)
	# Vida da tropa já com o nível do reforço (ver TROOP_LEVEL_STATS em
	# troop_registry.gd) — o mesmo cálculo de ts._troop_max_hp, repetido aqui
	# porque o Dictionary da tropa ainda não existe pra ser consultado.
	var level_stats: Dictionary = game.TROOP_LEVEL_STATS.get(clampi(visual_level, 1, 4), game.TROOP_LEVEL_STATS[1])
	# x TroopCombat.DAMAGE_SCALE, igual a ts._troop_max_hp — esta e a copia da
	# conta que existe porque o Dictionary da tropa ainda nao existe aqui.
	var member_hp := maxi(roundi(float(int(stats.get("max_hp", 3))) * float(level_stats.get("hp_mult", 1.0)) * float(TroopCombat.DAMAGE_SCALE)), 1)
	# Altura DENTRO da lane larga (cena2, ver game.wide_central_lane): 0 = colada na…
	# ver docs/notas/troops__troop_spawn.md#wide-offset
	# SEM PISTA DE FAIXA: sorteia uma das DUAS metades, nunca uma altura solta
	# (2026-09-14). Nascer entre as duas deixava a tropa num trilho que
	# não é o de ninguém — ver MarchBand.nearest_band e TroopBandLock.
	var wide_offset := wide_offset_hint if wide_offset_hint >= 0.0 else (MarchBand.nearest_band(randf()) if game.wide_central_lane else 0.0)
	# "walk_frame"/"walk_frame_clock" saíram do dicionário em 2026-09-02: o frame de…
	# ver docs/notas/troops__troop_spawn.md#troop
	var troop := {"team": team, "lane": lane, "wide_offset": wide_offset, "home_band": wide_offset, "wide_drift_target": wide_offset, "wide_drift_until": 0.0, "x": spawn_x, "type": troop_type, "hp": member_hp, "attack_clock": 0.0, "recovery_scale": recovery_scale, "move_speed_scale": move_speed_scale, "converge_jitter": converge_jitter, "reach_jitter": reach_jitter, "attack_phase": randf(), "attack_started": -1.0, "attack_impact_at": -1.0, "attack_facing": "side", "walk_started": game.animation_clock, "visual_offset": visual_offset, "visual_phase": visual_phase, "visual_level": clampi(visual_level, 1, 4), "forge_troop": forge_troop, "buffs": [], "visual_nodes": [], "entered_board": spawn_x > 0.0 and spawn_x < float(game.COLS)}
	# CORREDOR da faixa de virada (2026-09-13, ver TroopRunnerRoute): quem nasce
	# NA faixa não marcha em linha reta — ele tem rota própria, em L, por fora
	# da zona de construção. A lane é o único sinal necessário, então qualquer
	# lugar que despeje tropa na faixa herda o comportamento sem plumbing.
	if game.comeback_lane_system != null and game.comeback_lane_system.is_lane(lane):
		TroopRunnerRoute.mark(game, troop)
	# Já nasce armada: marcha até o inimigo e bate no encosto, sem esperar.
	# ver docs/notas/troops__troop_spawn.md#bloco-14
	ts._arm_attack_clock(troop)
	# Cena própria do tipo exato primeiro (as 8 de game.troop_body_scene(), com nível…
	# ver docs/notas/troops__troop_spawn.md#node
	var node := _instantiate_troop_body(troop_type)
	if node != null:
		troop["visual_nodes"] = [node]
		# Posiciona JÁ, no mesmo frame em que nasce.
		# ver docs/notas/troops__troop_spawn.md#bloco-16
		ts._update_troop_visual_node(node, troop)
	return troop

## "delay" (2026-08-26, pedido do usuário): mesma ideia do delay de…
## ver docs/notas/troops__troop_spawn.md#wave-member-stagger
const WAVE_MEMBER_STAGGER := 0.8

## `visual_level` (2026-09-08): a WAVE GRÁTIS da relíquia sobe de nível junto com as…
## ver docs/notas/troops__troop_spawn.md#spawn-wave
func _spawn_wave(team: String, lane: int, troop_type: String = "skeleton", delay: float = 0.0, visual_level: int = 1, band: float = -1.0) -> void:
	# `band` (2026-09-14): a WAVE também escolhe grid. Os três entram na MESMA
	# faixa — a fila deles é no eixo X, pelo WAVE_MEMBER_STAGGER logo abaixo,
	# igual à leva das torres. Antes cada um sorteava a própria altura e a wave
	# saía espalhada por grids que ninguém pediu.
	for index in 3:
		# Três tropas independentes. Todas entram pelo mesmo ponto; a fila
		# garante a formação da retaguarda.
		var spawn_x := 0.25 if team == "blue" else float(game.COLS) - 1.25
		# ...só que "mesmo ponto" + "mesmo instante" = os três sprites nascendo um EM CIMA do…
		# ver docs/notas/troops__troop_spawn.md#bloco-26
		_queue_troop_spawn(team, lane, spawn_x, troop_type, visual_level, delay + float(index) * WAVE_MEMBER_STAGGER, band)

## "delay" (2026-08-24, pedido do usuário): segundos a esperar antes desta tropa…
## ver docs/notas/troops__troop_spawn.md#queue-troop-spawn
func _queue_troop_spawn(team: String, lane: int, spawn_x: float, troop_type: String = "skeleton", visual_level: int = 1, delay: float = 0.0, wide_offset_hint: float = -1.0, forge_troop: bool = false, variant_mods: Dictionary = {}, source_tower: Variant = null) -> void:
	# Reserva cheia (ver MAX_PENDING_TROOPS_PER_LANE): esta batida da torre se perde.
	# ver docs/notas/troops__troop_spawn.md#bloco-28
	if LANE_CAP_ENABLED and ts._troop_slot_of_type(troop_type) != "especial":
		var waiting := 0
		for pending in game.pending_troop_spawns:
			if str(pending.get("team", "")) == team and int(pending.get("lane", -1)) == lane:
				waiting += 1
		if waiting >= MAX_PENDING_TROOPS_PER_LANE:
			return
	var pending := {"team": team, "lane": lane, "x": spawn_x, "type": troop_type, "level": visual_level, "delay": maxf(delay, 0.0), "wide_offset_hint": wide_offset_hint, "forge_troop": forge_troop, "variant_mods": variant_mods}
	if source_tower is Vector2i:
		pending["source_tower"] = source_tower
	game.pending_troop_spawns.append(pending)

## Já existe uma tropa VIVA de `troop_type` do time `team` na lane `lane`?
## ver docs/notas/troops__troop_spawn.md#lane-has-living-troop-type
func _lane_has_living_troop_type(team: String, troop_type: String, lane: int) -> bool:
	for troop in game.troops:
		if str(troop.get("team", "")) == team and str(troop.get("type", "")) == troop_type and int(troop.get("lane", -1)) == lane and ts._group_count(troop) > 0:
			return true
	return false

func _process_troop_spawn_queue(delta: float) -> void:
	# A espera de cada um corre em paralelo (todos descontam o mesmo delta),
	# então os atrasos são absolutos — 0s / 2.2s / 4.4s nascem nesses
	# instantes, não somados um em cima do outro.
	for index in game.pending_troop_spawns.size():
		var pending: Dictionary = game.pending_troop_spawns[index]
		pending["delay"] = maxf(float(pending.get("delay", 0.0)) - delta, 0.0)
		game.pending_troop_spawns[index] = pending
	var spawned := 0
	var index := 0
	while index < game.pending_troop_spawns.size() and spawned < game.TROOPS_SPAWNED_PER_FRAME:
		var spawn: Dictionary = game.pending_troop_spawns[index]
		# Reforço de torre não pode sobreviver à torre que o criou. Ordens, eventos
		# e habilidades não carregam source_tower e continuam sendo independentes.
		if not _pending_source_is_valid(spawn):
			game.pending_troop_spawns.remove_at(index)
			continue
		# Lane lotada: NAO nasce e NAO some — continua na fila esperando vaga
		# (ver MAX_LIVE_TROOPS_PER_LANE). E isto que tira o amontoado da tela
		# sem o jogador perder a producao que ja pagou.
		if _lane_is_full(str(spawn.team), int(spawn.lane), str(spawn.get("type", ""))):
			index += 1
			continue
		if float(spawn.get("delay", 0.0)) > 0.0:
			# Ainda esperando a vez dele; quem está atrás na fila e já venceu
			# o prazo pode passar na frente (a ordem da fila não é ordem de
			# chegada, é ordem de agendamento).
			index += 1
			continue
		game.pending_troop_spawns.remove_at(index)
		var new_troop := _make_troop(str(spawn.team), int(spawn.lane), float(spawn.x), str(spawn.type), int(spawn.get("level", 1)), float(spawn.get("wide_offset_hint", -1.0)), bool(spawn.get("forge_troop", false)))
		_apply_variant_mods(new_troop, spawn.get("variant_mods", {}))
		ForgeBlessing.stamp(new_troop, spawn)
		# Tropa do CHAMADO (ver hero_skill_final_stretch.gd): fora da conta da reta final.
		if bool(spawn.get("skill_call", false)):
			new_troop["skill_call"] = true
		if game.war_hero != null:
			game.war_hero.on_spawn(new_troop, spawn)
		if game.wide_central_lane and ts._troop_slot_of_type(str(new_troop.get("type", ""))) == "alcance":
			var source := str(spawn.get("source_tower", "queue"))
			ts.combat.debug_probe.note_spawn(new_troop, source)
		# SOMBRA (ver TowerVariantEffects): o prazo de invisibilidade pra torre
		# so pode ser carimbado AQUI — _apply_variant_mods e static e nao tem o
		# relogio da partida.
		TowerVariantEffects.stamp_spawn_effects(new_troop, spawn.get("variant_mods", {}), game.animation_clock)
		game.troops.append(new_troop)
		spawned += 1


## Limpeza barata usada pela condicao de campo vazio antes de contar a fila.
## Reforcos sem torre de origem sao orfaos e nao podem impedir o fim da
## virada; entradas comuns continuam esperando o atraso normalmente.
func _prune_invalid_pending_spawns() -> void:
	if game.pending_troop_spawns.is_empty():
		return
	var kept: Array[Dictionary] = []
	for pending in game.pending_troop_spawns:
		if _pending_source_is_valid(pending):
			kept.append(pending)
	game.pending_troop_spawns = kept


func _pending_source_is_valid(spawn: Dictionary) -> bool:
	if not spawn.has("source_tower"):
		return true
	var source_tower: Variant = spawn["source_tower"]
	if not (source_tower is Vector2i):
		return false
	if not game.towers.has(source_tower):
		return false
	if str(game.towers[source_tower]) != str(spawn.get("team", "")):
		return false
	# Venda selada depois da leva entrar na fila: o que ainda não nasceu some.
	if TowerSell.being_sold(game, source_tower):
		return false
	return not game.tower_system._is_tower_disabled(source_tower)

## Aplica a variante A/B da torre no reforço recém-nascido.
## ver docs/notas/troops__troop_spawn.md#apply-variant-mods
func _apply_variant_mods(troop: Dictionary, mods: Dictionary) -> void:
	TowerVariants._apply_variant_mods(troop, mods)

## melee_base nível 1: escudo consumível (novo a cada rajada da torre, ver
## ts._damage_group). Nível 2+: soma redução de dano permanente (ícone "armor",
## sem stack — só presença, ver MatchRenderer._draw_troop_buff_icons).

## walk_in_duration <= 0 usa game.VAMPIRE_REVIVE_WALK_IN_DURATION (o padrão do núcleo…
## ver docs/notas/troops__troop_spawn.md#spawn-reviving-troop
func _spawn_reviving_troop(owner: String, spawn_pos: Vector2, target_lane: int, troop_type: String, walk_in_duration: float = 0.0, visual_level: int = 1, target_wide_offset: float = -1.0) -> void:
	# O vampiro tem TRES fontes de nascimento (reforco da batida, Chamado dos Mortos e…
	# ver docs/notas/troops__troop_spawn.md#bloco-32
	if _lane_is_full(owner, target_lane, troop_type):
		return
	var spawn_x := clampf((spawn_pos.x - game.ORIGIN.x) / game.CELL, 0.0, float(game.COLS))
	var spawn_lane: float = (spawn_pos.y - game.ORIGIN.y) / game.CELL
	var troop := _make_troop(owner, int(round(spawn_lane)), spawn_x, troop_type, visual_level)
	troop.lane = spawn_lane
	troop["intro"] = "reviving"
	troop["intro_started"] = game.animation_clock
	troop["intro_target_lane"] = target_lane
	troop["intro_target_wide_offset"] = target_wide_offset
	troop["intro_walk_duration"] = walk_in_duration if walk_in_duration > 0.0 else game.VAMPIRE_REVIVE_WALK_IN_DURATION
	game.troops.append(troop)

## Esqueleto do Caixão elite do vampiro (2026-08-27, ver game.tower_system.
## ver docs/notas/troops__troop_spawn.md#spawn-charging-troop
func _spawn_charging_troop(owner: String, spawn_pos: Vector2, target: Dictionary, troop_type: String, damage: int, speed: float, visual_level: int = 1) -> void:
	if ts._group_count(target) <= 0:
		return
	var troop := _make_charge(owner, spawn_pos, ts._troop_world_position(target), troop_type, damage, speed, visual_level)
	troop["charge_target"] = target
	game.troops.append(troop)


## SALVA CHEIA da elite (ver EliteVolley): o esqueleto corre até um PONTO do
## chão e morde quem estiver lá quando chega.
func _spawn_charging_point(owner: String, spawn_pos: Vector2, point: Vector2, troop_type: String, damage: int, speed: float, visual_level: int = 1) -> void:
	var troop := _make_charge(owner, spawn_pos, point, troop_type, damage, speed, visual_level)
	troop["charge_point"] = point
	game.troops.append(troop)


func _make_charge(owner: String, spawn_pos: Vector2, target_pos: Vector2, troop_type: String, damage: int, speed: float, visual_level: int) -> Dictionary:
	var spawn_x := clampf((spawn_pos.x - game.ORIGIN.x) / game.CELL, 0.0, float(game.COLS))
	var spawn_row: float = (spawn_pos.y - game.ORIGIN.y) / game.CELL
	var spawn_lane: int = game._nearest_lane(roundi(spawn_row))
	var troop := _make_troop(owner, spawn_lane, spawn_x, troop_type, visual_level)
	# A lane larga desenha lane + wide_offset * span. A carga leva sua fileira
	# absoluta para não somar a faixa aleatória escolhida no nascimento.
	troop["charge_row"] = spawn_row
	var target_x := clampf((target_pos.x - game.ORIGIN.x) / game.CELL, 0.0, float(game.COLS))
	troop["outro"] = "charging"
	troop["outro_from_x"] = spawn_x
	troop["outro_from_lane"] = spawn_row
	troop["outro_target_x"] = target_x
	troop["outro_target_lane"] = (target_pos.y - game.ORIGIN.y) / game.CELL
	troop["charge_speed"] = maxf(speed, 0.001)
	troop["charge_damage"] = damage
	var visual_nodes: Array = troop.get("visual_nodes", [])
	if not visual_nodes.is_empty():
		var visual_node := visual_nodes[0] as Node2D
		if visual_node != null:
			ts._update_troop_visual_node(visual_node, troop)
	return troop

func _queue_troop_death(troop: Dictionary) -> void:
	# ARRANCADA: lido antes de tudo, enquanto o par ainda aponta pra ela (ver troop_win_rush.gd).
	WinRush.on_death(game, ts, troop)
	# A lane guarda onde a linha quebrou (ver march_wear_layer.gd). Lido AQUI,
	# antes de o corpo sair da lista: depois disto o grupo já não tem posição.
	if game.march_wear_layer:
		game.march_wear_layer.stain(game.troop_system._troop_world_position(troop), str(troop.team))
	# HERÓI EM CAMPO: sem corpo caído — o herói não morre, ele sai de campo e
	# volta pra base (ver HeroLaneUnit.on_troop_death).
	if game.hero_lane_unit != null and game.hero_lane_unit.on_troop_death(troop):
		return
	# TORRE MARCHANDO: sem corpo caído — a torre inteira sai (ver TowerMarch).
	if game.tower_march != null and game.tower_march.on_troop_death(troop):
		return
	# O grupo é removido da lógica assim que perde o último membro, mas a
	# animação continua visível por um instante até chegar no último frame.
	var corpse := {
		"team": troop.team,
		"lane": troop.lane,
		"wide_offset": troop.get("wide_offset", 0.0),
		"x": troop.x,
		"type": troop.type,
		"facing": "side",
		"started": game.animation_clock,
		# Sem isto o corpo caído sempre montava o nome de animação como se fosse nível 1 (ver…
		# ver docs/notas/troops__troop_spawn.md#bloco-34
		"visual_level": int(troop.get("visual_level", 1)),
		# ENTULHO (2026-09-02, bug relatado pelo usuário: "o entulho ainda continua lá, os…
		# ver docs/notas/troops__troop_spawn.md#bloco-35
		"min_hold": float(troop.get("variant_debris_seconds", 0.0)),
	}
	if troop.has("rune_core_hit_cell"):
		corpse["rune_core_hit_cell"] = troop["rune_core_hit_cell"]
	game.fallen_troops.append(corpse)

## Chama sempre que um troop sai de `game.troops` (morreu de vez, fundiu com
## outro grupo, saiu do tabuleiro) — sem isso o nó da cena fica órfão na
## árvore, visível parado no último lugar onde a tropa foi vista.

func _free_troop_visual(troop: Dictionary) -> void:
	for node in troop.get("visual_nodes", []):
		if node != null and is_instance_valid(node):
			var visual := node as Node2D
			var sort_anchor := visual.get_parent() as Node2D
			if sort_anchor != null and sort_anchor.has_meta(TROOP_SORT_ANCHOR_META):
				sort_anchor.queue_free()
			else:
				visual.queue_free()
	# Fio do Vínculo de Sangue do Vampiro (ver _sync_blood_bond em
	# troop_visuals.gd) vive solto no `game`, não é filho do corpo — precisa
	# ser liberado à parte quando o Vampiro sai de cena.
	var bond_line: Variant = troop.get("blood_bond_line")
	if bond_line != null and is_instance_valid(bond_line):
		bond_line.queue_free()

## Substitui `game.troops = <nova lista>` — libera o(s) nó(s) de qualquer grupo que
## não sobreviveu ao corte, mantendo os nós de quem continua vivo.

func _set_troops(new_troops: Array[Dictionary]) -> void:
	var kept := {}
	for troop in new_troops:
		for node in troop.get("visual_nodes", []):
			if node != null:
				kept[node] = true
	for troop in game.troops:
		var survives := false
		for node in troop.get("visual_nodes", []):
			if node != null and kept.has(node):
				survives = true
				break
		if not survives:
			# Só é saída de verdade quando o corpo tinha nó; os sem nó a varredura acha.
			if not troop.get("visual_nodes", []).is_empty():
				ts.pairing.on_removed(troop)
			_free_troop_visual(troop)
	game.troops = new_troops
	ts.combat.targeting.invalidate()
