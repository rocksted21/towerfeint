extends Node

const Health := preload("res://scripts/towers/tower_health.gd")
const Sabotage := preload("res://scripts/towers/tower_sabotage.gd")
const CELL := Vector2i(2, 6)
const BASE_SCALE := Vector2(1.6, 1.4)


class AlertSink extends RefCounted:
	var alerts: Array[String] = []

	func _show_floating_alert(text: String, _color: Color, _cell: Vector2i) -> void:
		alerts.append(text)


class ProbeGame extends Node2D:
	const NEUTRAL := Color(0.75, 0.65, 0.9)
	const NEUTRAL_TOWER_MAX_LEVEL := 4
	const ORIGIN := Vector2(100.0, 100.0)
	const CELL := 60.0
	const TOWER_FOOTPRINTS := {"melee_base": Vector2i(1, 2)}
	const TOWER_SINGLE_CELL_AT_LEVEL_1 := ["melee_base"]
	var tower_rows: Array = [0, 1, 6, 7]
	var towers := {}
	var tower_nodes := {}
	var tower_archetypes := {}
	var tower_levels := {}
	var captured_towers := {}
	var disabled_towers := {}
	var disabled_tower_span := {}
	var neutral_tower_cell := Vector2i(6, 3)
	var tower_march = null
	var tower_system: TowerSystem
	var tower_health
	var ritual_system := AlertSink.new()
	var animation_clock := 0.0
	var blackout := false
	var freeze_until_ms := 0
	var freeze_kind := ""

	func _cell_to_pos(cell: Vector2i) -> Vector2:
		return ORIGIN + Vector2(cell) * CELL

	func blackout_hits(_team: String) -> bool:
		return blackout


var _failures: Array[String] = []


func _fixture() -> ProbeGame:
	var game := ProbeGame.new()
	add_child(game)
	game.tower_system = TowerSystem.new(game)
	game.tower_system.capture_lure = null
	game.tower_health = Health.new(game)
	game.towers[CELL] = "blue"
	game.tower_archetypes[CELL] = "melee_base"
	game.tower_levels[CELL] = 1
	var tower := Node2D.new()
	game.add_child(tower)
	tower.scale = BASE_SCALE
	tower.position = game.tower_system._tower_visual_position(CELL, "melee_base", 1)
	game.tower_nodes[CELL] = tower
	return game


func _expect(condition: bool, text: String) -> void:
	if not condition:
		_failures.append(text)


func _dispose(game: ProbeGame) -> void:
	# A fachada e seus delegates se referenciam; a bancada desmonta o ciclo.
	var core := game.tower_system
	core.troop_towers.clear()
	for property in core.get_property_list():
		if int(property.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and int(property.type) == TYPE_OBJECT:
			core.set(str(property.name), null)
	game.tower_system = null
	game.free()


func _finish_feedback(game: ProbeGame) -> void:
	game.tower_health.client_visual_tick(1.0)
	game.tower_system._update_disabled_tower_fx()


func _expect_restored(game: ProbeGame, label: String) -> void:
	var tower: Node2D = game.tower_nodes[CELL]
	_expect(tower.modulate.is_equal_approx(game.tower_system.nodes.base_modulate(CELL)), "%s: cor ficou presa em %s." % [label, tower.modulate])
	_expect(tower.scale.is_equal_approx(BASE_SCALE), "%s: escala original não voltou." % label)
	_expect(tower.position.is_equal_approx(game.tower_system._tower_visual_position(CELL, "melee_base", 1)), "%s: tremida não voltou à posição base." % label)


func _probe_sabotage() -> void:
	var game := _fixture()
	var tower: Node2D = game.tower_nodes[CELL]
	Sabotage.land(game, CELL)
	game.tower_health.hit_feedback(CELL)
	_expect(tower.modulate.r > 2.0, "Sabotagem precisa produzir o clarão inicial de impacto.")
	game.tower_system._update_disabled_tower_fx()
	_finish_feedback(game)
	_expect(game.tower_system._is_tower_disabled(CELL), "Sabotagem precisa manter a torre desabilitada depois do clarão.")
	var first_alpha := tower.modulate.a
	game.animation_clock = 0.15
	game.tower_system._update_disabled_tower_fx()
	_expect(not is_equal_approx(first_alpha, tower.modulate.a), "Torre sabotada deve continuar piscando.")
	_expect(not tower.scale.is_equal_approx(BASE_SCALE), "Torre sabotada deve continuar pulsando na escala original.")
	while game.tower_system._is_tower_disabled(CELL):
		game.tower_system._tick_disabled_towers()
	game.tower_system._update_disabled_tower_fx()
	_expect_restored(game, "Fim da sabotagem")
	_expect(game.ritual_system.alerts.has("TORRE REATIVADA!"), "Fim da sabotagem precisa emitir o aviso de reativação.")
	_dispose(game)


func _probe_blackout() -> void:
	var game := _fixture()
	game.blackout = true
	game.tower_health.hit_feedback(CELL)
	game.tower_system._update_disabled_tower_fx()
	_finish_feedback(game)
	var tower: Node2D = game.tower_nodes[CELL]
	_expect(tower.modulate.is_equal_approx(TowerNodes.BLACKOUT_TOWER_TINT), "Apagão deve continuar esmaecendo a torre depois do clarão.")
	_expect(tower.scale.is_equal_approx(BASE_SCALE), "Apagão deve preservar a escala da torre.")
	game.blackout = false
	game.tower_system._update_disabled_tower_fx()
	_expect_restored(game, "Fim do apagão")
	_dispose(game)


func _probe_blackout_over_sabotage() -> void:
	var game := _fixture()
	Sabotage.land(game, CELL)
	game.tower_health.hit_feedback(CELL)
	game.blackout = true
	game.tower_system._update_disabled_tower_fx()
	_finish_feedback(game)
	var tower: Node2D = game.tower_nodes[CELL]
	_expect(tower.modulate.is_equal_approx(TowerNodes.BLACKOUT_TOWER_TINT), "Apagão deve ter precedência sobre a piscada da sabotagem.")
	game.blackout = false
	game.animation_clock = 0.15
	game.tower_system._update_disabled_tower_fx()
	_expect(not tower.modulate.is_equal_approx(TowerNodes.BLACKOUT_TOWER_TINT), "Fim do apagão precisa retomar a piscada da sabotagem restante.")
	while game.tower_system._is_tower_disabled(CELL):
		game.tower_system._tick_disabled_towers()
	game.tower_system._update_disabled_tower_fx()
	_expect_restored(game, "Fim do apagão e da sabotagem")
	_dispose(game)


func _probe_blackout_owner_change() -> void:
	for transition in [["neutral", "neutral", false], ["neutral", "blue", true], ["blue", "neutral", false]]:
		var game := _fixture()
		var tower: Node2D = game.tower_nodes[CELL]
		game.towers[CELL] = str(transition[0])
		tower.modulate = game.tower_system.nodes.base_modulate(CELL)
		game.blackout = true
		game.tower_system._update_disabled_tower_fx()
		game.towers[CELL] = str(transition[1])
		if bool(transition[2]):
			game.captured_towers[CELL] = true
		game.blackout = false
		game.tower_system._update_disabled_tower_fx()
		_expect_restored(game, "Relíquia %s → %s depois do apagão" % [transition[0], transition[1]])
		if str(transition[1]) == "neutral":
			_expect(tower.modulate.is_equal_approx(RenderTowers.NEUTRAL_FLAG_GRAY), "Relíquia sem dono deve voltar ao cinza canônico.")
		else:
			_expect(tower.modulate.is_equal_approx(Color.WHITE), "Relíquia capturada deve voltar à arte com a cor normal do novo dono.")
		_dispose(game)


func _probe_normal_hit() -> void:
	var game := _fixture()
	game.tower_health.hit_feedback(CELL)
	_finish_feedback(game)
	_expect_restored(game, "Impacto sem sabotagem")
	_dispose(game)


func _ready() -> void:
	_probe_sabotage()
	_probe_blackout()
	_probe_blackout_over_sabotage()
	_probe_blackout_owner_change()
	_probe_normal_hit()
	if _failures.is_empty():
		print("PASS: sabotagem/apagão preservam piscada e restauram cor, escala e posição após o clarão; relíquias respeitam cinza e troca de dono; impacto normal também se restaura.")
		get_tree().quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		get_tree().quit(1)
