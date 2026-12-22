extends RefCounted
class_name TroopNumbers
## troop_numbers.gd — a CONTA da tropa (quebra de troop_combat.gd, 2026-09-09).
## Vida do pelotão, vida do membro mais fraco, stats por tipo e por nível,
## buff do herói, bônus da torre central, ataque final, multiplicador, a
## rolagem de dano e a defesa que come parte dele.
## ver docs/notas/troops__troop_numbers.md#cabecalho
var game: Node2D
var ts: TroopSystem
var core: TroopCombat

func _init(match_node: Node2D, troop_system: TroopSystem, troop_combat: TroopCombat) -> void:
	game = match_node
	ts = troop_system
	core = troop_combat

func _troop_slot_of_type(troop_type: String) -> String:
	if core._slot_by_troop_type.is_empty():
		for hero_id in MatchConfig.HERO_ROSTERS:
			var roster: Dictionary = MatchConfig.HERO_ROSTERS[hero_id]
			for slot in roster:
				core._slot_by_troop_type[str(roster[slot])] = str(slot)
	return str(core._slot_by_troop_type.get(troop_type, ""))

## Segundos parada em idle DEPOIS de a animação de ataque terminar (ver…
## ver docs/notas/troops__troop_numbers.md#troop-attack-recovery
func _troop_attack_recovery(troop: Dictionary) -> float:
	var stats := _troop_stats(troop)
	if stats.has("attack_recovery"):
		return maxf(float(stats["attack_recovery"]), 0.0)
	var slot := _troop_slot_of_type(str(troop.type))
	return float(game.TROOP_ATTACK_RECOVERY.get(slot, game.TROOP_ATTACK_RECOVERY_DEFAULT))

## 1 = viva, 0 = morta. O nome sobrou do pelotão (removido em 2026-09-17,
## toda tropa é única com uma vida em `hp`); é a checagem de vida do jogo inteiro.
func _group_count(troop: Dictionary) -> int:
	return 1 if int(troop.get("hp", 0)) > 0 else 0

func _group_total_hp(troop: Dictionary) -> int:
	return maxi(int(troop.get("hp", 0)), 0)

func _group_max_hp(troop: Dictionary) -> int:
	return _troop_max_hp(troop)

func _troop_max_hp(troop: Dictionary) -> int:
	var base := int(_troop_stats(troop).get("max_hp", 1))
	# x DAMAGE_SCALE: a vida sobe junto com o dano, entao nada de balanceamento muda — o…
	# ver docs/notas/troops__troop_numbers.md#variant-scale
	var variant_scale := float(troop.get("variant_hp_scale", 1.0))
	return maxi(roundi(float(base) * float(_troop_level_stats(troop).get("hp_mult", 1.0)) * float(core.DAMAGE_SCALE) * variant_scale), 1)

func _troop_level_stats(troop: Dictionary) -> Dictionary:
	return game.TROOP_LEVEL_STATS.get(int(troop.get("visual_level", 1)), game.TROOP_LEVEL_STATS[1])

func _troop_stats(troop: Dictionary) -> Dictionary:
	return game.TROOP_TYPES.get(str(troop.get("type", "skeleton")), game.TROOP_TYPES.get("skeleton", {}))

## Células de atributo carregadas pelo herói (game.hero_buff, GAME_DESIGN.md §9.2.1…
## ver docs/notas/troops__troop_numbers.md#hero-buff-value
func _hero_buff_value(team: String, attr: String) -> int:
	return int(game.hero_buff.get(team, {}).get(attr, {}).get("value", 0))

## Célula de VELOCIDADE (2026-08-28, redesenhada no mesmo dia: afeta a marcha das…
## ver docs/notas/troops__troop_numbers.md#hero-velocity-scale
func _hero_velocity_scale(team: String) -> float:
	var value: Variant = game.hero_buff.get(team, {}).get("velocidade", {}).get("value", 1.0)
	return float(value)

func _troop_attack(troop: Dictionary) -> int:
	# Bônus fixo da torre de arma (melee_especial, ver game._apply_weapon_buff) soma…
	# ver docs/notas/troops__troop_numbers.md#attack
	# O nível entra pelos DOIS lados (ver escala_do_ataque em
	# troop_level_tuning.gd): "attack_mult" no modo MULTIPLICA, "attack_bonus"
	# em pontos no modo PONTOS (o padrão) — nunca os dois ao mesmo tempo.
	var level := _troop_level_stats(troop)
	var attack := maxi(roundi(float(int(_troop_stats(troop).get("attack", 1))) * float(level.get("attack_mult", 1.0))) + int(level.get("attack_bonus", 0)), 1)
	# Filhote da Divisão do Slime (ver "slime_generation" em…
	# ver docs/notas/troops__troop_numbers.md#generation
	var generation := int(troop.get("slime_generation", 0))
	if generation > 0:
		var ratio := float(_troop_stats(troop).get("split_hp_ratio", 1.0))
		attack = maxi(1, roundi(float(attack) * pow(ratio, float(generation))))
	return attack

## Bonus de ataque em PORCENTAGEM (2026-08-29, pedido do usuario junto com a defesa).
## ver docs/notas/troops__troop_numbers.md#troop-attack-multiplier
func _troop_attack_multiplier(troop: Dictionary) -> float:
	var bonus := float(int(core.status._troop_buff_field(troop, "dano", "value", 0)) + _hero_buff_value(str(troop.get("team", "")), "forca")) / 100.0
	# Fúria MULTIPLICA por fora do teto (ver FURY_ATTACK_PER_STACK): ela é o que a tropa…
	# ver docs/notas/troops__troop_numbers.md#bloco-11
	return (1.0 + clampf(bonus, 0.0, core.MAX_ATTACK_BONUS)) * core.status._fury_attack_multiplier(troop)

## Devolve FLOAT desde 2026-08-29: o dano so vira inteiro no fim de
## _damage_group, multiplicado por DAMAGE_SCALE. E o que permite um +40% valer
## 0.4 em vez de sumir no arredondamento (ver DAMAGE_SCALE).
func _troop_damage_roll(troop: Dictionary, enemy: Dictionary) -> float:
	# variant_attack_mult: GUME (ELITE) e CERTEIRO/RAJADA (DISTÂNCIA), ver
	# TowerVariants._apply_variant_mods. 1.0 pra toda tropa sem variante.
	var damage := float(_group_count(troop) * _troop_attack(troop)) * float(troop.get("variant_attack_mult", 1.0))
	var execute_bonus := int(core.status._troop_buff_field(troop, "dano", "execute_bonus", 0))
	if execute_bonus > 0 and _group_total_hp(enemy) < _group_max_hp(enemy):
		damage += float(execute_bonus * _group_count(troop))
	# Carrasco do Diabrete (ver "burn_bonus_mult" em troop_registry.gd…
	# ver docs/notas/troops__troop_numbers.md#bloco-12
	var burn_bonus_mult := float(_troop_stats(troop).get("burn_bonus_mult", 0.0))
	if burn_bonus_mult > 0.0 and core.status._has_status(enemy, core.BURN_STATUS):
		damage *= burn_bonus_mult
	# Torre elite do Orc (2026-08-22, ver game.ORC_WEAPON_CHARGE_STATS/…
	# ver docs/notas/troops__troop_numbers.md#bloco-13
	damage *= _troop_attack_multiplier(troop)
	return damage * float(troop.get("war_echo_damage_mult", 1.0))

## Repasse pro núcleo de dano (troop_combat_damage.gd). Nomes mantidos pra
## fachada TroopSystem e pros chamadores `ts.combat._damage_group` /
## `ts.combat._apply_lifesteal` (troop_ranged_fire.gd) não mudarem.
func _apply_armor_defense(troop: Dictionary, damage: float) -> float:
	return core.dmg_core._apply_armor_defense(troop, damage)
