extends RefCounted
class_name NetMatch
## Cola entre a partida (arcane_feint_match.gd) e a rede (relay WebSocket, ver NetManager).
## Modelo host-autoritativo thin-client: host simula tudo, cliente aplica o retrato.
## Histórico de decisões, bugs e porquês deste arquivo: ver NET_MATCH_NOTES.md (mesma pasta).
const CoreDeath = preload("res://scripts/match/core_death_sequence.gd")
const NetSurrender = preload("res://scripts/net/net_surrender.gd")
const ActionLocks = preload("res://scripts/match/action_locks.gd")
const TowerSabotage = preload("res://scripts/towers/tower_sabotage.gd")
var game: Node2D
var role := "off"
const TUNING: NetMatchTuning = preload("res://tuning/net_match_tuning.tres")
const NetStreamDebug = preload("res://scripts/net/net_stream_debug.gd")
const NetVfxReplay = preload("res://scripts/net/net_vfx_replay.gd")
const TURN_PHASE_TUNING: TurnPhaseTuning = preload("res://tuning/turn_phase_tuning.tres")
var _vfx_replay := NetVfxReplay.new()
var _last_send_ms: int = -1
var _stream_count: int = 0
var _match_started_ms: int = -1
var _delta := NetSnapshotDelta.new(TUNING.keyframe_every_n_snapshots, TUNING.stream_window_max + 6)
const NetStreamPacer = preload("res://scripts/net/net_stream_pacer.gd")
const NetTurnGate = preload("res://scripts/net/net_turn_gate.gd")
var _pacer: NetStreamPacer = null
var _turn_gate: RefCounted = null  # trava da virada, ver net_turn_gate.gd
const NetTroopBuffer = preload("res://scripts/net/net_troop_buffer.gd")
var _troop_buffer := NetTroopBuffer.new()
## Esqueleto do Caixão elite termina a corrida no cliente (ver net_charge_ghosts.gd).
const NetChargeGhosts = preload("res://scripts/net/net_charge_ghosts.gd")
## PLATEIA (2026-09-25): retrato neutro pra quem assiste (quem simula) e a
## tampa da partida de quem assiste. ver docs/notas/net__net_spectators.md
const NetSpectatorStream = preload("res://scripts/net/net_spectator_stream.gd")
const SpectateMatch = preload("res://scripts/net/spectate_match.gd")
const WatchCrowd = preload("res://scripts/ui/watch_crowd.gd")
const SPECIAL_TOWER_CAP = preload("res://scripts/towers/special_tower_cap.gd")
## SEM OURO (2026-10-01): o pedido recusado no cliente treme o painel de ouro dele.
const SideHud = preload("res://scripts/ui/side_resources_hud.gd")
var _watch_stream: RefCounted = null
var _charge_ghosts := NetChargeGhosts.new()
## Efeitos/sons de TODOS os retratos aplicados desde o último quadro (rajada
## de 3 pacotes num quadro perdia os 2 primeiros). ver docs/notas/net__net_match.md#fx-pendentes
var _pending_vfx: Array = []
var _pending_sfx: Array = []
var _apply_us_peak := 0.0
var _snap_rejected: int = 0
var _last_applied_ms: int = -1
var _applied_rate: int = 0
var _applied_window: int = 0
var _applied_window_ms: int = -1
var _weight_bytes: int = 0
var _weight_top: String = ""
var _weight_troop: String = ""
var _weight_tick: int = 0
const _WEIGHT_EVERY := 20
var _pending_client_intent: Dictionary = {}
var _pending_client_order: Dictionary = {}
var _skill_rejection_seq := 0
var _skill_rejection := {"seq": 0, "team": "", "message": ""}
var _client_skill_rejection_seq := 0
var _client_commit_beat := -1
var _net_seq := 1
var _client_troops_by_id: Dictionary = {}
var _client_latest_troops: Dictionary = {}
var _latest: Dictionary = {}
var _have_snapshot := false
var _fresh_snapshot := false
var _tower_fx_tick := 0
var _tower_fx_cache: Dictionary = {}
var _vfx: Array = []
var _sfx: Array = []
var _tower_signature: Array = []
var _client_freeze_seq := -1
var _client_reveal_beat := -1
var _client_prev_blue_core := -1
var _client_prev_red_core := -1
var _client_dual_confirm_active := ""
var _client_queued_beat := -1
var _ghost_grace := 0
const _PLAIN_TYPES := [
	TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME,
	TYPE_VECTOR2, TYPE_VECTOR2I, TYPE_VECTOR3, TYPE_COLOR,
]
## Dictionary (busca O(1)): roda por chave, por tropa, a cada retrato.
## Caches de decisão da tropa são só do host — dois guardam OUTRA tropa inteira.
## ver docs/notas/net__net_match.md#skip-keys
const _SKIP_KEYS := {
	"religious_wave_id": true, "religious_blessing_reserved_until": true,
	"visual_nodes": true, "visual_node": true,
	"flank_target_ref": true, "flank_back_ref": true, "dobra_briga_target_ref": true, "dobra_briga_goal_offset": true, "dobra_briga_back_distance": true, "charge_target": true, "ram_immune_until": true,
	"duel_ref": true, "_duel_seen": true, "_duel_line_key": true, "_escort_line_key": true,
	"win_rush_until": true, "_rush_trail_key": true,
	"lich_fire_skill": true, "lich_pending_skill": true,
	"march_last_x": true, "march_last_offset": true, "march_still_frames": true,
	"_net_route_row": true,
	"blocked_visual_pending": true, "blocked_visual_confirmed": true,
	"attack_locked_enemy": true, "casting_locked_enemy": true,
	"combat_target_lock": true, "combat_target_lock_index": true,
	"recovery_scale": true, "move_speed_scale": true, "converge_jitter": true, "reach_jitter": true,
	"attack_phase": true,
	"flank_elapsed": true, "haunting_rolled": true, "entered_board": true,
	"wide_drift_target": true, "wide_drift_until": true,
	"_wide_converge_next_scan_at": true, "_wide_converge_offset_cache": true,
	"_sep_push": true, "_sep_next_scan_at": true,
	"_target_no_enemy_until": true,
	"ranged_fire_at": true, "lich_fire_at": true, "next_tick": true,
	"blood_bond_ally": true,
	"recipe": true,
	"_dodge_decision_blocker": true, "_dodge_decision_blocked": true, "_dodge_decision_next_scan_at": true,
	"_target_decision_enemy": true, "_target_decision_index": true,
	"_target_decision_ranged_priority": true, "_target_decision_next_scan_at": true,
	"_engaged_cache": true, "_engaged_next_scan_at": true,
	"_movement_blocked_cache": true, "_movement_blocked_next_scan_at": true,
	"_ranged_exists_cache": true, "_ranged_exists_next_scan_at": true,
	"_ranged_blocked_cache": true, "_ranged_blocked_next_scan_at": true,
	"_combat_slot_retry_at": true, "_lane_lock_reported": true,
	"_post_steal_next_check_at": true,
	"_escort_gen": true, "_escort_plan": true,
	"_grid_gen": true, "_grid_idx": true, "_grid_home": true,
	"_free_grid_idx": true, "_free_grid_next_scan_at": true,
	# Índice de vizinhos por quadro (TroopNeighbors): só o host usa.
	"_nb_index": true, "_nb_gen": true,
	# Plano de animação (TroopVisuals): cada máquina decide o visual dela.
	"_anim_plan": true, "_anim_plan_next_at": true,
	"_anim_plan_attacking": true, "_anim_plan_hurt": true, "_anim_plan_marching": true,
	"war_wins": true, "war_src": true,
}
const _MAX_SANITIZE_DEPTH := 12
func _init(match_node: Node2D) -> void:
	game = match_node
func setup() -> void:
	AudioManager.net_sfx_sink = Callable()
	if not MatchConfig.online_active:
		role = "off"
		return
	role = "host" if MatchConfig.online_is_host() else "client"
	Ranking.begin_match()
	# TORCIDA: o teto de reação conta por virada desta partida, e os nomes da
	# plateia aparecem nos vãos do alto (ver ui/watch_crowd.gd).
	NetManager.spectators.beat_source = func() -> int: return int(game.beat)
	_attach_crowd.call_deferred()
	NetManager.order_received.connect(_on_order_received)
	NetManager.snapshot_received.connect(_on_snapshot_received)
	NetManager.snapshot_ack_received.connect(_on_snapshot_ack)
	NetManager.peer_left.connect(_on_peer_left)
	NetManager.peer_pause_changed.connect(_on_peer_pause_changed)
	_troop_buffer.row_fn = game._troop_visual_row
	if role == "host":
		_pacer = NetStreamPacer.new(
			TUNING.stream_window,
			int(TUNING.stream_ack_timeout_seconds * 1000.0),
			TUNING.stream_window_max,
		)
		_turn_gate = NetTurnGate.new(_pacer, TUNING.turn_gate_max_seconds)
		AudioManager.net_sfx_sink = Callable(self, "record_sfx")
		_watch_stream = NetSpectatorStream.new(TUNING)
	elif SpectateMatch.watching():
		# Plateia: ritmo próprio no buffer, pede o tabuleiro inteiro e põe a
		# tampa quando a HUD existir.
		_troop_buffer.nominal_rate = TUNING.watch_snapshots_per_second
		NetManager.request_watch_keyframe()
		_attach_watch_view.call_deferred()
func teardown() -> void:
	if AudioManager.net_sfx_sink.get_object() == self:
		AudioManager.net_sfx_sink = Callable()
	for pair in [
		[NetManager.order_received, _on_order_received],
		[NetManager.snapshot_received, _on_snapshot_received],
		[NetManager.snapshot_ack_received, _on_snapshot_ack],
		[NetManager.peer_left, _on_peer_left],
		[NetManager.peer_pause_changed, _on_peer_pause_changed],
	]:
		var sig: Signal = pair[0]
		var callable: Callable = pair[1]
		if sig.is_connected(callable):
			sig.disconnect(callable)
	NetManager.note_match_over()  # só o dono da sala age (plateia nova não entra)
	NetManager.spectators.beat_source = Callable()
	_watch_stream = null
	role = "off"
func _attach_watch_view() -> void:
	SpectateMatch.attach(game)
func _attach_crowd() -> void:
	WatchCrowd.attach(game)
var _peer_pause_layer: CanvasLayer = null
func _on_peer_pause_changed(paused: bool) -> void:
	if paused:
		_show_peer_pause_banner()
	else:
		_hide_peer_pause_banner()
	if role == "host":
		game.online_paused_by_peer = paused
func _show_peer_pause_banner() -> void:
	if _peer_pause_layer != null:
		return
	var layer := CanvasLayer.new()
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.layer = 129
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dim)
	var label := Label.new()
	label.text = "O OUTRO JOGADOR PAUSOU O JOGO"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", Color(1, 1, 1))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(label)
	game.add_child(layer)
	_peer_pause_layer = layer
func _hide_peer_pause_banner() -> void:
	if _peer_pause_layer == null:
		return
	if is_instance_valid(_peer_pause_layer):
		_peer_pause_layer.queue_free()
	_peer_pause_layer = null
## HOST: a virada seguinte espera o cliente alcançar o fim do combate?
## ver docs/notas/net__net_turn_gate.md#cabecalho
func turn_gate_holding() -> bool:
	return role == "host" and _turn_gate != null and _turn_gate.holding(Time.get_ticks_msec())
func is_client() -> bool:
	return role == "client"
func is_host() -> bool:
	return role == "host"
func active() -> bool:
	return role != "off"
func _on_order_received(order: Dictionary) -> void:
	if role != "host":
		return
	if TowerSell.refuse_order_during_attack(game, {"type": str(order.get("action", "")), "target": order.get("cell", Vector2i(-1, -1))}, "red"):
		return
	# BAÚ DA ULTIMATE: ir buscar e lance do leilão (ver UltChest.on_net_order).
	if game.ult_chest != null and game.ult_chest.on_net_order(order):
		return
	if str(order.get("action", "")) == "bid":
		game.ritual_system._adjust_contest_bid(int(order.get("amount", 0)), "red")
		return
	if str(order.get("action", "")) == "pass":
		_client_commit_beat = game.beat
		if game.turn_phase != null:
			game.turn_phase.peer_committed()
		return
	if str(order.get("action", "")) == "surrender":
		NetSurrender.apply(game, "red")
		return
	if str(order.get("action", "")) == "hold_wave":
		# JUNTAR (ver scripts/match/wave_hold.gd): toggle, não ordem. Fica ACIMA
		# do _client_commit_beat de propósito — segurar a leva não consome a
		# ação da virada, então não pode marcar o cliente como "já jogou".
		if game.wave_hold != null:
			game.wave_hold.set_armed("red", bool(order.get("on", false)))
		return
	if str(order.get("action", "")) == "speed2x_want":
		# BOTÃO 2x (ver scripts/match/speed2x_vote.gd): toggle, não ordem —
		# mesmo motivo do JUNTAR acima, fica ACIMA do _client_commit_beat.
		# O botão pode ser alternado também na janela de decisão. Beat rejeita
		# pacotes atrasados sem impedir que o voto atual persista entre viradas.
		if int(order.get("beat", -1)) != int(game.beat):
			return
		if game.game_over or not game.capture_contest.is_empty():
			return
		if game.speed2x_vote != null:
			game.speed2x_vote.set_want("red", bool(order.get("on", false)))
		return
	if str(order.get("action", "")) == "cancel_queued":
		_clear_pending_client_order()
		return
	if str(order.get("action", "")) == "cancel_sell_cast":
		var raw_target: Variant = order.get("target", [])
		if not (raw_target is Array) or raw_target.size() != 2:
			return
		var sell_target := Vector2i(int(raw_target[0]), int(raw_target[1]))
		if TowerSell.cancel_cast(game, "red", sell_target, int(order.get("started_beat", -1))):
			game.match_ui._update_ui()
			game._redraw_world()
			flush_now()
		return
	if str(order.get("action", "")) == "turn_zero_ready":
		if game.turn_zero_system != null:
			game.turn_zero_system.set_peer_ready()
		return
	if str(order.get("action", "")) == "force_turn_request":
		# PASSAR TURNO e uma intencao fora da janela de ordens. O host valida a
		# virada atual e abre a mesma confirmacao que o jogador local ve.
		if int(order.get("beat", -1)) == game.beat and game.can_request_force_turn():
			game.match_ui._show_force_turn_prompt()
		return
	if str(order.get("action", "")) == "dual_confirm_cancel":
		var cancel_kind := str(order.get("kind", ""))
		if cancel_kind == game.dual_confirm_kind and cancel_kind == "force_turn":
			game.match_ui._cancel_dual_confirm(cancel_kind, game.match_ui._dual_confirm_modal(cancel_kind))
		return
	if str(order.get("action", "")) == "dual_confirm_ok":
		var kind := str(order.get("kind", ""))
		if kind == game.dual_confirm_kind:
			game.dual_confirm_red_ok = true
			game.match_ui._finish_dual_confirm_if_ready(kind, game.match_ui._dual_confirm_modal(kind))
		return
	if str(order.get("action", "")) == "hero_skill":
		# SKILL (ver hero_skills.gd): sai na hora, não consome a ordem do cliente.
		if int(order.get("beat", -1)) != int(game.beat):
			record_skill_rejection("red", "O pedido da skill expirou. Tente de novo.")
			return
		if game.hero_skills == null or not game.hero_skills.use("red", float(order.get("band", -1.0))):
			var reason: String = game.hero_skills.fail_text() if game.hero_skills != null else "SKILL indisponível agora."
			record_skill_rejection("red", reason)
		return
	if str(order.get("action", "")) == "home_task":
		# +MANA/+OURO (ver hero_home_task.gd): sai na hora, não consome a ordem do cliente.
		if game.hero_home_task != null:
			game.hero_home_task.start("red", str(order.get("kind", "")))
		return
	if str(order.get("action", "")) == "tower_shield":
		# ESCUDO (ver tower_health.gd): sai na hora, não consome a ordem do cliente.
		if game.tower_health != null:
			game.tower_health.try_shield("red", order.get("cell", Vector2i(-1, -1)))
		return
	if str(order.get("action", "")) == "hero_ultimate":
		# Uso instantâneo no combate: não consome a próxima decisão nem entra na
		# fila de ordens. O host valida o beat antes de começar o golpe.
		var intent_beat := int(order.get("beat", -1))
		if intent_beat != game.beat or game.turn_phase == null \
				or not game.turn_phase.can_use_ultimate("red") \
				or not game.hero_ultimate_system.is_ready("red"):
			return
		# `accept` e não `_activate_now`: com o show do azul rolando, o golpe do
		# cliente entra na FILA em vez de atropelar a cena (ver
		# HeroUltimateQueue).
		game.hero_ultimate_system.accept("red", float(order.get("band", -1.0)))
		return
	# Toda ordem de tabuleiro, inclusive CAPTURAR, precisa pertencer à janela
	# que o host está resolvendo agora. Sem esta guarda, um toque atrasado do
	# cliente podia chegar depois da virada e ser reencaminhado como ordem nova.
	if int(order.get("beat", -1)) != int(game.beat):
		return
	# O HINO suspende INTERROMPER para os dois lados enquanto a dupla dança.
	# Validação no host também descarta um toque do cliente que chegou atrasado.
	if str(order.get("action", "")) == "interrupt" \
			and game.hero_anthem_system != null \
			and game.hero_anthem_system.dance_band_active():
		return
	_client_commit_beat = game.beat
	if str(order.get("action", "")) == "interrupt" \
			and game.hero_ultimate_system != null \
			and game.hero_ultimate_system.is_showing("red") \
			and game.capture_contest.is_empty():
		var queued_cell: Vector2i = order.get("cell", Vector2i(-1, -1))
		var valid_target: Vector2i = game.ritual_system.interrupt_target_for_cell(queued_cell, "red")
		if valid_target != Vector2i(-1, -1) \
				and game.ritual_system._queue_interrupt_after_ultimate("red", valid_target):
			game.status = "INTERROMPER em fila — será executado quando o Ultimate terminar."
		return
	if str(order.get("action", "")) == "interrupt" and game.red_active.is_empty() and game.capture_contest.is_empty():
		# A intenção do cliente precisa pertencer à virada ainda em combate. O
		# carimbo e a margem evitam executar um toque atrasado depois que o host
		# já iniciou e anunciou a virada seguinte.
		var intent_beat := int(order.get("beat", -1))
		if intent_beat != game.beat or game.beat_left <= TURN_PHASE_TUNING.interrupt_input_guard_seconds:
			return
		var translated := _translate_intent(order)
		if not translated.is_empty():
			game.red_active = translated
			game.red_revealed = translated.duplicate()
			if not game.ritual_system._begin_order(game.red_active, "red"):
				game.red_active = {}
				game.red_revealed = {}
			return
	# INTERROMPER que não sai AGORA morre aqui (2026-09-23): virar ordem da próxima
	# virada marcava o cliente como "já jogou" e a janela dele passava sozinha.
	if str(order.get("action", "")) == "interrupt":
		return
	_pending_client_intent = order.duplicate(true)
	_pending_client_order = _translate_intent(order, false)
	_pending_client_intent["_sealed_beat"] = game.beat
	if game.turn_phase != null:
		game.turn_phase.peer_committed()
func client_committed_this_beat() -> bool:
	return role == "host" and _client_commit_beat == game.beat
## HOST: o prazo PESSOAL do cliente venceu (ver DecisionBank.enforce) — vale
## como se ele tivesse mandado "PASSEI". A ordem que ele já tinha selado (se
## tinha) continua em _pending_client_intent e entra no commit normalmente.
func force_client_pass() -> void:
	if role != "host" or _client_commit_beat == game.beat:
		return
	_client_commit_beat = game.beat
	if game.turn_phase != null:
		game.turn_phase.peer_committed()
func host_enemy_order() -> Dictionary:
	if not game.capture_contest.is_empty():
		return {}
	if _pending_client_intent.is_empty():
		return {}
	if TowerSell.refuse_order_during_attack(game, {"type": str(_pending_client_intent.get("action", "")), "target": _pending_client_intent.get("cell", Vector2i(-1, -1))}, "red"):
		_clear_pending_client_order()
		return {}
	var is_ultimate: bool = str(_pending_client_intent.get("action", "")) == "hero_ultimate"
	if not is_ultimate and not game.red_active.is_empty():
		return {}
	# TRAVA 09-30: herói na lane ou batendo na torre — o pedido fica guardado, igual ao azul.
	if not is_ultimate and ActionLocks.orders_wait(game, "red"):
		return {}
	var order: Dictionary = _pending_client_order.duplicate(true) if not _pending_client_order.is_empty() else _translate_intent(_pending_client_intent, false)
	if order.is_empty():
		_clear_pending_client_order()
		return {}
	if order.has("slot") and not game.tower_system._is_tower_footprint_free(order.get("target", Vector2i(-1, -1)), str(order.get("slot", ""))):
		_clear_pending_client_order()
		return {}
	# 1 ESPECIAL POR HERÓI: a segunda do cliente morre aqui (ver special_tower_cap.gd).
	if not SPECIAL_TOWER_CAP.allows_order(game, "red", order):
		_clear_pending_client_order()
		return {}
	if game.red_gold < int(order.get("cost", 0)):
		if not MatchConfig.SCHEDULED_ORDERS_ENABLED and not MatchConfig.can_schedule_without_gold(str(order.get("type", ""))):
			_clear_pending_client_order()
			game.status = "Ouro insuficiente para essa ação."
			return {}
		return {}
	_clear_pending_client_order()
	return order
func _clear_pending_client_order() -> void:
	_pending_client_intent = {}
	_pending_client_order = {}
func _translate_intent(intent: Dictionary, check_gold: bool = true) -> Dictionary:
	var action := str(intent.get("action", ""))
	# HERÓI EM CAMPO: INTERROMPER e MENTIR dormem — o host recusa (ver hero_field.gd).
	if (game.hero_field_on() and action == "interrupt") or (game.feint_off() and action.begins_with("feint")):
		return {}
	var cell: Vector2i = intent.get("cell", Vector2i(-1, -1))
	var slot := str(intent.get("slot", ""))
	var variant := str(intent.get("variant", ""))
	# A ordem de MIRA viaja junto com a construção — a torre do cliente nasce
	# com ela no host (ver TowerAim).
	var aim := str(intent.get("aim", ""))
	if action == "hero_anthem":
		var anthem_cell: Vector2i = game.hero_anthem_system.target_cell()
		if not game._valid_cell(anthem_cell):
			return {}
		if check_gold and game.red_gold < game.ANTHEM_COST:
			return {}
		if not game.map_event.is_empty() or not game.capture_contest.is_empty() or (game.freeze_until_ms != 0 and game.freeze_kind != "reveal"):
			return {}
		return {"type": "hero_anthem", "target": anthem_cell, "cost": game.ANTHEM_COST}
	if action == "hero_ultimate":
		return {"type": "hero_ultimate", "cost": 0}
	# PREPARAR na base: o alvo é a casa do herói, FORA do grid — por isso antes
	# do _valid_cell abaixo (ver scripts/heroes/base/hero_prepare.gd).
	if action.begins_with("prepare_"):
		if game.hero_prepare == null or not game.hero_prepare.on():
			return {}
		var recipe: String = action.trim_prefix("prepare_")
		var prep: Dictionary = game.hero_prepare.order_for("red", recipe)
		if check_gold and game.red_gold < int(prep.get("cost", 0)):
			return {}
		return prep
	if not game._valid_cell(cell):
		return {}
	var order: Dictionary = {}
	match action:
		"tower":
			if slot.is_empty():
				return {}
			var anchor: Vector2i = game.tower_system._resolve_tower_anchor(slot, cell, "red")
			if anchor.x < 0 or not game.tower_system._is_tower_footprint_free(anchor, slot):
				return {}
			order = {"type": "tower", "target": anchor, "cost": game.tower_system._tower_cost_for_slot(slot), "slot": slot, "feeder_row": cell.y, "variant": variant, "aim": aim}
		"wave":
			# "feeder_row": a fileira que o CLIENTE clicou é a grid da wave dele,
			# igual ao ramo local (ver OrderPlanning._plan_at).
			order = {"type": "wave", "lane": game._nearest_lane(cell.y), "cost": game.WAVE_COST, "feeder_row": cell.y}
		"capture":
			if not game.tower_system._is_capturable_tower(cell, "red"):
				return {}
			order = {"type": "capture", "target": cell, "cost": game.CAPTURE_COST}
		"profane":
			if not game.PROFANE_ACTION_ENABLED:
				return {}
			if not game.tower_system._is_profanable_tower(cell, "red"):
				return {}
			order = {"type": "profane", "target": cell, "cost": game.PROFANAR_COST}
		"interrupt":
			var interrupt_target: Vector2i = game.ritual_system.interrupt_target_for_cell(cell, "red")
			if interrupt_target == Vector2i(-1, -1):
				return {}
			if not game.interrupt_charges.can_spend("red"):
				return {}
			order = {"type": "interrupt", "target": interrupt_target, "cost": game.interrupt_charges.gold_cost("red")}
		"upgrade":
			if game.towers.get(cell, "") != "red" or game.tower_system._tower_level(cell) >= 3 or game.tower_march.away(cell):
				return {}
			order = {"type": "upgrade", "target": cell, "cost": game.tower_system._tower_upgrade_cost(cell), "variant": variant}
		"assault":
			# HERÓI ATACA TORRE: a mana é conferida de novo quando o herói parte.
			if game.tower_assault == null or not game.tower_assault.can_target("red", cell):
				return {}
			order = game.tower_assault.order_for(cell)
		"sabotage":
			# SABOTAR (10-03): o mesmo ataque, a pancada apaga (ver tower_sabotage.gd).
			if game.tower_assault == null or not TowerSabotage.can_target(game, "red", cell):
				return {}
			order = game.tower_assault.order_for(cell, true)
		"sell":
			# VENDER (ver TowerSell): custo zero na ida, o troco entra quando o
			# ritual fecha — o host resolve isso igual pros dois lados.
			if not TowerSell.can_sell(game, cell, "red"):
				return {}
			order = {"type": "sell", "target": cell, "cost": 0}
		"feint_sell":
			if not TowerSell.can_sell(game, cell, "red"):
				return {}
			order = {"type": "feint_sell", "target": cell, "cost": FeintStake.of(game, "feint_sell", cell)}
		"send", "feint_send":
			# ENVIAR cobra conforme nível da torre; o blefe aposta esse custo.
			if not game.tower_march.can_send(cell, "red"):
				return {}
			order = {"type": action, "target": cell, "cost": game.tower_march.send_cost(cell) if action == "send" else FeintStake.of(game, "feint_send", cell)}
		"feint":
			var red_build_here: Dictionary = game.ritual_system._project("red")
			if not red_build_here.is_empty() and str(red_build_here.get("type", "")) == "tower" and red_build_here.get("target", Vector2i(-1, -1)) == cell:
				order = {"type": "feint_upgrade", "target": cell, "cost": FeintStake.of(game, "feint_upgrade", cell)}
			elif game.towers.get(cell, "") == "neutral" or game.captured_towers.has(cell):
				order = {"type": "feint_capture", "target": cell, "cost": FeintStake.of(game, "feint_capture", cell)}
			elif game.towers.get(cell, "") == "red":
				order = {"type": "feint_upgrade", "target": cell, "cost": FeintStake.of(game, "feint_upgrade", cell)}
			elif game.PROFANE_ACTION_ENABLED and game.towers.has(cell):
				order = {"type": "feint_profane", "target": cell, "cost": FeintStake.of(game, "feint_profane", cell)}
			elif game.in_build_zone_x(cell.x, "red") and game.tower_system._is_tower_cell(cell) and not game.tower_footprint_owner.has(cell):
				if slot.is_empty():
					return {}
				var loose_anchor: Vector2i = game.tower_system._resolve_tower_anchor(slot, cell, "red")
				if loose_anchor.x < 0 or not game.tower_system._is_tower_footprint_free(loose_anchor, slot):
					return {}
				order = {"type": "feint", "target": loose_anchor, "cost": FeintStake.of(game, "feint", loose_anchor, slot), "slot": slot, "feeder_row": cell.y}
			else:
				return {}
		"feint_tower":
			if slot.is_empty():
				return {}
			var feint_anchor: Vector2i = game.tower_system._resolve_tower_anchor(slot, cell, "red")
			if feint_anchor.x < 0 or not game.tower_system._is_tower_footprint_free(feint_anchor, slot):
				return {}
			order = {"type": "feint", "target": feint_anchor, "cost": FeintStake.of(game, "feint", feint_anchor, slot), "slot": slot, "feeder_row": cell.y}
		"move", "":
			order = {"type": "move", "target": cell}
		_:
			return {}
	if check_gold and game.red_gold < int(order.get("cost", 0)):
		return {}
	return order
func _on_peer_left(_id: int) -> void:
	if role == "off":
		return
	# Quem CAIU perde: se foi a minha conexão, o time que sai é o meu.
	var mine: String = game._local_build_team()
	var gone_team: String = mine if NetManager.local_link_lost() else ("red" if mine == "blue" else "blue")
	game.status = "Sua conexão caiu." if gone_team == mine else "O outro jogador caiu da partida."
	NetSurrender.apply(game, gone_team, "lost")
	_hide_peer_pause_banner()
	game.online_paused_by_peer = false
	_hide_peer_pause_banner()
func record_projectile(scene_path: String, from: Vector2, to: Vector2, level: int = 1, target_net_id: int = 0, ricochet: bool = false, heal_return: bool = false, straight: bool = false, travel_time: float = -1.0) -> void:
	if role != "host" or scene_path.is_empty():
		return
	var ev := {"k": "proj", "scene": scene_path, "from": from, "to": to, "lv": level}
	if travel_time > 0.0:
		ev["dur"] = travel_time
	if target_net_id > 0:
		ev["tnid"] = target_net_id
	if ricochet:
		ev["ricochet"] = true
	if heal_return:
		ev["heal_return"] = true
	if straight:
		ev["straight"] = true
	_vfx.append(ev)
func record_straight_shot(scene_path: String, from: Vector2, dir: Vector2) -> void:
	if role != "host" or scene_path.is_empty():
		return
	_vfx.append({"k": "shot", "scene": scene_path, "from": from, "dir": dir})
## Receita visual descartável; não transmite a tropa nem seus alvos/callbacks.
## ver docs/notas/net__net_vfx_replay.md#war-echo
func record_war_echo(visual: Dictionary, cast_delay: float = 0.0, hold_after_attack: float = 0.0) -> void:
	if role != "host" or str(visual.get("type", "")).is_empty():
		return
	var recipe := {
		"type": str(visual.type), "team": str(visual.get("team", "blue")),
		"lane": int(visual.get("lane", 0)), "x": float(visual.get("x", 0.0)),
		"visual_level": int(visual.get("visual_level", 1)),
		"home_band": float(visual.get("home_band", visual.get("wide_offset", 0.5))),
		"wide_offset": float(visual.get("wide_offset", 0.5)),
		"attack_facing": str(visual.get("attack_facing", "side")),
		"variant_animation_speed": float(visual.get("variant_animation_speed", 1.0)),
		"buffs": [],
	}
	for buff in visual.get("buffs", []):
		if buff is Dictionary and str(buff.get("icon", "")) == TroopCombat.FURY_STATUS:
			recipe.buffs.append({"icon": TroopCombat.FURY_STATUS, "stacks": int(buff.get("stacks", 0)), "until": float(buff.get("until", 1.0e9))})
	_vfx.append({"k": "wecho", "visual": recipe, "cast": maxf(cast_delay, 0.0), "hold": maxf(hold_after_attack, 0.0)})
## As duas skills usam scripts fixos; o evento descreve apenas o visual.
## ver docs/notas/net__net_vfx_replay.md#beholder-skills
func record_beholder_skill(skill: String, from: Vector2, to: Vector2, duration: float = 0.0, blink_count: int = 0) -> void:
	if role != "host" or skill not in ["beam", "eye"]:
		return
	var ev := {"k": "bskill", "skill": skill, "from": from, "to": to}
	if skill == "eye":
		ev["dur"] = maxf(duration, 0.001)
		ev["blinks"] = maxi(blink_count, 0)
	_vfx.append(ev)
func record_cannon_aim(cell: Vector2i, rotation: float, anim: String) -> void:
	if role != "host":
		return
	var level_node: Node2D = game.tower_system._tower_level_node(cell) if game.tower_system != null else null
	var cannon := level_node.get_node_or_null("canhao") as AnimatedSprite2D if level_node != null else null
	if cannon != null:
		cannon.set_meta("net_tower_anim_event_driven", true)
		_tower_fx_cache.clear()
	_vfx.append({"k": "vcan", "cell": cell, "rot": rotation, "anim": anim})
## Golpe do corpo de torre de sprite único (ver net_vfx_replay._replay_tower_anim).
## `weapon_node`/`contact_frame`: arma que some da bigorna nesse frame (ver
## orc_brute_swing.gd); vazio = só a animação. `speed_scale`: sabor de nível
## que acelera a animação (2026-09-18, Poça do Slime) — sem isto o cliente
## tocava o golpe na velocidade normal enquanto o host já atirava mais rápido.
func record_tower_anim(cell: Vector2i, node_name: String, anim: String, weapon_node: String = "", contact_frame: int = -1, speed_scale: float = 1.0, idle_anim: String = "", flip_h: bool = false) -> void:
	if role != "host":
		return
	var ev := {"k": "tanim", "cell": cell, "node": node_name, "anim": anim}
	if not weapon_node.is_empty():
		ev["wpn"] = weapon_node
		ev["cf"] = contact_frame
	if not is_equal_approx(speed_scale, 1.0):
		ev["spd"] = speed_scale
	if not idle_anim.is_empty():
		ev["idle"] = idle_anim
		ev["fh"] = flip_h
	var level_node: Node2D = game.tower_system._tower_level_node(cell) if game.tower_system != null else null
	var sprite := level_node.get_node_or_null(NodePath(node_name)) as AnimatedSprite2D if level_node != null else null
	if sprite != null:
		sprite.set_meta("net_tower_anim_event_driven", true)
		# O próximo retrato recaptura tower_fx sem o nome da animação deste
		# sprite. O evento tanim abaixo é a única ordem para tocar o golpe.
		_tower_fx_cache.clear()
	_vfx.append(ev)
func record_lash(cell: Vector2i, to: Vector2, level: int = 1) -> void:
	if role != "host":
		return
	_vfx.append({"k": "lash", "cell": cell, "to": to, "lv": level})
func record_cone(scene_path: String, from: Vector2, to: Vector2, level: int = 1, size: float = 1.0, z: int = _CONE_Z_UNSET) -> void:
	if role != "host" or scene_path.is_empty():
		return
	var ev := {"k": "cone", "scene": scene_path, "from": from, "to": to, "lv": level}
	if not is_equal_approx(size, 1.0):
		ev["sz"] = size
	if z != _CONE_Z_UNSET:
		ev["z"] = z
	_vfx.append(ev)
const _CONE_Z_UNSET := -999
## Identidade disponível antes do primeiro retrato, para FX que seguem a tropa.
func ensure_troop_id(troop: Dictionary) -> int:
	if not troop.has("net_id") and is_host():
		troop["net_id"] = _net_seq
		_net_seq += 1
	return int(troop.get("net_id", 0))

func record_ultimate_fx(scene_path: String, position: Vector2, z: int, size: float, props: Dictionary = {}, apply_color: Color = Color(0, 0, 0, 0), delay: float = 0.0) -> void:
	if role != "host" or scene_path.is_empty():
		return
	_vfx.append({
		"k": "ufx", "scene": scene_path, "at": position, "z": z, "sz": size,
		"props": props, "ac": apply_color, "dl": delay,
	})
func record_ultimate_travel(scene_path: String, from: Vector2, to: Vector2, duration: float, z: int = _CONE_Z_UNSET, size: float = 1.0) -> void:
	if role != "host" or scene_path.is_empty():
		return
	var ev := {"k": "utrv", "scene": scene_path, "from": from, "to": to, "dur": duration, "sz": size}
	if z != _CONE_Z_UNSET:
		ev["z"] = z
	_vfx.append(ev)
func record_charge(scene_path: String, at: Vector2, duration: float, key: Variant) -> void:
	if role != "host" or scene_path.is_empty():
		return
	_vfx.append({"k": "chrg", "scene": scene_path, "at": at, "d": duration, "key": key})
func record_charge_release(key: Variant) -> void:
	if role != "host":
		return
	_vfx.append({"k": "chrgx", "key": key})
func record_event_grant(team: String) -> void:
	if role != "host":
		return
	_vfx.append({"k": "evgrant", "team": team})
func record_event_lost() -> void:
	if role != "host":
		return
	_vfx.append({"k": "evlost"})
## O baque da leva dobrada (ver MatchEffects.spawn_wave_release_shockwave).
func record_wave_release(at: Vector2, team: String) -> void:
	if role != "host":
		return
	_vfx.append({"k": "hwv", "at": at, "t": team})
## O balão da fala da skill (ver HeroSkills.callout).
func record_skill_callout(team: String) -> void:
	if role != "host":
		return
	_vfx.append({"k": "skcall", "t": team})
## O balão do ATAQUE à torre (ver TowerAssaultCall.announce); `s` = SABOTAGEM (10-03).
func record_assault_callout(team: String, sabotage: bool = false) -> void:
	if role != "host":
		return
	_vfx.append({"k": "atcall", "t": team, "s": 1 if sabotage else 0})
## O "+XP" do herói (ver HeroXp.gain): o número sobe de `at` e a bolinha voa até a barra dele.
func record_xp_gain(team: String, amount: int, at: Vector2) -> void:
	if role != "host":
		return
	_vfx.append({"k": "xpg", "t": team, "n": amount, "at": at})
## O balão do ULT repetido (ver hero_ultimate_repeat.gd).
func record_ultimate_callout(team: String) -> void:
	if role != "host":
		return
	_vfx.append({"k": "ulcall", "t": team})
## Recusa do pedido online de skill: evita iniciar recarga no cliente quando o host não usou.
func record_skill_rejection(team: String, reason: String) -> void:
	if role != "host":
		return
	_skill_rejection_seq += 1
	_skill_rejection = {
		"seq": _skill_rejection_seq,
		"team": team,
		"message": reason if reason != "" else "SKILL indisponível agora.",
	}
	game.status = str(_skill_rejection.get("message", ""))
## A CRUZ DE LUZ do soco da Penitência (ver penance_cross.gd).
func record_penance_cross(at: Vector2) -> void:
	if role != "host":
		return
	_vfx.append({"k": "pcross", "at": at})
## O selo +N do OURO DE ABATE (ver KillBounty.show_coin).
func record_kill_coin(at: Vector2, team: String, amount: int) -> void:
	if role != "host":
		return
	_vfx.append({"k": "kcoin", "at": at, "t": team, "n": amount})
func record_sfx(path: String, volume_db: float, bus: String) -> void:
	if role != "host" or path.is_empty() or _sfx.size() >= TUNING.max_sfx_per_snapshot:
		return
	_sfx.append({"p": path, "v": volume_db, "b": bus})
func flush_now() -> void:
	if role != "host":
		return
	var now := Time.get_ticks_msec()
	if _pacer != null and not _pacer.may_send(now, int(1000.0 / maxf(1.0, TUNING.snapshots_per_second))):
		return
	_last_send_ms = now
	_stream_once(now, false)
func host_stream(_frame_delta: float) -> void:
	if role != "host":
		return
	var interval_ms := int(1000.0 / maxf(1.0, TUNING.snapshots_per_second))
	if game.net_freeze_pulse != null and game.net_freeze_pulse.window_active():
		interval_ms = int(1000.0 / maxf(1.0, TUNING.freeze_snapshots_per_second))
	var now := Time.get_ticks_msec()
	if _last_send_ms >= 0 and now - _last_send_ms < interval_ms:
		return
	if _pacer != null and not _pacer.may_send(now, interval_ms):
		return
	_last_send_ms = now
	if _match_started_ms < 0:
		_match_started_ms = now
	_stream_once(now, TUNING.debug_log_stream_stats)
func _stream_once(now: int, logged: bool) -> void:
	var seq: int = _pacer.take_seq() if _pacer != null else 0
	var base: Dictionary = _pacer.baseline() if _pacer != null else {}
	var t0 := Time.get_ticks_usec() if logged else 0
	var full := build_snapshot()
	full["hms"] = now  # hora do host: o buffer do cliente desenha neste relógio
	var t1 := Time.get_ticks_usec() if logged else 0
	var packet := _delta.build_packet(full, seq, base)
	var t2 := Time.get_ticks_usec() if logged else 0
	if _pacer != null:
		_pacer.note_sent(seq, full, NetSnapshotDelta.troops_map(full), now)
	NetManager.send_snapshot(packet)
	if _watch_stream != null:
		_watch_stream.note(full, now)
	_measure_weight(packet)
	if not logged:
		return
	_log_stream(now, full, packet, t0, t1, t2, Time.get_ticks_usec())
func _measure_weight(packet: Dictionary) -> void:
	if not TUNING.debug_hud_net:
		return
	_weight_tick += 1
	if _weight_tick % _WEIGHT_EVERY != 0:
		return
	_weight_bytes = NetManager.last_snapshot_bytes
	_weight_top = NetStreamDebug.heaviest_keys(packet)
	_weight_troop = NetStreamDebug.heaviest_troop_fields(packet)
func _log_stream(now: int, full: Dictionary, packet: Dictionary, t0: int, t1: int, t2: int, t3: int) -> void:
	_stream_count += 1
	if _stream_count % maxi(1, TUNING.debug_log_stream_every_n) != 0:
		return
	var elapsed_s := float(now - _match_started_ms) / 1000.0
	print(
		"[net_lag] t=%.1fs beat=%d fps=%d troops=%d towers=%d build_us=%d delta_us=%d send_us=%d bytes=%d keyframe=%s | %s | %s" % [
			elapsed_s, game.beat, Engine.get_frames_per_second(),
			full.get("troops", []).size(), game.towers.size(),
			t1 - t0, t2 - t1, t3 - t2, NetManager.last_snapshot_bytes,
			str(bool(packet.get("is_keyframe", false))),
			NetStreamDebug.heaviest_keys(packet),
			NetStreamDebug.fusion_report(),
		]
	)
	if _pacer != null:
		print("[net_flow] %s" % _pacer.stats(int(1000.0 / maxf(1.0, TUNING.snapshots_per_second))))
func _capture_tower_fx() -> Dictionary:
	var out: Dictionary = {}
	for cell in game.tower_nodes:
		var node: Node = game.tower_nodes[cell]
		if node == null:
			continue
		var entry: Dictionary = {}
		_capture_fx_recursive(node, node, entry)
		if not entry.is_empty():
			out[cell] = entry
	return out
const _FX_SKIP_CLASSES := ["Area2D", "CollisionShape2D", "CollisionPolygon2D", "CollisionObject2D"]
func _capture_fx_recursive(root: Node, node: Node, out: Dictionary) -> void:
	for child in node.get_children():
		if child.get_class() in _FX_SKIP_CLASSES:
			continue
		if child is CanvasItem:
			var rel := str(root.get_path_to(child))
			var info: Dictionary = {"v": (child as CanvasItem).visible}
			if child is CPUParticles2D:
				info["e"] = (child as CPUParticles2D).emitting
			if child is AnimatedSprite2D and not child.has_meta("net_tower_anim_event_driven"):
				info["a"] = str((child as AnimatedSprite2D).animation)
			out[rel] = info
		_capture_fx_recursive(root, child, out)
func _apply_tower_fx(fx: Dictionary, force_all: bool = false) -> void:
	var dirty: Variant = _delta.take_dirty_sub("tower_fx")
	if not force_all and typeof(dirty) == TYPE_DICTIONARY:
		for cell in dirty:
			if fx.has(cell):
				_apply_tower_fx_cell(cell, fx[cell])
		return
	for cell in fx:
		_apply_tower_fx_cell(cell, fx[cell])
func _apply_tower_fx_cell(cell: Variant, raw_entry: Variant) -> void:
	var node: Node = game.tower_nodes.get(cell)
	if node == null or typeof(raw_entry) != TYPE_DICTIONARY:
		return
	var entry: Dictionary = raw_entry
	for rel in entry:
		var target := node.get_node_or_null(NodePath(str(rel)))
		if target == null:
			continue
		var info: Dictionary = entry[rel]
		if target is CanvasItem and info.has("v"):
			(target as CanvasItem).visible = bool(info.v)
		if target is CPUParticles2D and info.has("e"):
			(target as CPUParticles2D).emitting = bool(info.e)
		if target is AnimatedSprite2D and info.has("a"):
			var anim := str(info.get("a", ""))
			var sprite := target as AnimatedSprite2D
			if anim != "" and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(anim):
				if sprite.animation != anim or not sprite.is_playing():
					sprite.play(anim)
func build_snapshot() -> Dictionary:
	var troops_s: Array = []
	for troop in game.troops:
		if not troop.has("net_id"):
			troop["net_id"] = _net_seq
			_net_seq += 1
	for troop in game.troops:
		var ally: Variant = troop.get("blood_bond_ally")
		if typeof(ally) == TYPE_DICTIONARY and ally.has("net_id"):
			troop["blood_bond_id"] = int(ally["net_id"])
		elif troop.has("blood_bond_id"):
			troop.erase("blood_bond_id")
		# LINHA DE DUELO do cliente: o par viaja como id, SEMPRE escrito (0 = sem
		# par) — o cliente só copia chaves que chegam, nunca apaga.
		var duel: Variant = troop.get("duel_ref")
		troop["duel_id"] = int(duel.get("net_id", 0)) if typeof(duel) == TYPE_DICTIONARY else 0
		# LINHA DE ESCOLTA: o aliado guardado viaja do mesmo jeito (0 = ninguém).
		var plan: Variant = troop.get("_escort_plan")
		var ward: Variant = plan.get("ward") if typeof(plan) == TYPE_DICTIONARY else null
		troop["escort_id"] = int(ward.get("net_id", 0)) if typeof(ward) == TYPE_DICTIONARY else 0
		# ALVO DO ESQUELETO do Caixão elite: viaja como id (charge_target é _SKIP_KEYS).
		var charge: Variant = troop.get("charge_target")
		if typeof(charge) == TYPE_DICTIONARY:
			troop["charge_target_id"] = int(charge.get("net_id", 0))
		troops_s.append(_sanitize(troop))
	var vfx_cap: int = maxi(1, TUNING.max_vfx_per_snapshot)
	var vfx_out: Array = (_vfx.slice(0, vfx_cap) if _vfx.size() > vfx_cap else _vfx).duplicate(true)
	_vfx.clear()
	var sfx_out: Array = _sfx.duplicate(true)
	_sfx.clear()
	var reveal_left := 0.0
	var reveal_total := 0.0
	if game.reveal_active():
		reveal_left = maxf(0.0, float(game.reveal_until_ms - Time.get_ticks_msec()) / 1000.0)
		reveal_total = maxf(0.0, float(game.reveal_until_ms - game.reveal_started_ms) / 1000.0)
	var freeze_left := 0.0
	var freeze_total := 0.0
	if game.freeze_until_ms > 0:
		freeze_left = maxf(0.0, float(game.freeze_until_ms - Time.get_ticks_msec()) / 1000.0)
		freeze_total = maxf(0.0, float(game.freeze_until_ms - game.freeze_started_ms) / 1000.0)
	var snap := {
		"freeze_seconds_left": freeze_left,
		"freeze_total_seconds": freeze_total,
		"freeze_kind": game.freeze_kind,
		"freeze_seq": game.freeze_seq,
		"freeze_focus": game.freeze_focus,
		# A REVELAÇÃO DO BLEFE na cena parada ("ERA FEINT!", a risada de quem
		# mentiu, o retrato dos dois heróis) nunca tinha viajado: o cliente via
		# um cancelamento mudo. É a cena principal do blefe mordido — e desde
		# que a mentira endurece (ver FeintHardening) é ela que conta ao
		# mordedor por que a torre subiu.
		"freeze_bluff": game.freeze_bluff,
		"freeze_bluff_hero": game.freeze_bluff_hero,
		"freeze_interrupter_hero": game.freeze_interrupter_hero,
		"interrupt_dash": {} if game.interrupt_dash.is_empty() else _sanitize({
			"team": game.interrupt_dash.get("team", ""),
			"from": game.interrupt_dash.get("from", Vector2i.ZERO),
			"to": game.interrupt_dash.get("to", Vector2i.ZERO),
			"travel": game.interrupt_dash.get("travel", 0.3),
			"hold": game.interrupt_dash.get("hold", 0.0),
		}),
		"red_queued": not _pending_client_intent.is_empty(),
		"beat": game.beat,
		"decision_window_beat": game.turn_phase._last_decision_beat,
		"blue_portal_hit": game.blue_core_pulse_via_lane,
		"red_portal_hit": game.red_core_pulse_via_lane,
		"match_elapsed": game._match_elapsed_seconds(),
		"beat_left": game.beat_left,
		"reveal_seconds_left": reveal_left,
		"reveal_total_seconds": reveal_total,
		"reveal_entries": _sanitize(game.reveal_entries),
		"combat_intro_entries": _sanitize(game.combat_intro_entries),
		"sfx": sfx_out,
		"animation_clock": game.animation_clock,
		"skill_rejection": _sanitize(_skill_rejection),
		"comeback": {
			"a": game.comeback_lane_system.active,
			"n": game.comeback_lane_system.open_north,
			"p": game.comeback_lane_system.phase,
		},
		"tz": game.turn_zero_system.net_state() if game.turn_zero_system != null else {},
		"blackout_turns_left": game.blackout_turns_left,
		"arcane_blackout_beats": game.arcane_blackout_beats,
		"arcane_blackout_total_beats": game.arcane_blackout_total_beats,
		"blackout_immune_team": game.blackout_immune_team,
		"map_event": _sanitize(game.map_event),
		"event_stage": [
			game.event_stage.kind, game.event_stage.phase,
			game.event_stage.cell.x, game.event_stage.cell.y,
		],
		"map_event_next_beat": game.map_event_next_beat,
		"event_grab": _sanitize(game.event_grab),
		"anthem_dance_band": _sanitize(game.anthem_dance_band),
		# PREPARAR: do azul vai só "tem preparo", nunca O QUÊ (ver HeroPrepare.net_state).
		"hero_prepare": game.hero_prepare.net_state() if game.hero_prepare != null else {},
		"attribute_cell_next_beat": game.attribute_cell_next_beat,
		"attribute_cell_order": game.attribute_cell_order,
		"attribute_cell_stage": game.attribute_cell_stage,
		"capture_contest": _sanitize(game.capture_contest),
		"blue_contest_bid": game.blue_contest_bid,
		"red_contest_bid": game.red_contest_bid,
		"contest_bid_pulse_left": game.contest_bid_pulse_left,
		"auction_payout": _sanitize(game.auction_payout),
		"dual_confirm_kind": game.dual_confirm_kind,
		"dual_confirm_blue_ok": game.dual_confirm_blue_ok,
		"dual_confirm_red_ok": game.dual_confirm_red_ok,
		"dual_confirm_seconds_left": (
			maxf(0.0, float(game.dual_confirm_deadline_ms - Time.get_ticks_msec()) / 1000.0)
			if game.dual_confirm_deadline_ms > 0 else 0.0
		),
		"cancel_marks": _sanitize(game.cancel_marks),
		"host_ms": Time.get_ticks_msec(),
		"floating_alerts": _sanitize(game.floating_alerts),
		"hero_taunts": _sanitize(game.hero_taunts),
		"world_taunts": _sanitize(game.world_taunts),
		"vfx": vfx_out,
		# DEIXA DO CAÇA-NÍQUEL (ver arcane_feint_match.cue_gold_reel): dois
		# contadores. Sem eles o rolo de ouro e o tilintar só aconteciam no
		# host — e desde que a obra endurecida é PAGA no golpe (ver
		# FeintHardening) esse som é metade da regra que o blefador precisa ver.
		"gold_cue_blue": int(game.gold_reel_cue.get("blue", 0)),
		"gold_cue_red": int(game.gold_reel_cue.get("red", 0)),
		"blue_gold": game.blue_gold,
		"red_gold": game.red_gold,
		"anthem_cost": game.ANTHEM_COST,
		"blue_core": game.blue_core,
		"red_core": game.red_core,
		"blue_cell": game.blue_cell,
		"red_cell": game.red_cell,
		"blue_path": _sanitize(game.blue_path),
		"red_path": _sanitize(game.red_path),
		"status": game.status,
		"game_over": game.game_over,
		"surrender_team": game.surrender_team,
		"surrender_reason": game.surrender_reason,
		"red_hero_ultimate_used": game.red_hero_ultimate_used,
		"blue_hero_ultimate_armed": game.blue_hero_ultimate_armed,
		"red_hero_ultimate_armed": game.red_hero_ultimate_armed,
		"hero_ultimate_tower_locks": _sanitize(game.hero_ultimate_tower_locks),
		"hero_animation": _sanitize(game.hero_animation),
		"hero_buff": _sanitize(game.hero_buff),
		"blue_active": _sanitize(game.blue_active),
		"red_active": _sanitize(game.red_active),
		"blue_project": _sanitize(game.blue_project),
		"red_project": _sanitize(game.red_project),
		"blue_paused_project": _sanitize(game.blue_paused_project),
		"red_paused_project": _sanitize(game.red_paused_project),
		"towers": _sanitize(game.towers),
		"tower_levels": _sanitize(game.tower_levels),
		"first_blue_tower_cell": game.first_blue_tower_cell,
		"first_red_tower_cell": game.first_red_tower_cell,
		"tower_archetypes": _sanitize(game.tower_archetypes),
		# A FILEIRA QUE CADA TORRE ALIMENTA (2026-09-14): sem ela o cliente caía no
		# fallback de MarchBand.feeder_row_of e o halo da faixa mostrava a grid
		# errada — a âncora de toda torre é a fileira de dentro da zona. Só muda
		# quando uma torre fica pronta, então o delta não paga nada por quadro.
		"tower_feeder_row": _sanitize(game.tower_feeder_row),
		"tower_variants": _sanitize(game.tower_variants),
		"tower_aims": _sanitize(game.tower_aims),
		"captured_towers": _sanitize(game.captured_towers),
		"disabled_towers": _sanitize(game.disabled_towers),
		"disabled_tower_span": _sanitize(game.disabled_tower_span),
		"capture_immune_towers": _sanitize(game.capture_immune_towers),
		"tower_footprint_owner": _sanitize(game.tower_footprint_owner),
		"hero_ultimate_active": _sanitize(game.hero_ultimate_active),
		"tower_fx": _tower_fx_snapshot(),
		"troops": troops_s,
		# Corpos removidos da lógica continuam visíveis durante a animação de
		# morte. Sem este campo, o cliente libera o sprite assim que recebe a
		# remoção da tropa e nunca chega a desenhar o cadáver.
		"fallen_troops": _sanitize(game.fallen_troops),
	}
	# PARTIDA DE ENSINO (2026-09-09) — a ETAPA CRUA da aula do novato viaja pro
	# veterano, que a traduz em placa do lado dele (ver
	# scripts/ui/first_match/opponent_coach.gd). CRUA de propósito: os `wait_*`
	# não desenham nada na tela do novato, mas "wait_bite" é exatamente o
	# momento em que o host obriga a mordida do blefe — é a hora em que o
	# veterano mais precisa de uma explicação. Uma string curta por retrato; o
	# delta (net_snapshot_delta) só a manda quando ela muda.
	if TeachingPuppet.is_teaching_host(game) and game.first_match_coach != null:
		snap["coach_stage"] = game.first_match_coach.raw_stage()
	snap.merge(game.interrupt_charges.net_state())
	snap.merge(game.decision_bank.net_state())
	snap.merge(game.combat_phase.net_state())
	if game.hero_skills != null:
		snap.merge(game.hero_skills.final_stretch.net_state())
	snap.merge(game.wave_hold.net_state())
	snap.merge(game.speed2x_vote.net_state())
	snap.merge(game.war_hero.net_state())
	snap.merge(game.tower_march.net_state())
	snap.merge(game.hero_stun.net_state())
	snap.merge(game.bluff_record.net_state())
	if game.hero_field != null:
		snap.merge(game.hero_field.net_state())
	if game.hero_mana != null:
		snap.merge(game.hero_mana.net_state())
	if game.hero_home_task != null:
		snap.merge(game.hero_home_task.net_state())
	if game.hero_xp != null:
		snap.merge(game.hero_xp.net_state())
	# ULT GRÁTIS do nv4 (10-01): quantos cada lado já gastou (a carta do cliente escreve GRÁTIS).
	if game.hero_ultimate_system != null and game.hero_ultimate_system.gift != null:
		snap.merge(game.hero_ultimate_system.gift.net_state())
	# HERÓI ATACA TORRE: vida/escudo das torres e quem está batendo (ver tower_assault.gd).
	if game.tower_assault != null:
		snap.merge(game.tower_health.net_state())
		snap.merge(game.tower_assault.net_state())
	if game.ult_chest != null:
		snap.merge(game.ult_chest.net_state())
	return snap
func _tower_fx_snapshot() -> Dictionary:
	_tower_fx_tick += 1
	if _tower_fx_tick % maxi(1, TUNING.tower_fx_stride) == 0 or _tower_fx_cache.is_empty():
		_tower_fx_cache = _sanitize(_capture_tower_fx())
	return _tower_fx_cache
func _sanitize(value: Variant, depth: int = 0) -> Variant:
	var t := typeof(value)
	if t == TYPE_FLOAT:
		return _quantize(value)
	if t == TYPE_VECTOR2:
		var v: Vector2 = value
		return Vector2(_quantize(v.x), _quantize(v.y))
	if t in _PLAIN_TYPES:
		return value
	if depth >= _MAX_SANITIZE_DEPTH:
		return null
	if t == TYPE_ARRAY:
		var out: Array = []
		for item in value:
			out.append(_sanitize(item, depth + 1))
		return out
	if t == TYPE_DICTIONARY:
		var out: Dictionary = {}
		for key in value:
			if str(key) in _SKIP_KEYS:
				continue
			var sk: Variant = _sanitize(key, depth + 1)
			var sv: Variant = _sanitize(value[key], depth + 1)
			if sv == null and typeof(value[key]) not in _PLAIN_TYPES:
				continue
			out[sk] = sv
		return out
	return null
func _quantize(value: float) -> float:
	if TUNING.float_quantum <= 0.0:
		return value
	var scale := 1.0 / TUNING.float_quantum
	return round(value * scale) / scale
func _on_snapshot_received(packet: Dictionary) -> void:
	if role != "client":
		return
	if not _delta.can_apply(packet):
		_snap_rejected += 1
		NetManager.send_snapshot_ack(_delta.client_seq)
		NetManager.request_watch_keyframe()  # só a plateia pede (perdeu o fio)
		return
	_latest = _delta.apply_packet(packet, _latest, _client_latest_troops)
	_have_snapshot = true
	_fresh_snapshot = true
	_last_applied_ms = Time.get_ticks_msec()
	_troop_buffer.note_packet(int(_latest.get("hms", -1)), _client_latest_troops, _last_applied_ms)
	_queue_fx(_pending_vfx, _latest.get("vfx", []), TUNING.max_vfx_per_snapshot)
	_queue_fx(_pending_sfx, _latest.get("sfx", []), TUNING.max_sfx_per_snapshot)
	_applied_window += 1
	if _applied_window_ms < 0:
		_applied_window_ms = _last_applied_ms
	elif _last_applied_ms - _applied_window_ms >= 1000:
		_applied_rate = _applied_window
		_applied_window = 0
		_applied_window_ms = _last_applied_ms
	NetManager.send_snapshot_ack(_delta.client_seq)
## Junta os efeitos deste retrato na fila do quadro; teto de 3 retratos por quadro.
func _queue_fx(queue: Array, list: Variant, per_snapshot: int) -> void:
	if typeof(list) != TYPE_ARRAY:
		return
	queue.append_array(list)
	var cap: int = maxi(1, per_snapshot) * 3
	if queue.size() > cap:
		queue.assign(queue.slice(queue.size() - cap))
func _on_snapshot_ack(seq: int) -> void:
	if role != "host" or _pacer == null:
		return
	_pacer.note_ack(seq, Time.get_ticks_msec())
func debug_hud_line() -> String:
	if not TUNING.debug_hud_net or role == "off":
		return ""
	if role == "host":
		if _pacer == null:
			return ""
		var line := "NET host  " + _pacer.stats(int(1000.0 / maxf(1.0, TUNING.snapshots_per_second)))
		if _weight_bytes > 0:
			line += "\nNET peso  %dB  %s  tropas=%d" % [
				_weight_bytes, _weight_top, game.troops.size(),
			]
			if not _weight_troop.is_empty():
				line += "\nNET tropa  " + _weight_troop
		return line
	var age := -1 if _last_applied_ms < 0 else Time.get_ticks_msec() - _last_applied_ms
	var bodies := 0
	for troop in game.troops:
		var nodes: Array = troop.get("visual_nodes", [])
		if not nodes.is_empty() and nodes[0] != null:
			bodies += 1
	var wire: int = (_latest.get("troops", []) as Array).size()
	return "NET cliente  %d retratos/s  idade=%dms seq=%d rec=%d  retrato=%d tropas=%d corpos=%d\nNET buffer  intervalo=%.0fms chegada=+%.0fms atraso=%.0f/%.0fms aplicar=%.1fms%s" % [
		_applied_rate, age, _delta.client_seq, _snap_rejected,
		wire, game.troops.size(), bodies,
		_troop_buffer.gap_ms, _troop_buffer.late_ms,
		_troop_buffer.delay_ms(), _troop_buffer.target_delay_ms(),
		_apply_us_peak / 1000.0,
		"" if TUNING.interp_buffer_enabled else "  (DESLIGADO)",
	]
	if TUNING.debug_log_dual_confirm:
		_debug_count_snapshot()
var _debug_snap_count := 0
var _debug_snap_window_ms := 0
var _debug_last_kind := ""
func _debug_count_snapshot() -> void:
	var now := Time.get_ticks_msec()
	if _debug_snap_window_ms == 0:
		_debug_snap_window_ms = now
	_debug_snap_count += 1
	if now - _debug_snap_window_ms < 1000:
		return
	var kind := str(_latest.get("dual_confirm_kind", ""))
	if not kind.is_empty() or kind != _debug_last_kind:
		print("[dual] CLIENTE retratos/s=%d kind=%s ouro=%d/%d t=%d" % [
			_debug_snap_count, kind if not kind.is_empty() else "(nenhum)",
			int(_latest.get("blue_gold", -1)), int(_latest.get("red_gold", -1)), now,
		])
	_debug_last_kind = kind
	_debug_snap_count = 0
	_debug_snap_window_ms = now
func client_process(delta: float) -> void:
	if not game.hero_ultimate_active.is_empty():
		var hold_ms := int(delta * 1000.0)
		if hold_ms > 0:
			if game.reveal_started_ms > 0:
				game.reveal_started_ms += hold_ms
			if game.reveal_until_ms > 0:
				game.reveal_until_ms += hold_ms
	if _fresh_snapshot:
		_fresh_snapshot = false
		var t0 := Time.get_ticks_usec()
		_apply_snapshot(_latest)
		var vfx := _pending_vfx
		var sfx := _pending_sfx
		_pending_vfx = []
		_pending_sfx = []
		_replay_vfx(vfx)
		_replay_sfx(sfx)
		_sync_map_event_marker_hide()
		_apply_us_peak = maxf(float(Time.get_ticks_usec() - t0), _apply_us_peak * 0.95)
	elif _have_snapshot:
		for alert in game.floating_alerts:
			alert.age -= delta
		game.floating_alerts = game.floating_alerts.filter(func(a): return a.age > 0.0)
	if not _client_world_frozen():
		game.animation_clock += delta * clampf(1.0 + _clock_error * CLOCK_CATCHUP_GAIN, CLOCK_RATE_MIN, CLOCK_RATE_MAX)
		game._update_animation_state(delta)
		_interpolate_troop_positions(delta)
		_charge_ghosts.tick(game, _client_troops_by_id, delta)
	elif game.freeze_kind == "reveal":
		game.animation_clock += delta * clampf(1.0 + _clock_error * CLOCK_CATCHUP_GAIN, CLOCK_RATE_MIN, CLOCK_RATE_MAX)
	game.troop_system._sync_troop_visuals()
	game.tower_march.tick(delta)
	# Corpo do herói em cima da tropa dele, igual ao host (2026-09-22): sem
	# este tick a cena dele ficava CONGELADA no ponto de entrada e nunca saía
	# de campo. ver docs/notas/heroes__hero_lane_unit.md#cliente
	game.hero_lane_unit.tick(delta)
	# As skills também mantêm efeitos visuais no cliente (círculo do Chamado,
	# aura do Tambor e marcas de Encanto/Fusão); a lógica de jogo delas continua
	# sendo somente do host, protegida pelos ramos `is_client()` de cada módulo.
	if game.hero_skills != null:
		game.hero_skills.tick(delta)
	for troop in game.troops:
		if troop.has("weapon_rack"):
			TroopWeaponRackNet.sync_client(game, troop)
	game.ritual_system._sync_cast_rings()
	game.ritual_system._sync_tower_grow_previews()
	game.ritual_system._sync_route_markers()
	game.ritual_system._sync_cast_loop_audio()
	game.ritual_system._update_cancel_marks()
	EventGrab.sync_visuals(game)
	game.hero_anthem_system.sync_band()
	game.match_ui._update_event_dim_and_zoom()
	game.tower_system._update_tower_ghost()
	if game.tower_health != null:
		game.tower_health.client_visual_tick(delta)
	game.tower_system._update_disabled_tower_fx()
	game.comeback_lane_system.client_tick()
	game.match_ui._sync_client_dual_confirm()
	game.hero_ultimate_system.stage_process()
	game.hero_ultimate_system.client_advance_clock(delta)
	game.blue_core_pulse_left = maxf(game.blue_core_pulse_left - delta, 0.0)
	game.red_core_pulse_left = maxf(game.red_core_pulse_left - delta, 0.0)
	game.blue_core_pulse_via_lane = maxf(game.blue_core_pulse_via_lane - delta, 0.0)
	game.red_core_pulse_via_lane = maxf(game.red_core_pulse_via_lane - delta, 0.0)
	game.blue_core_pulse_heat = maxf(game.blue_core_pulse_heat - game.CORE_PULSE_HEAT_DECAY * delta, 0.0)
	game.red_core_pulse_heat = maxf(game.red_core_pulse_heat - game.CORE_PULSE_HEAT_DECAY * delta, 0.0)
	game.match_ui._update_ui()
	if game.tower_assault != null:
		game.tower_assault.client_visual_tick()
	game._redraw_world()
var _clock_error := 0.0
const CLOCK_RESYNC_JUMP := 0.75
const CLOCK_CATCHUP_GAIN := 0.5
const CLOCK_RATE_MIN := 0.9
const CLOCK_RATE_MAX := 1.1
func _sync_animation_clock(host_clock: float) -> void:
	var error: float = host_clock - float(game.animation_clock)
	if absf(error) >= CLOCK_RESYNC_JUMP:
		game.animation_clock = host_clock
		_clock_error = 0.0
		return
	_clock_error = error


## Desenha cada tropa no relógio do HOST, atrasado, entre as duas amostras que
## cercam o instante (ver net_troop_buffer.gd). ver docs/notas/net__net_match.md#jitter-buffer
func _interpolate_troop_positions(delta: float) -> void:
	if not TUNING.interp_buffer_enabled:
		_interpolate_troop_positions_chase(delta)
		return
	var render_ms: float = _troop_buffer.advance(Time.get_ticks_msec())
	for troop in game.troops:
		if not _troop_buffer.apply(troop, int(troop.get("net_id", 0)), render_ms):
			continue
		# A posição da rede é apenas suavizada; a invariável local continua
		# sendo a coleira da faixa (ver TroopBandLock).
		TroopBandLock.apply(game, game.troop_system, troop)


## O ALCANCE EXPONENCIAL ANTIGO (corre atrás do último retrato recebido).
## Fica atrás de `interp_buffer_enabled` pra dar pra comparar os dois no
## celular sem reexportar — ver net_match_tuning.gd#jitter-buffer.
func _interpolate_troop_positions_chase(delta: float) -> void:
	var factor := clampf(delta * maxf(1.0, TUNING.snapshots_per_second), 0.0, 1.0)
	for troop in game.troops:
		if troop.has("_net_x"):
			troop["x"] = lerpf(float(troop.get("x", 0.0)), float(troop["_net_x"]), factor)
		if troop.has("_net_offset"):
			troop["wide_offset"] = lerpf(float(troop.get("wide_offset", 0.5)), float(troop["_net_offset"]), factor)
		# O retrato recebido não pode furar a grid escolhida no nascimento. A
		# posição da rede é apenas suavizada; a invariável local continua sendo a
		# coleira da faixa.
		TroopBandLock.apply(game, game.troop_system, troop)
		# CORREDOR da faixa (ver TroopRunnerRoute): a altura dele é route_row, e
		# as pernas do flanco são VERTICAIS — sem suavizar aqui o corredor
		# subiria aos saltos, um por retrato.
		if troop.has("_net_charge_row"):
			troop["charge_row"] = lerpf(float(troop.get("charge_row", 0.0)), float(troop["_net_charge_row"]), factor)
		elif troop.has("_net_route_row"):
			troop[TroopRunnerRoute.ROW] = lerpf(float(troop.get(TroopRunnerRoute.ROW, 0.0)), float(troop["_net_route_row"]), factor)
func _replay_sfx(list: Array) -> void:
	if role != "client":
		return
	for ev in list:
		if typeof(ev) != TYPE_DICTIONARY:
			continue
		AudioManager.play_networked(str(ev.get("p", "")), float(ev.get("v", 0.0)), str(ev.get("b", "SFX")))
func _replay_vfx(list: Array) -> void:
	if role != "client":
		return
	_vfx_replay.replay(game, list)
func _sync_map_event_marker_hide() -> void:
	if game.map_event_system == null:
		return
	if not game.map_event.is_empty():
		return
	if game.map_event_system.marker_node == null and game.map_event_system.spotlight.node == null:
		return
	if game.map_event_system.is_grant_flash_active():
		return
	game.map_event_system._hide_marker()
func _apply_snapshot(snap: Dictionary) -> void:
	# PARTIDA DE ENSINO: a etapa da aula do host acende a placa do veterano.
	# Cosmético — não toca em regra nenhuma daqui pra baixo.
	if game.opponent_coach != null:
		game.opponent_coach.set_remote_stage(str(snap.get("coach_stage", "")))
	game.beat = int(snap.get("beat", game.beat))
	if game.economy != null:
		game.economy.apply_to_beat(game.beat)
	if game.order_sealed and not bool(snap.get("red_queued", false)) and game.beat != _client_queued_beat:
		game.queued_order = {}
		game.order_sealed = false
	game.beat_left = float(snap.get("beat_left", game.beat_left))
	_sync_animation_clock(float(snap.get("animation_clock", game.animation_clock)))
	game.gold_reel_cue["blue"] = int(snap.get("gold_cue_blue", game.gold_reel_cue.get("blue", 0)))
	game.gold_reel_cue["red"] = int(snap.get("gold_cue_red", game.gold_reel_cue.get("red", 0)))
	game.blue_gold = int(snap.get("blue_gold", 0))
	game.red_gold = int(snap.get("red_gold", 0))
	game.ANTHEM_COST = int(snap.get("anthem_cost", game.ANTHEM_COST))
	game.interrupt_charges.load_net_state(snap)
	game.decision_bank.load_net_state(snap)
	game.combat_phase.load_net_state(snap)
	if game.hero_skills != null:
		game.hero_skills.final_stretch.load_net_state(snap)
	game.wave_hold.load_net_state(snap)
	game.speed2x_vote.load_net_state(snap)
	game.war_hero.load_net_state(snap)
	game.tower_march.load_net_state(snap)
	game.hero_stun.load_net_state(snap)
	game.bluff_record.load_net_state(snap)
	if game.hero_field != null:
		game.hero_field.load_net_state(snap)
	if game.hero_mana != null:
		game.hero_mana.load_net_state(snap)
	if game.hero_home_task != null:
		game.hero_home_task.load_net_state(snap)
	if game.hero_xp != null:
		game.hero_xp.load_net_state(snap)
	if game.hero_ultimate_system != null and game.hero_ultimate_system.gift != null:
		game.hero_ultimate_system.gift.load_net_state(snap)
	if game.tower_assault != null:
		game.tower_health.load_net_state(snap)
		game.tower_assault.load_net_state(snap)
	if game.ult_chest != null:
		game.ult_chest.load_net_state(snap)
	var new_blue_core: int = int(snap.get("blue_core", game.blue_core))
	var new_red_core: int = int(snap.get("red_core", game.red_core))
	if _client_prev_blue_core >= 0 and new_blue_core < _client_prev_blue_core:
		game._pulse_core("blue", _client_prev_blue_core - new_blue_core, float(snap.get("blue_portal_hit", 0.0)) > 0.0)
	if _client_prev_red_core >= 0 and new_red_core < _client_prev_red_core:
		game._pulse_core("red", _client_prev_red_core - new_red_core, float(snap.get("red_portal_hit", 0.0)) > 0.0)
	_client_prev_blue_core = new_blue_core
	_client_prev_red_core = new_red_core
	game.blue_core = new_blue_core
	game.red_core = new_red_core
	game.blue_cell = snap.get("blue_cell", game.blue_cell)
	game.red_cell = snap.get("red_cell", game.red_cell)
	game.blue_path = _as_cell_array(snap.get("blue_path", []))
	game.red_path = _as_cell_array(snap.get("red_path", []))
	game.status = str(snap.get("status", game.status))
	var was_game_over: bool = game.game_over
	game.surrender_team = str(snap.get("surrender_team", game.surrender_team))
	game.surrender_reason = str(snap.get("surrender_reason", game.surrender_reason))
	game.game_over = bool(snap.get("game_over", false))
	game.red_hero_ultimate_used = bool(snap.get("red_hero_ultimate_used", game.red_hero_ultimate_used))
	game.blue_hero_ultimate_armed = bool(snap.get("blue_hero_ultimate_armed", game.blue_hero_ultimate_armed))
	game.red_hero_ultimate_armed = bool(snap.get("red_hero_ultimate_armed", game.red_hero_ultimate_armed))
	game.hero_ultimate_tower_locks = snap.get("hero_ultimate_tower_locks", game.hero_ultimate_tower_locks)
	if game.game_over and not was_game_over:
		CoreDeath.play(game, game.blue_core > game.red_core, game.blue_core == game.red_core)
	if game.turn_zero_system != null:
		game.turn_zero_system.apply_net(snap.get("tz", {}))
	game.blackout_turns_left = int(snap.get("blackout_turns_left", game.blackout_turns_left))
	game.arcane_blackout_beats = int(snap.get("arcane_blackout_beats", game.arcane_blackout_beats))
	game.arcane_blackout_total_beats = int(snap.get("arcane_blackout_total_beats", game.arcane_blackout_total_beats))
	game.blackout_immune_team = str(snap.get("blackout_immune_team", game.blackout_immune_team))
	game.hero_animation = snap.get("hero_animation", game.hero_animation)
	game.hero_buff = snap.get("hero_buff", game.hero_buff)
	game.blue_active = snap.get("blue_active", {})
	game.red_active = snap.get("red_active", {})
	game.blue_project = snap.get("blue_project", {})
	game.red_project = snap.get("red_project", {})
	game.blue_paused_project = snap.get("blue_paused_project", {})
	game.red_paused_project = snap.get("red_paused_project", {})
	game.towers = snap.get("towers", game.towers)
	game.tower_levels = snap.get("tower_levels", game.tower_levels)
	game.first_blue_tower_cell = snap.get("first_blue_tower_cell", game.first_blue_tower_cell)
	game.first_red_tower_cell = snap.get("first_red_tower_cell", game.first_red_tower_cell)
	game.tower_archetypes = snap.get("tower_archetypes", game.tower_archetypes)
	game.tower_feeder_row = snap.get("tower_feeder_row", game.tower_feeder_row)
	game.tower_variants = snap.get("tower_variants", game.tower_variants)
	game.tower_aims = snap.get("tower_aims", game.tower_aims)
	game.captured_towers = snap.get("captured_towers", {})
	game.disabled_towers = snap.get("disabled_towers", {})
	game.disabled_tower_span = snap.get("disabled_tower_span", {})
	game.capture_immune_towers = snap.get("capture_immune_towers", game.capture_immune_towers)
	game.tower_footprint_owner = snap.get("tower_footprint_owner", game.tower_footprint_owner)
	_clear_client_tower_preview_if_resolved()
	_apply_hero_ultimate(snap)
	var tower_signature: Array = [game.towers.hash(), game.tower_levels.hash(), game.tower_variants.hash()]
	var towers_rebuilt: bool = tower_signature != _tower_signature
	_tower_signature = tower_signature
	game.tower_system._sync_tower_nodes()
	_apply_tower_fx(snap.get("tower_fx", {}), towers_rebuilt)
	if game.tower_ghost_confirmed:
		var mine: String = game._local_build_team()
		var my_proj: Dictionary = game.red_project if mine == "red" else game.blue_project
		var my_act: Dictionary = game.red_active if mine == "red" else game.blue_active
		if str(my_proj.get("type", "")) in ["tower", "feint"] or str(my_act.get("type", "")) in ["tower", "feint"]:
			game.tower_system._clear_tower_ghost()
			_ghost_grace = 0
		else:
			_ghost_grace += 1
			if _ghost_grace > 90:
				game.tower_system._clear_tower_ghost()
				_ghost_grace = 0
	_reconcile_troops(snap.get("troops", []))
	_apply_skill_rejection(snap.get("skill_rejection", {}))
	# Usa os mesmos instantes `started` e `animation_clock` do host para que a
	# animação de morte no cliente acompanhe a partida e expire junto do cadáver.
	game.fallen_troops = _as_dictionary_array(snap.get("fallen_troops", []))
	var comeback: Dictionary = snap.get("comeback", {})
	# O aviso (fase ANNOUNCE) chega ANTES de a faixa abrir: o lado precisa
	# estar certo já na janela, não só em open_from_host.
	if int(comeback.get("p", 0)) >= ComebackLaneSystem.PHASE_ANNOUNCE and not game.comeback_lane_system.active:
		game.comeback_lane_system.mirror_side(bool(comeback.get("n", false)))
	if bool(comeback.get("a", false)) and not game.comeback_lane_system.active:
		game.comeback_lane_system.open_from_host(
			bool(comeback.get("n", false)), int(comeback.get("p", 3))
		)
	game.map_event = snap.get("map_event", {})
	var stage: Array = snap.get("event_stage", [])
	if stage.size() >= 4:
		game.event_stage.apply_net(str(stage[0]), str(stage[1]), Vector2i(int(stage[2]), int(stage[3])))
	game.event_grab = snap.get("event_grab", {})
	game.anthem_dance_band = snap.get("anthem_dance_band", {})
	if game.hero_prepare != null:
		game.hero_prepare.load_net_state(snap.get("hero_prepare", {}))
	game.map_event_next_beat = int(snap.get("map_event_next_beat", 0))
	game.attribute_cell_next_beat = int(snap.get("attribute_cell_next_beat", 0))
	game.attribute_cell_order = snap.get("attribute_cell_order", game.attribute_cell_order)
	game.attribute_cell_stage = int(snap.get("attribute_cell_stage", game.attribute_cell_stage))
	game.capture_contest = snap.get("capture_contest", {})
	game.blue_contest_bid = int(snap.get("blue_contest_bid", 0))
	game.red_contest_bid = int(snap.get("red_contest_bid", 0))
	game.contest_bid_pulse_left = float(snap.get("contest_bid_pulse_left", 0.0))
	game.auction_payout = snap.get("auction_payout", {})
	_apply_dual_confirm(snap)
	_apply_cancel_marks(snap)
	game.floating_alerts.assign(snap.get("floating_alerts", []))
	game.hero_taunts.assign(snap.get("hero_taunts", []))
	game.world_taunts.assign(snap.get("world_taunts", []))
	_apply_match_clock(snap)
	game.reveal_entries.assign(snap.get("reveal_entries", []))
	game.combat_intro_entries.assign(snap.get("combat_intro_entries", []))
	_apply_reveal_window(
		float(snap.get("reveal_seconds_left", 0.0)),
		float(snap.get("reveal_total_seconds", 0.0))
	)
	if game.turn_phase != null:
		game.turn_phase._last_decision_beat = maxi(
			int(game.turn_phase._last_decision_beat),
			int(snap.get("decision_window_beat", game.turn_phase._last_decision_beat))
		)
	_apply_freeze_window(snap)
	if game.map_event_system != null and not game.map_event.is_empty() and not game.map_event.has("won_by"):
		if game.map_event_system.marker_node == null:
			game.map_event_system._show_marker(game.map_event.get("cell", game.map_event_system.event_cell()))
	elif game.map_event_system != null and game.map_event.has("won_by") \
		and (game.map_event_system.marker_node != null or game.map_event_system.spotlight.node != null):
		game.map_event_system._hide_marker()


## A prévia local do cliente não viaja no retrato. Quando o host inicia a
## construção (ou a torre já aparece no tabuleiro), a ordem foi resolvida e o
## selo não pode continuar preso até a próxima virada.
## Desde 2026-10-01 vale também pra EVOLUIR/CAPTURAR/ENVIAR: presa, a reserva
## descontava o ouro DUAS vezes no painel. ver docs/notas/ui__gold_flow_fx.md#online
const _PREVIEW_CLEAR_TYPES := ["tower", "upgrade", "capture", "send"]

func _clear_client_tower_preview_if_resolved() -> void:
	if role != "client" or not game.order_sealed or game.queued_order.is_empty():
		return
	var order: Dictionary = game.queued_order
	var order_type: String = str(order.get("type", ""))
	if TowerSell.refuse_order_during_attack(game, order, game._local_build_team()):
		game.queued_order = {}
		game.order_sealed = false
		_client_queued_beat = -1
		return
	if order_type not in _PREVIEW_CLEAR_TYPES:
		return
	var target: Vector2i = order.get("target", Vector2i(-1, -1))
	var team: String = game._local_build_team()
	var active: Dictionary = game.red_active if team == "red" else game.blue_active
	var project: Dictionary = game.red_project if team == "red" else game.blue_project
	var started: bool = false
	for state in [active, project]:
		if str(state.get("type", "")) == order_type \
				and state.get("target", Vector2i(-2, -2)) == target:
			started = true
			break
	var built: bool = order_type == "tower" and game.towers.get(target, "") == team
	if started or built:
		game.queued_order = {}
		game.order_sealed = false
		_client_queued_beat = -1


func _apply_skill_rejection(raw: Variant) -> void:
	if role != "client" or typeof(raw) != TYPE_DICTIONARY:
		return
	var result: Dictionary = raw
	var seq := int(result.get("seq", 0))
	if seq <= _client_skill_rejection_seq:
		return
	if str(result.get("team", "")) != game._local_build_team():
		_client_skill_rejection_seq = seq
		return
	if game.board_ring == null:
		return
	if game.board_ring.skill_button == null:
		return
	_client_skill_rejection_seq = seq
	game.board_ring.skill_button.network_rejected(str(result.get("message", "")))


const CLIENT_ULT_PUNCH := 3.0
var _client_ult_hero := ""
var _client_ult_index := -1
var _client_ult_phase := ""
var _client_ult_tick := -1
const CLIENT_ULT_WATCHDOG_SECONDS := 12.0
var _client_ult_deadline_ms := 0
func _force_end_hero_ultimate() -> void:
	if not game.hero_ultimate_active.is_empty():
		game.hero_ultimate_system.stage.close()
	game.hero_ultimate_active = {}
	_client_ult_hero = ""
	_client_ult_index = -1
	_client_ult_phase = ""
	_client_ult_tick = -1
	_client_ult_deadline_ms = 0
func _apply_hero_ultimate(snap: Dictionary) -> void:
	var incoming: Dictionary = snap.get("hero_ultimate_active", {})
	if incoming.is_empty():
		_force_end_hero_ultimate()
		return
	var hero_id := str(incoming.get("hero", ""))
	var index := int(incoming.get("ultimate_index", 0))
	var phase := str(incoming.get("phase", "entry"))
	var tick := int(incoming.get("tick", 0))
	var is_new := hero_id != _client_ult_hero or index != _client_ult_index
	if is_new:
		_client_ult_deadline_ms = Time.get_ticks_msec() + int(CLIENT_ULT_WATCHDOG_SECONDS * 1000.0)
	elif Time.get_ticks_msec() >= _client_ult_deadline_ms:
		_force_end_hero_ultimate()
		return
	var recipe = null if is_new else game.hero_ultimate_active.get("recipe")
	if recipe == null:
		recipe = HeroUltimates.script_for(hero_id, index).new()
	incoming["recipe"] = recipe
	game.hero_ultimate_active = incoming
	var stage: HeroUltimateStage = game.hero_ultimate_system.stage
	if is_new:
		stage.open(
			HeroUltimates.name_for(hero_id, index),
			HeroUltimates.band_color(hero_id, index),
			HeroUltimateFx.hero_pos(game, incoming),
			hero_id,
			float(incoming.get("entry_seconds", 0.0))
		)
	elif phase == "strike" and _client_ult_phase == "entry":
		stage.settle()
	if phase == "strike":
		stage.set_focus(HeroUltimateFx.hero_pos(game, incoming))
		if tick > _client_ult_tick:
			stage.punch(CLIENT_ULT_PUNCH)
	_client_ult_hero = hero_id
	_client_ult_index = index
	_client_ult_phase = phase
	_client_ult_tick = tick
func _apply_dual_confirm(snap: Dictionary) -> void:
	game.dual_confirm_blue_ok = bool(snap.get("dual_confirm_blue_ok", false))
	game.dual_confirm_red_ok = bool(snap.get("dual_confirm_red_ok", true))
	var kind := str(snap.get("dual_confirm_kind", ""))
	if kind.is_empty():
		game.dual_confirm_kind = ""
		game.dual_confirm_deadline_ms = 0
		_client_dual_confirm_active = ""
		return
	if kind != _client_dual_confirm_active:
		_client_dual_confirm_active = kind
		var left := float(snap.get("dual_confirm_seconds_left", 0.0))
		game.dual_confirm_deadline_ms = (Time.get_ticks_msec() + int(left * 1000.0)) if left > 0.0 else 0
	if game.dual_confirm_deadline_ms > 0 and Time.get_ticks_msec() >= game.dual_confirm_deadline_ms:
		game.dual_confirm_kind = ""
		game.dual_confirm_deadline_ms = 0
		_client_dual_confirm_active = ""
		return
	game.dual_confirm_kind = kind
func _apply_match_clock(snap: Dictionary) -> void:
	if not snap.has("match_elapsed"):
		return
	var elapsed_ms: int = int(maxf(0.0, float(snap["match_elapsed"])) * 1000.0)
	game.match_started_ms = Time.get_ticks_msec() - elapsed_ms
	# O número do host já vem LÍQUIDO (pausa descontada, extra de velocidade
	# somado). Zerar os dois relógios locais evita descontar/somar de novo por
	# cima dele no próximo _match_elapsed_seconds.
	game.pause_clock.reset()
	game.speed_clock.reset()
func _apply_reveal_window(left_seconds: float, total_seconds: float) -> void:
	if left_seconds <= 0.0:
		game.reveal_until_ms = 0
		return
	if _client_reveal_beat == game.beat:
		return
	_client_reveal_beat = game.beat
	var shown := maxf(left_seconds, minf(total_seconds, TUNING.reveal_min_client_seconds))
	game.reveal_until_ms = Time.get_ticks_msec() + int(shown * 1000.0)
	game.reveal_started_ms = game.reveal_until_ms - int(maxf(total_seconds, shown) * 1000.0)
func _apply_freeze_window(snap: Dictionary) -> void:
	var left := float(snap.get("freeze_seconds_left", 0.0))
	var seq := int(snap.get("freeze_seq", 0))
	if left > 0.0:
		if seq == _client_freeze_seq:
			return
		_client_freeze_seq = seq
		var total := float(snap.get("freeze_total_seconds", 0.0))
		game.freeze_until_ms = Time.get_ticks_msec() + int(left * 1000.0)
		game.freeze_started_ms = game.freeze_until_ms - int(total * 1000.0)
		game.freeze_kind = str(snap.get("freeze_kind", "cancel"))
		game.freeze_focus = snap.get("freeze_focus", game.freeze_focus)
		game.freeze_bluff = bool(snap.get("freeze_bluff", false))
		game.freeze_bluff_hero = str(snap.get("freeze_bluff_hero", ""))
		game.freeze_interrupter_hero = str(snap.get("freeze_interrupter_hero", ""))
		game.interrupt_dash = snap.get("interrupt_dash", {})
		return
	if seq == _client_freeze_seq and game.freeze_until_ms > 0:
		game.freeze_until_ms = 0
		game.interrupt_dash = {}
		game.freeze_kind = "cancel"
		game.freeze_focus = Vector2i(-1, -1)
		game.freeze_bluff = false
		return
	if game.freeze_until_ms > 0 and Time.get_ticks_msec() >= game.freeze_until_ms:
		game.freeze_until_ms = 0
		game.interrupt_dash = {}
		game.freeze_kind = "cancel"
		game.freeze_focus = Vector2i(-1, -1)
		game.freeze_bluff = false
func _client_world_frozen() -> bool:
	if game.freeze_until_ms == 0:
		return false
	if game.freeze_kind == "dash":
		return true
	# Janela de decisão não para o mundo desde 2026-09-17 (ver RitualFreeze.update_freeze).
	if game.freeze_kind == "reveal":
		return false
	var elapsed := float(Time.get_ticks_msec() - game.freeze_started_ms) / 1000.0
	return elapsed >= game.CANCEL_SLOWMO_SECONDS
func _apply_cancel_marks(snap: Dictionary) -> void:
	var raw: Array = snap.get("cancel_marks", [])
	if raw.is_empty():
		if not game.cancel_marks.is_empty():
			game.cancel_marks.clear()
		return
	var host_ms: int = int(snap.get("host_ms", 0))
	var offset: int = Time.get_ticks_msec() - host_ms
	var out: Array[Dictionary] = []
	for entry in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var mark: Dictionary = (entry as Dictionary).duplicate(true)
		mark["started_ms"] = int(mark.get("started_ms", host_ms)) + offset
		out.append(mark)
	game.cancel_marks.assign(out)
func _as_cell_array(raw: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for item in raw:
		if typeof(item) == TYPE_VECTOR2I:
			out.append(item)
	return out

func _as_dictionary_array(raw: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in raw:
		if typeof(item) == TYPE_DICTIONARY:
			out.append((item as Dictionary).duplicate(true))
	return out

func _reconcile_troops(serialized: Array) -> void:
	var seen: Dictionary = {}
	var new_list: Array[Dictionary] = []
	for src in serialized:
		if typeof(src) != TYPE_DICTIONARY:
			continue
		var id: int = int(src.get("net_id", 0))
		var local: Dictionary = _client_troops_by_id.get(id, {})
		if local.is_empty():
			local = src.duplicate(true)
			local["visual_nodes"] = []
			local["_net_x"] = float(local.get("x", 0.0))
			local["_net_offset"] = float(local.get("wide_offset", 0.5))
			if local.has("charge_row"):
				local["_net_charge_row"] = float(local["charge_row"])
			if local.has(TroopRunnerRoute.ROW):
				local["_net_route_row"] = float(local[TroopRunnerRoute.ROW])
			local["_net_marching"] = bool(local.get("marching", true))
			# O HERÓI EM CAMPO NÃO GANHA CORPO DE TROPA (2026-09-18, ver
			# HeroLaneUnit.deploy, que solta o corpo no host pelo mesmo motivo):
			# quem desenha ele é a cena do próprio herói (HeroLaneBody). Sem
			# esta saída o cliente via DOIS sprites no mesmo ponto — a porrada
			# do exército embaixo e o herói em cima.
			var hero_unit: bool = HeroLaneUnit.is_unit(local)
			if not hero_unit:
				var body: Node2D = game.troop_system._instantiate_troop_body(str(local.get("type", "skeleton")))
				if body != null:
					local["visual_nodes"] = [body]
			_client_troops_by_id[id] = local
			# Sombra de torre enviada: o corpo da torre passa a segui-la já.
			if TowerMarch.is_walker(local):
				game.tower_march.adopt(local)
			# O herói chegou pelo retrato: a cena dele nasce AGORA, não na
			# próxima varredura de HeroLaneUnit (até meio segundo depois).
			elif game.hero_lane_unit != null:
				game.hero_lane_unit.adopt(local)
		else:
			# Um retrato pode ter criado a tropa antes de receber a marca do
			# herói (por exemplo, ao aplicar um delta atrasado). Nesse caso o
			# cliente já terá instanciado o corpo padrão — normalmente o
			# esqueleto — e precisa promover a tropa sem esperar que ela suma.
			var was_hero: bool = HeroLaneUnit.is_unit(local)
			for key in src:
				if str(key) == "visual_nodes":
					continue
				if str(key) == "x":
					local["_net_x"] = float(src["x"])
					continue
				if str(key) == "wide_offset":
					local["_net_offset"] = float(src["wide_offset"])
					continue
				if str(key) == "charge_row":
					local["_net_charge_row"] = float(src["charge_row"])
					if not local.has("charge_row"):
						local["charge_row"] = float(src["charge_row"])
					continue
				if str(key) == TroopRunnerRoute.ROW:
					local["_net_route_row"] = float(src[TroopRunnerRoute.ROW])
					# Primeiro retrato deste corpo: a altura entra CRUA, senão
					# ele nasce no chão e sobe voando até a faixa.
					if not local.has(TroopRunnerRoute.ROW):
						local[TroopRunnerRoute.ROW] = float(src[TroopRunnerRoute.ROW])
					continue
				if str(key) == "marching":
					local["_net_marching"] = bool(src["marching"])
					local["marching"] = bool(src["marching"])
					continue
				local[key] = src[key]
			var became_hero: bool = not was_hero and HeroLaneUnit.is_unit(local)
			if became_hero:
				game.troop_system._free_troop_visual(local)
				local["visual_nodes"] = []
				if game.hero_lane_unit != null:
					game.hero_lane_unit.adopt(local)
		seen[id] = true
		new_list.append(local)
	for troop in new_list:
		var bond_id: int = int(troop.get("blood_bond_id", 0))
		var bonded: Dictionary = _client_troops_by_id.get(bond_id, {})
		if bond_id > 0 and not bonded.is_empty():
			troop["blood_bond_ally"] = bonded
		else:
			troop.erase("blood_bond_ally")
	for id in _client_troops_by_id.keys():
		if seen.has(id):
			continue
		# Herói em campo que saiu do retrato: o corpo-cena sai já (ver HeroLaneUnit.client_drop).
		if game.hero_lane_unit != null and HeroLaneUnit.is_unit(_client_troops_by_id[id]):
			game.hero_lane_unit.client_drop(_client_troops_by_id[id])
		if not _charge_ghosts.adopt(id, _client_troops_by_id[id]):
			game.troop_system._free_troop_visual(_client_troops_by_id[id])
		_client_troops_by_id.erase(id)
	new_list.append_array(_charge_ghosts.list())
	game.troops = new_list
	# A lista inteira foi trocada: o cache de índices de mira do quadro
	# anterior aponta pro array antigo (ver troop_targeting._enemy_indices_for).
	game.troop_system.combat.targeting.invalidate()
## JUNTAR: canal próprio porque não é ordem — não tem alvo, não custa ouro e
## não sela a virada do cliente (ver _on_order_received, "hold_wave").
func client_send_hold_wave(on: bool) -> void:
	if role != "client":
		return
	NetManager.send_order({"action": "hold_wave", "on": on, "beat": game.beat})

## O clique do botão 2x no cliente (ver MatchUI._toggle_game_speed_online e
## scripts/match/speed2x_vote.gd). Mesmo padrão do JUNTAR: toggle solto, não
## consome a ação da virada.
func client_send_speed2x_want(on: bool) -> void:
	if role != "client":
		return
	NetManager.send_order({"action": "speed2x_want", "on": on, "beat": game.beat})


func client_send_click(action: String, cell: Vector2i) -> void:
	if role != "client":
		return
	if TowerSell.refuse_order_during_attack(game, {"type": action, "target": cell}, game._local_build_team()):
		game.order_planning._cancel_targeting(false)
		game.status = "Não pode vender durante ataque ou sabotagem."
		game.match_ui._update_ui()
		return
	var intent: Dictionary = {
		"action": action,
		"cell": cell,
		"beat": game.beat,
		"slot": str(game.pending_tower_slot),
		"variant": str(game.pending_tower_variant),
		"aim": str(game.pending_tower_aim),
	}
	if not MatchConfig.SCHEDULED_ORDERS_ENABLED:
		var preview := _translate_intent(intent, false)
		if not preview.is_empty() and game.red_gold < int(preview.get("cost", 0)) \
				and not MatchConfig.can_schedule_without_gold(str(preview.get("type", ""))):
			game.status = "Ouro insuficiente para essa ação."
			SideHud.refuse_gold(game, game._local_build_team(), int(preview.get("cost", 0)) - game.red_gold)
			game.selected_action = ""
			game.pending_tower_slot = ""
			game.tower_system._clear_tower_ghost()
			game.match_ui._update_ui()
			return
	NetManager.send_order(intent)
	if str(action) != "interrupt":
		_seal_client_preview(intent)
	if game.turn_phase != null and game.turn_phase.deciding():
		game.turn_phase.note_local_commit()
	game.status = "Ordem enviada ao host: %s" % action
	game.selected_action = ""
	game.pending_tower_slot = ""
	game.pending_tower_variant = ""
	game.pending_tower_aim = ""
	game.match_ui._update_ui()


## ESCUDO do cliente: pedido solto, sem selar ordem (ver tower_health.gd).
func client_send_hero_skill(band: float = -1.0) -> void:
	if role != "client":
		return
	NetManager.send_order({"action": "hero_skill", "beat": game.beat, "band": band})


## +MANA/+OURO do cliente: pedido solto, o host confere e começa (ver hero_home_task.gd).
func client_send_home_task(kind: String) -> void:
	if role != "client":
		return
	NetManager.send_order({"action": "home_task", "kind": kind, "beat": game.beat})


func client_send_tower_shield(cell: Vector2i) -> void:
	if role != "client":
		return
	NetManager.send_order({"action": "tower_shield", "cell": cell, "beat": game.beat})


## Envia Ultimate durante o combate sem selar a decisão da próxima virada.
func client_send_hero_ultimate(band: float = -1.0) -> void:
	if role != "client":
		return
	# `band` (2026-09-18): a FAIXA onde o herói entra. Hoje vai sempre -1 — a
	# mira do jogador foi tirada e quem decide é o HOST, por
	# HeroUltimateBand.threat_band sobre o estado autoritativo dele. O campo
	# fica no protocolo porque a LOJA pode devolver a escolha junto com o golpe
	# comprado (ver GAME_DESIGN.md §20).
	NetManager.send_order({"action": "hero_ultimate", "beat": game.beat, "band": band})
	game.selected_action = ""
	game.pending_tower_slot = ""
	game.pending_tower_variant = ""
func _seal_client_preview(intent: Dictionary) -> void:
	var preview: Dictionary = _translate_intent(intent, false)
	game.queued_order = preview
	game.order_sealed = not preview.is_empty()
	_client_queued_beat = game.beat
func client_send_pass() -> void:
	if role != "client":
		return
	NetManager.send_order({"action": "pass"})

func client_send_force_turn_request() -> void:
	if role != "client":
		return
	NetManager.send_order({"action": "force_turn_request", "beat": game.beat})
func client_send_bid(amount: int) -> void:
	if role != "client":
		return
	NetManager.send_order({"action": "bid", "amount": amount})
