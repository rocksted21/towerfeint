extends RefCounted
## invite_affordable.gd — O QUE O OURO PAGA AGORA: as torres suas que dá pra
## EVOLUIR e a relíquia que dá pra CAPTURAR. Mesmas regras do anel, mesmo ouro
## gastável da plaquinha (a reserva da ordem selada já sai de fora).
## ver docs/notas/ui__board_ring__invite__invite_affordable.md#cabecalho
const PlateMetrics = preload("res://scripts/heroes/hero_plate_metrics.gd")


## Célula -> true de cada torre sua em que o EVOLUIR do anel acende e o ouro cobre.
static func evolvable(game: Node2D, team: String) -> Dictionary:
	var out := {}
	var gold: int = PlateMetrics.spendable_gold(game, team)
	for cell in game.towers:
		if str(game.towers[cell]) != team or not game.order_planning.is_valid_target("upgrade", cell):
			continue
		# Nível contando o EVOLUIR que já está no fogo (o anel pré-agenda o seguinte).
		var level: int = game.tower_system._tower_upgrade_effective_level(cell, team)
		if level >= 3:
			continue
		if gold >= game.tower_system._tower_upgrade_cost(cell, level):
			out[cell] = true
	return out


## Célula -> true de cada relíquia (a Forja) que dá pra tomar agora com o ouro que há.
static func capturable(game: Node2D, team: String) -> Dictionary:
	var out := {}
	if PlateMetrics.spendable_gold(game, team) < int(game.CAPTURE_COST):
		return out
	for cell in game.towers:
		if game.tower_system._is_capturable_tower(cell, team):
			out[cell] = true
	return out


## Tudo em que a onda acende (retângulo do chão, em mundo): as torres suas e a
## relíquia que o anel abre (dá pra blefar a captura sem ouro) e o caldeirão (o
## PASSAR). `keep` = continua brilhando depois da onda, porque o ouro paga.
static func targets(game: Node2D, team: String, evolve: Dictionary, capture: Dictionary) -> Array:
	var out: Array = []
	for cell in game.towers:
		var mine: bool = str(game.towers[cell]) == team and cell != game.neutral_tower_cell
		if mine and game.tower_march.away(cell):
			continue
		if not mine and not game.tower_system._is_capturable_tower(cell, team):
			continue
		out.append({"rect": _footprint_rect(game, cell), "keep": evolve.has(cell) or capture.has(cell)})
	if game.hero_prepare != null and game.hero_prepare.on():
		out.append({"rect": _cells_rect(game, [game.hero_prepare.cauldron_cell(team)]), "keep": false})
	return out


## O chão inteiro da torre: a âncora e as outras células do footprint dela.
static func _footprint_rect(game: Node2D, anchor: Vector2i) -> Rect2:
	var cells: Array = [anchor]
	for c in game.tower_footprint_owner:
		if game.tower_footprint_owner[c] == anchor and c != anchor:
			cells.append(c)
	return _cells_rect(game, cells)


static func _cells_rect(game: Node2D, cells: Array) -> Rect2:
	var half := Vector2(game.CELL, game.CELL) * 0.5
	var box := Rect2()
	for i in cells.size():
		var r := Rect2(game._cell_to_pos(cells[i]) - half, half * 2.0)
		box = r if i == 0 else box.merge(r)
	return box
