extends Node

const MATCH_SCRIPT := preload("res://scripts/arcane_feint_match.gd")
const Marked := preload("res://scripts/towers/marked_tower_lock.gd")

var failures: Array[String] = []


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)


func _probe(attacker: String, kind: String, ending: String = "impact") -> void:
	var owner := "red" if attacker == "blue" else "blue"
	var game := MATCH_SCRIPT.new() as Node2D
	add_child(game)
	game.set_process(false)
	game.beat = 5
	var cell := Vector2i(game.red_zone_min_x() if owner == "red" else 1, 0)
	game.towers[cell] = owner
	game.tower_levels[cell] = 1
	game.tower_archetypes[cell] = "melee_base"
	game.tower_system._register_tower_footprint(cell, "melee_base")
	game.tower_system._sync_tower_node(cell)
	if ending == "fall":
		game.tower_health.damage(cell, 0.9)
	var project := {"type": kind, "target": cell, "cost": 0, "started_beat": 4, "progress": float(game.PROJECT_TICKS) - 0.1}
	game.ritual_system._set_project(owner, project)
	var owner_stand: Vector2i = game.ritual_system._find_free_adjacent_cell(owner, project)
	game.set(owner + "_cell", owner_stand)
	game.hero_mana.set_pips(attacker, game.hero_mana.max_pips())
	var mana_before: int = game.hero_mana.pips(attacker)
	var gold_before: int = int(game.get(owner + "_gold"))
	var order: Dictionary = game.tower_assault.order_for(cell)
	game.set(attacker + "_active", order)
	_expect(game.ritual_system._begin_order(order, attacker), "%s/%s: ataque não começou." % [attacker, kind])
	_expect(game.hero_mana.pips(attacker) == mana_before - game.tower_assault.cost(), "Ataque deve cobrar mana uma única vez.")
	_expect(Marked.locked(game, cell), "Pré-aviso deve marcar o alvo.")
	# A venda/obra já estava canalizando ANTES do ataque. A barra cruza o fim
	# pelo mesmo CastTimer da partida, antes do tick do ataque neste quadro.
	game.cast_timer.tick(game.cast_timer.TUNING.cast_seconds + 0.1)
	_expect(game.towers.has(cell), "%s/%s: alvo sumiu durante o pré-aviso." % [attacker, kind])
	_expect(int(game.get(owner + "_gold")) == gold_before, "Venda sob ataque não pode pagar ouro.")
	_expect(game.tower_system._tower_level(cell) == 1, "Evolução sob ataque não pode subir o nível.")
	_expect(not game.tower_march.away(cell), "Envio sob ataque não pode tirar a torre do tabuleiro.")
	_expect(not game.ritual_system._project(owner).is_empty(), "Obra deve esperar o impacto, preservando o projeto.")
	if not game.towers.has(cell) or game.ritual_system._project(owner).is_empty():
		game.free()
		return
	var stand: Vector2i = game.tower_assault.stand_of(attacker)
	game.tower_assault.tick(10.0)
	_expect(Marked.locked(game, cell), "Caminho até a torre deve manter a trava.")
	game.ritual_progress._complete_project(owner, project)
	_expect(not game.ritual_system._project(owner).is_empty(), "Conclusão direta durante o caminho deve esperar.")
	if ending == "cancel":
		game.ritual_system._clear_active_order(attacker)
		_expect(not Marked.locked(game, cell), "Ataque cancelado deve soltar a trava.")
		game.cast_timer.tick(0.01)
		_expect(not game.towers.has(cell) and game.ritual_system._project(owner).is_empty(), "Venda em espera deve concluir se o ataque for cancelado.")
		game.free()
		return
	game.set(attacker + "_cell", stand)
	game.ritual_system._finish_order(attacker)
	_expect(game.tower_assault.busy(attacker), "Chegada deve começar a carga.")
	_expect(Marked.locked(game, cell), "Carga deve manter a torre marcada após limpar a ordem ativa.")
	game.cast_timer.tick(1.0)
	_expect(not game.ritual_system._project(owner).is_empty(), "Obra pronta deve continuar esperando durante a carga.")
	_expect(float(project.progress) <= float(game.PROJECT_TICKS), "Progresso em espera deve ficar limitado à barra cheia.")
	var hp_before: float = game.tower_health.life(cell)
	game.animation_clock = game.tower_assault.impact_time(attacker) + 0.001
	game.tower_assault.tick(0.001)
	if ending == "fall":
		_expect(not game.towers.has(cell), "Pancada fatal deve derrubar a torre antes da venda.")
		_expect(game.ritual_system._project(owner).is_empty(), "Queda da torre deve limpar a venda em espera.")
		game.cast_timer.tick(0.01)
		_expect(int(game.get(owner + "_gold")) == gold_before, "Torre derrubada não pode pagar reembolso de venda.")
		game.free()
		return
	_expect(game.tower_health.life(cell) < hp_before, "Pancada deve alcançar a torre antes da conclusão da obra.")
	_expect(not Marked.locked(game, cell), "Impacto deve liberar a conclusão da obra sobrevivente.")
	game.cast_timer.tick(0.01)
	_expect(game.ritual_system._project(owner).is_empty(), "Obra sobrevivente deve concluir após o impacto.")
	if kind == "sell":
		_expect(not game.towers.has(cell) and int(game.get(owner + "_gold")) > gold_before, "Venda deve remover a torre e pagar só após o impacto.")
	elif kind == "upgrade":
		_expect(game.tower_system._tower_level(cell) == 2, "Evolução deve concluir após o impacto.")
	elif kind == "send":
		_expect(game.tower_march.away(cell), "Envio deve concluir após o impacto.")
	_expect(game.hero_mana.pips(attacker) == mana_before - game.tower_assault.cost(), "Espera não pode cobrar mana novamente.")
	game.free()


func _ready() -> void:
	MatchConfig.first_match_coached = false
	MatchConfig.teaching_match = false
	MatchConfig.online_active = false
	for attacker in ["blue", "red"]:
		for kind in ["sell", "upgrade", "send"]:
			_probe(attacker, kind)
		_probe(attacker, "sell", "fall")
		_probe(attacker, "sell", "cancel")
	for failure in failures:
		push_error(failure)
	print("PASS: venda/evolução/envio esperam o impacto nos dois times; queda não paga venda e cancelamento libera a obra." if failures.is_empty() else "FAIL: conclusão de torre marcada (%d falhas)." % failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)
