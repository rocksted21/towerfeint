extends RefCounted
class_name TowerReinforcements
## tower_reinforcements.gd — pedaço de tower_system.gd (quebra de 2026-09-09):
## a LEVA. Quantos corpos cada torre despeja por batida e de que nível
## (TOWER_PULSE_BATCH / RANGE_TOWER_PULSE_BATCH / FORGE_PULSE_BATCH), a ordem
## de formação por arquétipo,
## os atrasos que desencostam irmãs e torres, e o `_spawn_tower_reinforcements`
## que põe tudo isso no campo.
## ver docs/notas/towers__tower_reinforcements.md#cabecalho
var game: Node2D
var core: TowerSystem

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system

## O QUE SAI POR VIRADA, por nível, mora em res://tuning/tower_pulse_tuning.tres
## desde 2026-09-16 (TOWER_PULSE_BATCH / RANGE_TOWER_PULSE_BATCH /
## FORGE_PULSE_BATCH viraram campos do Resource, editáveis no Inspector).
## ver docs/notas/towers__tower_reinforcements.md#tower-pulse-tuning
const PULSE_TUNING: TowerPulseTuning = preload("res://tuning/tower_pulse_tuning.tres")

## SEM USO desde a onda de 2026-08-29. Mantida como registro da forma antiga do
## spawn (leva unica por batida, sem acumular).
const TOWER_REINFORCEMENT_LEVELS := {
	1: [1],
	2: [2],
	3: [3],
}
## Respiro entre um pelotão e o do nível seguinte.
## ver docs/notas/towers__tower_reinforcements.md#tower-reinforcement-level-delay
const TOWER_REINFORCEMENT_LEVEL_DELAY := {
	1: 0.0,
	2: 0.8,
	3: 2.6,
}

## A tabela acima atrasa por NÍVEL, e só.
## ver docs/notas/towers__tower_reinforcements.md#tower-reinforcement-sibling-stagger
const TOWER_REINFORCEMENT_SIBLING_STAGGER := 0.45
const TOWER_REINFORCEMENT_TOWER_STAGGER := 0.3

## Distância entre unidades que nascem no MESMO grid. Elas continuam na mesma
## faixa vertical, mas entram em fila no eixo X para até oito corpos não
## nascerem empilhados nem sufocarem a entrada do grid.
const SAME_GRID_SPAWN_GAP_CELLS := 0.8

## Corpos da mesma leva quando ela nasce ONDE A BOLA DE FOGO DO CHAMADO caiu (ver
## hero_skill_call.gd#leva-no-mesmo-grid): grupo pequeno e centrado no impacto, nao a
## fila longa que sai da borda.
const CALL_CLUSTER_GAP_CELLS := 0.4

## LINHA DE FORMAÇÃO (2026-08-29, pedido do usuário).
## ver docs/notas/towers__tower_reinforcements.md#tower-reinforcement-slot-order
const TOWER_REINFORCEMENT_SLOT_ORDER := {
	"melee_base": 0,
	"melee_especial": 1,
	"alcance": 2,
	"especial": 3,
}
## Meio grid entre uma fileira da formação e a de trás.
const TOWER_REINFORCEMENT_SLOT_GAP_CELLS := 0.5
## Quanto a FRENTE da formação (o melee_base, rank 0) já nasce recuada pra fora da…
## ver docs/notas/towers__tower_reinforcements.md#tower-reinforcement-formation-lead-cells
const TOWER_REINFORCEMENT_FORMATION_LEAD_CELLS := 1.0

## A torre ESPECIAL fica de fora da leva acima de propósito: ela já tem teto de 1…
## ver docs/notas/towers__tower_reinforcements.md#tower-pulse
var tower_pulse := {}
## Alternância dos dois grids de cada lane larga, separada por torre.
## ver docs/notas/troops__march_band.md#tower-spawn-alternation
var tower_grid_spawn_count := {}

func _tower_reinforcement_levels(cell: Vector2i, slot: String) -> Array:
	if slot == "mina":
		return []
	var level := core.state._tower_level(cell)
	# A FORJA (2026-09-01, pedido do usuário: "tirar essa trava, deixe spawnando…
	# ver docs/notas/towers__tower_reinforcements.md#bloco-9
	if cell == game.neutral_tower_cell:
		return PULSE_TUNING.batch_for(PULSE_TUNING.forge_batch, level)
	# A ESPECIAL: 1 corpo do proprio nivel, toda batida.
	# ver docs/notas/towers__tower_reinforcements.md#bloco-10
	if slot == "especial":
		return PULSE_TUNING.batch_for(PULSE_TUNING.especial_batch, level)
	if slot == "alcance":
		return PULSE_TUNING.batch_for(PULSE_TUNING.range_batch, level)
	# O GATE DE ACUMULACAO MORREU EM 2026-09-08 (ver TOWER_PULSE_BATCH).
	# ver docs/notas/towers__tower_reinforcements.md#bloco-11
	return PULSE_TUNING.batch_for(PULSE_TUNING.melee_batch, level)

## Quantos grids atrás da própria borda este arquétipo nasce (ver…
## ver docs/notas/towers__tower_reinforcements.md#slot-formation-setback
func _slot_formation_setback(slot: String) -> float:
	var rank := int(TOWER_REINFORCEMENT_SLOT_ORDER.get(slot, 0))
	return TOWER_REINFORCEMENT_FORMATION_LEAD_CELLS + float(rank) * TOWER_REINFORCEMENT_SLOT_GAP_CELLS


func _tower_spawn_band(cell: Vector2i, feeder_row: int) -> float:
	var bands: Array = MarchBand.tower_spawn_bands(game, feeder_row)
	if bands.size() < 2:
		return MarchBand.for_tower(game, cell)
	var first_band := MarchBand.for_tower(game, cell)
	var first_index := 0 if absf(first_band - float(bands[0])) <= absf(first_band - float(bands[1])) else 1
	var spawn_count := int(tower_grid_spawn_count.get(cell, 0))
	return float(bands[(first_index + spawn_count) % 2])


## ONDE ESTA TORRE FAZ A LEVA ATERRISSAR, em coluna + faixa (0..1) — 1 ponto pro slot normal, 2
## pro ALCANCE (ela alimenta as duas lanes desde o início, ver o "if slot == alcance" abaixo).
## Puro, não gera corpo nenhum: o CHAMADO chama isto pra saber pra onde mandar a bola de fogo, e
## depois passa o MESMO resultado de volta em `cluster_at` — os dois lados nunca desalinham
## porque são a mesma conta, chamada duas vezes. ver docs/notas/heroes__hero_skill_call.md#leva-no-mesmo-grid
func _reinforcement_landing_spots(cell: Vector2i) -> Array:
	var owner: String = str(game.towers.get(cell, ""))
	if owner != "blue" and owner != "red":
		return []
	var slot := core.state._tower_slot(cell)
	var feeder_row := int(game.tower_feeder_row.get(cell, cell.y))
	var band := MarchBand.for_tower(game, cell)
	var col := 0.0 if owner == "blue" else float(game.COLS - 1)
	var spots: Array = [{"col": col, "band": band}]
	if slot != "alcance":
		return spots
	var lane_pool := core._tower_reinforcement_lane_pool(feeder_row)
	if lane_pool.size() > 1:
		spots.append({"col": col, "band": band})
		return spots
	if not game.wide_central_lane:
		return spots
	var source_bands: Array = MarchBand.tower_spawn_bands(game, feeder_row)
	var source_grid := 0
	if source_bands.size() > 1 and absf(band - float(source_bands[1])) < absf(band - float(source_bands[0])):
		source_grid = 1
	var opposite_row: int = int(game.tower_rows[2]) if feeder_row < int(game.FIELD_LANE) else int(game.tower_rows[0])
	var opposite_bands: Array = MarchBand.tower_spawn_bands(game, opposite_row)
	var second_band: float
	if opposite_bands.size() > 1:
		second_band = float(opposite_bands[1 - source_grid])
	else:
		var all_bands: Array = MarchBand.all_bands()
		second_band = float(all_bands[all_bands.size() - 1 - MarchBand.band_index_for(band)])
	spots.append({"col": col, "band": second_band})
	return spots


## Duplica na faixa de virada um reforço que já foi enfileirado no campo.
## Os contadores próprios mantêm a formação da nova rota independente do campo.
func _queue_comeback_echo(
	owner: String,
	echo_lane: int,
	spawn_band: float,
	setback: float,
	troop_type: String,
	spawn_level: int,
	delay: float,
	forge_troop: bool,
	variant_mods: Dictionary,
	source_tower: Vector2i,
	slot: String,
	echo_grid_spawn_count: Dictionary
) -> int:
	# -2 é um id válido para a lane norte; -1 é o único sentinela de lane fechada.
	if echo_lane == -1:
		return 0
	# A regra de 1 especial vivo é por rota; não barra a cópia só porque existe
	# outro especial marchando no campo central.
	if slot == "especial" and game.troop_system._lane_has_living_troop_type(owner, troop_type, echo_lane):
		return 0
	var lane_grid_counts: Dictionary = echo_grid_spawn_count[owner]
	var grid_index := int(lane_grid_counts.get(spawn_band, 0))
	lane_grid_counts[spawn_band] = grid_index + 1
	echo_grid_spawn_count[owner] = lane_grid_counts
	var grid_setback := float(grid_index) * SAME_GRID_SPAWN_GAP_CELLS
	var spawn_x := (0.0 - setback - grid_setback) if owner == "blue" else (float(game.COLS - 1) + setback + grid_setback)
	var pending_count_before: int = game.pending_troop_spawns.size()
	game.troop_system._queue_troop_spawn(owner, echo_lane, spawn_x, troop_type, spawn_level, delay, spawn_band, forge_troop, variant_mods, source_tower)
	return 1 if game.pending_troop_spawns.size() > pending_count_before else 0


## `cluster_at` (2026-09-28, pedido do usuario: "o spawn da tropa tem que nascer no mesmo
## grid onde a bola de fogo caiu"): {cell: [{"col":.., "band":..}, ...]} - 1 ponto pro slot
## normal, 2 pro ALCANCE. Vem de `_reinforcement_landing_spots` (mesma conta, chamada antes
## pelo CHAMADO pra mandar a bola de fogo pro MESMO lugar). {} = comportamento de sempre.
## `top_only` (CHAMADO 09-29): só 1 tropa, a de maior nível; sem JUNTAR nem leva do golpe.
func _spawn_tower_reinforcements(only_cells: Array = [], cluster_at: Dictionary = {}, top_only: bool = false, call_options: Dictionary = {}) -> void:
	var skill_wave := bool(call_options.get("skill", false))
	var max_level := int(call_options.get("max_level", 4))
	var spawned := {"blue": 0, "red": 0}
	# "blue"/"red" se esse time segura a FORJA nível 2+ (senão "").
	# DORMENTE por padrão (PULSE_TUNING.forge_level_bonus_enabled): sem time bônus,
	# nada abaixo sobe nível nem carimba bigorna.
	var forge_bonus_team := core.forge._forge_reinforcement_bonus_team() if PULSE_TUNING.forge_level_bonus_enabled else ""
	# 2026-08-29: o "+1 nível" era em TODA torre do dono — virava exército inteiro um…
	# ver docs/notas/towers__tower_reinforcements.md#forge-bonus-cell
	var forge_bonus_cell := Vector2i(-9999, -9999)
	if forge_bonus_team != "":
		var best_d := 1 << 30
		for c in game.towers:
			if str(game.towers[c]) != forge_bonus_team or c == game.neutral_tower_cell or core.state._is_tower_disabled(c):
				continue
			var d: int = absi(c.x - game.neutral_tower_cell.x) + absi(c.y - game.neutral_tower_cell.y)
			if d < best_d:
				best_d = d
				forge_bonus_cell = c
	# Quantas torres do MESMO arquétipo já despejaram nesta batida — duas
	# torres PORRADA do mesmo dono continuam se desencostando entre si sem
	# empurrar o elite pra fora da formação.
	var slot_done := {"blue": {}, "red": {}}
	# Índice da fila de nascimento por time e por linha escolhida. Reinicia a
	# cada batida: os corpos novos ocupam posições atrás dos que já avançaram.
	var same_grid_spawn_count := {"blue": {}, "red": {}}
	# A faixa adicional recebe cópias da leva normal com filas próprias por grid.
	var comeback_echo_spawn_count := {"blue": {}, "red": {}}
	for cell in game.towers:
		# Uma torre inicial pode ser concluída depois da leva normal da batida
		# (o caminho instantâneo da abertura). Nesse caso, o chamador pede só
		# esta célula para não despejar as torres antigas pela segunda vez.
		if not only_cells.is_empty() and not only_cells.has(cell):
			continue
		var owner: String = game.towers[cell]
		if owner == "neutral" or core.state._is_tower_disabled(cell):
			continue
		# À VENDA não despeja mais nada (ver TowerSell.being_sold).
		if TowerSell.being_sold(game, cell):
			continue
		# ENVIAR TORRE (pedido do usuário, 2026-09-18): a torre de saída/
		# marchando NÃO segura mais a leva — ela sai sozinha pra lane, mas a
		# guarnição normal da torre continua nascendo na mesma virada, igual
		# uma torre parada. "Se eu envio uma torre, tinha que vir a galera
		# toda" — antes ela ia SOZINHA porque este bloco pulava a leva
		# inteira enquanto TowerMarch.away(cell) fosse true.
		# ver docs/notas/towers__tower_reinforcements.md#enviar-nao-segura-a-leva
		var troop_type := core.state._tower_troop_type(cell)
		var slot := core.state._tower_slot(cell)
		# MINA DE OURO (10-02): não solta tropa (ver gold_mine.gd).
		if slot == "mina":
			continue
		# RAINHA DO SLIME: a ninhada da virada nasce junto da leva, 1 cria/s (ver SlimeTower.queen_wave).
		if slot == "especial" and game._hero_id_for_team(owner) == "slime":
			core.slime.queen_wave(cell)
		# JUNTAR (2026-09-14, ver WaveHold): 0 = este time segurou a leva e esta
		# torre não despeja nada nesta virada; 2+ = está soltando o que ficou
		# preso. A ESPECIAL fica de fora — ela nasce 1 corpo por virada e tem
		# teto de 1 vivo por lane (ver o bloco de free_lane mais abaixo), então
		# dobrar ela seria furar a própria regra do arquétipo.
		var wave_multiplier: int = 1
		if game.wave_hold != null and slot != "especial" and not skill_wave:
			wave_multiplier = game.wave_hold.multiplier(owner)
			if wave_multiplier <= 0:
				continue
		# Variante A/B desta torre (ESCUDO/CORRIDA…, ver TowerStats.TOWER_VARIANTS).
		# {} pras torres cujo arquétipo ainda não tem variantes — o reforço nasce
		# igual ao de antes.
		var variant_mods: Dictionary = core.build._tower_variant_stats(cell).duplicate()
		if not variant_mods.is_empty():
			variant_mods["key"] = core.build._tower_variant_key(cell)
			# PÓLVORA (2026-09-02): o dano do estouro deixou de ser flat e passou
			# a escalar com o nível da torre — ver TowerStats.POLVORA_BLAST_
			# DAMAGE_BY_LEVEL e o comentário em TOWER_VARIANTS.melee_base.polvora.
			if str(variant_mods["key"]) == "polvora":
				var lvl := core.state._tower_level(cell)
				variant_mods["death_blast_damage"] = int(game.POLVORA_BLAST_DAMAGE_BY_LEVEL.get(lvl, game.POLVORA_BLAST_DAMAGE_BY_LEVEL[1]))
			# SEMENTE (2026-09-02): mesma ideia da POLVORA acima — a variante
			# nao carrega numero nenhum, a escada por nivel da torre entra
			# aqui (ver TowerVariantEffects.SEMENTE_BY_LEVEL).
			TowerVariantEffects.apply_level_scaling(variant_mods, core.state._tower_level(cell))
		# A leva de cada torre nasce FORA da borda do próprio lado (não na…
		# ver docs/notas/towers__tower_reinforcements.md#setback
		var setback := _slot_formation_setback(slot)
		var feeder_row := int(game.tower_feeder_row.get(cell, cell.y))
		var lane_pool := core._tower_reinforcement_lane_pool(feeder_row)
		var lane: int = int(lane_pool[0])
		var comeback_echo_lane: int = core._tower_comeback_echo_lane(feeder_row)
		# Esta leva nasce em cima da bola de fogo do CHAMADO, nao na borda (ver assinatura).
		var cluster_spots: Array = cluster_at.get(cell, [])
		var clustering: bool = not cluster_spots.is_empty()
		# Máx 1 especial vivo POR LANE (não "2 no total") — pedido do usuário 2026-08-22: a…
		# ver docs/notas/towers__tower_reinforcements.md#bloco-17
		if slot == "especial" and game.troop_system._lane_has_living_troop_type(owner, troop_type, lane):
			var free_lane := -1
			for candidate_lane in lane_pool:
				if candidate_lane != lane and not game.troop_system._lane_has_living_troop_type(owner, troop_type, candidate_lane):
					free_lane = int(candidate_lane)
					break
			if free_lane < 0:
				continue
			lane = free_lane
		# Quantas já saíram de CADA nível nesta torre — o índice reinicia por
		# nível de propósito: assim a irmã de nível 1 se afasta da outra de
		# nível 1 sem empurrar o nível 3 lá pra frente no tempo.
		var sibling_count := {}
		var reinforcement_levels := _tower_reinforcement_levels(cell, slot)
		if skill_wave:
			reinforcement_levels = reinforcement_levels.filter(func(lv): return int(lv) <= max_level)
		if top_only and not reinforcement_levels.is_empty():
			reinforcement_levels = [reinforcement_levels.max()]
		# A leva guardada sai JUNTO com a da virada: a mesma lista de níveis
		# repetida. Repetir (em vez de mexer no TOWER_PULSE_BATCH) mantém o
		# desencosto dos irmãos, que corre pelo sibling_index logo abaixo.
		if wave_multiplier > 1 and not top_only:
			var single_batch := reinforcement_levels.duplicate()
			for _extra in range(wave_multiplier - 1):
				reinforcement_levels.append_array(single_batch)
			# O BAQUE: a onda de choque avisa qual torre está despejando o que
			# ficou preso (ver MatchEffects.spawn_wave_release_shockwave).
			if game.match_effects != null:
				game.match_effects.spawn_wave_release_shockwave(game._cell_to_pos(cell), owner)
		# GÊMEOS (2026-09-18, ver TOWER_VARIANTS.melee_base.gemeos): a leva
		# inteira sai em DOBRO. Duplicar a lista de níveis (em vez de mexer no
		# TOWER_PULSE_BATCH) reaproveita o desencosto dos irmãos pelo
		# sibling_index logo abaixo — o gêmeo nasce ao lado, não em cima. A
		# metade da vida vem do hp_scale da própria variante.
		if str(variant_mods.get("key", "")) == "gemeos" and not (skill_wave and top_only):
			reinforcement_levels.append_array(reinforcement_levels.duplicate())
		# A LEVA DO GOLPE (2026-09-23, ver FeintHardening): a obra que endureceu
		# num blefe mordido nasceu no MEIO do combate e perdeu a leva daquela
		# virada. Ela cobra a dívida aqui, dobrada e junto com todas — mesmo
		# truque do JUNTAR e dos GÊMEOS, então o desencosto dos irmãos já vem
		# de graça pelo sibling_index. Consome a marca: é uma leva só.
		if not top_only and not skill_wave and FeintHardening.takes_bonus_wave(game, cell):
			reinforcement_levels.append_array(reinforcement_levels.duplicate())
		var cluster_total: int = reinforcement_levels.size()
		var cluster_primary_index := 0
		var cluster_second_index := 0
		for reinforcement_level in reinforcement_levels:
			# Espaço entre PELOTÕES, não entre corpos: as duas tropas de um mesmo nível saem…
			# ver docs/notas/towers__tower_reinforcements.md#level-delay
			# 0.0 no .tres desde 2026-09-14 (sem atraso por nivel nas ondas);
			# ficou como knob em TowerPulseTuning.level_delay.
			var level_delay: float = PULSE_TUNING.delay_for(int(reinforcement_level))
			# ver docs/notas/towers__tower_reinforcements.md#sibling-index
			var sibling_index := int(sibling_count.get(int(reinforcement_level), 0))
			sibling_count[int(reinforcement_level)] = sibling_index + 1
			var slot_index := int(slot_done[owner].get(slot, 0))
			# A separação entre arquétipos agora é ESPACIAL (ver spawn_x /…
			# ver docs/notas/towers__tower_reinforcements.md#stagger
			var stagger := float(sibling_index) * TOWER_REINFORCEMENT_SIBLING_STAGGER \
				+ float(slot_index) * TOWER_REINFORCEMENT_TOWER_STAGGER
			var spawn_band: float
			var spawn_x: float
			if clustering:
				# Grupo pequeno e centrado no ponto exato onde a bola de fogo caiu, não a fila
				# longa da borda (ver CALL_CLUSTER_GAP_CELLS e a assinatura da função).
				var half := float(cluster_total - 1) * 0.5
				var offset := (float(cluster_primary_index) - half) * CALL_CLUSTER_GAP_CELLS
				cluster_primary_index += 1
				spawn_band = float(cluster_spots[0].band)
				spawn_x = float(cluster_spots[0].col) + offset
			else:
				spawn_band = _tower_spawn_band(cell, feeder_row)
				# A fila do eixo X conta por FAIXA, não pela fileira mirada
				# (2026-09-14): com duas faixas, as duas fileiras de uma zona
				# alimentam a MESMA metade, e contar por fileira fazia as levas das
				# duas torres nascerem empilhadas no mesmo x.
				var grid_count: Dictionary = same_grid_spawn_count[owner]
				var grid_index := int(grid_count.get(spawn_band, 0))
				grid_count[spawn_band] = grid_index + 1
				same_grid_spawn_count[owner] = grid_count
				var grid_setback := float(grid_index) * SAME_GRID_SPAWN_GAP_CELLS
				spawn_x = (0.0 - setback - grid_setback) if owner == "blue" else (float(game.COLS - 1) + setback + grid_setback)
			# Controle da FORJA nível 2+ (ver _forge_reinforcement_bonus_team): UMA torre do dono…
			# ver docs/notas/towers__tower_reinforcements.md#spawn-level
			var spawn_level: int = int(reinforcement_level)
			var forge_troop := false
			# Abençoada = subiu MESMO de nível (no teto 3 não ganha bigorna).
			var forge_blessed := false
			if cell == game.neutral_tower_cell:
				# A própria forja capturada gerando reforço.
				forge_troop = true
			elif cell == forge_bonus_cell:
				# Só a torre mais perto da Forja sobe 1 nível (ver forge_bonus_cell).
				spawn_level = mini(int(reinforcement_level) + 1, 3)
				forge_troop = true
				forge_blessed = spawn_level > int(reinforcement_level)
			if skill_wave:
				spawn_level = mini(spawn_level, max_level)
			var pending_count_before: int = game.pending_troop_spawns.size()
			game.troop_system._queue_troop_spawn(owner, lane, spawn_x, troop_type, spawn_level, level_delay + stagger, spawn_band, forge_troop, variant_mods, cell)
			var primary_queued: bool = game.pending_troop_spawns.size() > pending_count_before
			if primary_queued:
				if not clustering and MarchBand.tower_spawn_bands(game, feeder_row).size() > 1:
					tower_grid_spawn_count[cell] = int(tower_grid_spawn_count.get(cell, 0)) + 1
				spawned[owner] = int(spawned[owner]) + 1
				spawned[owner] = int(spawned[owner]) + _queue_comeback_echo(
					owner, comeback_echo_lane, spawn_band, setback, troop_type,
					spawn_level, level_delay + stagger, forge_troop, variant_mods,
					cell, slot, comeback_echo_spawn_count
				)
			if forge_blessed:
				ForgeBlessing.tag_pending(game, pending_count_before)
			# A torre de ALCANCE alimenta as duas lanes centrais desde o início:
			# uma tropa em cada lane. No campo largo, que tem uma lane lógica com
			# duas faixas, a segunda tropa usa a faixa oposta em vez de outra lane.
			if slot == "alcance":
				var second_lane := lane
				var second_band := spawn_band
				var has_second_spawn := false
				var opposite_spawn_x := 0.0
				if clustering:
					if cluster_spots.size() > 1:
						var second_half := float(cluster_total - 1) * 0.5
						var second_offset := (float(cluster_second_index) - second_half) * CALL_CLUSTER_GAP_CELLS
						cluster_second_index += 1
						second_band = float(cluster_spots[1].band)
						opposite_spawn_x = float(cluster_spots[1].col) + second_offset
						has_second_spawn = true
				elif lane_pool.size() > 1:
					for candidate_lane in lane_pool:
						if int(candidate_lane) != lane:
							second_lane = int(candidate_lane)
							second_band = -1.0
							has_second_spawn = true
							break
				elif game.wide_central_lane:
					# A torre de alcance também espelha o sub-grid na outra metade:
					# norte de cima vai ao sul de baixo e vice-versa.
					var source_bands: Array = MarchBand.tower_spawn_bands(game, feeder_row)
					var source_grid := 0
					if source_bands.size() > 1 and absf(float(spawn_band) - float(source_bands[1])) < absf(float(spawn_band) - float(source_bands[0])):
						source_grid = 1
					var opposite_row: int = int(game.tower_rows[2]) if feeder_row < int(game.FIELD_LANE) else int(game.tower_rows[0])
					var opposite_bands: Array = MarchBand.tower_spawn_bands(game, opposite_row)
					if opposite_bands.size() > 1:
						second_band = float(opposite_bands[1 - source_grid])
					else:
						var all_bands: Array = MarchBand.all_bands()
						second_band = float(all_bands[all_bands.size() - 1 - MarchBand.band_index_for(float(spawn_band))])
					has_second_spawn = true
				if not has_second_spawn:
					continue
				if not clustering:
					var opposite_grid_count: Dictionary = same_grid_spawn_count[owner]
					var opposite_grid_index := int(opposite_grid_count.get(second_band, 0))
					opposite_grid_count[second_band] = opposite_grid_index + 1
					same_grid_spawn_count[owner] = opposite_grid_count
					var opposite_grid_setback := float(opposite_grid_index) * SAME_GRID_SPAWN_GAP_CELLS
					opposite_spawn_x = (0.0 - setback - opposite_grid_setback) if owner == "blue" else (float(game.COLS - 1) + setback + opposite_grid_setback)
				var second_pending_before: int = game.pending_troop_spawns.size()
				game.troop_system._queue_troop_spawn(owner, second_lane, opposite_spawn_x, troop_type, spawn_level, level_delay + stagger, second_band, forge_troop, variant_mods, cell)
				if game.pending_troop_spawns.size() > second_pending_before:
					spawned[owner] = int(spawned[owner]) + 1
					spawned[owner] = int(spawned[owner]) + _queue_comeback_echo(
						owner, comeback_echo_lane, second_band, setback, troop_type,
						spawn_level, level_delay + stagger, forge_troop, variant_mods,
						cell, slot, comeback_echo_spawn_count
					)
				if forge_blessed:
					ForgeBlessing.tag_pending(game, second_pending_before)
		slot_done[owner][slot] = int(slot_done[owner].get(slot, 0)) + 1
	if int(spawned.blue) > 0 or int(spawned.red) > 0:
		game.status = "REFORÇOS: P1 %d  •  P2 %d unidade%s criada%s pelas torres." % [int(spawned.blue), int(spawned.red), "" if int(spawned.blue) == 1 else "s", "" if int(spawned.red) == 1 else "s"]
