extends Node
## BANCADA DE MEMÓRIA DE FONTE (2026-09-11) — abre cena2 de verdade e vigia o
## cache de glifos enquanto as viradas passam, pra provar (ou derrubar) que o
## degrau de ~50-60 MB depois da abertura é corpo de fonte animado.
##
##     "$GODOT" --path . res://tools/FontMemRun.tscn -- <azul> <vermelho> <segundos>
##
## SEM --headless: sem renderer o glifo não é rasterizado e o atlas não nasce.
## time_scale baixo de propósito: o anúncio da virada anda em relógio de PAREDE
## (Time.get_ticks_msec), então acelerar a partida cortaria o voo no meio e a
## medição sairia menor que a verdade.
const FontCache := preload("res://scripts/ui/debug/font_cache_probe.gd")
const SAMPLE := 0.25

var game: Node2D
var _elapsed := 0.0
var _limit := 45.0
var _last_beat := -1
var _accum := 0.0
var _peak_sizes := 0
var _start: Dictionary = {}
## Fotos do cartaz da PRIMEIRA virada, pra comparar o visual entre variantes.
var _shots := 0
var _shot_accum := 0.0
var _tag := "x"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	MatchConfig.player_hero = args[0] if args.size() > 0 else "orc"
	MatchConfig.ai_hero = args[1] if args.size() > 1 else "vampire"
	if args.size() > 2:
		_limit = float(args[2])
	_tag = args[3] if args.size() > 3 else "x"
	MatchConfig.online_active = false
	game = load("res://scenes/cena2.tscn").instantiate()
	add_child(game)
	print("FONTMEM: %s vs %s por %.0fs" % [MatchConfig.player_hero, MatchConfig.ai_hero, _limit])


func _process(delta: float) -> void:
	Engine.time_scale = 3.0
	if game == null or not is_instance_valid(game):
		_finish("partida sumiu")
		return
	if game.turn_zero_system != null and game.turn_zero_system.holding_time():
		game.turn_zero_system._finish()
	for modal_name in ["blackout_intro_modal", "contest_intro_modal",
			"attribute_cell_intro_modal", "comeback_lane_intro_modal", "event_intro_modal"]:
		var modal = game.get(modal_name)
		if modal != null and is_instance_valid(modal) and modal.visible:
			modal.visible = false
	game.reveal_until_ms = 0
	game.freeze_until_ms = 0
	_elapsed += delta
	_accum += delta

	var beat: int = int(game.beat)
	if beat != _last_beat:
		_last_beat = beat
		print("  --- virada %d ---" % beat)

	if _accum >= SAMPLE:
		_accum = 0.0
		var snap := _snapshot()
		if _start.is_empty():
			_start = snap
		_peak_sizes = maxi(_peak_sizes, int(snap.sizes))
		print("  t=%5.1f v=%02d | fonte %3d corpos %3d atlas %6.1fMB | static %6.1fMB tex %6.1fMB res %d" % [
			_elapsed, beat, snap.sizes, snap.pages, snap.mb, snap.static_mb, snap.tex_mb, snap.res])

	# CARTAZ: 8 fotos espaçadas cobrindo entrada, espera e voo do número.
	if _shots < 8 and game.beat_flight != null and game.beat_flight.has_announcement():
		_shot_accum += delta
		if _shot_accum >= 0.45:
			_shot_accum = 0.0
			get_viewport().get_texture().get_image().save_png(
				"user://cartaz_%s_%d.png" % [_tag, _shots])
			_shots += 1

	if _elapsed >= _limit:
		_finish("tempo")


func _snapshot() -> Dictionary:
	var f := FontCache.report(NameplateText.font())
	return {
		"sizes": int(f.get("sizes", 0)),
		"pages": int(f.get("pages", 0)),
		"mb": float(f.get("mb", 0.0)),
		"static_mb": float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0,
		"tex_mb": float(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1048576.0,
		"res": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
	}


func _finish(motivo: String) -> void:
	var last := _snapshot()
	print("FONTMEM FIM (%s): viradas=%d" % [motivo, _last_beat])
	print("  corpos  %d -> %d  (pico %d)" % [int(_start.get("sizes", 0)), last.sizes, _peak_sizes])
	print("  atlas   %d -> %d" % [int(_start.get("pages", 0)), last.pages])
	print("  fonteMB %.1f -> %.1f  (Δ %+.1f)" % [float(_start.get("mb", 0.0)), last.mb, last.mb - float(_start.get("mb", 0.0))])
	print("  static  %.1f -> %.1f  (Δ %+.1f)" % [float(_start.get("static_mb", 0.0)), last.static_mb, last.static_mb - float(_start.get("static_mb", 0.0))])
	print("  tex     %.1f -> %.1f  (Δ %+.1f)" % [float(_start.get("tex_mb", 0.0)), last.tex_mb, last.tex_mb - float(_start.get("tex_mb", 0.0))])
	Engine.time_scale = 1.0
	get_tree().quit()
