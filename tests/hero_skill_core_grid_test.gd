extends "res://tests/velara_charm_grid_test.gd"

class GridGame extends GameFixture:
	const ORIGIN := Vector2.ZERO
	const CELL := 32
	const BLUE := Color.BLUE
	const RED := Color.RED
	var hero_id := "vampire"
	func _hero_id_for_team(_team: String) -> String:
		return hero_id

class GridTroops extends TroopFixture:
	func _troop_stats(_troop: Dictionary) -> Dictionary:
		return {"slime_fusion": true}

class GridRitual extends RitualFixture:
	func _show_floating_alert(_text: String, _color: Color, _cell: Vector2i) -> void:
		pass

func _ready() -> void:
	for hero_id in ["vampire", "slime", "orc", "natureza", "religiosos", "reino_humano"]:
		for team in ["blue", "red"]:
			var game := GridGame.new()
			game.hero_id = hero_id
			game.troop_system = GridTroops.new()
			game.ritual_system = GridRitual.new()
			var skills := SkillsFixture.new(game)
			game.hero_skills = skills
			var defensive: bool = hero_id in ["natureza", "religiosos", "reino_humano"]
			var ally: String = team if hero_id != "vampire" else ("red" if team == "blue" else "blue")
			var enemy_edge := 10.5 if team == "blue" else 2.5
			var home_edge := 2.5 if team == "blue" else 10.5
			var target := _troop(ally, enemy_edge, 100, 1)
			game.troops = [target]
			var before := target.duplicate(true)
			_expect(not skills.eligible(team, target), "%s/%s: 2 grids do núcleo inimigo bloqueados." % [hero_id, team])
			_expect(target == before, "Consulta da trava deve ser pura.")
			_expect(not skills.use(team), "Skill sem alvo permitido deve recusar.")
			_expect(game.hero_mana.paid == 0 and game.hero_lane_unit.units.is_empty(), "Recusa não gasta mana nem envia herói.")
			target.x = enemy_edge - 0.001 if team == "blue" else enemy_edge + 0.001
			_expect(skills.eligible(team, target), "Mais de 2 grids deve liberar.")
			target.x = home_edge
			_expect(skills.eligible(team, target) == defensive, "%s/%s: exceção do próprio núcleo." % [hero_id, team])
			if defensive:
				_expect(skills.use(team), "Skill defensiva pode iniciar perto de casa.")
				_expect(game.hero_mana.paid == 1, "Skill defensiva aceita cobra uma vez.")
				# O alvo cruza a margem durante a caminhada: revalidação não aplica o efeito.
				target.x = enemy_edge
				var module = skills._module(skills.skill_of(team))
				module._step(team, game.hero_lane_unit.unit(team), 0.1)
				_expect(not target.has("bark_team") and not target.has("martyr_team") and not target.has("royal_team"), "Alvo perto do núcleo inimigo não recebe efeito na chegada.")
				_expect(skills.finished == 1, "Sem substituto permitido, herói volta.")
			for module in [skills.drum, skills.charm, skills.summon, skills.fuse, skills.martyr, skills.bark, skills.royal]:
				module.hub = null
			game.hero_skills = null
			game.free()
	for failure in failures:
		push_error(failure)
	print("PASS: %d verificações de margem dos núcleos, exceções, mana e chegada." % checks if failures.is_empty() else "FAIL: skills perto dos núcleos")
	get_tree().quit(0 if failures.is_empty() else 1)
