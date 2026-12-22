extends Node
## Regressão do encanto no spawn. Executar tests/velara_charm_grid_test.tscn.
const Board = preload("res://scripts/rituals/hero_ai/hero_ai_board.gd")
const VelaraAI = preload("res://scripts/rituals/hero_ai/velara_ai.gd")

class LaneFixture extends RefCounted:
	var units := {}
	func unit(team: String) -> Dictionary:
		return units.get(team, {})
	func deployed(team: String) -> bool:
		return not unit(team).is_empty()

class XPFixture extends RefCounted:
	var current := 3
	func level(_team: String) -> int:
		return current

class PhaseFixture extends RefCounted:
	func live() -> bool:
		return true
	func settling() -> bool:
		return false

class RitualFixture extends RefCounted:
	func _hero_is_idle(_team: String) -> bool:
		return true
	func _ai_spendable_gold() -> int:
		return 0

class ManaTuningFixture extends RefCounted:
	var enabled := true
	var skill_cost := 1

class ManaFixture extends RefCounted:
	var tuning := ManaTuningFixture.new()
	var paid := 0
	func has(_team: String, _cost: int) -> bool:
		return true
	func pips(_team: String) -> int:
		return 4 - paid
	func spend(_team: String, cost: int) -> void:
		paid += cost

class TargetingFixture extends RefCounted:
	func invalidate() -> void:
		pass

class CombatFixture extends RefCounted:
	var targeting := TargetingFixture.new()

class PairingFixture extends RefCounted:
	func on_removed(_troop: Dictionary) -> void:
		pass

class MovementFixture extends RefCounted:
	func _score_goal_x(_troop: Dictionary, blue: bool) -> float:
		return 12.5 if blue else 0.5

class TroopFixture extends RefCounted:
	var combat := CombatFixture.new()
	var pairing := PairingFixture.new()
	var movement := MovementFixture.new()
	func _group_count(troop: Dictionary) -> int:
		return 1 if int(troop.get("hp", 0)) > 0 else 0
	func _is_engaged(_troop: Dictionary) -> bool:
		return true
	func _troop_is_attacking(_troop: Dictionary) -> bool:
		return false
	func _troop_stats(_troop: Dictionary) -> Dictionary:
		return {}
	func _troop_max_hp(_troop: Dictionary) -> int:
		return 100

class GameFixture extends Node2D:
	const COLS := 13
	const FIELD_LANE := 2
	const FIELD_SPAN := 1
	const CORE_MAX_HP := 10
	const TROOP_SPEED := 0.5
	var troops: Array = []
	var towers := {}
	var wide_central_lane := true
	var animation_clock := 0.0
	var game_over := false
	var beat := 5
	var blue_core := 10
	var red_core := 10
	var status := ""
	var troop_system := TroopFixture.new()
	var hero_lane_unit := LaneFixture.new()
	var hero_xp := XPFixture.new()
	var combat_phase := PhaseFixture.new()
	var ritual_system := RitualFixture.new()
	var hero_mana := ManaFixture.new()
	var hero_stun = null
	var hero_ultimate_system = null
	var tower_health = null
	var hero_home_task = null
	var net_match = null
	var hero_skills
	func _hero_id_for_team(_team: String) -> String:
		return "vampire"
	func _team_name(team: String) -> String:
		return team
	func _hero_cell(_team: String) -> Vector2i:
		return Vector2i(11, 0)

class SkillsFixture extends "res://scripts/heroes/hero_skills.gd":
	var finished := 0
	func finish(_team: String) -> void:
		finished += 1
	func callout(_team: String) -> void:
		pass
	func walk_seconds(_team: String, _band: float, _stand_x: float) -> float:
		return 0.0
	func send(team: String, band: float, stand_x: float, skill: String, _target_lane: int = -1) -> Dictionary:
		var hero := {"team": team, "hp": 100, "x": stand_x, "home_band": band,
			"hero_skill": skill, "hero_skill_level": _cast_level[team], "hero_skill_band": _chosen_band[team]}
		game.hero_lane_unit.units[team] = hero
		return hero

var failures: Array[String] = []
var checks := 0

func _expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)

func _troop(team: String, x: float, hp: int = 100, level: int = 3, band: float = 0.25) -> Dictionary:
	return {"team": team, "x": x, "hp": hp, "type": "zombie", "visual_level": level,
		"home_band": band, "wide_offset": band, "intro": "", "outro": "", "net_id": hp}

func _ready() -> void:
	var game := GameFixture.new()
	var skills := SkillsFixture.new(game)
	game.hero_skills = skills
	var charm = skills.charm
	var north := float(MarchBand.TUNING.north)
	var south := float(MarchBand.TUNING.south)
	for team in ["blue", "red"]:
		var enemy := "red" if team == "blue" else "blue"
		var spawn := 11.75 if team == "blue" else 0.25
		var boundary := 9.0 if team == "blue" else 3.0
		var inside := 9.001 if team == "blue" else 2.999
		var protected := _troop(enemy, spawn, 100, 3, north)
		game.troops = [protected]
		_expect(not skills.can_use(team), "Carta deve apagar com nv3 no spawn: " + team)
		_expect(not skills.use(team), "Host deve recusar encanto no spawn: " + team)
		_expect(game.hero_mana.paid == 0, "Recusa não deve gastar mana: " + team)
		_expect(not charm.in_target_grid(team, _troop(enemy, inside)), "Margem protegida: " + team)
		_expect(charm.in_target_grid(team, _troop(enemy, boundary)), "Limite deve liberar: " + team)
		_expect(not charm.in_target_grid(team, _troop(enemy, NAN)), "Posição inválida deve falhar: " + team)
		var home_edge := 2.5 if team == "blue" else 10.5
		var home_outside := 2.501 if team == "blue" else 10.499
		game.troops = [_troop(enemy, home_edge, 100, 3, north)]
		_expect(not charm.in_target_grid(team, game.troops[0]), "Até 2 grids do próprio núcleo deve bloquear: " + team)
		_expect(not skills.use(team), "Só alvo chegando no núcleo deve recusar: " + team)
		_expect(game.hero_mana.paid == 0, "Recusa perto do núcleo não gasta mana: " + team)
		_expect(charm.in_target_grid(team, _troop(enemy, home_outside)), "Mais de 2 grids deve permitir: " + team)
		game.troops = [protected]
		var valid := _troop(enemy, boundary, 60, 3, north)
		game.troops.append(valid)
		_expect(skills.can_use(team), "Carta deve acender com candidata válida: " + team)
		# A seleção real usa o degrau carimbado por use(), depois da prévia.
		skills._cast_level[team] = game.hero_xp.current
		skills._chosen_band[team] = -1.0
		_expect(is_same(charm._strongest_enemy(team, -1), valid), "Maior HP protegido não pode vencer: " + team)
		var before := valid.duplicate(true)
		charm.has_target(team)
		_expect(valid == before, "Consulta não deve mutar a tropa: " + team)
	game.troops = [_troop("blue", 3.0, 60, 3, south)]
	skills._cast_level["red"] = 1
	skills._chosen_band["red"] = north
	_expect(skills.can_use("red"), "Prévia deve usar nível atual e todas as lanes.")
	_expect(skills._cast_level.red == 1 and skills._chosen_band.red == north, "Prévia não deve alterar carimbos.")
	_expect(not skills.use("red", north), "Lane só com alvos protegidos/vazia deve ser recusada.")
	_expect(game.hero_mana.paid == 0, "Lane recusada não deve cobrar mana.")
	game.hero_xp.current = 2
	_expect(not skills.can_use("red"), "Nv2 não pode capturar nv3 fora da margem.")
	game.hero_xp.current = 3
	_expect(skills.use("red", south), "Lane com nv3 válido deve aceitar o encanto.")
	_expect(game.hero_mana.paid == 1, "Encanto aceito cobra uma vez.")
	var target: Dictionary = game.troops[0]
	target.x = 0.25
	charm._step("red", game.hero_lane_unit.unit("red"), 0.1)
	_expect(not target.has("charm_from") and target.team == "blue", "Alvo recuado não pode ser convertido.")
	_expect(skills.finished == 1, "Sem substituto válido a Velara deve voltar.")
	game.hero_lane_unit.units.clear()
	var fallback := _troop("blue", 3.0, 40, 2, south)
	target.x = 3.0
	game.troops.append(fallback)
	_expect(skills.use("red", south), "Segunda tentativa deve iniciar com alvo permitido.")
	target.x = 0.25
	var hero: Dictionary = game.hero_lane_unit.unit("red")
	hero.x = 4.3
	charm._step("red", hero, 0.2)
	_expect(target.team == "blue" and not target.has("charm_from"), "Retarget não converte alvo protegido.")
	_expect(fallback.team == "red" and fallback.get("charm_from") == "blue", "Retarget converte substituta válida da mesma lane.")
	game.hero_lane_unit.units.clear()
	game.wide_central_lane = false
	game.troops = [_troop("blue", 0.25, 100), _troop("blue", 3.0, 60, 2)]
	var board := Board.new(game)
	board.observe()
	var ai := VelaraAI.new()
	var lane: Dictionary = board.lanes[0]
	_expect(not lane.enemies[0].charmable and lane.enemies[0].eligible, "IA deve separar grid e nível.")
	_expect(int(ai.strongest(lane, true, "charmable").hp) == 60, "IA escolhe melhor inimiga permitida.")
	_expect(int(ai.strongest(lane, true).hp) == 100, "Filtro não altera outras políticas.")
	_expect(ai.skill_options(board).size() == 1, "IA oferece encanto quando há alvo permitido.")
	game.troops = [game.troops[0]]
	board.observe()
	_expect(ai.skill_options(board).is_empty(), "IA não oferece encanto com tropas só no spawn.")
	# Quebra os vínculos de fixture; módulos de produção mantêm a referência ao hub.
	for module in [skills.drum, skills.charm, skills.summon, skills.fuse, skills.martyr, skills.bark]:
		module.hub = null
	game.hero_skills = null
	game.free()
	for failure in failures:
		push_error(failure)
	print("PASS: %d verificações do encanto (spawn, simetria, nível, lane, mana, chegada, retarget e IA)." % checks if failures.is_empty() else "FAIL: encanto no spawn")
	get_tree().quit(0 if failures.is_empty() else 1)
