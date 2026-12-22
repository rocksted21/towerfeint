extends "res://tests/velara_charm_grid_test.gd"
const Bark = preload("res://scripts/troops/bark_thorns.gd")
const Royal = preload("res://scripts/troops/royal_shield.gd")

class BarkGame extends GameFixture:
	func _hero_id_for_team(_team: String) -> String:
		return "natureza"

class BarkTroops extends TroopFixture:
	func _is_engaged(troop: Dictionary) -> bool:
		return bool(troop.get("fighting", false))
	func _group_max_hp(_troop: Dictionary) -> int:
		return 1000

class AbsorbCombat extends RefCounted:
	func _troop_buff_field(_troop: Dictionary, _icon: String, _field: String, fallback):
		return fallback
	func _hero_buff_value(_team: String, _key: String) -> int:
		return 0
	func _has_status(_troop: Dictionary, _status: String) -> bool:
		return false
	const ACID_STATUS := "acido"

class ReflectCombat extends RefCounted:
	var calls := 0
	var shared := true
	func _group_count(troop: Dictionary) -> int:
		return 1 if int(troop.get("hp", 0)) > 0 else 0
	func _damage_group(troop: Dictionary, amount: float, allow_share: bool = true) -> void:
		calls += 1
		shared = allow_share
		troop.hp -= roundi(amount * 10)

func _ready() -> void:
	var game := BarkGame.new()
	game.troop_system = BarkTroops.new()
	var skills := SkillsFixture.new(game)
	game.hero_skills = skills
	game.hero_xp.current = 4
	var north := float(MarchBand.TUNING.north)
	var south := float(MarchBand.TUNING.south)
	for team in ["blue", "red"]:
		game.hero_lane_unit.units.clear()
		var front_x := 9.0 if team == "blue" else 4.0
		var rear_x := 5.0 if team == "blue" else 8.0
		var front := _troop(team, front_x, 100, 1, north)
		var rear := _troop(team, rear_x, 900, 3, north)
		var other_lane := _troop(team, front_x, 1000, 3, south)
		other_lane.fighting = true
		game.troops = [rear, front, other_lane]
		_expect(skills.use(team, north), "Uso da Casca: " + team)
		_expect(is_same(skills.bark._target[team], front), "Frente ganha de nível e HP; outra lane excluída.")
		# Combate começou enquanto ela andava: troca de alvo, sem nova ativação.
		rear.fighting = true
		front.fighting = true
		_expect(is_same(skills.bark._priority_ally(team, MarchBand.band_index_for(north)), front), "Entre duas em combate, prioriza a mais avançada.")
		front.fighting = false
		var hero: Dictionary = game.hero_lane_unit.unit(team)
		hero.x = rear_x - 1.2 if team == "blue" else rear_x + 1.2
		skills.bark._step(team, hero, 0.1)
		_expect(Bark.wearing(rear, 0.1) and not Bark.wearing(front, 0.1), "Combate ganha da frente durante aproximação.")
		_expect(int(rear.get(Bark.KEY_HP, 0)) == 200, "20% da vida máxima, não da vida atual.")
		# Núcleo real de dano: Casca absorve antes de consumir HP.
		var core := TroopCombatDamage.new(game, null, AbsorbCombat.new())
		core._damage_group(rear, 5.0, false)
		_expect(rear.hp == 900 and int(rear.bark_hp) == 150, "Núcleo de dano usa a reserva da Casca antes da vida.")
		Bark.wear(rear, team, 12.1, 3, 200)
		Royal.wear(rear, team, 12.1, 150)
		_expect(Bark.absorb(rear, 100, 1.0) == 0 and int(rear.bark_hp) == 100 and int(rear.royal_hp) == 150, "Escudo da Casca independente do Escudo Real.")
		var attacker := {"hp": 100, "team": "red" if team == "blue" else "blue"}
		var combat := ReflectCombat.new()
		Bark.wear(attacker, str(attacker.team), 12.1, 3, 200)
		Bark.reflect(game, combat, attacker, rear)
		_expect(combat.calls == 1 and attacker.hp == 70 and not combat.shared, "Reflexo único de 3, mesmo com escudo ativo e atacante encascado.")
		_expect(Bark.absorb(rear, 150, 1.0) == 50 and int(rear.bark_hp) == 0, "Escudo quebra e excesso chega à vida.")
		_expect(Bark.wearing(rear, 1.0), "Espinhos continuam após escudo quebrar.")
		_expect(Bark.absorb(rear, 20, 13.0) == 20, "Casca vencida não absorve.")
		game.animation_clock = 13.0
		Bark.reflect(game, combat, attacker, rear)
		_expect(combat.calls == 1, "Casca vencida não reflete.")
		game.animation_clock = 0.0
	for module in [skills.drum, skills.charm, skills.summon, skills.fuse, skills.martyr, skills.bark, skills.royal]:
		module.hub = null
	game.hero_skills = null
	game.free()
	for failure in failures:
		push_error(failure)
	print("PASS: %d verificações da Casca da Mykora." % checks if failures.is_empty() else "FAIL: Casca da Mykora")
	get_tree().quit(0 if failures.is_empty() else 1)
