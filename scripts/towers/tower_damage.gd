extends RefCounted
class_name TowerDamage
## tower_damage.gd — pedaço de tower_system.gd (quebra de 2026-09-09): quem
## está no alcance, o que o tiro acerta e quanto tira. Lista de inimigos na
## caixa da torre, resolução do impacto do projétil, o painel de 3 andares de
## porcentagem (global/herói/torre) e a aplicação do dano + tranco na tropa.
## ver docs/notas/towers__tower_damage.md#cabecalho
const OrcBastionGuardRef := preload("res://scripts/towers/orc_bastion_guard.gd")
var game: Node2D
var core: TowerSystem

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system

## Pré-pivô de suporte (2026-08-20), sem chamador hoje: melee_especial era o único…
## ver docs/notas/towers__tower_damage.md#apply-tower-stagger
func _apply_tower_stagger(troop: Dictionary) -> void:
	var pushback: float = -game.TOWER_STAGGER_PUSHBACK if troop.team == "blue" else game.TOWER_STAGGER_PUSHBACK
	troop.x = clampf(float(troop.x) + pushback, 0.0, float(game.COLS))
	troop.attack_clock = minf(float(troop.get("attack_clock", 0.0)), 0.0) - game.TOWER_STAGGER_DELAY

## Inimigos dentro do alcance da torre, do mais perto pro mais longe.
func _enemy_indices_in_tower_range(cell: Vector2i, owner: String) -> Array[int]:
	var origin: Vector2 = game._cell_to_pos(cell)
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
		# SOMBRA: a furtividade começa ao entrar neste alcance, não no spawn.
		if not TowerVariantEffects.tower_can_target(troop, game.animation_clock):
			continue
		# A distância continua sendo euclidiana — ela só ORDENA (mais perto
		# primeiro); quem decide dentro/fora é o quadrado de _tower_reaches.
		found.append({"index": index, "distance": origin.distance_to(troop_position)})
	found.sort_custom(func(a, b): return float(a.distance) < float(b.distance))
	# ORDEM DE MIRA da torre (+ VIDA / - VIDA), escolhida na fase de decisão.
	# PERTO não mexe em nada. ver scripts/towers/tower_aim.gd
	TowerAim.sort_found(game, cell, found)
	var indices: Array[int] = []
	for entry in found:
		indices.append(int(entry.index))
	return prefer_marching(indices)


## Está presa numa briga de tropa? A marca é carimbada quadro a quadro pelo
## laço da marcha (ver TroopMovement._move_troops, "engaged_tick") — de graça
## aqui, que é o caminho quente do tiro.
func _is_pinned(troop: Dictionary) -> bool:
	return float(troop.get("engaged_tick", -1.0)) >= float(game.animation_clock) - BASELINE.pinned_grace_seconds

## Próxima janela de busca das torres com varredura própria (fora da fila
## global de disparos). Uma fase estável por célula distribui o trabalho.
func next_target_scan_at(cell: Vector2i, now: float, interval: float) -> float:
	if interval <= 0.0:
		return now
	var phase_slot: int = posmod(cell.x * 7 + cell.y * 3, 10)
	var phase: float = float(phase_slot) * interval / 10.0
	var next_cycle: int = floori((now - phase) / interval) + 1
	return phase + float(next_cycle) * interval


## MIRA EM QUEM ANDA (ver BASELINE.target_marching_first): tira da fila de
## alvos quem está preso numa briga, DESDE QUE sobre alguém marchando. Com o
## campo todo travado a torre volta a atirar em quem estiver lá.
func prefer_marching(indices: Array[int]) -> Array[int]:
	# PROVOCAÇÃO da bolha do Totem do Orc: quem tem bolha viva puxa a mira (ver orc_bastion_guard.gd).
	var taunted := OrcBastionGuardRef.taunt_filter(game.troops, indices)
	if taunted.size() != indices.size():
		return taunted
	if not _marching_first():
		return indices
	var marching: Array[int] = []
	for index in indices:
		if not _is_pinned(game.troops[index]):
			marching.append(index)
	return marching if not marching.is_empty() else indices


## Vale pelo .tres OU pela chave do GM (Opções → GM); o GM só volta o antigo.
func _marching_first() -> bool:
	return BASELINE.target_marching_first or MatchDebug.aim_marching()


## Mesmo filtro para habilidades especiais que montam arrays de Dictionaries.
func prefer_marching_troops(troops: Array[Dictionary]) -> Array[Dictionary]:
	var taunted := OrcBastionGuardRef.taunt_filter_troops(troops)
	if taunted.size() != troops.size():
		return taunted
	if not _marching_first() or troops.is_empty():
		return troops
	var marching: Array[Dictionary] = []
	for troop in troops:
		if not _is_pinned(troop):
			marching.append(troop)
	return marching if not marching.is_empty() else troops

## O LEQUE (2026-09-11): quem a ELITE acerta. Todos os inimigos da janela dela
## de uma vez, até o teto do nível (teste atual: 2/4/6) — é a troca que ela faz por ser
## estreita. Com a régua desligada (`elite_hits_all`) volta a ser um alvo só.
func _elite_targets(cell: Vector2i, owner: String) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	var indices := _enemy_indices_in_tower_range(cell, owner)
	if indices.is_empty():
		return targets
	if not BASELINE.elite_hits_all:
		targets.append(game.troops[indices[0]])
		return targets
	var cap := BASELINE.elite_max_targets(core._tower_level(cell))
	for index in indices:
		# TETO POR NÍVEL (ver BASELINE.elite_max_targets): `indices` já vem do
		# mais perto pro mais longe, então cortar aqui deixa o leque com os N
		# vizinhos.
		if cap > 0 and targets.size() >= cap:
			break
		targets.append(game.troops[index])
	return targets


## Tira da lista os grupos que zeraram — as torres do infernal repetem esta faxina…
## ver docs/notas/towers__tower_damage.md#resolve-projectile-hit
func _resolve_projectile_hit(on_hit: Callable) -> void:
	if on_hit.is_valid():
		on_hit.call()

## PAINEL DE DANO DAS TORRES (2026-09-06).
## ver docs/notas/towers__tower_damage.md#damage-tuning
const DAMAGE_TUNING := preload("res://tuning/tower_damage_tuning.tres")
## A RÉGUA (2026-09-11): o dano do ARQUÉTIPO, igual pros 4 heróis.
## ver docs/notas/towers__tower_baseline_tuning.md#cabecalho
const BASELINE := preload("res://tuning/tower_baseline_tuning.tres")

## Todo dano que sai de uma torre e entra numa tropa passa por aqui.
## `share` é a FATIA da pancada do arquétipo que ESTE golpe entrega: 1.0 é a
## pancada inteira, e quem bate em N tiques passa 1.0/N pro total fechar a régua.
## ver docs/notas/towers__tower_damage.md#tower-damage
func _tower_damage(damage: float, cell: Vector2i = Vector2i(-1, -1), share: float = 1.0) -> float:
	var hero := _damage_hero_of(cell)
	var slot: String = core.state._tower_slot(cell)
	# SONDA DE DANO (ver scripts/ui/debug/damage_probe.gd): carimba de QUAL
	# torre é o golpe que vai entrar no funil daqui a duas linhas.
	if DamageProbe.armed():
		DamageProbe.note_tower_source(hero, slot, core.state._tower_level(cell), cell,
			str(game.towers.get(cell, "neutral")))
	# Mesmo carimbo, pro NÚMERO que sobe da cabeça (DANO TORRES nas Opções).
	DamageNumbers.mark_tower_hit()
	return _baseline_damage(damage, hero, slot, cell, share) * DAMAGE_TUNING.multiplier(hero, slot)

## Com a régua ligada o número que o herói mandou é DESCARTADO — vale o do
## arquétipo, vezes a fatia deste golpe. Golpe sem torre de herói (carga de
## tropa, torre neutra, torre capturada) passa direto e SEM fatia: o número do
## herói já vem fatiado de casa.
func _baseline_damage(damage: float, hero: String, slot: String, cell: Vector2i, share: float = 1.0) -> float:
	if not BASELINE.applies(hero) or game.captured_towers.has(cell):
		return damage
	return float(BASELINE.damage(slot, core.state._tower_level(cell))) * share

## Herói dono da torre pro painel de dano.
## ver docs/notas/towers__tower_damage.md#damage-hero-of
func _damage_hero_of(cell: Vector2i) -> String:
	if cell.x < 0 or cell == game.neutral_tower_cell:
		return ""
	return game._hero_id_for_team(str(game.towers.get(cell, "neutral")))

## O golpe padrão de torre, na chegada do projétil (ver `on_hit` em…
## ver docs/notas/towers__tower_damage.md#apply-tower-hit
func _apply_tower_hit(troop: Dictionary, damage: int, cell: Vector2i = Vector2i(-1, -1), share: float = 1.0) -> void:
	if damage <= 0 or game.troop_system._group_count(troop) <= 0:
		return
	# O projétil do Núcleo de Runas pode levar alguns frames até o alvo. Se um
	# Osso morrer nesse impacto, a posição dele no momento do processamento já
	# pode estar fora do alcance da torre; guardar a autoria do golpe evita que
	# SkeletonReanimate crie um segundo corpo enquanto o Núcleo converte outro.
	# ver SkeletonReanimate.try_reanimate
	var rune_core_hit := _is_enemy_infernal_rune_core_hit(troop, cell)
	if rune_core_hit:
		troop["rune_core_hit_cell"] = cell
	# IMPACTO NÃO MUDA DE GRID (2026-09-14): o pedregulho da Torre Orc chega
	# por callback, fora do laço de marcha. A tropa de trás pode tentar se
	# reposicionar no frame seguinte ao hit-stop, então o impacto também precisa
	# reafirmar a coleira da tropa atingida.
	TroopBandLock.apply(game, game.troop_system, troop)
	_spawn_tower_hit_vfx(troop, cell)
	game.troop_system._damage_group(troop, _tower_damage(damage, cell, share))
	if rune_core_hit and game.troop_system._group_count(troop) <= 0:
		core.vampire._rune_core_on_kill(cell, str(game.towers.get(cell, "neutral")))
	if game.troop_system._group_count(troop) > 0:
		TroopBandLock.apply(game, game.troop_system, troop)
		_apply_hit_stop(troop, cell)
		# Só cadáveres precisam carregar a marca. Mantê-la num alvo vivo faria
		# uma morte posterior, por outra fonte, parecer também do Núcleo.
		if rune_core_hit:
			troop.erase("rune_core_hit_cell")
	_purge_dead_troops()


func _is_enemy_infernal_rune_core_hit(troop: Dictionary, cell: Vector2i) -> bool:
	if cell.x < 0 or game.captured_towers.has(cell):
		return false
	var owner := str(game.towers.get(cell, "neutral"))
	if owner != "blue" and owner != "red":
		return false
	if str(troop.get("team", "")) == owner:
		return false
	return core.state._tower_slot(cell) == "especial" \
		and game._hero_id_for_team(owner) == "infernal"

## A MESMA faísca da tropa PORRADA/ELITE (ver troop_hit_vfx.gd), agora também
## no golpe de TORRE — parada ou marchando via ENVIAR TORRE (tower_march.gd),
## que nunca passa por `_resolve_pending_melee_impacts` e por isso não
## disparava nada. Hoje só o Orc tem chave cadastrada.
## ver docs/notas/towers__tower_damage.md#spawn-tower-hit-vfx
const TOWER_HIT_VFX := {
	"orc_melee_base": "orc_base",
	"orc_elite": "x_slash_small",
}

func _spawn_tower_hit_vfx(troop: Dictionary, cell: Vector2i) -> void:
	if cell.x < 0:
		return
	var hero := _damage_hero_of(cell)
	if hero.is_empty():
		return
	var key: String = TOWER_HIT_VFX.get(hero + "_" + core.state._tower_slot(cell), "")
	if key.is_empty():
		return
	game.troop_system.combat.hit_vfx.spawn(key, game.troop_system._troop_world_position(troop))


## O HIT STOP da AGULHA (2026-09-11): todo inimigo atingido por uma torre de
## ALCANCE congela um instante no lugar, na pose de dor — é a assinatura do
## arquétipo. Os outros três devolvem 0 daqui e não congelam ninguém. Não é time
## stop: o mundo segue, só o alvo para.
## ver docs/notas/towers__tower_damage.md#apply-hit-stop
func _apply_hit_stop(troop: Dictionary, cell: Vector2i) -> void:
	# A elite causa dano sem reação de recuo/stagger. Isso também impede o
	# tranco visual de voltar alguns pixels quando o tuning dele estiver ligado.
	if cell.x < 0 or core.state._tower_slot(cell) == "melee_especial":
		return
	# TRANCO (todo arquétipo): ver docs/notas/troops__troop_hit_jolt.md
	TroopHitJolt.kick(troop, game.animation_clock, game._cell_to_pos(cell), game.troop_system._troop_world_position(troop))
	if game.captured_towers.has(cell):
		return
	TroopHitStop.freeze(troop, game.animation_clock, BASELINE.hit_stop_seconds(core.state._tower_slot(cell)))

## Caminho legado para impactos que ainda pedem stagger. Mesmo se algum
## chamador antigo usar esta função, golpes da elite ficam protegidos contra
## empurrão e atraso; o stagger continua disponível só para eventos próprios.
func _apply_tower_hit_stagger(troop: Dictionary, damage: int, cell: Vector2i = Vector2i(-1, -1)) -> void:
	if game.troop_system._group_count(troop) <= 0:
		return
	var elite_hit := cell.x >= 0 and core.state._tower_slot(cell) == "melee_especial"
	TroopBandLock.apply(game, game.troop_system, troop)
	if damage > 0:
		_spawn_tower_hit_vfx(troop, cell)
		game.troop_system._damage_group(troop, _tower_damage(damage, cell))
	if game.troop_system._group_count(troop) > 0:
		TroopBandLock.apply(game, game.troop_system, troop)
		if not elite_hit:
			_apply_tower_stagger(troop)
	_purge_dead_troops()

func _purge_dead_troops() -> void:
	var surviving_troops: Array[Dictionary] = []
	for troop in game.troops:
		if game.troop_system._group_count(troop) > 0:
			surviving_troops.append(troop)
	game.troop_system._set_troops(surviving_troops)
	game.troop_system.combat.targeting.invalidate()
