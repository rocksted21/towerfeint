extends RefCounted
class_name TroopStatus
## troop_status.gd — os ESTADOS grudados na tropa (quebra de troop_combat.gd,
## 2026-09-09). Queimadura, gosma, ácido, náusea, fúria e escudo: aplicar,
## estender, procurar, expirar, contar pilha — mais os tiques por segundo
## (queimando, engomado, laço de sangue do Vampiro) e
## os escudos que a virada de nível distribui.
## ver docs/notas/troops__troop_status.md#cabecalho
const SkillMarch = preload("res://scripts/heroes/hero_skill_march.gd")
var game: Node2D
var ts: TroopSystem
var core: TroopCombat

func _init(match_node: Node2D, troop_system: TroopSystem, troop_combat: TroopCombat) -> void:
	game = match_node
	ts = troop_system
	core = troop_combat

## Repasse pro módulo de fogo (troop_combat_fire.gd).
## ver docs/notas/troops__troop_status.md#apply-burn
func _apply_burn(troop: Dictionary, duration: float, damage_per_tick: int, is_infernal: bool = false, allow_explosion: bool = true, ignite_only: bool = false) -> void:
	core.fire._apply_burn(troop, duration, damage_per_tick, is_infernal, allow_explosion, ignite_only)

func _apply_attack_burn(attacker: Dictionary, victim: Dictionary) -> void:
	core.fire._apply_attack_burn(attacker, victim)

func _tick_burning_troops() -> void:
	core.fire._tick_burning_troops()

func _tick_goo_troops() -> void:
	core.fire._tick_goo_troops()

## Vínculo de Sangue do Vampiro (ver "blood_bond_level"/"blood_bond_heal" em…
## ver docs/notas/troops__troop_status.md#tick-vampire-blood-bond
func _tick_vampire_blood_bond(delta: float) -> void:
	for index in game.troops.size():
		var vamp: Dictionary = game.troops[index]
		if core.numbers._group_count(vamp) <= 0:
			continue
		var min_level := int(core.numbers._troop_stats(vamp).get("blood_bond_level", 99))
		if int(vamp.get("visual_level", 1)) < min_level:
			continue
		var ally := core.targeting._ally_ahead(vamp)
		var reach := core.reach._troop_attack_reach(vamp)
		if ally.is_empty() or core.reach._combat_distance(vamp, ally) > reach or core.numbers._group_total_hp(ally) >= core.numbers._group_max_hp(ally):
			vamp.erase("blood_bond_ally")
			game.troops[index] = vamp
			continue
		vamp["blood_bond_ally"] = ally
		var rate := float(core.numbers._troop_stats(vamp).get("blood_bond_heal", 1))
		var pending := float(vamp.get("blood_bond_pending", 0.0)) + rate * delta
		var whole := int(pending)
		vamp["blood_bond_pending"] = pending - float(whole)
		if whole > 0 and core.numbers._group_total_hp(vamp) > whole:
			# o Vampiro paga com a própria vida (nunca abaixo de 1) e o aliado recebe
			core._damage_group_raw_self_cost(vamp, whole)
			var abilities := ts.abilities
			abilities._heal_group(ally, whole)
		game.troops[index] = vamp

## Escudo de Pedra do Gnoll (ver "stone_shield_level" em troop_registry.gd) e qualquer…
## ver docs/notas/troops__troop_status.md#grant-level-beat-shields
func _grant_level_beat_shields() -> void:
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if core.numbers._group_count(troop) <= 0:
			continue
		var min_level := int(core.numbers._troop_stats(troop).get("stone_shield_level", 99))
		if int(troop.get("visual_level", 1)) < min_level:
			continue
		var shield := _troop_buff_entry(troop, "shield")
		shield["stacks"] = maxi(int(shield.get("stacks", 0)), 1)
		game.troops[index] = troop

## Stacks de fúria de um grupo (0 se não tiver o status).
func _fury_stacks(troop: Dictionary) -> int:
	for buff in troop.get("buffs", []):
		if str(buff.get("icon", "")) == core.FURY_STATUS:
			return int(buff.get("stacks", 0))
	return 0

## Fúria pela VIDA QUE FALTA (2026-09-25): stacks recalculados a cada dano ou cura.
## ver docs/notas/troops__troop_status.md#gain-fury
func _refresh_fury(troop: Dictionary) -> void:
	if not bool(core.numbers._troop_stats(troop).get("fury", false)):
		return
	var hp := int(troop.get("hp", 0))
	var max_hp: int = core.numbers._troop_max_hp(troop)
	if hp <= 0 or max_hp <= 0:
		return
	var span := maxf(1.0 - FURY_TUNING.full_fury_hp_ratio, 0.01)
	var progress := clampf((1.0 - float(hp) / float(max_hp)) / span, 0.0, 1.0)
	var stacks := floori(progress * float(core.FURY_MAX_STACKS))
	if stacks <= 0:
		troop["buffs"] = troop.get("buffs", []).filter(func(buff): return str(buff.get("icon", "")) != core.FURY_STATUS)
		return
	var entry := _troop_buff_entry(troop, core.FURY_STATUS)
	entry["stacks"] = stacks
	entry["until"] = FURY_HOLD_UNTIL

const FURY_TUNING: OrcFuryTuning = preload("res://tuning/orc_fury_tuning.tres")
## Fúria não expira por tempo — só a vida voltando apaga (ver _refresh_fury).
const FURY_HOLD_UNTIL := 1.0e9

## Quantas vezes mais rápido o sprite deste grupo se move (1.0 = normal).
## ver docs/notas/troops__troop_status.md#troop-attack-anim-speed
func _troop_attack_anim_speed(troop: Dictionary) -> float:
	var stacks := _fury_stacks(troop)
	var fury_speed := 1.0 if stacks <= 0 else 1.0 + core.FURY_ANIM_SPEED_PER_STACK * float(stacks)
	# TAMBOR do herói (skill): mesmo aumento no ritmo do golpe (ver hero_skill_march.gd).
	return fury_speed * float(troop.get("variant_animation_speed", 1.0)) * SkillMarch.speed_mult(troop, float(game.animation_clock))


func _cross_lane_attack_speed(troop: Dictionary) -> float:
	if float(troop.get("cross_lane_attack_speed_until", 0.0)) <= game.animation_clock:
		return 1.0
	return maxf(float(troop.get("cross_lane_attack_speed", 1.0)), 1.0)

## Multiplicador de dano da fúria — 1.0 pra quem não tem. Fica em função
## própria porque _troop_damage_roll e a UI (o selo da tropa) leem o mesmo
## número.
func _fury_attack_multiplier(troop: Dictionary) -> float:
	var stacks := _fury_stacks(troop)
	if stacks <= 0:
		return 1.0
	return 1.0 + core.FURY_ATTACK_PER_STACK * float(stacks)

## Aplica corrosão por 3 segundos. Acertos repetidos renovam o prazo, sem stacks.
## ver docs/notas/troops__troop_status.md#apply-acid
func _apply_acid(troop: Dictionary) -> void:
	if core.numbers._group_count(troop) <= 0:
		return
	if bool(core.numbers._troop_stats(troop).get("ground_immune", false)):
		return
	_apply_status(troop, core.ACID_STATUS, core.ACID_DURATION)

## Gruda um grupo na poça. Prazo pelo maior dos dois (mesma regra de
## _apply_status), sem empilhar lentidão em cima de lentidão.
func _apply_goo(troop: Dictionary, duration: float) -> void:
	if duration <= 0.0 or core.numbers._group_count(troop) <= 0:
		return
	if bool(core.numbers._troop_stats(troop).get("ground_immune", false)):
		return
	_apply_status(troop, core.GOO_STATUS, duration)
	var entry := _troop_buff_entry(troop, core.GOO_STATUS)
	if not entry.has("next_tick"):
		# Mesma regra do fogo (ver _apply_burn): o golpe que grudou já foi o
		# dano deste instante, o primeiro tique da poça só vem depois de um
		# intervalo cheio.
		entry["next_tick"] = game.animation_clock + core.GOO_TICK_INTERVAL

## Corrosão do golpe corpo a corpo da Slime Elite.
## ver docs/notas/troops__troop_status.md#apply-melee-acid
func _apply_melee_acid(attacker: Dictionary, victim: Dictionary) -> void:
	if str(attacker.get("type", "")) != "slime_melee_elite" or core.numbers._group_count(victim) <= 0:
		return
	_apply_acid(victim)

## Igual a _troop_buff_entry, mas só LÊ: devolve {} em vez de criar a
## entrada. Sem isto, checar "essa tropa está queimando?" pendurava um
## status vazio em toda tropa do campo.
func _find_status_entry(troop: Dictionary, icon: String) -> Dictionary:
	for buff in troop.get("buffs", []):
		if str(buff.get("icon", "")) == icon:
			return buff
	return {}

func _apply_status(troop: Dictionary, icon: String, duration: float) -> void:
	var entry := _troop_buff_entry(troop, icon)
	entry.until = maxf(float(entry.get("until", 0.0)), game.animation_clock + duration)

func _has_status(troop: Dictionary, icon: String) -> bool:
	for buff in troop.get("buffs", []):
		if str(buff.get("icon", "")) == icon:
			return true
	return false

func _prune_expired_status(troop: Dictionary) -> void:
	var buffs: Array = troop.get("buffs", [])
	if buffs.is_empty():
		return
	var kept: Array = []
	var changed := false
	for buff in buffs:
		var icon := str(buff.get("icon", ""))
		if (icon == "medo" or icon == "preso" or icon == "amaldicoado" or icon == core.BURN_STATUS or icon == core.ACID_STATUS or icon == core.GOO_STATUS or icon == core.NAUSEA_STATUS or icon == core.FURY_STATUS) and float(buff.get("until", 0.0)) <= game.animation_clock:
			changed = true
			continue
		kept.append(buff)
	if changed:
		troop["buffs"] = kept

func _troop_buff_entry(troop: Dictionary, icon: String) -> Dictionary:
	var buffs: Array = troop.get("buffs", [])
	for buff in buffs:
		if str(buff.get("icon", "")) == icon:
			return buff
	var entry := {"icon": icon}
	buffs.append(entry)
	troop["buffs"] = buffs
	return entry

func _troop_buff_field(troop: Dictionary, icon: String, field: String, default: Variant) -> Variant:
	for buff in troop.get("buffs", []):
		if str(buff.get("icon", "")) == icon:
			return buff.get(field, default)
	return default
