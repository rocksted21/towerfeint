extends RefCounted
## card_rules.gd — QUANDO CADA CARTA ACENDE. Regra nenhuma é nova: cada carta
## pergunta o mesmo que o botão/toque antigo perguntava (tower_assault,
## tower_health, interrupt_on_site, hero_skill_button, hero_ultimate_system).
## ver docs/notas/ui__card_hand__card_rules.md

const ASSAULT = preload("res://tuning/tower_assault_tuning.tres")
const Health = preload("res://scripts/towers/tower_health.gd")
const ActionLocks = preload("res://scripts/match/action_locks.gd")
const HomeTask = preload("res://scripts/heroes/base/hero_home_task.gd")
const PlateMetrics = preload("res://scripts/heroes/hero_plate_metrics.gd")
const Sabotage = preload("res://scripts/towers/tower_sabotage.gd")
const NONE := Vector2i(-1, -1)


## As cartas desta partida, na ordem da mão. O ULTIMATE sai da mão quando é gasto.
static func ids(game: Node2D, skill_button) -> Array:
	var out: Array = []
	var team: String = game._local_build_team()
	if game.tower_assault != null and bool(ASSAULT.enabled) and game.tower_health != null:
		out.append("attack")
		out.append("defend")
		if Sabotage.on():
			out.append("sabotage")
	if game.hero_mana != null and game.hero_mana.tuning.enabled and not game.hero_field_on() \
			and not InterruptCharges.dormant():
		out.append("interrupt")
	if skill_button != null and skill_button.has_skill() and game.hero_skills != null \
			and game.hero_skills.skill_of(team) != "":
		out.append("skill")
	var hus = game.hero_ultimate_system
	if hus != null and hus.uses_left(team) > 0 and not hus.is_armed(team):
		out.append("ultimate")
	# +MANA/+OURO (10-01): meditar e minerar em casa (ver hero_home_task.gd).
	if game.hero_home_task != null and HomeTask.enabled() and game.hero_mana != null and game.hero_mana.tuning.enabled:
		out.append("meditate")
		out.append("mine")
	return out


## {usable, short_mana, cost, count}: acesa? apagada só por falta de mana? custo em
## mana (-1 = uso do ultimate) e o número da recarga ("" sem).
static func state(game: Node2D, id: String, skill_button) -> Dictionary:
	var st: Dictionary = _state_of(game, id, skill_button)
	# +MANA PRESO NO CAST (10-01): meditando, nenhuma outra carta acende (DEFESA só com a chave).
	var task = game.hero_home_task
	if id != "meditate" and task != null and task.locked(game._local_build_team(), id == "defend"):
		st["usable"] = false
		st["short_mana"] = false
		st["short_gold"] = false
	return st


static func _state_of(game: Node2D, id: String, skill_button) -> Dictionary:
	var team: String = game._local_build_team()
	# DEFESA ARMADA (09-29): a própria carta avisa ("ARMADA") até a guarda acabar.
	var guard = game.tower_health.guard if game.tower_health != null else null
	if id == "defend" and guard != null and (guard.armed(team) or guard.guarding(team)):
		return {"usable": false, "short_mana": false, "cost": int(ASSAULT.shield_cost), "count": "", "armed": true, "show": true}
	# DEFESA EM PESSOA: no último segundo antes da pancada (e de guarda) NENHUMA carta acende.
	if game.tower_health != null and game.tower_health.guard != null and game.tower_health.guard.locked(team):
		return {"usable": false, "short_mana": false, "cost": 0, "count": "", "show": id == "defend"}
	match id:
		"attack":
			return _attack(game, team)
		"sabotage":
			return _attack(game, team, true)
		"defend":
			return _defend(game, team)
		"interrupt":
			return _interrupt(game, team)
		"skill":
			# Preço em mana (09-29): pips na carta; sem mana o toque treme o painel.
			var left: float = skill_button.cooldown_left()
			var skill_cost: int = game.hero_skills.mana_cost() if game.hero_skills != null else 0
			var skill_paid: bool = Health.mana_ok(game, team, skill_cost)
			return {"usable": skill_button.usable(), "short_mana": not skill_paid and not skill_button.is_locked(),
				"cost": skill_cost, "count": "%d" % ceili(left) if left > 0.0 and not skill_button.is_locked() else ""}
		"ultimate":
			var hus = game.hero_ultimate_system
			var ult_cost: int = hus.mana_cost()
			# ULT GRÁTIS do nv4 (10-01): GRÁTIS no lugar dos pips; sem mana não treme o painel.
			var ult_free: bool = hus.free_now(team)
			return {"usable": _ultimate_ready(game, team), "short_mana": not ult_free and not Health.mana_ok(game, team, ult_cost),
				"cost": ult_cost if ult_cost > 0 else -1, "count": "", "uses": hus.uses_left(team), "free": ult_free}
		"meditate", "mine":
			return _home_task(game, team, id)
	return {"usable": false, "short_mana": false, "cost": 0, "count": ""}


## ATAQUE e SABOTAGEM (10-03): a mesma conta, muda o preço e quem é alvo.
static func _attack(game: Node2D, team: String, sabotage: bool = false) -> Dictionary:
	var ta = game.tower_assault
	var cost: int = Sabotage.cost() if sabotage else ta.cost()
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	var free: bool = not ta.busy(team) and str(active.get("type", "")) != "assault" \
		and (game.hero_stun == null or not game.hero_stun.stunned(team)) \
		and not ActionLocks.attack_blocked(game, team)
	var target: bool = not (Sabotage.targets(game, team) if sabotage else attack_targets(game, team)).is_empty()
	var paid: bool = ta.can_afford(team, sabotage)
	return {"usable": free and target and paid, "short_mana": not paid, "cost": cost, "count": ""}


static func _defend(game: Node2D, team: String) -> Dictionary:
	var cost: int = int(ASSAULT.shield_cost)
	var cell: Vector2i = defend_cell(game, team)
	var threat: bool = cell != NONE
	var paid: bool = Health.mana_ok(game, team, cost)
	# DEFESA EM PESSOA (09-29): can_shield pergunta ao tower_guard (herói livre, pancada não saiu).
	var ready: bool = threat and game.tower_health.can_shield(team, cell)
	# DEFESA NA TORRE (10-03): a carta só existe do lado da torre enquanto a pancada não saiu.
	var foe := "red" if team == "blue" else "blue"
	var show: bool = threat and not game.tower_assault.struck(foe)
	return {"usable": ready, "short_mana": not paid, "cost": cost, "count": "", "show": show}


## +MANA/+OURO: acesa com o herói livre em casa; rodando, fica acesa e conta os segundos.
static func _home_task(game: Node2D, team: String, id: String) -> Dictionary:
	var task = game.hero_home_task
	var running: bool = task.kind(team) == id
	var count: String = "%d" % ceili(task.seconds_left(team)) if running else ""
	# +OURO cobra mana no toque (pips na carta); sem ela, o toque treme a barra do quadro.
	var cost: int = HomeTask.mine_cost() if id == "mine" else 0
	var short: bool = cost > 0 and not running and not game.hero_mana.has(team, cost)
	# +MANA pode cobrar OURO (`meditate_gold_cost`, 0 = não): sem ele, o toque treme o ouro.
	var gold_cost: int = HomeTask.meditate_gold() if id == "meditate" else 0
	var gold: int = PlateMetrics.spendable_gold(game, team)
	var short_gold: bool = gold_cost > 0 and not running and gold < gold_cost
	return {"usable": task.can_start(team, id), "short_mana": short, "cost": cost, "count": count, "running": running,
		"short_gold": short_gold, "missing_gold": maxi(gold_cost - gold, 0),
		"needs_tower": id == "meditate" and not running and not task.has_tower(team)}


## Mesmas condições do INTERROMPER em cima da obra (ver interrupt_on_site.gd). A barra
## do ROMPER (`show`) aparece em TODA obra, mesmo sem mana: lembra que dá pra romper.
static func _interrupt(game: Node2D, team: String) -> Dictionary:
	var cost: int = int(game.hero_mana.tuning.interrupt_cost)
	var obra_on: bool = not obra(game, team).is_empty()
	var open: bool = obra_on and game.turn_phase != null and game.turn_phase.can_interrupt()
	var paid: bool = game.hero_mana.has(team, cost)
	var busy: Dictionary = game.blue_active if team == "blue" else game.red_active
	var free: bool = busy.is_empty() and game.interrupt_charges != null and game.interrupt_charges.can_spend(team)
	return {"usable": open and paid and free, "short_mana": not paid, "cost": cost, "count": "",
		"show": obra_on}


## A obra do RIVAL que o ROMPER corta (construção nova ou evolução); {} = nenhuma.
static func obra(game: Node2D, team: String) -> Dictionary:
	var foe := "red" if team == "blue" else "blue"
	var project: Dictionary = game.ritual_system._project(foe)
	var kind: String = str(project.get("type", ""))
	if game.game_over or project.is_empty() or not (kind == "tower" or kind == "upgrade"):
		return {}
	return project


## Mesma conta do botão antigo (match_ui_dock._update_hero_skill_button).
static func _ultimate_ready(game: Node2D, team: String) -> bool:
	var hus = game.hero_ultimate_system
	if hus.in_preparation() or not hus.is_available(team):
		return false
	var swap = game.phase_slot_swap
	return swap == null or (swap.shows_ultimate() and not swap.cooling())


## Torres do rival que o ATAQUE pode escolher agora (as que o herói já não está batendo).
static func attack_targets(game: Node2D, team: String) -> Array:
	var out: Array = []
	var ta = game.tower_assault
	for cell in game.towers:
		if ta.can_target(team, cell) and not ta.engaged(team, cell):
			out.append(cell)
	return out


## Onde a carta DEFESA mora (10-03): a torre ameaçada ou a que a defesa já segura. NONE = nenhuma.
static func guard_cell(game: Node2D, team: String) -> Vector2i:
	var cell: Vector2i = defend_cell(game, team)
	var guard = game.tower_health.guard if game.tower_health != null else null
	if cell == NONE and guard != null:
		cell = guard.cell_of(team)
	return cell


## Torre sua que o rival está vindo bater (ou batendo), sem escudo. NONE = paz.
static func defend_cell(game: Node2D, team: String) -> Vector2i:
	var foe := "red" if team == "blue" else "blue"
	var health = game.tower_health
	for cell in game.towers:
		if str(game.towers[cell]) == team and health.can_be_hit(cell) and not health.shielded(cell) \
				and game.tower_assault.engaged(foe, cell) \
				and (health.guard == null or health.guard.keeper_of(cell) == ""):
			return cell
	return NONE
