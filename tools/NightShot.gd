extends Node
## BANCADA DA LUZ DA NOITE (2026-09-25) — abre cena2, planta torres dos dois
## lados, espera a 1ª janela de decisão (NOITE) e fotografa: com luz, sem a camada
## (a Noite de antes), 24 quadros da chama e o Dia depois do commit_now.
##   "$G" --path . res://tools/NightShot.tscn -- <azul> <vermelho> <tag> [tz]
## `tz` = fotografa a PREPARAÇÃO do Turno Zero (night_<tag>_tz_{luz,sem}.png).
## Sai em user://night_<tag>_{luz,sem,luz2,anim_NN,dia}.png. Rodar num CLONE APFS
## (nunca com o editor dele no mesmo projeto). Ver docs/notas/rendering__night_glow__night_glow_layer.md
var game: Node2D
var tag := "a"
var _frames := 0
var _seeded := false
var _open_ms := 0
var _step := 0
var _hide_frames := 0
var _start_ms := 0
var _anim_i := 0
var _tz := false
var _tz_ms := 0
var _day_ms := 0
var _anim_next := 0.0

const BLUE_LAYOUT := [["melee_base", Vector2i(0, 1)], ["alcance", Vector2i(3, 1)], ["especial", Vector2i(1, 6)]]
const RED_LAYOUT := [["melee_base", Vector2i(11, 1)], ["alcance", Vector2i(8, 1)], ["especial", Vector2i(10, 6)]]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	MatchConfig.player_hero = args[0] if args.size() > 0 else "orc"
	MatchConfig.ai_hero = args[1] if args.size() > 1 else "vampire"
	tag = args[2] if args.size() > 2 else "a"
	_tz = args.size() > 3 and args[3] == "tz"
	MatchConfig.online_active = false
	game = load("res://scenes/cena2.tscn").instantiate()
	add_child(game)
	_start_ms = Time.get_ticks_msec()


func _process(_delta: float) -> void:
	if game == null or not is_instance_valid(game):
		_quit("partida sumiu")
		return
	_frames += 1
	if Time.get_ticks_msec() - _start_ms > 60000:
		_quit("tempo esgotado sem Noite")
		return
	if _tz:
		_turn_zero_shots()
		return
	if game.turn_zero_system != null and game.turn_zero_system.holding_time():
		game.turn_zero_system._finish()
	for modal_name in ["blackout_intro_modal", "contest_intro_modal",
			"attribute_cell_intro_modal", "comeback_lane_intro_modal", "event_intro_modal"]:
		var modal = game.get(modal_name)
		if modal != null and is_instance_valid(modal) and modal.visible:
			modal.visible = false
	game.blue_gold = 500
	game.red_gold = 500
	if _frames == 10 and not _seeded:
		_seeded = true
		_seed("blue", BLUE_LAYOUT)
		_seed("red", RED_LAYOUT)
	var night: bool = game.turn_phase != null and game.turn_phase.planning_open()
	if _step == 4:
		var g: Node = game.get_node_or_null("NightGlowLayer")
		var wall := float(Time.get_ticks_msec() - _day_ms) / 1000.0
		if wall >= 1.2:
			print("NIGHT DIA: noite=%s camada_visivel=%s" % [str(night), str(g.visible if g != null else null)])
			_save("dia")
			_quit("ok")
		return
	if not night:
		Engine.time_scale = 4.0 if _open_ms == 0 else 1.0
		return
	Engine.time_scale = 1.0
	var now := Time.get_ticks_msec()
	# Segura a janela aberta (o banco de tempo não fecha no meio da foto).
	game.reveal_until_ms = now + 20000
	if _open_ms == 0:
		_open_ms = now
		print("NIGHT: janela aberta na virada %d" % int(game.beat))
	var t := float(now - _open_ms) / 1000.0
	var glow: Node = game.get_node_or_null("NightGlowLayer")
	match _step:
		0:
			if t >= 1.6:
				_save("luz")
				_step = 1
		1:
			if glow != null:
				glow.process_mode = Node.PROCESS_MODE_DISABLED
				glow.visible = false
			_hide_frames += 1
			if _hide_frames >= 3:
				_save("sem")
				if glow != null:
					glow.process_mode = Node.PROCESS_MODE_INHERIT
				_step = 2
		2:
			if t >= 2.5:
				_save("luz2")
				_step = 3
				_anim_next = t
		3:
			if t >= _anim_next:
				var img := get_viewport().get_texture().get_image()
				img.get_region(Rect2i(0, 560, 900, 910)).save_png("user://night_%s_anim_%02d.png" % [tag, _anim_i])
				_anim_i += 1
				_anim_next += 0.08
				if _anim_i >= 24:
					_step = 4
					game.turn_phase.commit_now()
					_day_ms = Time.get_ticks_msec()


## Receita de reference_godot_binary: skip_intro depois de ~8 quadros, reancora
## a preparação UMA vez e fotografa depois do fade do splash (~1,5 s).
func _turn_zero_shots() -> void:
	var tz = game.turn_zero_system
	if tz == null:
		_quit("sem Turno Zero")
		return
	if _frames == 8:
		tz.skip_intro()
	if tz.phase != "prep":
		return
	var now := Time.get_ticks_msec()
	if _tz_ms == 0:
		_tz_ms = now
		tz._phase_until_ms = now + 20000
		print("NIGHT: preparação do Turno Zero aberta")
	var t := float(now - _tz_ms) / 1000.0
	var glow: Node = game.get_node_or_null("NightGlowLayer")
	if _step == 0 and t >= 1.8:
		_save("tz_luz")
		_step = 1
	elif _step == 1:
		glow.process_mode = Node.PROCESS_MODE_DISABLED
		glow.visible = false
		_hide_frames += 1
		if _hide_frames >= 3:
			_save("tz_sem")
			_quit("ok")


func _seed(team: String, layout: Array) -> void:
	for entry in layout:
		var slot: String = entry[0]
		var anchor: Vector2i = entry[1]
		if game.towers.has(anchor) or not game.tower_system.geometry._is_tower_footprint_free(anchor, slot):
			print("NIGHT: pulei %s %s %s" % [team, slot, str(anchor)])
			continue
		game.towers[anchor] = team
		game.tower_levels[anchor] = 1
		game.tower_archetypes[anchor] = slot
		if game.TOWER_VARIANTS.has(slot):
			game.tower_variants[anchor] = game.TOWER_VARIANTS[slot].keys()[0]
		game.tower_feeder_row[anchor] = anchor.y
		game.tower_system._register_tower_footprint(anchor, slot)
		game.tower_system._sync_tower_node(anchor)


func _save(name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var path := "user://night_%s_%s.png" % [tag, name]
	img.save_png(path)
	print("NIGHT: foto %s (%dx%d)" % [path, img.get_width(), img.get_height()])


func _quit(why: String) -> void:
	print("NIGHT FIM: %s" % why)
	Engine.time_scale = 1.0
	get_tree().quit()

