extends RefCounted
class_name TroopCombatFire

## troop_combat_fire.gd — FOGO E DOT tirado de troop_combat.gd no split de
## 2026-08-31. Aqui mora o status "queimando" (DOT do Demônio/Lich/Forja):
## acender/empilhar (_apply_burn), a duração única do Zarak
## (zarak_burn_duration), o fogo-no-golpe (_apply_attack_burn) e o passo
## ver docs/notas/troops__troop_combat_fire.md#cabecalho
var game
var ts
var combat


func _init(match_node, troop_system, troop_combat) -> void:
	game = match_node
	ts = troop_system
	combat = troop_combat


## --- Fogo (dano ao longo do tempo) --------------------------------------- Primeiro…
## ver docs/notas/troops__troop_combat_fire.md#burn-status
const BURN_STATUS := "queimando"
## De quanto em quanto tempo a queimadura tira vida. Meio segundo: rápido o
## bastante pra se ver o fogo COMENDO a tropa, devagar o bastante pra cada
## tique ser um número legível saindo do grupo.
const BURN_TICK_INTERVAL := 0.5
## Duração e dano ÚNICOS do fogo do Zarak (3s no nível 1, +1s por nível, 1 por tique — ver burn_tuning.tres).
const TUNING: BurnTuning = preload("res://tuning/burn_tuning.tres")
## Brasas (stacks) de fogo: cada golpe soma 1, até 3 (dano do tique × brasas).
## ver docs/notas/troops__troop_combat_fire.md#burn-max-stacks
const BURN_MAX_STACKS := 3


## Acende (ou empilha) o fogo num grupo.
## ver docs/notas/troops__troop_combat_fire.md#apply-burn
func _apply_burn(troop: Dictionary, duration: float, damage_per_tick: int, is_infernal: bool = false, allow_explosion: bool = true, ignite_only: bool = false) -> void:
	if duration <= 0.0 or damage_per_tick <= 0:
		return
	if bool(combat._troop_stats(troop).get("ground_immune", false)):
		return # Cabeça-drone do Vampiro: voa, chão não a alcança
	var entry: Dictionary = combat._troop_buff_entry(troop, BURN_STATUS)
	# "ignite_only" (ver "burn_ignite_only" em troop_registry.gd, Ossos Amaldiçoados): só…
	# ver docs/notas/troops__troop_combat_fire.md#bloco-7
	if ignite_only and int(entry.get("stacks", 0)) > 0:
		return
	if is_infernal:
		entry["infernal"] = true
	# REGRA ÚNICA DO ZARAK (2026-09-25): todo golpe = +1 brasa (até 3) e renova o fogo.
	# ver docs/notas/troops__troop_combat_fire.md#apply-burn
	entry["until"] = maxf(float(entry.get("until", 0.0)), game.animation_clock + duration)
	entry["damage"] = maxi(int(entry.get("damage", 0)), damage_per_tick)
	var stacks := mini(int(entry.get("stacks", 0)) + 1, BURN_MAX_STACKS)
	entry["stacks"] = stacks
	if not entry.has("next_tick"):
		# O primeiro tique só vem daqui a um intervalo: o golpe que acendeu o
		# fogo já causou o dano dele agora, o fogo não pode dobrar esse dano
		# no mesmo frame.
		entry["next_tick"] = game.animation_clock + BURN_TICK_INTERVAL


## Segundos de fogo pra uma tropa do Zarak no nível `level`.
static func zarak_burn_duration(level: int) -> float:
	return TUNING.base_seconds + float(maxi(level, 1) - 1) * TUNING.per_level_seconds


## Vida por tique (por brasa) do fogo do Zarak — a mesma pras 4 tropas.
static func zarak_burn_damage() -> int:
	return TUNING.damage_per_tick


## Fogo do golpe de quem tem "burn_damage" (ver troop_registry.gd) — melee OU à…
## ver docs/notas/troops__troop_combat_fire.md#apply-attack-burn
func _apply_attack_burn(attacker: Dictionary, victim: Dictionary) -> void:
	var stats: Dictionary = combat._troop_stats(attacker)
	var burn_damage := int(stats.get("burn_damage", 0))
	if burn_damage <= 0 or combat._group_count(victim) <= 0:
		return
	# "burn_damage" nos stats só LIGA o fogo; dano e duração são os únicos do Zarak.
	var duration := zarak_burn_duration(int(attacker.get("visual_level", 1)))
	_apply_burn(victim, duration, zarak_burn_damage(), true, true, bool(stats.get("burn_ignite_only", false)))


## Um passo do fogo em TODOS os grupos queimando.
## ver docs/notas/troops__troop_combat_fire.md#tick-burning-troops
func _tick_burning_troops() -> void:
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if combat._group_count(troop) <= 0:
			continue
		var entry: Dictionary = combat._find_status_entry(troop, BURN_STATUS)
		if entry.is_empty():
			continue
		var until := float(entry.get("until", 0.0))
		# Dano do tique escala com o STACK (ver BURN_MAX_STACKS acima): 1
		# stack é o dano de sempre, 3 stacks é o TRIPLO — é o que faz
		# empilhar valer a pena, não só mudar a cor do fogo.
		var stacks := maxi(1, int(entry.get("stacks", 1)))
		var damage := int(entry.get("damage", 0)) * stacks
		# "while", não "if": um frame longo (ou o jogo destravando depois de
		# uma pausa) pode ter passado por cima de mais de um tique.
		while damage > 0 and float(entry.get("next_tick", 0.0)) <= game.animation_clock and float(entry.get("next_tick", 0.0)) <= until:
			entry["next_tick"] = float(entry.get("next_tick", 0.0)) + BURN_TICK_INTERVAL
			combat._damage_group(troop, damage, true, DamageNumbers.KIND_FOGO)
			if combat._group_count(troop) <= 0:
				break
		if until <= game.animation_clock:
			combat._prune_expired_status(troop)
		game.troops[index] = troop


## Um passo da poça em TODOS os grupos grudados — irmã de _tick_burning_troops, mesmo…
## ver docs/notas/troops__troop_combat_fire.md#tick-goo-troops
func _tick_goo_troops() -> void:
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if combat._group_count(troop) <= 0:
			continue
		var entry: Dictionary = combat._find_status_entry(troop, combat.GOO_STATUS)
		if entry.is_empty():
			continue
		var until := float(entry.get("until", 0.0))
		while combat.GOO_DOT_DAMAGE > 0 and float(entry.get("next_tick", 0.0)) <= game.animation_clock and float(entry.get("next_tick", 0.0)) <= until:
			entry["next_tick"] = float(entry.get("next_tick", 0.0)) + combat.GOO_TICK_INTERVAL
			combat._damage_group(troop, combat.GOO_DOT_DAMAGE, true, DamageNumbers.KIND_ACIDO)
			if combat._group_count(troop) <= 0:
				break
		if until <= game.animation_clock:
			combat._prune_expired_status(troop)
		game.troops[index] = troop
