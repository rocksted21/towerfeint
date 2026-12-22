extends RefCounted
class_name SkeletonReanimate
## skeleton_reanimate.gd — Reanimação dos Ossos Amaldiçoados (melee_base do
## Infernal). Módulo próprio pendurado em TroopAbilities (ver
## troop_abilities.gd/_init e o encaminhamento ts._reanimate_dying_troop),
## no mesmo naipe da Divisão do Slime (_split_dying_troop) e do estouro do
## Diabrete (_explode_dying_troop): chamado de TroopCombatDamage._damage_group
## ver docs/notas/troops__skeleton_reanimate.md#cabecalho

const TUNING: SkeletonReanimateTuning = preload("res://tuning/skeleton_reanimate_tuning.tres")
const SKELETON_TYPE := "skeleton_cursed"

var game: Node2D
var ts: TroopSystem
var _pending_reanimations: Array[Dictionary] = []


func _init(match_node: Node2D, troop_system: TroopSystem) -> void:
	game = match_node
	ts = troop_system


## Chamado de TroopCombatDamage._damage_group, logo depois de _split_dying_troop, no…
## ver docs/notas/troops__skeleton_reanimate.md#try-reanimate
func try_reanimate(troop: Dictionary) -> void:
	if str(troop.get("type", "")) != SKELETON_TYPE:
		return
	# Uma volta por corpo: o que já foi reanimado fica caído de vez.
	if bool(troop.get("reanimated", false)):
		return
	# O projétil foi disparado pelo Núcleo de Runas e matou este corpo. A
	# posição atual não é uma prova confiável: o impacto chega atrasado e o
	# cadáver pode ter andado para fora do alcance antes de `_damage_group`.
	# A marca é escrita por TowerDamage no impacto e é consumida só pela saída
	# deste corpo morto.
	if troop.has("rune_core_hit_cell"):
		return
	# NÚCLEO DE RUNAS (2026-09-17, relato do usuário: "spawnou um inimigo sem
	# ter puxado"): quem cai no alcance do Núcleo INIMIGO não se reergue — o
	# osso levantando ali parecia a torre parindo inimigo. Perto do Núcleo, só
	# nasce o que o tentáculo puxou (ver vampire_tower._rune_core_capture).
	if _fell_in_enemy_rune_core_reach(troop):
		return
	var level := clampi(int(troop.get("visual_level", 1)), 1, 3)
	var chance := TUNING.revive_chance
	if level >= TUNING.king_level:
		chance = TUNING.king_revive_chance
	if chance <= 0.0 or randf() >= chance:
		return
	# Trava contra disparo duplo: se outro atacante entrar em _damage_group
	# neste mesmo dict morto antes do frame virar, não agenda um segundo
	# reerguido. O dict já vai ser descartado (members == []), então é inócuo.
	troop["reanimated"] = true

	var rise_delay := maxf(TUNING.rise_delay, 0.0)

	# Segura o cadáver no chão até ele se reerguer — reusa "min_hold" (o campo que o…
	# ver docs/notas/troops__skeleton_reanimate.md#bloco-3
	if not game.fallen_troops.is_empty():
		var corpse: Dictionary = game.fallen_troops[-1]
		if str(corpse.get("type", "")) == SKELETON_TYPE:
			corpse["min_hold"] = maxf(float(corpse.get("min_hold", 0.0)), rise_delay + 0.1)
			corpse["reanim_shake_started"] = game.animation_clock
			corpse["reanim_shake_until"] = game.animation_clock + rise_delay

	var phantom := {
		"team": str(troop.get("team", "blue")),
		"x": float(troop.get("x", 0.0)),
		"lane": float(troop.get("lane", 0.0)),
		"wide_offset": float(troop.get("wide_offset", 0.0)),
		"home_band": float(troop.get("home_band", troop.get("wide_offset", 0.0))),
		"entered_board": bool(troop.get("entered_board", true)),
		"visual_level": level,
		"ready_at": game.animation_clock + rise_delay,
	}
	# O atraso visual continua representado no corpo/cadáver, mas a decisão de
	# fim da virada não pode passar antes de a reanimação ser registrada.
	_pending_reanimations.append(phantom)


func has_pending_end_of_turn_effects() -> bool:
	return not _pending_reanimations.is_empty()


func resolve_pending_end_of_turn_effects() -> void:
	var pending := _pending_reanimations
	_pending_reanimations = []
	for phantom in pending:
		if game.animation_clock >= float(phantom.get("ready_at", 0.0)):
			_rise(phantom)
		else:
			_pending_reanimations.append(phantom)


func discard_pending_end_of_turn_effects() -> void:
	_pending_reanimations.clear()


## O corpo caiu dentro do alcance de um Núcleo de Runas (especial do
## Infernal) do OUTRO time, vivo e ligado?
## ver docs/notas/troops__skeleton_reanimate.md#rune-core
func _fell_in_enemy_rune_core_reach(troop: Dictionary) -> bool:
	var team := str(troop.get("team", ""))
	var world: Vector2 = ts._troop_world_position(troop)
	var towers = game.tower_system
	for cell in game.towers:
		var owner := str(game.towers[cell])
		if owner == team or (owner != "blue" and owner != "red"):
			continue
		if towers._tower_slot(cell) != "especial" or game._hero_id_for_team(owner) != "infernal":
			continue
		if towers._is_tower_disabled(cell) or game.captured_towers.has(cell):
			continue
		if towers._tower_reaches(cell, world):
			return true
	return false


## Frame seguinte: põe o Osso de volta em campo na posição EXATA em que morreu, meia…
## ver docs/notas/troops__skeleton_reanimate.md#rise
func _rise(phantom: Dictionary) -> void:
	var team := str(phantom.get("team", "blue"))
	var spawn_lane := float(phantom.get("lane", 0.0))
	var wide_offset := clampf(float(phantom.get("wide_offset", 0.0)), 0.0, 1.0)
	# Lane cheia (ver TroopMovement._lane_is_full) — mesma regra do revive do
	# Vampiro: sem espaço, a volta simplesmente não acontece.
	if ts.movement._lane_is_full(team, int(round(spawn_lane)), SKELETON_TYPE):
		return
	# O núcleo fica além da grade. Voltar ali não é uma nova entrada no mapa:
	# perder entered_board deixa o corpo vivo marchando para fora sem pontuar.
	var spawn_x := float(phantom.get("x", 0.0))
	var level := clampi(int(phantom.get("visual_level", 1)), 1, 3)
	var troop := ts._make_troop(team, int(round(spawn_lane)), spawn_x, SKELETON_TYPE, level)
	# Posição EXATA do cadáver: lane id + wide_offset intactos, sem sorteio.
	# ver docs/notas/troops__skeleton_reanimate.md#bloco-5
	troop["lane"] = spawn_lane
	troop["wide_offset"] = wide_offset
	troop["home_band"] = float(phantom.get("home_band", wide_offset))
	troop["wide_drift_target"] = wide_offset
	troop["entered_board"] = bool(phantom.get("entered_board", true))
	troop["reanimated"] = true
	var full_hp := ts._troop_max_hp(troop)
	troop["hp"] = maxi(roundi(float(full_hp) * clampf(TUNING.revive_hp_ratio, 0.05, 1.0)), 1)
	troop["intro"] = "reanim"
	troop["intro_started"] = game.animation_clock
	game.troops.append(troop)
	var visual_nodes: Array = troop.get("visual_nodes", [])
	if not visual_nodes.is_empty() and is_instance_valid(visual_nodes[0]):
		ts._update_troop_visual_node(visual_nodes[0], troop)
