extends "res://tests/velara_charm_grid_test.gd"
## Regressão das cotas do ALDRAN, usando as fixtures comuns de skill.
const Shield = preload("res://scripts/troops/royal_shield.gd")

class RoyalGame extends GameFixture:
	func _hero_id_for_team(_team: String) -> String:
		return "reino_humano"

class RoyalTroops extends TroopFixture:
	func _group_max_hp(troop: Dictionary) -> int:
		return 100 * int(troop.get("visual_level", 1))

func _ready() -> void:
	var game := RoyalGame.new()
	game.troop_system = RoyalTroops.new()
	var skills := SkillsFixture.new(game)
	game.hero_skills = skills
	var north := float(MarchBand.TUNING.north)
	var south := float(MarchBand.TUNING.south)
	for team in ["blue", "red"]:
		for level in range(1, 5):
			game.hero_lane_unit.units.clear()
			game.hero_xp.current = level
			game.troops.clear()
			for troop_level in range(1, 4):
				for i in 3:
					game.troops.append(_troop(team, 6.0, 100 - i, troop_level, north))
			var other_lane := _troop(team, 6.0, 1000, 1, south)
			var enemy := _troop("red" if team == "blue" else "blue", 6.0, 1000, 1, north)
			var special := _troop(team, 6.0, 1000, 3, north)
			for kind in skills._special_types:
				if kind != "":
					special.type = kind
					break
			game.troops.append_array([other_lane, enemy, special])
			_expect(skills.use(team, north), "Uso aceito: %s nv%d" % [team, level])
			var before := game.troops.duplicate(true)
			var primary: Dictionary = skills.royal._target[team]
			var band := MarchBand.band_index_for(north)
			var selected: Array = skills.royal._shield_targets(team, band, primary)
			_expect(before == game.troops, "Consulta não muta tropas.")
			_expect(selected.size() == level, "Quantidade: nv%d" % level)
			# Subir de nível no caminho não muda o degrau carimbado pelo uso.
			game.hero_xp.current = 4
			skills.royal._step(team, game.hero_lane_unit.unit(team), 0.1)
			var counts := [0, 0, 0]
			for troop in game.troops:
				if Shield.wearing(troop, 0.1):
					counts[int(troop.visual_level) - 1] += 1
					_expect(int(troop.royal_hp) == roundi(game.troop_system._group_max_hp(troop) * float(skills.TUNING.royal_shield_pct) / 100.0), "Escudo por vida máxima própria.")
			_expect(counts == skills.PROGRESSION.royal_targets(level), "Cotas exatas: %s nv%d" % [team, level])
			_expect(not special.has(Shield.KEY_TEAM) and not enemy.has(Shield.KEY_TEAM) and not other_lane.has(Shield.KEY_TEAM), "Especial, inimigo e outra lane excluídos.")
			var after := game.troops.duplicate(true)
			skills.royal._step(team, game.hero_lane_unit.unit(team), 0.2)
			_expect(after == game.troops, "Não reaplica escudo durante cast.")
	game.hero_lane_unit.units.clear()
	game.hero_xp.current = 4
	game.troops = [_troop("blue", 6.0, 100, 1, north), _troop("blue", 6.0, 90, 1, north), _troop("blue", 6.0, 80, 1, north)]
	_expect(skills.use("blue", north), "Aceita apenas nv1 disponíveis.")
	skills.royal._step("blue", game.hero_lane_unit.unit("blue"), 0.1)
	_expect(Shield.wearing(game.troops[0], 0.1) and Shield.wearing(game.troops[1], 0.1) and not Shield.wearing(game.troops[2], 0.1), "Cotas ausentes não viram nv1 extra.")
	game.hero_lane_unit.units.clear()
	game.troops = [_troop("blue", 6.0, 100, 3, north), _troop("blue", 6.0, 90, 2, north), _troop("blue", 6.0, 80, 1, north)]
	_expect(skills.use("blue", north), "Prepara retarget.")
	game.troops[0].hp = 0
	skills.royal._step("blue", game.hero_lane_unit.unit("blue"), 0.1)
	_expect(not game.troops[0].has(Shield.KEY_TEAM) and Shield.wearing(game.troops[1], 0.1) and Shield.wearing(game.troops[2], 0.1), "Alvo morto substituído; cotas restantes protegidas.")
	for module in [skills.drum, skills.charm, skills.summon, skills.fuse, skills.martyr, skills.bark, skills.royal]:
		module.hub = null
	game.hero_skills = null
	game.free()
	for failure in failures:
		push_error(failure)
	print("PASS: %d verificações do Escudo Real do ALDRAN." % checks if failures.is_empty() else "FAIL: Escudo Real")
	get_tree().quit(0 if failures.is_empty() else 1)
