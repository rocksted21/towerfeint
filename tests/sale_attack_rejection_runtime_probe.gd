extends Node

const MATCH_SCRIPT := preload("res://scripts/arcane_feint_match.gd")
const NET_SCRIPT := preload("res://scripts/net/net_match.gd")
var failures: Array[String] = []


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)


func _check_sales(game: Node2D, cells: Dictionary, phase: String) -> void:
	var blue_active: Dictionary = game.blue_active.duplicate(true)
	var red_active: Dictionary = game.red_active.duplicate(true)
	var blue_mana: float = game.hero_mana.value("blue")
	var red_mana: float = game.hero_mana.value("red")
	var blue_gold: int = game.blue_gold
	var red_gold: int = game.red_gold
	for kind in ["sell", "feint_sell"]:
		for team in ["blue", "red"]:
			var cell: Vector2i = cells[team]
			var order := {"type": kind, "target": cell, "cost": 0}
			_expect(not TowerSell.can_sell(game, cell, team), "%s/%s: venda deve estar indisponível." % [phase, team])
			if team == "blue":
				if str(game.blue_active.get("type", "")) == "assault" or game.tower_assault.busy("blue"):
					game.order_planning._select_action(kind)
					_expect(game.selected_action.is_empty() and game.queued_order.is_empty(), "Selecionar venda não pode armar nem guardar a ação durante ataque.")
				game.selected_action = kind
				game.order_planning._plan_at(cell)
				_expect(game.queued_order.is_empty() and not game.order_sealed, "%s: clique não pode agendar %s." % [phase, kind])
				_expect(game.status == "Não pode vender durante ataque ou sabotagem.", "Clique deve mostrar o erro da venda.")
				# Simula uma ordem antiga/pacote atrasado que escapou do clique.
				game.queued_order = order
				game.order_sealed = true
				var result: Dictionary = game.beat_cycle.consume_blue_queued_order()
				_expect(bool(result.get("blocked", false)), "Commit deve RECUSAR a venda, sem esperar o ataque.")
				_expect(game.queued_order.is_empty() and not game.order_sealed, "Commit deve remover a venda da fila.")
			else:
				_expect(game.beat_cycle.start_red_order(order) == "blocked", "%s: IA deve recusar %s imediatamente." % [phase, kind])
			# Online: o host deve rejeitar antes de guardar a intenção ou selar a virada.
			game.net_match.role = "host"
			var commit_before: int = game.net_match._client_commit_beat
			game.net_match._on_order_received({"action": kind, "cell": cells.red, "beat": game.beat})
			_expect(game.net_match._pending_client_intent.is_empty(), "Host não pode guardar venda recusada.")
			_expect(game.net_match._client_commit_beat == commit_before, "Venda recusada não pode consumir a decisão online.")
			# Mesmo que já houvesse pacote guardado, a porta de espera deve descartá-lo.
			game.net_match._pending_client_intent = {"action": kind, "cell": cells.red}
			game.net_match._pending_client_order = {"type": kind, "target": cells.red, "cost": 0}
			_expect(game.net_match.host_enemy_order().is_empty(), "Host não pode executar venda sob ataque.")
			_expect(game.net_match._pending_client_intent.is_empty(), "Host deve descartar venda antes de aguardar herói livre.")
			# Cliente deve recusar antes de enviar qualquer pacote e limpar prévia antiga.
			game.net_match.role = "client"
			game.selected_action = kind
			game.net_match.client_send_click(kind, cells.red)
			_expect(game.queued_order.is_empty() and not game.order_sealed, "Cliente não pode selar venda recusada.")
			game.queued_order = {"type": kind, "target": cells.red, "cost": 0}
			game.order_sealed = true
			game.net_match._clear_client_tower_preview_if_resolved()
			_expect(game.queued_order.is_empty() and not game.order_sealed, "Retrato deve limpar prévia de venda recusada.")
			game.net_match.role = "host"
	_expect(game.blue_active == blue_active and game.red_active == red_active, "Recusar venda não pode substituir o ataque ativo.")
	_expect(game.hero_mana.value("blue") == blue_mana and game.hero_mana.value("red") == red_mana, "Recusar venda não pode gastar mana.")
	_expect(game.blue_gold == blue_gold and game.red_gold == red_gold, "Recusar venda não pode alterar ouro.")
	_expect(game.blue_project.is_empty() and game.red_project.is_empty(), "Recusar venda não pode criar um ritual.")


func _probe(attacker: String, sabotage: bool) -> void:
	var game := MATCH_SCRIPT.new() as Node2D
	add_child(game)
	game.set_process(false)
	game.beat = 5
	game.net_match = NET_SCRIPT.new(game)
	game.net_match.role = "host"
	var cells := {"blue": Vector2i(1, 0), "red": Vector2i(game.red_zone_min_x(), 0)}
	for team in ["blue", "red"]:
		var cell: Vector2i = cells[team]
		game.towers[cell] = team
		game.tower_levels[cell] = 1
		game.tower_archetypes[cell] = "melee_base"
		game.tower_system._register_tower_footprint(cell, "melee_base")
		game.tower_system._sync_tower_node(cell)
	var owner := "red" if attacker == "blue" else "blue"
	var target: Vector2i = cells[owner]
	game.hero_mana.set_pips(attacker, game.hero_mana.max_pips())
	var order: Dictionary = game.tower_assault.order_for(target, sabotage)
	game.set(attacker + "_active", order)
	_expect(game.ritual_system._begin_order(order, attacker), "Ataque/sabotagem deve começar.")
	_check_sales(game, cells, "aviso/%s/%s" % [attacker, sabotage])
	var stand: Vector2i = game.tower_assault.stand_of(attacker)
	game.tower_assault.tick(10.0)
	_check_sales(game, cells, "caminho/%s/%s" % [attacker, sabotage])
	game.set(attacker + "_cell", stand)
	game.ritual_system._finish_order(attacker)
	_expect(game.tower_assault.busy(attacker), "Carga deve começar.")
	_check_sales(game, cells, "carga/%s/%s" % [attacker, sabotage])
	game.animation_clock += 20.0
	game.tower_assault.tick(0.01)
	_expect(game.queued_order.is_empty() and game.net_match._pending_client_intent.is_empty(), "Fim do ataque não pode disparar uma venda antes recusada.")
	_expect(game.towers.has(cells.blue) and game.towers.has(cells.red), "Torres devem continuar no tabuleiro após o ataque.")
	for team in ["blue", "red"]:
		_expect(TowerSell.can_sell(game, cells[team], team), "Venda deve voltar a ficar disponível após o ataque.")
	game.free()


func _probe_sale_first(owner: String, kind: String, casting: bool) -> void:
	var game := MATCH_SCRIPT.new() as Node2D
	add_child(game)
	game.set_process(false)
	game.beat = 5
	game.net_match = NET_SCRIPT.new(game)
	game.net_match.role = "host"
	var attacker := "red" if owner == "blue" else "blue"
	var cell := Vector2i(1, 0) if owner == "blue" else Vector2i(game.red_zone_min_x(), 0)
	game.towers[cell] = owner
	game.tower_levels[cell] = 1
	game.tower_archetypes[cell] = "melee_base"
	game.tower_system._register_tower_footprint(cell, "melee_base")
	game.tower_system._sync_tower_node(cell)
	var sale := {"type": kind, "target": cell, "cost": 0, "started_beat": game.beat}
	game.set(owner + ("_project" if casting else "_active"), sale)
	game.hero_mana.set_pips(attacker, game.hero_mana.max_pips())
	var mana: float = game.hero_mana.value(attacker)
	for sabotage in [false, true]:
		_expect(not game.tower_assault.can_target(attacker, cell), "Venda iniciada bloqueia alvo de ataque.")
		_expect(not game.tower_assault.Sabotage.can_target(game, attacker, cell), "Venda iniciada bloqueia sabotagem.")
		var order: Dictionary = game.tower_assault.order_for(cell, sabotage)
		game.set(attacker + "_active", order)
		_expect(not game.ritual_system._begin_order(order, attacker), "Revalidação deve recusar ataque/sabotagem antigo.")
		_expect(not game.tower_assault.busy(attacker) and game.hero_mana.value(attacker) == mana, "Recusa não inicia aviso nem gasta mana.")
		_expect(game.get(owner + ("_project" if casting else "_active")) == sale, "Ataque recusado preserva a venda.")
		if attacker == "red":
			_expect(game.net_match._translate_intent({"action": "sabotage" if sabotage else "assault", "cell": cell}).is_empty(), "Host não traduz ataque online à torre vendida.")
	game.set(owner + ("_project" if casting else "_active"), {})
	_expect(game.tower_assault.can_target(attacker, cell), "Cancelada a venda, ataque volta a ficar disponível.")
	game.free()


func _ready() -> void:
	MatchConfig.first_match_coached = false
	MatchConfig.teaching_match = false
	MatchConfig.online_active = false
	for owner in ["blue", "red"]:
		for kind in ["sell", "feint_sell"]:
			for casting in [false, true]:
				_probe_sale_first(owner, kind, casting)
	for attacker in ["blue", "red"]:
		for sabotage in [false, true]:
			_probe(attacker, sabotage)
	for failure in failures:
		push_error(failure)
	print("PASS: venda bloqueia ataque/sabotagem no caminho e cast; ataque/sabotagem bloqueiam venda no clique, IA e online." if failures.is_empty() else "FAIL: venda/ataque (%d falhas)." % failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)
