extends RefCounted
## martyr_rise.gd — a VOLTA do MÁRTIR (skill do Vossan, 2026-09-30): a tropa ungida morre e
## levanta UMA vez no mesmo lugar, com `martyr_rise_hp_ratio` da vida. Mesmo naipe da Reanimação
## dos Ossos (skeleton_reanimate.gd): chamado de TroopCombatDamage._on_group_killed e segura o
## fim da virada até levantar. Preload em troop_abilities.gd, não class_name.
## ver docs/notas/troops__martyr_rise.md#cabecalho
const TUNING = preload("res://tuning/hero_skill_tuning.tres")
const KEY_BLESSED := "martyr_team"
const KEY_RISEN := "martyr_risen"

var game: Node2D
var ts
var _pending: Array[Dictionary] = []


func _init(match_node: Node2D, troop_system) -> void:
	game = match_node
	ts = troop_system


## A tropa que acabou de morrer era ungida pelo próprio time? Agenda a volta.
func try_rise(troop: Dictionary) -> void:
	var team := str(troop.get(KEY_BLESSED, ""))
	# Encantada pela Velara depois de ungida: a bênção era do outro time, não vale.
	if team == "" or team != str(troop.get("team", "")):
		return
	# Trava contra disparo duplo no mesmo dict morto (mesma do esqueleto).
	troop.erase(KEY_BLESSED)
	var delay := maxf(float(TUNING.martyr_rise_delay), 0.0)
	if not game.fallen_troops.is_empty():
		var corpse: Dictionary = game.fallen_troops[-1]
		if str(corpse.get("type", "")) == str(troop.get("type", "")):
			corpse["min_hold"] = maxf(float(corpse.get("min_hold", 0.0)), delay + 0.1)
	var world: Vector2 = ts._troop_world_position(troop)
	_pending.append({
		"team": team,
		"hp_ratio": float(troop.get("martyr_hp_ratio", TUNING.martyr_rise_hp_ratio)),
		"type": str(troop.get("type", "")),
		"x": float(troop.get("x", 0.0)),
		"lane": float(troop.get("lane", 0.0)),
		"wide_offset": float(troop.get("wide_offset", 0.0)),
		"visual_level": clampi(int(troop.get("visual_level", 1)), 1, 4),
		"variant": _variant_keys(troop),
		"ready_at": float(game.animation_clock) + delay,
	})
	# Coluna de luz na hora da morte (host; o cliente vê pelo retrato).
	if game.hero_skills != null and game.hero_skills.martyr != null:
		game.hero_skills.martyr.announce_rise(world)


## Variante da torre (vida/dano/efeito) vai junto: é a mesma tropa voltando.
func _variant_keys(troop: Dictionary) -> Dictionary:
	var out := {}
	for key in troop:
		var name := str(key)
		if name.begins_with("variant") and not name.ends_with("_until"):
			out[key] = troop[key]
	return out


func has_pending() -> bool:
	return not _pending.is_empty()


func resolve_pending() -> void:
	var pending := _pending
	_pending = []
	for phantom in pending:
		if float(game.animation_clock) >= float(phantom.ready_at):
			_rise(phantom)
		else:
			_pending.append(phantom)


func discard() -> void:
	_pending.clear()


## Volta no lugar EXATO da morte. Sem teste de lane cheia: é troca de um por um (o morto já saiu).
func _rise(phantom: Dictionary) -> void:
	var lane := float(phantom.lane)
	var offset := clampf(float(phantom.wide_offset), 0.0, 1.0)
	var x := clampf(float(phantom.x), 0.0, float(game.COLS))
	var troop: Dictionary = ts._make_troop(str(phantom.team), int(round(lane)), x, str(phantom.type), int(phantom.visual_level))
	for key in phantom.variant:
		troop[key] = phantom.variant[key]
	troop["lane"] = lane
	troop["wide_offset"] = offset
	troop["home_band"] = offset
	troop["wide_drift_target"] = offset
	troop[KEY_RISEN] = true
	troop["hp"] = maxi(roundi(float(ts._troop_max_hp(troop)) * clampf(float(phantom.get("hp_ratio", TUNING.martyr_rise_hp_ratio)), 0.05, 1.0)), 1)
	troop["intro"] = "reanim"
	troop["intro_started"] = game.animation_clock
	game.troops.append(troop)
	var nodes: Array = troop.get("visual_nodes", [])
	if not nodes.is_empty() and is_instance_valid(nodes[0]):
		ts._update_troop_visual_node(nodes[0], troop)
