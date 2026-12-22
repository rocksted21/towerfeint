extends RefCounted
class_name TowerSell
## tower_sell.gd — VENDER TORRE (2026-09-14): quanto ela devolve, quem pode
## vender, e o desmanche em si. A venda é um RITUAL como qualquer outro (o
## herói anda até lá e fecha na virada seguinte), então ela pode ser
## INTERROMPIDA e pode ser MENTIDA — que é o ponto todo dela.
## ver docs/notas/towers__tower_sell.md#cabecalho

const MarkedTowerLock = preload("res://scripts/towers/marked_tower_lock.gd")
const ActionLocks = preload("res://scripts/match/action_locks.gd")

## Venda durante ataque/sabotagem é RECUSADA, nunca agendada para depois.
## Vale tanto para o herói vendedor ocupado quanto para a torre alvo marcada.
static func blocked_by_attack(game: Node2D, cell: Vector2i, team: String) -> bool:
	return ActionLocks.attacking(game, team) or (game.towers.get(cell, "") == team and MarkedTowerLock.locked(game, cell))


static func refuse_order_during_attack(game: Node2D, order: Dictionary, team: String) -> bool:
	if str(order.get("type", "")) not in ["sell", "feint_sell"]:
		return false
	var cell: Vector2i = order.get("target", Vector2i(-1, -1))
	if not blocked_by_attack(game, cell, team):
		return false
	game.status = "Não pode vender durante ataque ou sabotagem."
	if team == game._local_build_team():
		AudioManager.play_ui("Erro")
	game.ritual_contest._show_floating_alert("NÃO PODE VENDER", game.RED, cell if game._valid_cell(cell) else game._hero_cell(team))
	return true

## Quanto de ouro esta torre já consumiu: a construção mais cada degrau de
## upgrade pago até o nível atual.
static func invested_gold(game: Node2D, cell: Vector2i) -> int:
	var slot: String = game.tower_system._tower_slot(cell)
	var total: int = int(game.TOWER_COST_BY_SLOT.get(slot, game.TOWER_COST_BY_SLOT["melee_base"]))
	var ladder: Dictionary = game.TOWER_UPGRADE_COST_BY_SLOT.get(slot, game.TOWER_UPGRADE_COST_BY_SLOT["melee_base"])
	var level: int = game.tower_system._tower_level(cell)
	for step in range(2, level + 1):
		total += int(ladder.get(step, 0))
	return total

## O TROCO: a fatia do investido que volta pro cofre (ver
## EconomyTuning.sell_refund_pct, editável no Inspector).
static func refund_for(game: Node2D, cell: Vector2i) -> int:
	var pct: int = int(game.MATCH_TUNING.sell_refund_pct)
	return int(round(float(invested_gold(game, cell)) * float(pct) / 100.0))

## Quem pode ser vendida: só torre CONSTRUÍDA pelo time, e de pé. A Forja
## central e as neutras conquistadas não entram — elas são peça do mapa, não
## patrimônio de ninguém (quem quiser tirá-las do rival ainda tem CAPTURAR).
## ENVIAR compartilha a validade da torre, mas conserva sua própria regra de espera do herói.
static func can_sell(game: Node2D, cell: Vector2i, team: String, check_hero: bool = true) -> bool:
	if game.towers.get(cell, "") != team:
		return false
	if cell == game.neutral_tower_cell or game.captured_towers.has(cell):
		return false
	# Enviada (de saída ou marchando): não está mais ali pra ser vendida.
	if game.tower_march != null and game.tower_march.away(cell):
		return false
	# TORRE MARCADA (09-30): sob ataque não vende nem envia (ver marked_tower_lock.gd).
	return not MarkedTowerLock.locked(game, cell) and (not check_hero or not ActionLocks.attacking(game, team))

## Torre À VENDA (2026-09-26): ordem de vender selada nela (verdade OU mentira)
## — ela para de despejar a leva. ver docs/notas/towers__tower_sell.md#a-venda-para-a-leva
static func being_sold(game: Node2D, cell: Vector2i) -> bool:
	var owner := str(game.towers.get(cell, ""))
	if owner != "blue" and owner != "red":
		return false
	var active: Dictionary = game.blue_active if owner == "blue" else game.red_active
	var project: Dictionary = game.blue_project if owner == "blue" else game.red_project
	for order in [active, project]:
		if str(order.get("type", "")) in ["sell", "feint_sell"] and order.get("target", Vector2i(-1, -1)) == cell:
			return true
	return false

## Desiste da venda já em cast. A torre permanece e nenhum troco é recebido.
## A identidade do cast impede um toque/pacote atrasado de cancelar outra venda.
static func cancel_cast(game: Node2D, team: String, cell: Vector2i, started_beat: int) -> bool:
	if game.game_over or not game.capture_contest.is_empty() or team not in ["blue", "red"]:
		return false
	var project: Dictionary = game.ritual_system._project(team)
	if str(project.get("type", "")) != "sell" or project.get("target", Vector2i(-1, -1)) != cell \
			or int(project.get("started_beat", -1)) != started_beat:
		return false
	game.ritual_system._set_project(team, {})
	game.ritual_visuals.sync_cast_ring_team(team)
	game.ritual_visuals.sync_cast_loop_audio_team(team)
	game.ritual_system._send_idle_hero_home(team)
	game.status = "Venda CANCELADA."
	return true

## O DESMANCHE: tira a torre do tabuleiro e devolve o espaço. Só é chamado
## quando o ritual FECHA (ver RitualProgress._complete_project).
static func demolish(game: Node2D, cell: Vector2i) -> void:
	# O footprint inteiro volta a ser chão livre — sem isto a célula
	# continuaria "ocupada por uma torre que não existe" e nada mais subiria ali.
	for fp_cell in game.tower_footprint_owner.keys():
		if game.tower_footprint_owner[fp_cell] == cell:
			game.tower_footprint_owner.erase(fp_cell)
	game.towers.erase(cell)
	game.tower_levels.erase(cell)
	game.tower_variants.erase(cell)
	TowerAim.clear(game, cell)
	game.tower_archetypes.erase(cell)
	game.tower_feeder_row.erase(cell)
	game.hero_ultimate_tower_locks.erase(cell)
	game.disabled_towers.erase(cell)
	game.disabled_tower_span.erase(cell)
	game.capture_immune_towers.erase(cell)
	# O sangue que a Banheira já tinha bebido morre com ela — sem isto a
	# banheira seguinte nasceria cheia na mesma célula.
	game.tower_system.blood_tub.forget(cell)
	# O corpo da torre morre no varredor de órfãos (ver
	# TowerNodes._purge_orphan_tower_nodes): a chave já saiu de game.towers.
	game.tower_system._sync_tower_nodes()
