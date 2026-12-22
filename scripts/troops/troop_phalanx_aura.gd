extends RefCounted
class_name TroopPhalanxAura
## troop_phalanx_aura.gd — a AMARRA da variante FALANGE (variante da ESPECIAL).
## Enquanto o bloqueador está vivo, ele ENGOLE uma fatia de todo golpe que os
## aliados DAQUELA LANE levam: a vida alta dele vira o escudo da lane inteira.
##
## A primeira versão (2026-09-18, manhã) era uma aura de raio: quem estivesse a
## 2,2 grids dela sofria menos dano. Não funcionou em jogo — a especial é lenta
## e fica lá atrás, então quando a briga acontece na frente ela não alcança
## ninguém ("a outra lane ou já morreu ou andou, e tá longe"). A distância saiu
## da conta: agora o que vale é a LANE, não a proximidade.
## ver docs/notas/troops__troop_phalanx_aura.md#cabecalho

## Intervalo entre varreduras (quem conta o prazo é o TroopCombat, este módulo
## não guarda estado): só pra descobrir QUEM é a falange de cada lane.
const SCAN_INTERVAL := 0.5

## Quanto tempo o ELO fica aceso depois de uma absorção (ver
## TroopVisuals._sync_phalanx_line). Curto de propósito: é um pulso por golpe
## engolido, não um enfeite permanente.
const BOND_FLASH_SECONDS := 0.35

## Quem é a FALANGE viva de cada lane, por time: {"blue|2": {...tropa...}}.
## Uma varredura de 2 Hz em vez de uma busca por golpe — _damage_group é o funil
## de TODO dano do jogo e não pode varrer nada.
## ver docs/notas/troops__troop_phalanx_aura.md#scan
static func scan(game: Node2D, ts) -> Dictionary:
	var by_lane := {}
	for troop in game.troops:
		if not bool(troop.get("variant_phalanx", false)) or ts._group_count(troop) <= 0:
			continue
		by_lane["%s|%d" % [str(troop.get("team", "")), int(troop.get("lane", -1))]] = troop
	return by_lane

## A fatia que a falange da lane tira do golpe ANTES da defesa da vítima —
## mesma ordem do desvio do Chefe Slime, e pelo mesmo motivo: o que ela engole
## não é "dano que passou pela armadura do outro", é o golpe sendo redirecionado
## no ar. Devolve quanto foi absorvido (0.0 quando não há falange na lane).
## ver docs/notas/troops__troop_phalanx_aura.md#absorb
static func absorb(game: Node2D, ts, dmg_core, by_lane: Dictionary, victim: Dictionary, damage: float, kind: String) -> float:
	if damage <= 0.0 or by_lane.is_empty():
		return 0.0
	var key := "%s|%d" % [str(victim.get("team", "")), int(victim.get("lane", -1))]
	if not by_lane.has(key):
		return 0.0
	var formation: Dictionary = by_lane[key]
	# A própria falange não se amarra em si mesma (seria recursão infinita), e
	# uma que já morreu desde a última varredura não engole mais nada.
	if is_same(formation, victim) or ts._group_count(formation) <= 0:
		return 0.0
	var share := clampf(float(formation.get("variant_phalanx_damage_share", 0.3)), 0.0, 0.75)
	var absorbed := minf(damage * share, damage)
	if absorbed <= 0.0:
		return 0.0
	# allow_share false: o golpe redirecionado não pode ser redirecionado de
	# novo (nem pela falange, nem pelo Chefe Slime).
	dmg_core._damage_group(formation, absorbed, false, kind)
	# O ELO: de onde veio o golpe que ela acabou de engolir. É isto que mostra
	# ao jogador que a vida dela está pagando a conta da lane.
	formation["phalanx_bond_from"] = ts._troop_world_position(victim)
	formation["phalanx_bond_until"] = float(game.animation_clock) + BOND_FLASH_SECONDS
	return absorbed
