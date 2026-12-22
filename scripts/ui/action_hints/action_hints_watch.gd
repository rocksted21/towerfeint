extends RefCounted
## action_hints_watch.gd — só leitura do estado: o que o jogador JÁ fez e onde
## cada dica pode apontar AGORA (com o custo). Mesmas regras do anel e do
## convite; vale no cliente online pelo retrato.
## ver docs/notas/ui__action_hints__action_hints.md#watch
const Affordable = preload("res://scripts/ui/board_ring/invite/invite_affordable.gd")
const PlateMetrics = preload("res://scripts/heroes/hero_plate_metrics.gd")
const ASSAULT = preload("res://tuning/tower_assault_tuning.tres")
const NONE := Vector2i(-1, -1)


## Verbos que o jogador de `team` está fazendo/fez agora: ordem ativa, obra, escudo de pé, torre nv2.
static func done_now(game: Node2D, team: String) -> Array:
	var out: Array = []
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	var project: Dictionary = game.blue_project if team == "blue" else game.red_project
	var kinds: Array = [str(active.get("type", "")), str(project.get("type", ""))]
	if "assault" in kinds or (game.tower_assault != null and game.tower_assault.busy(team)):
		out.append("attack")
	if "capture" in kinds:
		out.append("capture")
	if "upgrade" in kinds:
		out.append("evolve")
	for cell in game.towers:
		if str(game.towers[cell]) != team:
			continue
		if game.captured_towers.has(cell):
			if "capture" not in out:
				out.append("capture")
			continue
		if game.tower_health != null and game.tower_health.shielded(cell) and "defend" not in out:
			out.append("defend")
		if cell != game.neutral_tower_cell and game.tower_system._tower_level(cell) >= 2 and "evolve" not in out:
			out.append("evolve")
	return out


## Torre sua que o rival está vindo/batendo, sem escudo. NONE = nenhuma.
static func defend_cell(game: Node2D, team: String) -> Vector2i:
	var health = game.tower_health
	if game.tower_assault == null or health == null:
		return NONE
	var foe := "red" if team == "blue" else "blue"
	for cell in game.towers:
		if str(game.towers[cell]) == team and health.can_be_hit(cell) and not health.shielded(cell) \
				and game.tower_assault.engaged(foe, cell):
			return cell
	return NONE


## Torre do rival mais perto do herói, com mana pro ATACAR e sem ataque já em curso.
static func attack_cell(game: Node2D, team: String) -> Vector2i:
	var ta = game.tower_assault
	if ta == null or not ta.can_afford(team) or ta.busy(team):
		return NONE
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	if str(active.get("type", "")) == "assault":
		return NONE
	var hero: Vector2i = game._hero_cell(team)
	var best := NONE
	var best_d := 1 << 30
	for cell in game.towers:
		if not ta.can_target(team, cell) or game.tower_health.shielded(cell):
			continue
		var d: int = absi(cell.x - hero.x) + absi(cell.y - hero.y)
		if d < best_d:
			best_d = d
			best = cell
	return best


static func capture_cell(game: Node2D, team: String) -> Vector2i:
	var cells: Dictionary = Affordable.capturable(game, team)
	return cells.keys()[0] if not cells.is_empty() else NONE


## A torre sua de MENOR nível que o ouro evolui.
static func evolve_cell(game: Node2D, team: String) -> Vector2i:
	var best := NONE
	var best_level := 99
	for cell in Affordable.evolvable(game, team):
		var level: int = game.tower_system._tower_upgrade_effective_level(cell, team)
		if level < best_level:
			best_level = level
			best = cell
	return best


static func cell_for(game: Node2D, team: String, verb: String) -> Vector2i:
	match verb:
		"defend": return defend_cell(game, team)
		"attack": return attack_cell(game, team)
		"capture": return capture_cell(game, team)
		"evolve": return evolve_cell(game, team)
	return NONE


## {"mana": n} ou {"gold": n}: o que a ação cobra.
static func cost_for(game: Node2D, team: String, verb: String, cell: Vector2i) -> Dictionary:
	match verb:
		"defend": return {"mana": int(ASSAULT.shield_cost)}
		"attack": return {"mana": game.tower_assault.cost()}
		"capture": return {"gold": int(game.CAPTURE_COST)}
		"evolve":
			var level: int = game.tower_system._tower_upgrade_effective_level(cell, team)
			return {"gold": game.tower_system._tower_upgrade_cost(cell, level)}
	return {}


## Quanto o jogador tem do recurso que a dica cobra.
static func have(game: Node2D, team: String, cost: Dictionary) -> float:
	if cost.has("mana"):
		return game.hero_mana.value(team) if game.hero_mana != null else 0.0
	return float(PlateMetrics.spendable_gold(game, team))
