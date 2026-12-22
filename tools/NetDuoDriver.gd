extends Node
## Motorista da bancada NetDuo (ver NetDuo.gd). Vive na raiz da árvore pra sobreviver às
## trocas de cena (Ranked -> loading -> cena2).
const HeroSkillsScript = preload("res://scripts/heroes/hero_skills.gd")

var args: PackedStringArray = PackedStringArray()
var tag := "A"
var out_dir := "user://"
var end_at := 100.0

var game: Node2D = null
var role := ""
var _t0_ms := -1
var _csv: FileAccess
var _frame := 0
var _next_host_tick := 0.0
# cliente
var _skill_state := 0      # 0 esperando, 1 pedido, 2 em campo, 3 voltou
var _skill_try_at := 0.0
var _ult_state := 0
var _ult_try_at := 0.0
var _home_since := -1.0
# rajadas: nome -> quadros restantes
var _burst_name := ""
var _burst_left := 0
var _burst_total := 0
var _burst_done := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in args:
		if a.begins_with("tag="):
			tag = a.substr(4)
		elif a.begins_with("out="):
			out_dir = a.substr(4)
		elif a.begins_with("end="):
			end_at = float(a.substr(4))
	print("NETDUO %s pronto; saída em %s" % [tag, ProjectSettings.globalize_path(out_dir)])


func _now() -> float:
	return float(Time.get_ticks_msec() - _t0_ms) / 1000.0


func _process(_delta: float) -> void:
	if game == null or not is_instance_valid(game):
		if _t0_ms >= 0:
			print("NETDUO %s: partida sumiu em t=%.1f" % [tag, _now()])
			_quit()
			return
		var cur := get_tree().current_scene
		if cur is Node2D and cur.get("net_match") != null and cur.net_match.active():
			game = cur
			role = "host" if cur.net_match.is_host() else "client"
			_t0_ms = Time.get_ticks_msec()
			_csv = FileAccess.open(out_dir.path_join("netduo_%s_%s.csv" % [tag, role]), FileAccess.WRITE)
			_csv.store_line("f,t,clock,team,deployed,px,py,flip,anim,mode,skill,returning,intro,tx,lane,woff")
			print("NETDUO %s: partida achada como %s (local=%s)" % [tag, role, MatchConfig.online_local_team])
		return
	var t := _now()
	_frame += 1
	_hide_modals()
	if role == "host":
		_host_tick(t)
	else:
		_client_tick(t)
	_log_frame(t)
	_burst_tick()
	if t >= end_at:
		print("NETDUO %s: fim por tempo (t=%.1f)" % [tag, t])
		_quit()


func _quit() -> void:
	if _csv != null:
		_csv.flush()
		_csv.close()
		_csv = null
	get_tree().quit()


func _hide_modals() -> void:
	for modal_name in ["blackout_intro_modal", "contest_intro_modal",
			"attribute_cell_intro_modal", "comeback_lane_intro_modal", "event_intro_modal"]:
		var modal = game.get(modal_name)
		if modal != null and is_instance_valid(modal) and modal.visible:
			modal.visible = false


# ───────────── HOST: palco (Turno Zero, mana, tropa em campo) ─────────────

func _host_tick(t: float) -> void:
	if game.turn_zero_system != null and game.turn_zero_system.holding_time():
		game.turn_zero_system._finish()
	var lane_sys = game.get("comeback_lane_system")
	if lane_sys != null and int(lane_sys.phase) == 1:
		lane_sys.on_intro_confirmed()
	if lane_sys != null and int(lane_sys.phase) == 2:
		lane_sys._finish_reveal()
	if t < _next_host_tick:
		return
	_next_host_tick = t + 0.5
	if game.hero_mana != null:
		for team in ["blue", "red"]:
			game.hero_mana.set_pips(team, float(game.hero_mana.max_pips()))
	# Núcleos de pé: a bancada não pode acabar a partida no meio da medição.
	game.blue_core = maxi(int(game.blue_core), 10)
	game.red_core = maxi(int(game.red_core), 10)
	if game.combat_phase != null and not game.combat_phase.running() and t > 4.0 and not game.game_over:
		game.combat_phase.begin_combat()
		print("NETDUO host: begin_combat em t=%.1f" % t)
	for team in ["blue", "red"]:
		var count := 0
		for troop in game.troops:
			if str(troop.get("team", "")) == team and not troop.has("hero_lane_team") and int(troop.get("hp", 0)) > 0:
				count += 1
		if count < 4 and t > 3.0:
			var x := 0.6 if team == "blue" else float(game.COLS) - 0.6
			var troop: Dictionary = game.troop_system._make_troop(team, int(game.FIELD_LANE), x, "orc_grunt")
			game.troops.append(troop)


# ───────────── CLIENTE: pede SKILL e depois ULTIMATE pelo caminho real ─────────────

func _client_tick(t: float) -> void:
	var hlu = game.hero_lane_unit
	var deployed: bool = hlu != null and hlu.deployed("red")
	match _skill_state:
		0, 1:
			if deployed:
				_skill_state = 2
				print("NETDUO cliente: TAMBOR em campo t=%.1f" % t)
			elif t > 10.0 and t >= _skill_try_at:
				_skill_try_at = t + 3.0
				_skill_state = 1
				game.net_match.client_send_hero_skill()
				print("NETDUO cliente: pedi SKILL t=%.1f (status=%s)" % [t, str(game.status)])
		2:
			var troop: Dictionary = hlu.unit("red")
			if not troop.is_empty() and bool(troop.get(HeroSkillsScript.KEY_RETURNING, false)):
				_start_burst("volta_skill", 45)
			elif not troop.is_empty() and float(troop.get("x", 0.0)) > 0.0 and str(troop.get("intro", "")) == "":
				_start_burst("tambor", 45)
			if not deployed:
				_skill_state = 3
				_home_since = t
				print("NETDUO cliente: skill acabou (em casa) t=%.1f" % t)
	if _skill_state == 3:
		match _ult_state:
			0, 1:
				if deployed:
					_ult_state = 2
					print("NETDUO cliente: ULTIMATE em campo t=%.1f" % t)
				elif t - _home_since > 3.0 and t >= _ult_try_at:
					_ult_try_at = t + 4.0
					_ult_state = 1
					game.net_match.client_send_hero_ultimate(0.3)
					print("NETDUO cliente: pedi ULTIMATE t=%.1f" % t)
			2:
				var utroop: Dictionary = hlu.unit("red")
				if not utroop.is_empty() and str(utroop.get("intro", "")) == "walking_in":
					_start_burst("ult_descida", 30)
				elif not utroop.is_empty():
					_start_burst("ult_marcha", 45)
				if not deployed:
					_ult_state = 3
					print("NETDUO cliente: ultimate acabou t=%.1f" % t)
					_start_burst("ult_volta", 60)


# ───────────── registro por quadro ─────────────

func _log_frame(t: float) -> void:
	if _csv == null:
		return
	var hlu = game.hero_lane_unit
	for team in ["blue", "red"]:
		var deployed: bool = hlu != null and hlu.deployed(team)
		var body: Variant = hlu.body._bodies.get(team) if hlu != null else null
		var pos := Vector2.ZERO
		var flip := false
		var anim := ""
		if body is Node2D and is_instance_valid(body):
			pos = (body as Node2D).position
			var sprite := (body as Node2D).get_node_or_null(^"Sprite") as AnimatedSprite2D
			if sprite != null:
				flip = sprite.flip_h
				anim = str(sprite.animation)
		else:
			pos = HeroMotion.draw_pos(game, team)
			var st: Dictionary = game.hero_animation.get(team, {})
			flip = bool(st.get("flip_h", false))
			anim = "board_" + str(st.get("facing", ""))
		var state: Dictionary = game.hero_animation.get(team, {})
		var troop: Dictionary = hlu.unit(team) if hlu != null else {}
		_csv.store_line("%d,%.4f,%.4f,%s,%d,%.2f,%.2f,%d,%s,%s,%s,%d,%s,%.4f,%.4f,%.4f" % [
			_frame, t, float(game.animation_clock), team, int(deployed), pos.x, pos.y, int(flip), anim,
			str(state.get("mode", "")), str(troop.get(HeroSkillsScript.KEY, "")),
			int(bool(troop.get(HeroSkillsScript.KEY_RETURNING, false))), str(troop.get("intro", "")),
			float(troop.get("x", -1.0)), float(troop.get("lane", -1.0)), float(troop.get("wide_offset", -1.0))])


# ───────────── rajadas de foto (quadros seguidos, recorte no herói vermelho) ─────────────

func _start_burst(name: String, frames: int) -> void:
	if _burst_left > 0 or _burst_done.has(name):
		return
	_burst_done[name] = true
	_burst_name = name
	_burst_left = frames
	_burst_total = frames
	print("NETDUO %s: rajada %s" % [tag, name])


func _burst_tick() -> void:
	if _burst_left <= 0:
		return
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null:
		return
	var vis := get_viewport().get_visible_rect().size
	var scale := float(img.get_width()) / maxf(vis.x, 1.0)
	var center := vis * 0.5
	var body: Variant = game.hero_lane_unit.body._bodies.get("red")
	if body is Node2D and is_instance_valid(body):
		center = (body as Node2D).get_global_transform_with_canvas().origin
	else:
		center = game.get_global_transform_with_canvas() * HeroMotion.draw_pos(game, "red")
	var half := Vector2(110, 70)
	var r := Rect2i(Vector2i((center - half) * scale), Vector2i(half * 2.0 * scale))
	r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if r.size.x > 4 and r.size.y > 4:
		img.get_region(r).save_png(out_dir.path_join("netduo_%s_%s_%s_%03d.png" % [tag, role, _burst_name, _burst_total - _burst_left]))
	_burst_left -= 1
