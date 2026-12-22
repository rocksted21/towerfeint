extends Node
## BANCADA DA DICA DE LANE (2026-10-01) — abre cena2, planta torres dos dois
## lados, corre a luta em 4x por ~9 s, abre o ANEL de construção numa casa da
## zona (sul por padrão) e tira 4 fotos da dica: tropinha do herói + lane acesa
## + setinhas (march_band_troop_hint.gd / march_band_lane_glow.gd).
##   "$G" --path . res://tools/LaneHintShot.tscn -- <azul> <vermelho> <tag> [x,y]
## Sai em user://lane_<tag>_N.png. Rodar num CLONE APFS (nunca com o editor dele
## no mesmo projeto). Cada dupla de heróis cai num MAPA diferente (orc×vampiro =
## terra, vampiro×orc = cemitério, slime = caverna, infernal = futurista,
## natureza = floresta).
##
## VARIANTE = REESCREVER O .tres ANTES DE RODAR. Mudar o tuning daqui, em
## tempo de execução, não chega nos scripts: `const TUNING = preload(...)` faz
## o GDScript dobrar `TUNING.chave` em constante na compilação.
var game: Node2D
var tag := "a"
var cell := Vector2i(2, 6)
var _frames := 0
var _seeded := false
var _open_ms := 0
var _ring_ms := 0
var _shot := 0
var _start_ms := 0
var _dt_log: Array = []
var _factory := {}

const BLUE_LAYOUT := [["melee_base", Vector2i(0, 1)], ["alcance", Vector2i(3, 1)]]
const RED_LAYOUT := [["melee_base", Vector2i(11, 1)], ["alcance", Vector2i(9, 6)]]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	MatchConfig.player_hero = args[0] if args.size() > 0 else "orc"
	MatchConfig.ai_hero = args[1] if args.size() > 1 else "vampire"
	tag = args[2] if args.size() > 2 else "a"
	if args.size() > 3:
		var parts := args[3].split(",")
		cell = Vector2i(int(parts[0]), int(parts[1]))
	MatchConfig.online_active = false
	print("LANE: inicio %s x %s tag=%s casa=%s" % [MatchConfig.player_hero, MatchConfig.ai_hero, tag, str(cell)])
	game = load("res://scenes/cena2.tscn").instantiate()
	add_child(game)
	_start_ms = Time.get_ticks_msec()


func _process(_delta: float) -> void:
	if game == null or not is_instance_valid(game):
		_quit("partida sumiu")
		return
	_frames += 1
	if Time.get_ticks_msec() - _start_ms > 70000:
		_quit("tempo esgotado")
		return
	if game.turn_zero_system != null and game.turn_zero_system.holding_time():
		game.turn_zero_system._finish()
	# Pular o Turno Zero na marra deixa a SOMBRA da lane dele (TurnZeroLaneDim)
	# pendurada, e o BuildFocus a captura como "cor original" — no jogo ela é
	# devolvida no fim da preparação. Guarda a cor de fábrica que a própria
	# sombra anotou e devolve, pra foto ficar igual à partida de verdade.
	if _factory.is_empty() and game.turn_zero_system != null and game.turn_zero_system.lane_dim != null:
		_factory = game.turn_zero_system.lane_dim._original.duplicate()
	if _frames == 90:
		if game.turn_zero_system != null and game.turn_zero_system.lane_dim != null:
			game.turn_zero_system.lane_dim = null
		game.build_focus._release()
		for l in _factory:
			if is_instance_valid(l):
				l.modulate = _factory[l]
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
	# SÓ COMBATE (2026-09-26): não existe mais fase de decisão — o anel abre no
	# meio da luta. Corre em 4x até ter tropa em campo e então volta a 1x.
	var now := Time.get_ticks_msec()
	var elapsed := float(now - _start_ms) / 1000.0
	if _open_ms == 0:
		if elapsed < 9.0:
			Engine.time_scale = 4.0
			return
		Engine.time_scale = 1.0
		_open_ms = now
		print("LANE: combate na virada %d, tropas=%d" % [int(game.beat), game.troops.size()])
	var t := float(now - _open_ms) / 1000.0
	if _ring_ms == 0:
		if t < 0.6:
			return
		var screen: Vector2 = game.get_global_transform_with_canvas() * game._cell_to_pos(cell)
		var ok: bool = game.board_ring._try_open(screen)
		print("LANE: anel em %s aberto=%s casa=%s" % [str(cell), str(ok), str(game.board_ring.build_confirmation_cell())])
		_ring_ms = now
		_dt_log = []
		return
	# Engasgo ao pendurar o shader no chão? (o pico perto do quadro 36 é a
	# própria foto salvando, não o jogo).
	if _dt_log.size() < 40:
		_dt_log.append(int(_delta / maxf(Engine.time_scale, 0.0001) * 1000.0))
		if _dt_log.size() == 40:
			print("LANE: quadros depois do anel (ms) %s" % str(_dt_log))
	# O anel pode fechar sozinho no meio da luta: reabre na mesma casa.
	if game.board_ring.build_confirmation_cell().x < 0:
		var again: Vector2 = game.get_global_transform_with_canvas() * game._cell_to_pos(cell)
		game.board_ring._try_open(again)
	var rt := float(now - _ring_ms) / 1000.0
	if rt >= 0.6 + 0.2 * float(_shot):
		_save("%d" % _shot)
		_report_ghost()
		_shot += 1
		if _shot >= 4:
			_quit("ok")


## Qual tropa a dica mostra e pra que lado ela olha (flip = igual à tropa viva).
func _report_ghost() -> void:
	var g := game.get_node_or_null("MarchBandGhost") as Node2D
	if g == null:
		print("LANE: sem MarchBandGhost")
		return
	var spr: AnimatedSprite2D = null
	for c in g.get_children():
		spr = c.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	print("LANE: ghost vis=%s pos=%s a=%.2f tipo=%s flip=%s anim=%s frame=%d" % [str(g.visible), str(g.position), g.modulate.a, str(g.get("_type")), str(spr.flip_h if spr else null), str(spr.animation if spr else ""), spr.frame if spr else -1])


func _seed(team: String, layout: Array) -> void:
	for entry in layout:
		var slot: String = entry[0]
		var anchor: Vector2i = entry[1]
		if game.towers.has(anchor) or not game.tower_system.geometry._is_tower_footprint_free(anchor, slot):
			print("LANE: pulei %s %s %s" % [team, slot, str(anchor)])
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
	var path := "user://lane_%s_%s.png" % [tag, name]
	img.save_png(path)
	print("LANE: foto %s (%dx%d)" % [path, img.get_width(), img.get_height()])


func _quit(why: String) -> void:
	print("LANE FIM: %s" % why)
	Engine.time_scale = 1.0
	get_tree().quit()
