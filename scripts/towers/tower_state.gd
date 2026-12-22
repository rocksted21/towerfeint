extends RefCounted
class_name TowerState
## tower_state.gd — pedaço de tower_system.gd (quebra de 2026-09-09): as
## PERGUNTAS sobre uma torre que já existe. Que nível ela tem, quanto custa
## subir, qual slot/arquétipo ocupa, que tropa ela cospe, se está calada, se
## dá pra capturar ou profanar, e a tabela final de stats (o `_tower_stats`
## que soma nível + arquétipo + variante + buffs).
## ver docs/notas/towers__tower_state.md#cabecalho
var game: Node2D
var core: TowerSystem

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system

## A RÉGUA das torres — ver tower_baseline_tuning.gd.
const BASELINE := preload("res://tuning/tower_baseline_tuning.tres")

## Teto 3 pra TODA torre de jogador — construir e evoluir nunca passa disso.
## ver docs/notas/towers__tower_state.md#tower-level
func _tower_level(cell: Vector2i) -> int:
	var ceiling: int = int(game.NEUTRAL_TOWER_MAX_LEVEL) if cell == game.neutral_tower_cell else 3
	return clampi(int(game.tower_levels.get(cell, 1)), 1, ceiling)

## `from_level` (pedido do usuário 2026-09-01, ver _tower_upgrade_effective_ level)…
## ver docs/notas/towers__tower_state.md#tower-upgrade-cost
func _tower_upgrade_cost(cell: Vector2i, from_level: int = -1) -> int:
	var level := from_level if from_level > 0 else _tower_level(cell)
	var next_level := 2 if level == 1 else 3
	var slot_ladder: Dictionary = game.TOWER_UPGRADE_COST_BY_SLOT.get(_tower_slot(cell), game.TOWER_UPGRADE_COST_BY_SLOT["melee_base"])
	return int(slot_ladder[next_level])

## Nível "efetivo" de uma torre pra fins de PRÉ-AGENDAR o upgrade seguinte (pedido do…
## ver docs/notas/towers__tower_state.md#tower-upgrade-effective-level
func _tower_upgrade_effective_level(cell: Vector2i, team: String = "blue") -> int:
	var level := _tower_level(cell)
	var project: Dictionary = game.ritual_system._project(team)
	if not project.is_empty() and str(project.get("type", "")) == "upgrade" and project.get("target", Vector2i(-1, -1)) == cell:
		level += 1
	return level

## Custo de construção por slot (ver game.TOWER_COST_BY_SLOT): melee_base é o
## piso, usado como fallback pra qualquer slot desconhecido.
func _tower_cost_for_slot(slot: String) -> int:
	return int(game.TOWER_COST_BY_SLOT.get(slot, game.TOWER_COST_BY_SLOT["melee_base"]))

## O arquétipo agora é escolha livre no seletor de construção (ver
## game.tower_archetypes); o fallback por fileira só serve as 3 torres neutras
## pré-colocadas no mapa, que nunca passam pelo fluxo de construção.
func _tower_slot(cell: Vector2i) -> String:
	if game.tower_archetypes.has(cell):
		return str(game.tower_archetypes[cell])
	# TORRE AINDA EM CONSTRUÇÃO (pedido do usuário 2026-09-01, ver…
	# ver docs/notas/towers__tower_state.md#bloco-5
	for team in ["blue", "red"]:
		var project: Dictionary = game.ritual_system._project(team)
		if not project.is_empty() and str(project.get("type", "")) == "tower" and project.get("target", Vector2i(-1, -1)) == cell and project.has("slot"):
			return str(project.slot)
	return str(game.TOWER_ROW_TROOP_SLOT.get(cell.y, "melee_base"))

## O tipo da tropa vem do dono da torre + do arquétipo escolhido ao construir (ver…
## ver docs/notas/towers__tower_state.md#tower-troop-type
func _tower_troop_type(cell: Vector2i) -> String:
	var owner: String = game.towers.get(cell, "")
	if owner != "blue" and owner != "red":
		return "skeleton"
	# A Forja capturada mantém o comportamento especial do Altar no COMBATE,
	# mas os reforços devem pertencer ao herói que a capturou — não nascer como
	# esqueleto do Infernal (ver TowerReinforcements).
	if game.captured_towers.has(cell):
		var captured_owner: String = str(game.towers.get(cell, ""))
		var captured_roster: Dictionary = game.HERO_TROOP_ROSTER.get(captured_owner, {})
		return str(captured_roster.get("melee_base", "skeleton"))
	var roster: Dictionary = game.HERO_TROOP_ROSTER.get(owner, {})
	return str(roster.get(_tower_slot(cell), "skeleton"))

func _is_tower_disabled(cell: Vector2i) -> bool:
	return int(game.disabled_towers.get(cell, 0)) > 0

func _is_capturable_tower(cell: Vector2i, team: String) -> bool:
	# Só torres que nasceram neutras entram nessa disputa. Uma torre construída
	# é permanente; já uma neutra conquistada continua sendo uma relíquia
	# contestável, identificada pelo estandarte dourado.
	if not (game.towers.has(cell) and game.towers[cell] != team and (game.towers[cell] == "neutral" or game.captured_towers.has(cell))):
		return false
	# PROTEÇÃO ANTI-CAPTURA (ver game.capture_immune_towers / _tick_capture_immunity)…
	# ver docs/notas/towers__tower_state.md#bloco-8
	if int(game.capture_immune_towers.get(cell, 0)) > 0:
		return false
	# RIVAL já capturando ESTA torre (ver ritual_system._project): o leilão…
	# ver docs/notas/towers__tower_state.md#rival
	var rival: String = "red" if team == "blue" else "blue"
	var rival_project: Dictionary = game.ritual_system._project(rival)
	if not rival_project.is_empty() and rival_project.get("target", Vector2i(-1, -1)) == cell and str(rival_project.get("type", "")) in ["capture", "feint_capture"]:
		return false
	return true

func _is_profanable_tower(cell: Vector2i, team: String) -> bool:
	# O ramo do PORTAL da faixa de virada saiu em 2026-09-13 junto com o próprio
	# portal (ver TroopRunnerRoute). Sobrou só torre construída.
	return game.towers.has(cell) and game.towers[cell] != team and game.towers[cell] != "neutral" and not game.captured_towers.has(cell)

func _tower_archetype_stats(cell: Vector2i) -> Dictionary:
	var stats: Dictionary = game.TOWER_ARCHETYPE_STATS.get(_tower_slot(cell), game.TOWER_ARCHETYPE_STATS["melee_especial"])
	# O nerf de alcance de 1 grid pra torre central (Balanceamento 2026-08-21) saiu em…
	# ver docs/notas/towers__tower_state.md#bloco-11
	return stats

## Ritmo da partida: a cadência acompanha a velocidade da tropa (ver match_pace_tuning.gd).
const PACE := preload("res://tuning/match_pace_tuning.tres")

func _tower_stats(cell: Vector2i) -> Dictionary:
	var stats := _tower_stats_raw(cell)
	stats.cooldown = float(stats.cooldown) / maxf(PACE.tower_attack_speed_mult, 0.01)
	return stats

func _tower_stats_raw(cell: Vector2i) -> Dictionary:
	# .duplicate() é essencial aqui: game.TOWER_LEVEL_STATS[nível] é o mesmo
	# Dictionary (por referência) compartilhado por toda torre daquele nível —
	# escrever em "cooldown" sem duplicar mutaria a const pra todo mundo.
	var stats: Dictionary = game.TOWER_LEVEL_STATS.get(_tower_level(cell), game.TOWER_LEVEL_STATS[1]).duplicate()
	var slot := _tower_slot(cell)
	var level := _tower_level(cell)
	var hero: String = game._hero_id_for_team(str(game.towers.get(cell, "neutral")))
	# Torre neutra pré-colocada capturada: sempre dispara como Altar do Demônio (ver…
	# ver docs/notas/towers__tower_state.md#bloco-12
	if game.captured_towers.has(cell):
		stats.cooldown = float(game.INFERNAL_ALTAR_STATS.get(level, game.INFERNAL_ALTAR_STATS[1]).get("cooldown", 1.0))
		return stats
	# Entrada da Caverna (orc, especial): SAI antes da régua (2026-09-18, bug
	# achado pelo usuário — "puxa um monte, cooldown rápido" mesmo no nível 1).
	# Não é uma especial de DANO como as outras 3, e não tem mais "cooldown"
	# de disparo — é CARGA POR VIRADA (game.ORC_CAVE_STATS.charges), toda a
	# lógica de quando puxar mora em _orc_cave_fire. Aqui só garante que o
	# despacho genérico chama a torre num ritmo de VARREDURA curto, não no
	# cooldown fixo de 2.4s da régua.
	# ver docs/notas/towers__tower_state.md#bloco-19b
	if hero == "orc" and slot == "especial":
		stats.cooldown = game.ORC_CAVE_SCAN_INTERVAL
		stats.shots = 1
		return stats
	# A RÉGUA (2026-09-11): cadência do ARQUÉTIPO, igual pros 4 heróis. Todos os
	# ajustes por herói daqui pra baixo só voltam a valer com a régua desligada
	# (`enabled` em tuning/tower_baseline_tuning.tres).
	if BASELINE.applies(hero):
		stats.damage = BASELINE.damage(slot, level)
		stats.cooldown = BASELINE.cooldown(slot, level, hero)
		stats.shots = BASELINE.shots(slot)
		return stats
	# Cadência própria da especial do Infernal (Núcleo de Runas) em vez do…
	# ver docs/notas/towers__tower_state.md#bloco-13
	if hero == "infernal" and slot == "especial":
		stats.cooldown = float(game.INFERNAL_SPECIAL_STATS.get(level, game.INFERNAL_SPECIAL_STATS[1]).shot_cooldown)
		stats.shots = 1
		return stats
	# Olho do Beholder / kamehameha (é o hero VAMPIRE que tem essa cena, ver comentário…
	# ver docs/notas/towers__tower_state.md#bloco-14
	if hero == "vampire" and slot == "especial":
		var beholder_cooldown_multiplier := float(_tower_archetype_stats(cell).get("cooldown_multiplier", 1.0))
		stats.cooldown = float(stats.cooldown) * beholder_cooldown_multiplier * InfernalTower.VAMPIRE_BEHOLDER_COOLDOWN_MULTIPLIER
		stats.shots = 1
		return stats
	# Lápide (nerf 2026-09-08): não corre mais no relógio genérico — dispara 1x por…
	# ver docs/notas/towers__tower_state.md#bloco-15
	if hero == "vampire" and slot == "melee_base":
		return stats
	# Cadência própria pedida pelo usuário (2026-08-21, disparo tava rápido demais)…
	# ver docs/notas/towers__tower_state.md#bloco-16
	if hero == "vampire" and slot == "alcance":
		stats.cooldown = float(game.VAMPIRE_RANGED_STATS.get(level, game.VAMPIRE_RANGED_STATS[1]).get("shot_cooldown", stats.cooldown))
		stats.shots = 1
		return stats
	# Slime: cadência própria pelos mesmos dois motivos das do vampiro — a rajada inteira…
	# ver docs/notas/towers__tower_state.md#bloco-17
	if hero == "slime" and slot == "alcance":
		stats.cooldown = float(game.SLIME_CATAPULT_STATS.get(level, game.SLIME_CATAPULT_STATS[1]).get("shot_cooldown", stats.cooldown))
		stats.shots = 1
		return stats
	# Poça Pegajosa (melee_base): nerf 2026-08-30 (pedido do usuário — "ta multishot…
	# ver docs/notas/towers__tower_state.md#bloco-18
	if hero == "slime" and slot == "melee_base":
		stats.cooldown = float(game.SLIME_POOL_STATS.get(level, game.SLIME_POOL_STATS[1]).get("shot_cooldown", stats.cooldown))
		stats.shots = 1
		return stats
	if hero == "slime" and slot == "especial":
		stats.cooldown = float(game.SLIME_CORE_STATS.get(level, game.SLIME_CORE_STATS[1]).get("shot_cooldown", stats.cooldown))
		stats.shots = 1
		return stats
	# Golem de pedra (orc, alcance): sem esta linha ela caía no cooldown genérico de…
	# ver docs/notas/towers__tower_state.md#bloco-19
	if hero == "orc" and slot == "alcance":
		stats.cooldown = float(stats.cooldown) * 2.0
		return stats
	# Altar do Demônio (infernal, melee_base): cadência própria, mais rápida
	# que o Bastião genérico abaixo (ver game.INFERNAL_ALTAR_STATS, pedido do
	# usuário 2026-08-23 — "tá lenta demais").
	if hero == "infernal" and slot == "melee_base":
		stats.cooldown = float(game.INFERNAL_ALTAR_STATS.get(level, game.INFERNAL_ALTAR_STATS[1]).get("cooldown", 1.0))
		return stats
	# Fornalha de Ossos (infernal, melee_especial): 1 rajada por recarga, sempre.
	# ver docs/notas/towers__tower_state.md#bloco-20
	if hero == "infernal" and slot == "melee_especial":
		stats.shots = 1
		# CADÊNCIA: o cooldown genérico (1.5/1.0/1.0s), inteiro.
		# ver docs/notas/towers__tower_state.md#bloco-21
		return stats
	# Diabrete (infernal, alcance): virou sopro contínuo de curto alcance (pedido do…
	# ver docs/notas/towers__tower_state.md#bloco-22
	if hero == "infernal" and slot == "alcance":
		stats.cooldown = game.INFERNAL_IMP_COOLDOWN
		stats.shots = 1
		return stats
	# Bastião (melee_base, não-vampiro/infernal): balanceamento 2026-08-21 — 1 tiro, 1…
	# ver docs/notas/towers__tower_state.md#bloco-23
	if slot == "melee_base":
		stats.cooldown = 1.0
		stats.shots = 1
		return stats
	# Cuspidor Ácido (slime, melee_especial): mesmo motivo dos Ossos Amaldiçoados do…
	# ver docs/notas/towers__tower_state.md#bloco-24
	if hero == "slime" and slot == "melee_especial":
		stats.cooldown = float(game.SLIME_ACID_STATS.get(level, game.SLIME_ACID_STATS[1]).get("shot_cooldown", stats.cooldown))
		stats.shots = 1
		return stats
	var cooldown_multiplier := float(_tower_archetype_stats(cell).get("cooldown_multiplier", 1.0))
	stats.cooldown = float(stats.cooldown) * cooldown_multiplier
	return stats

## Torre cujo trabalho é BUFFAR aliado, não atacar — as duas melee de todo herói MENOS…
## ver docs/notas/towers__tower_state.md#is-support-slot
func _is_support_slot(cell: Vector2i) -> bool:
	var slot := _tower_slot(cell)
	if slot != "melee_base" and slot != "melee_especial":
		return false
	if cell == game.neutral_tower_cell or game.captured_towers.has(cell):
		return false
	return game._hero_id_for_team(str(game.towers.get(cell, "neutral"))) != "infernal"
