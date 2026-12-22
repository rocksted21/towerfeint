extends Node
## Bancada offline: combate real, casos de borda e serialização/replay do cliente.
## Godot --path . res://tools/ReligiousSkillsCheck.tscn
const FX = preload("res://scenes/effects/religious_skill_fx.gd")
const Replay = preload("res://scripts/net/net_vfx_replay.gd")
var game: Node2D
var failures := 0
var checks := 0
var _next_id := 1
var _perf_total := 0
var _perf_count := 0

func _ready() -> void:
	MatchConfig.player_hero = "religiosos"
	MatchConfig.ai_hero = "religiosos"
	MatchConfig.online_active = false
	game = load("res://scenes/cena2.tscn").instantiate()
	add_child(game)
	game.set_process(false)
	game.first_match_coach._built = true
	game.first_match_coach.layer.visible = false
	game.turn_zero_system._finish()
	Engine.time_scale = 1.0
	game.reveal_until_ms = 0
	game.freeze_until_ms = 0
	for key in ["blackout_intro_modal", "contest_intro_modal", "attribute_cell_intro_modal", "comeback_lane_intro_modal", "event_intro_modal"]:
		var modal = game.get(key)
		if is_instance_valid(modal):
			modal.visible = false
	game.net_match.role = "host"
	await _tests()
	print("RELIGIOUS CHECK: %d checks, %d failures; skill tick mean=%dus (%d samples, Mac only)" % [checks, failures, _perf_total / maxi(_perf_count, 1), _perf_count])
	get_tree().quit(1 if failures > 0 else 0)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("%s %s" % ["PASS" if ok else "FAIL", message])

func _reset() -> void:
	game.troop_system.abilities.religious_leader.discard()
	for troop in game.troops:
		game.troop_system._free_troop_visual(troop)
	game.troops.clear()
	game.pending_troop_spawns.clear()
	game.troop_system.combat.targeting.invalidate()
	game.net_match._vfx.clear()
	game.net_match.role = "host"
	for child in game.get_children():
		if child is ReligiousSkillFx and child.visible:
			child._retire()

func _troop(team: String, x: float, type: String, band: float = 0.25, level: int = 1) -> Dictionary:
	var troop: Dictionary = game.troop_system.movement.spawn._make_troop(team, int(game.FIELD_LANE), x, type, level, band)
	troop.net_id = _next_id
	_next_id += 1
	troop.visual_offset = Vector2.ZERO
	troop.visual_phase = 0
	troop.recovery_scale = 1.0
	troop.reach_jitter = 0.0
	game.troops.append(troop)
	return troop

func _start(leader: Dictionary) -> void:
	leader.attack_started = game.animation_clock
	leader.attack_facing = "side"
	game.troop_system.abilities.religious_leader.begin(leader)

func _advance(seconds: float, combat: bool = false) -> void:
	var elapsed := 0.0
	while elapsed < seconds:
		await get_tree().process_frame
		var delta := minf(get_process_delta_time(), 0.05)
		elapsed += delta
		game.animation_clock += delta
		var started := Time.get_ticks_usec()
		if combat:
			game.troop_system._troops_fight(delta)
		else:
			game.troop_system.abilities.religious_leader.tick()
		_perf_total += Time.get_ticks_usec() - started
		_perf_count += 1
		game.troop_system.visuals._sync_troop_visuals()
		game.queue_redraw()

func _photo(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://religious_%s.png" % label)

func _tests() -> void:
	_reset()
	var leader := _troop("blue", 3.0, "lider_religioso")
	var near := _troop("red", 5.0, "monge")
	var far := _troop("red", 8.0, "monge")
	var side := _troop("red", 6.0, "monge", 0.75)
	var friend := _troop("blue", 6.0, "padre")
	var hp := int(near.hp)
	var far_hp := int(far.hp)
	var side_hp := int(side.hp)
	var friend_hp := int(friend.hp)
	_start(leader)
	await _advance(0.45)
	_check(int(near.hp) == hp, "Decreto não dá dano antes do gesto/disparo")
	await _advance(0.42)
	await _photo("decreto_host")
	await _advance(1.4)
	_check(int(near.hp) < hp and int(far.hp) < far_hp, "Decreto atravessa e acerta os dois inimigos")
	_check(int(side.hp) == side_hp and int(friend.hp) == friend_hp, "Decreto preserva aliado e faixa paralela")
	var hit_hp := int(near.hp)
	await _advance(0.3)
	_check(int(near.hp) == hit_hp, "cada inimigo recebe um único impacto por Decreto")
	_check(bool(leader.get("religious_next_consecration", false)), "próxima ação é Consagração")
	_start(leader)
	await _advance(0.75)
	_check(not bool(friend.get("religious_consecrated", false)), "bênção não aplica antes da chegada")
	await _photo("consagracao_viagem")
	await _advance(0.65)
	_check(bool(friend.get("religious_consecrated", false)) and int(friend.get("penance_stacks", 0)) == 3, "bênção enche Penitência do Padre ao chegar")
	await _photo("consagracao_marca_host")
	var source_events: Array = game.net_match._vfx.duplicate(true)
	var serialized: Array = game.net_match._sanitize(game.troops)
	_check(not source_events.is_empty(), "FX publicados como eventos online")
	var friend_id := int(friend.net_id)
	for troop in game.troops:
		game.troop_system._free_troop_visual(troop)
	game.troops.clear()
	game.net_match.role = "client"
	game.net_match._reconcile_troops(serialized)
	game.troop_system.visuals._sync_troop_visuals()
	var replica: Dictionary = game.net_match._client_troops_by_id[friend_id]
	_check(bool(replica.get("religious_consecrated", false)), "marca e multiplicador sobrevivem ao snapshot")
	var body: Node2D = replica.visual_nodes[0]
	_check(body.has_meta(&"religious_consecration_mark") and body.get_meta(&"religious_consecration_mark").visible, "cliente reconstrói o halo do aliado")
	for event in source_events:
		if str(event.get("scene", "")) == FX.SCENE_PATH:
			Replay.new().replay(game, [event])
	_check(game.net_match._vfx.size() == source_events.size(), "replay não reenvia evento nem simula dano")
	await _photo("replay_cliente")
	var boosted := MonkPenance.strike(friend, game.troop_system._troop_stats(friend), 10.0)
	var next := MonkPenance.strike(friend, game.troop_system._troop_stats(friend), 10.0)
	_check(float(boosted.damage) == 40.0 and bool(boosted.get("consecrated", false)) and float(next.damage) == 10.0, "bênção multiplica por quatro uma única vez")
	for entry in serialized:
		if int(entry.net_id) == friend_id:
			entry.merge(game.net_match._sanitize(friend), true)
	game.net_match._reconcile_troops(serialized)
	game.troop_system.visuals._sync_troop_visuals()
	_check(not body.get_meta(&"religious_consecration_mark").visible, "halo desaparece quando o golpe é consumido")
	game.net_match._client_troops_by_id.clear()
	_reset()
	leader = _troop("red", 10.0, "lider_religioso", 0.25, 3)
	near = _troop("blue", 8.0, "monge", 0.25, 3)
	far = _troop("blue", 5.0, "monge", 0.25, 3)
	hp = int(near.hp)
	far_hp = int(far.hp)
	_start(leader)
	await _advance(2.1)
	_check(int(near.hp) < hp and int(far.hp) < far_hp, "Decreto vermelho N3 viaja e acerta para a esquerda")
	_start(leader)
	await _advance(2.1)
	_check(bool(leader.get("religious_next_consecration", false)), "sem aliado elegível dispara Decreto e guarda vez da bênção")
	_reset()
	leader = _troop("blue", 3.0, "lider_religioso")
	friend = _troop("blue", 5.0, "monge")
	leader.religious_next_consecration = true
	_start(leader)
	await _advance(0.7)
	friend.hp = 0
	await _advance(0.8)
	_check(not bool(friend.get("religious_consecrated", false)), "aliado morto durante voo não recebe bênção")
	_check(not game.troop_system.abilities.religious_leader.has_pending(), "voo morto termina sem travar fim da virada")
	_reset()
	leader = _troop("blue", 4.0, "lider_religioso")
	friend = _troop("blue", 6.0, "monge")
	near = _troop("red", 5.0, "monge", 0.25, 3)
	leader.religious_next_consecration = true
	hp = int(near.hp)
	_start(leader)
	await _advance(1.5)
	_check(int(near.hp) < hp and not bool(friend.get("religious_consecrated", false)), "inimigo colado força ataque mesmo com aliado para buffar")
	_reset()
	leader = _troop("blue", 4.0, "lider_religioso")
	friend = _troop("blue", 6.0, "monge")
	near = _troop("red", 8.0, "monge", 0.25, 3)
	leader.religious_next_consecration = true
	_start(leader)
	await _advance(0.25)
	near.x = 5.0
	hp = int(near.hp)
	await _advance(1.3)
	_check(int(near.hp) < hp and not bool(friend.get("religious_consecrated", false)), "inimigo aproxima durante conjuração: troca bênção por ataque")
	_check(not friend.has("religious_blessing_reserved_until"), "troca por ataque libera reserva do aliado")
	_reset()
	friend = _troop("blue", 4.0, "padre")
	near = _troop("red", 5.5, "monge", 0.25, 3)
	hp = int(near.hp)
	MonkPenance.consecrate(friend, game.troop_system._troop_stats(friend), 4.0)
	game.troop_system.combat.ranged_fire._fire_ranged_shot_now(0)
	_check(int(near.hp) == hp and not bool(friend.get("religious_consecrated", false)), "Padre consome marca ao disparar, mas dano espera projétil")
	await _advance(0.55)
	_check(int(near.hp) < hp, "tiro consagrado do Padre aplica dano ao chegar")
	var had_empowered := false
	for ev in game.net_match._vfx:
		if str(ev.get("scene", "")) == FX.SCENE_PATH and str(ev.props.get("kind", "")) == "empowered":
			had_empowered = true
	_check(had_empowered, "tiro fortalecido do Padre tem visual próprio e replay")
	_reset()
	leader = _troop("blue", 4.0, "lider_religioso")
	friend = _troop("blue", 5.0, "monge")
	near = _troop("red", 6.0, "monge", 0.25, 3)
	near.hp = 2000
	friend.hp = 2000
	await _advance(7.5, true)
	var kinds: Array = []
	for ev in game.net_match._vfx:
		if str(ev.get("scene", "")) == FX.SCENE_PATH:
			kinds.append(str(ev.props.get("kind", "")))
	_check("decree" in kinds and "blessing" in kinds and "blessed" in kinds, "combate real percorre alternância, viagem e concessão")
	_check("impact" in kinds, "combate produz impactos visíveis")
	await _photo("combate_real")
