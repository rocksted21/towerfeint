extends RefCounted
## XP sincronizado pelas viradas; ataque e ULT não dão XP no modo ativo.
## ver docs/notas/match__hero_xp.md#progressao-sincronizada
const DEFAULT_TUNING = preload("res://tuning/hero_xp_tuning.tres")
const MAX_LEVEL := 4

var game: Node2D
var tuning
## time -> XP GANHO (ataque + abate). O da virada sai de `game.beat`, que já viaja no retrato.
var _earned := {"blue": 0, "red": 0}


func _init(match_node: Node2D, custom_tuning: Resource = null) -> void:
	game = match_node
	tuning = custom_tuning if custom_tuning != null else DEFAULT_TUNING


func enabled() -> bool:
	return bool(tuning.enabled)


## XP que as viradas já deram (a 1ª vale 0).
func turn_xp(beat: int) -> int:
	return maxi(beat - 1, 0) * int(tuning.xp_per_turn)


## XP total do time: viradas que passaram + o ganho.
func xp(team: String) -> int:
	return turn_xp(int(game.beat)) + (0 if tuning.turns_only else int(_earned.get(team, 0)))


## Nível 1..4. Com o XP desligado volta o relógio de antes (HeroLaneUnitTuning.level_for_turn).
func level(team: String) -> int:
	if not enabled():
		var lane = game.hero_lane_unit
		return lane.tuning.level_for_turn(int(game.beat)) if lane != null else 1
	return level_for_xp(xp(team))


## Nível que `have` pontos de XP compram.
func level_for_xp(have: int) -> int:
	var lv := 1
	for need in _floors().slice(1):
		if have >= int(need):
			lv += 1
	return mini(lv, MAX_LEVEL)


## Régua até o próximo nível com `have` pontos: (tem, precisa). (0, 0) no nível máximo.
func progress_for_xp(have: int) -> Vector2i:
	var lv := level_for_xp(have)
	if lv >= MAX_LEVEL:
		return Vector2i.ZERO
	var floors := _floors()
	var low: int = int(floors[lv - 1])
	var span: int = maxi(int(floors[lv]) - low, 1)
	return Vector2i(clampi(have - low, 0, span), span)


## XP pra estar em cada nível: [nv1, nv2, nv3, nv4], somando o custo de cada degrau.
func _floors() -> Array:
	var cost: Vector3i = tuning.level_cost
	return [0, cost.x, cost.x + cost.y, cost.x + cost.y + cost.z]


## Multiplicador do dano do ATAQUE de `team` na torre (1.0 = o de sempre, nv1).
## ver docs/notas/match__hero_xp.md#dano
func attack_mult(team: String) -> float:
	if not bool(tuning.attack_scales):
		return 1.0
	var ladder: Vector4 = tuning.attack_mult_by_level
	return maxf([ladder.x, ladder.y, ladder.z, ladder.w][clampi(level(team), 1, MAX_LEVEL) - 1], 0.0)


# ─────────────────────────── ganho (HOST) ───────────────────────────

## HOST (tower_assault.gd): o ATAQUE de `team` acertou a torre. O "+XP" sobe do herói.
func note_hit(team: String) -> void:
	if tuning.turns_only or int(tuning.xp_per_hit) <= 0:
		return
	gain(team, int(tuning.xp_per_hit), HeroMotion.draw_pos(game, team) + Vector2(tuning.popup_hero_lift))


## HOST (WarHero.note_blow, o funil de todo golpe que mata): conta só o herói em campo.
func note_blow(attacker: Dictionary, victim: Dictionary, was_alive: bool) -> void:
	if tuning.turns_only or int(tuning.xp_per_kill) <= 0 or not enabled() or not was_alive:
		return
	var team: String = HeroLaneUnit.team_of(attacker)
	if team == "" or team == str(victim.get("team", "")):
		return
	if game.troop_system._group_count(victim) > 0:
		return
	gain(team, int(tuning.xp_per_kill), game.troop_system._troop_world_position(victim))


## HOST: soma XP e solta o "+XP" em `at` (aqui e no cliente). Subiu no meio do ULTIMATE =
## o herói em campo já fica mais forte.
func gain(team: String, amount: int, at: Vector2) -> void:
	if tuning.turns_only or not enabled() or amount <= 0 or (team != "blue" and team != "red"):
		return
	var before := level(team)
	_earned[team] = int(_earned.get(team, 0)) + amount
	if game.hero_xp_fx != null:
		game.hero_xp_fx.popup(team, amount, at)
	if game.net_match != null:
		game.net_match.record_xp_gain(team, amount, at)
	var after := level(team)
	if after > before and bool(tuning.ult_levels_up_live) and game.hero_lane_unit != null:
		game.hero_lane_unit.relevel(team, after)


func net_state() -> Dictionary:
	return {"xp_b": int(_earned["blue"]), "xp_r": int(_earned["red"])}


func load_net_state(snap: Dictionary) -> void:
	_earned["blue"] = int(snap.get("xp_b", _earned["blue"]))
	_earned["red"] = int(snap.get("xp_r", _earned["red"]))
