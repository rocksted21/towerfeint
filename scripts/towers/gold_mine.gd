extends RefCounted
## gold_mine.gd — a MINA DE OURO (2026-10-02, ideia dele: "uma construção que não ataca e gera
## renda passiva... igual Bloons, evolui"). Torre igual pra todos os heróis, no anel de
## CONSTRUIR: não atira, não solta tropa, paga ouro TODA VIRADA (mais por nível). Custo de
## verdade = a casa ocupada (uma torre a menos) e virar alvo do ATAQUE. Preload, não class_name.
## ver docs/notas/towers__gold_mine.md#cabecalho

## O arquétipo dela em game.tower_archetypes (mesmo eixo das 4 torres de herói).
const SLOT := "mina"
const KillBounty = preload("res://scripts/match/kill_bounty.gd")

var game: Node2D


func _init(match_node: Node2D) -> void:
	game = match_node


## A mina está no jogo? (`mine_enabled` no economy_tuning; desligada some do anel.)
static func enabled(host: Node2D) -> bool:
	return host != null and host.economy != null and bool(host.economy.tuning.get("mine_enabled"))


static func is_mine(host: Node2D, cell: Vector2i) -> bool:
	return host.tower_system != null and host.tower_system._tower_slot(cell) == SLOT


## Ouro por virada no nível `level` (1-3).
func income(level: int) -> int:
	var t = game.economy.tuning
	match clampi(level, 1, 3):
		2:
			return int(t.mine_income_lv2)
		3:
			return int(t.mine_income_lv3)
	return int(t.mine_income_lv1)


## HOST, na renda da virada (MatchSetup._deposit_turn_income): cada mina pronta paga o
## dono e a moedinha voa dela pro ouro (o "+N" do painel acende sozinho).
func pay_turn() -> void:
	if not enabled(game) or game.game_over:
		return
	for cell in game.towers:
		var owner: String = str(game.towers[cell])
		if owner != "blue" and owner != "red":
			continue
		if not is_mine(game, cell) or game.tower_system._is_tower_disabled(cell):
			continue
		var amount: int = income(game.tower_system._tower_level(cell))
		if amount <= 0:
			continue
		if owner == "blue":
			game.blue_gold += amount
		else:
			game.red_gold += amount
		var at: Vector2 = game._cell_to_pos(cell)
		# "+N" pulando da própria mina (as bananas do Bloons) + o selo no ouro do dono.
		game.ritual_contest._show_floating_alert("+%d" % amount, game.GOLD, cell, false, 0.0, false, true)
		KillBounty.show_coin(game, owner, at, amount)
		if game.net_match != null:
			game.net_match.record_kill_coin(at, owner, amount)


## IA: às vezes ela investe numa mina (ver LiveOrders._try_red). {} = não agora.
## ver docs/notas/towers__gold_mine.md#ia
func ai_order(team: String) -> Dictionary:
	var t = game.economy.tuning
	if not enabled(game) or randf() > float(t.mine_ai_chance):
		return {}
	var mine_count := 0
	var tower_count := 0
	for cell in game.towers:
		if str(game.towers[cell]) != team:
			continue
		if is_mine(game, cell):
			mine_count += 1
		else:
			tower_count += 1
	# Primeiro torre que defende; depois uma mina a cada `mine_ai_towers_per_mine` torres.
	if tower_count < int(t.mine_ai_min_towers) or mine_count * int(t.mine_ai_towers_per_mine) > tower_count:
		return {}
	var cost: int = game.tower_system._tower_cost_for_slot(SLOT)
	var gold: int = game.red_gold if team == "red" else game.blue_gold
	if gold < cost + int(t.mine_ai_reserve):
		return {}
	var anchor: Vector2i = game.tower_system._find_ai_tower_anchor(SLOT)
	if anchor.x < 0:
		return {}
	return {"type": "tower", "target": anchor, "cost": cost, "slot": SLOT, "feeder_row": int(game.ai_tower_feeder_row)}
