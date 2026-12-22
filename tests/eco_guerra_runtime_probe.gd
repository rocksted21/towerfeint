extends Node
## Prova o ataque real do Eco, isolado do golpe da fonte e da IA.

const MATCH_SCENE = preload("res://scenes/cena2.tscn")
const CoreHitbox = preload("res://scripts/match/core_hitbox.gd")
const TRACKED_KEYS := ["home_band", "wide_offset", "x", "attack_started", "attack_facing", "gnoll_skill_turn", "beholder_vampire_skill_turn", "lich_skill_turn", "religious_next_consecration", "religious_skill", "casting", "casting_until"]
const CASES := [
	{"name": "Golem pedregulho", "hero": "orc", "type": "stone_gnoll", "level": 1, "counter": "gnoll_skill_turn", "turn": 0, "path": "Projectile_Pedregulho.tscn", "minimum": 1},
	{"name": "Golem Onda Gama", "hero": "orc", "type": "stone_gnoll", "level": 2, "counter": "gnoll_skill_turn", "turn": 1, "path": "GammaWaveEffect.tscn", "minimum": 1},
	{"name": "Beholder feixe", "hero": "vampire", "type": "beholder_vampire", "level": 1, "counter": "beholder_vampire_skill_turn", "turn": 0, "path": "beholder_troop_kamehameha.gd", "minimum": 1},
	{"name": "Beholder explosao ocular", "hero": "vampire", "type": "beholder_vampire", "level": 1, "counter": "beholder_vampire_skill_turn", "turn": 1, "path": "beholder_eye_shot.gd", "minimum": 1},
	{"name": "Slime Chefe ninhada nivel 3", "hero": "slime", "type": "slime_boss", "level": 3, "path": "Projectile_Slime_Filhote.tscn", "minimum": 3},
	{"name": "Lider Decreto", "hero": "religiosos", "type": "lider_religioso", "level": 1, "path": "religious_skill_fx.gd", "kind": "decree", "minimum": 1},
	{"name": "Lich tornados", "hero": "infernal", "type": "lich", "level": 1, "counter": "lich_skill_turn", "turn": 0, "path": "Projectile_Lich_Tornado_Fogo.tscn", "minimum": 3},
	{"name": "Lich pilar de fogo", "hero": "infernal", "type": "lich", "level": 1, "counter": "lich_skill_turn", "turn": 1, "path": "Projectile_Lich_FireBeam.tscn", "minimum": 1},
	{"name": "Natureza Cogumelo", "hero": "natureza", "type": "mushroom", "level": 1, "path": "Projectile_StaffInicial.tscn", "minimum": 1},
	{"name": "Reino Espadachim", "hero": "reino_humano", "type": "swordsman_7_9", "level": 1, "path": "Projectile_StaffInicial.tscn", "minimum": 1},
]

var failures: Array[String] = []
var checks := 0
var _game: Node2D
var _source: Dictionary = {}
var _target: Dictionary = {}
var _events: Array[Dictionary] = []
var _expected_path := ""
var _expected_kind := ""
var _first_event_hp := -1
var _setup_failed := false
var _echo_started_clock := 0.0
var _observe_presentation := false
var _presentation_valid := true
var _presentation_samples := 0

func _expect(passed: bool, message: String) -> void:
	checks += 1
	if not passed:
		failures.append(message)

func _process(delta: float) -> void:
	Engine.time_scale = 8.0
	if not is_instance_valid(_game):
		return
	_game.animation_clock += delta
	_game.troop_system.abilities.religious_leader.tick()
	if _observe_presentation and _game.animation_clock < _echo_started_clock + 0.7:
		_presentation_samples += 1
		_presentation_valid = _presentation_valid and int(_target.hp) == 1000
	for event in _events:
		var node: Node2D = event.ref.get_ref() as Node2D
		if is_instance_valid(node):
			if not bool(event.get("position_read", false)):
				event.position = node.global_position
				event.position_read = true
			if "kind" in node and not event.kinds.has(str(node.kind)):
				event.kinds.append(str(node.kind))

func _on_node_added(node: Node) -> void:
	if not node is Node2D:
		return
	var path: String = node.scene_file_path
	var script: Script = node.get_script() as Script
	if path.is_empty() and script != null:
		path = script.resource_path
	if not path.ends_with(_expected_path):
		return
	_events.append({"ref": weakref(node), "path": path, "position": Vector2.ZERO, "position_read": false, "kinds": []})
	if _first_event_hp < 0 and not _target.is_empty():
		_first_event_hp = int(_target.hp)

func _make_game(hero: String) -> Node2D:
	MatchConfig.mode = MatchConfig.Mode.AI
	MatchConfig.online_active = false
	MatchConfig.first_match_coached = false
	MatchConfig.teaching_match = false
	MatchConfig.player_hero = hero
	MatchConfig.ai_hero = "orc"
	var game: Node2D = MATCH_SCENE.instantiate()
	game.reveal_enabled = false
	add_child(game)
	game.set_process(false)
	if game.troop_system == null or game.troop_system.combat == null:
		_setup_failed = true
		_expect(false, "Match real nao montou o combate; importar/recompilar as classes antes da prova.")
		game.queue_free()
		return null
	game.freeze_until_ms = 0
	game.reveal_until_ms = 0
	game.game_over = false
	game.towers.clear()
	game.captured_towers.clear()
	game.pending_troop_spawns.clear()
	game.troop_system._discard_pending_end_of_turn_effects()
	var empty: Array[Dictionary] = []
	game.troop_system._set_troops(empty)
	game.combat_phase.begin_combat()
	return game

func _troop(game: Node2D, team: String, x: float, troop_type: String, level: int, band: float) -> Dictionary:
	var troop: Dictionary = game.troop_system._make_troop(team, game.FIELD_LANE, x, troop_type, level)
	troop.home_band = band
	troop.wide_offset = band
	troop.wide_drift_target = band
	troop.visual_offset = Vector2.ZERO
	troop.erase("intro")
	troop.erase("outro")
	for body in troop.visual_nodes:
		game.troop_system._update_troop_visual_node(body, troop)
	return troop

func _snapshot(source: Dictionary) -> Dictionary:
	var snapshot := {}
	for key in TRACKED_KEYS:
		snapshot[key] = source.get(key)
	return snapshot

func _ghost_count() -> int:
	var count := 0
	for node in _game.troop_body_layer.get_children():
		if node.get_script() != null and node.get_script().resource_path.ends_with("eco_guerra_ghost.gd"):
			count += 1
	return count

func _wait_seconds(seconds: float) -> void:
	var until: float = _game.animation_clock + seconds
	while _game.animation_clock < until:
		await get_tree().process_frame

func _dispose() -> void:
	var game: Node2D = _game
	_game = null
	_observe_presentation = false
	_source = {}
	_target = {}
	_events.clear()
	remove_child(game)
	game.queue_free()
	await get_tree().process_frame
	CoreHitbox.forget()

func _run_case(config: Dictionary, no_target: bool = false, kill_source: bool = false, after_presentation: bool = false) -> void:
	var label: String = str(config.name) + (" sem alvo" if no_target else " fonte morta apos apresentacao" if after_presentation else " fonte morta" if kill_source else "")
	var bands: Array = MarchBand.all_bands()
	_game = _make_game(str(config.hero))
	if _game == null:
		return
	_source = _troop(_game, "blue", 4.0, str(config.type), int(config.level), float(bands[0]))
	_source["variant_eco_guerra"] = true
	_source["variant_echo_damage_mult"] = 0.55
	if config.has("counter"):
		_source[str(config.counter)] = int(config.turn)
	_source["religious_next_consecration"] = false
	_target = _troop(_game, "red", 5.0, "orc_grunt", 1, float(bands[1]))
	_target.hp = 1000
	var own_grid_enemy: Dictionary = _troop(_game, "red", 5.0, "orc_grunt", 1, float(bands[0]))
	own_grid_enemy.hp = 1000
	var troops: Array[Dictionary] = [_source, own_grid_enemy]
	if not no_target:
		troops.append(_target)
	_game.troops = troops
	# O primeiro upload da arte pode consumir o delta inteiro da apresentacao.
	# Aquece o renderer antes de medir o ataque, sem simular golpes da fonte.
	await get_tree().process_frame
	await get_tree().process_frame
	var simulated_count: int = troops.size()
	var before: Dictionary = _snapshot(_source)
	var source_position: Vector2 = _game.troop_system._troop_world_position(_source)
	var echo_position: Vector2 = _game.troop_system._troop_world_position(_target) - Vector2(_game.CELL, 0.0)
	_expected_path = str(config.path)
	_expected_kind = str(config.get("kind", ""))
	_first_event_hp = -1
	_events.clear()
	_game.child_entered_tree.connect(_on_node_added)
	_echo_started_clock = _game.animation_clock
	_observe_presentation = true
	_presentation_valid = true
	_presentation_samples = 0
	_game.troop_system.combat._start_eco_war_echo(_source)
	if not no_target:
		_expect(_ghost_count() == 1, label + ": deve criar um holograma visual.")
	await _wait_seconds(0.2)
	if kill_source:
		if after_presentation:
			while _game.troop_system.abilities.religious_leader._casts.is_empty() and _game.animation_clock < _echo_started_clock + 2.0:
				await get_tree().process_frame
			_expect(not _game.troop_system.abilities.religious_leader._casts.is_empty(), label + ": deve matar a fonte entre apresentacao e impacto do Decreto.")
		_source.hp = 0
	await _wait_seconds(7.0)
	_observe_presentation = false
	_expect(_presentation_samples > 0 and _presentation_valid, label + ": apresentacao de 1s nao causa dano antecipado.")
	var matching: Array[Dictionary] = []
	for event in _events:
		if _expected_kind.is_empty() or event.kinds.has(_expected_kind):
			matching.append(event)
	if no_target or kill_source:
		_expect(matching.is_empty(), label + ": nao dispara ataque sem alvo/fonte viva.")
		_expect(int(_target.hp) == 1000 and int(own_grid_enemy.hp) == 1000, label + ": nao deve aplicar dano.")
	else:
		_expect(matching.size() >= int(config.minimum), label + ": deve emitir projetil/skill real (%d vistos, minimo %d)." % [matching.size(), int(config.minimum)])
		_expect(_first_event_hp == 1000, label + ": dano deve esperar a skill/projetil nascer.")
		_expect(int(_target.hp) < 1000, label + ": ataque deve ferir a tropa da outra faixa.")
		for event in matching:
			if bool(event.position_read):
				var origin: Vector2 = event.position
				_expect(absf(origin.y - echo_position.y) < absf(origin.y - source_position.y), label + ": origem do ataque pertence ao holograma, nao a fonte.")
	if str(config.type) in ["beholder_vampire", "lider_religioso", "mushroom", "swordsman_7_9"]:
		_expect(int(own_grid_enemy.hp) == 1000, label + ": ataque direto nao escolhe o inimigo na faixa original.")
	_expect(_snapshot(_source) == before, label + ": nao altera banda, gesto ou rotacao da fonte.")
	_expect(_game.troops.size() == simulated_count, label + ": nao cria corpo extra na simulacao.")
	_expect(_ghost_count() == 0, label + ": holograma deve encerrar e liberar o corpo visual.")
	print("ECO CASE: %s | ataques=%d hp=%d/%d source_unchanged=%s ghosts=%d" % [label, matching.size(), int(_target.hp), int(own_grid_enemy.hp), _snapshot(_source) == before, _ghost_count()])
	await _dispose()

func _run_client_replay() -> void:
	_game = _make_game("vampire")
	if _game == null:
		return
	var bands: Array = MarchBand.all_bands()
	_source = _troop(_game, "blue", 4.0, "beholder_vampire", 1, float(bands[0]))
	_target = _troop(_game, "red", 5.0, "orc_grunt", 1, float(bands[1]))
	_target.hp = 1000
	var troops: Array[Dictionary] = [_source, _target]
	_game.troops = troops
	var before: Dictionary = _snapshot(_source)
	var source_hp: int = int(_source.hp)
	var from := Vector2(240.0, 260.0)
	var to := Vector2(300.0, 260.0)
	_expected_path = ""
	_expected_kind = ""
	_events.clear()
	_game.child_entered_tree.connect(_on_node_added)
	var replay: RefCounted = load("res://scripts/net/net_vfx_replay.gd").new()
	replay.replay(_game, [{"k": "bskill", "skill": "beam", "from": from, "to": to}, {"k": "bskill", "skill": "eye", "from": from, "to": to, "dur": 0.4, "blinks": 4}, {"k": "ufx", "scene": "res://scenes/Projectiles/GammaWaveEffect.tscn", "at": from, "z": 0, "sz": 1.0, "props": {"direction": Vector2.RIGHT}}])
	await _wait_seconds(2.2)
	var beams := 0
	var eyes := 0
	var waves := 0
	for event in _events:
		beams += 1 if str(event.path).ends_with("beholder_troop_kamehameha.gd") else 0
		eyes += 1 if str(event.path).ends_with("beholder_eye_shot.gd") else 0
		waves += 1 if str(event.path).ends_with("GammaWaveEffect.tscn") else 0
	_expect(beams == 1 and eyes == 1, "Cliente: replay deve criar o feixe e a explosao ocular.")
	_expect(waves == 1, "Cliente: replay deve criar a Onda Gama.")
	_expect(int(_target.hp) == 1000 and int(_source.hp) == source_hp, "Cliente: replay visual nao simula dano.")
	_expect(_snapshot(_source) == before and _game.troops.size() == 2, "Cliente: replay nao altera tropas ou rotacao da fonte.")
	for event in _events:
		if str(event.path).ends_with("beholder_troop_kamehameha.gd") or str(event.path).ends_with("beholder_eye_shot.gd") or str(event.path).ends_with("GammaWaveEffect.tscn"):
			_expect(not is_instance_valid(event.ref.get_ref()), "Cliente: feixe/olho deve liberar o no apos replay.")
	print("ECO CLIENT: beams=%d eyes=%d waves=%d hp=%d/%d" % [beams, eyes, waves, int(_source.hp), int(_target.hp)])
	await _dispose()

func _ready() -> void:
	# Backend desligado apenas nesta instancia; o sandbox da execucao bloqueia
	# inclusive a tentativa automatica iniciada antes de carregar esta cena.
	var client: Node = Account.client()
	client.tuning = client.tuning.duplicate()
	client.tuning.game_key = ""
	for request in client.find_children("*", "HTTPRequest", false):
		request.cancel_request()
	Engine.time_scale = 8.0
	if OS.get_cmdline_user_args().has("--eco-smoke"):
		set_process(false)
		add_child(load("res://tools/SmokeRun.tscn").instantiate())
		return
	for config in CASES:
		await _run_case(config)
		if _setup_failed:
			break
	if not _setup_failed:
		await _run_case(CASES[0], true)
		await _run_case(CASES[0], false, true)
		await _run_case(CASES[5], false, true, true)
		await _run_client_replay()
	for failure in failures:
		push_error(failure)
	print("ECO RESULT: %d checks, %d failures" % [checks, failures.size()])
	Engine.time_scale = 1.0
	get_tree().quit(0 if failures.is_empty() else 1)
