extends "res://tools/SmokeRun.gd"
## BANCADA DE CARGA (2026-09-10) — a SmokeRun com um contador por cima.
## Pergunta que ela responde: o que CRESCE durante a partida e não volta?
## (partícula, sprite, tween, item desenhado). Não mede o FPS do
## celular — mede quantidade; se um número sobe reto e nunca cai, é vazamento;
## se ele sobe-e-desce, é custo normal de cena cheia.
##
##     "$GODOT" --path . res://tools/PerfProbe.tscn -- <azul> <vermelho> <segundos> <virada_inicial> [fim]
##
## Imprime uma linha PERF a cada SAMPLE_EVERY segundos de relógio (em
## time_scale 8 = ~16s de jogo), e no fim os 8 pais com mais filhos.
const SAMPLE_EVERY := 2.0
const CLASSES := ["CPUParticles2D", "GPUParticles2D", "Sprite2D",
	"AnimatedSprite2D", "Label", "Line2D", "Polygon2D", "Tween"]
var _sample_accum := 0.0
## `quad=N` na linha de comando: força rendering_quadrant_size em todo
## TileMapLayer depois que a arena nasce, pra comparar o custo do chão.
var _quad := 0
var _quad_applied := false
## Knobs de comparação (linha de comando):
##   ts=1      time_scale (a SmokeRun põe 8; pra medir fps use 1)
##   vsync=0   destrava o fps (senão trava em 60 e não dá pra comparar)
var _ts := 8.0
## esconde=Classe1,Classe2  — visible=false em todo nó dessas classes (pra ver
## quanto do "draw" cada grupo responde).
var _esconde: PackedStringArray = []
var _frames := 0
var _frame_accum := 0.0
var _first := {}
var _peak := {}

func _process(delta: float) -> void:
	super._process(delta)
	Engine.time_scale = _ts
	if game == null or not is_instance_valid(game):
		return
	_frames += 1
	_frame_accum += delta / maxf(_ts, 0.001)
	if not _quad_applied:
		_quad_applied = true
		for cls in _esconde:
			var n := 0
			for node in game.find_children("*", cls, true, false):
				if node is CanvasItem:
					(node as CanvasItem).visible = false
					n += 1
			print("PERF escondi %d %s" % [n, cls])
		if _quad > 0:
			var n := 0
			for tm in game.find_children("*", "TileMapLayer", true, false):
				(tm as TileMapLayer).rendering_quadrant_size = _quad
				n += 1
			print("PERF quadrante=%d em %d TileMapLayer" % [_quad, n])
	_sample_accum += delta / maxf(_ts, 0.001)
	if _sample_accum < SAMPLE_EVERY:
		return
	_sample_accum = 0.0
	var s := _sample()
	s.fps = float(_frames) / maxf(_frame_accum, 0.001)
	_frames = 0
	_frame_accum = 0.0
	if _first.is_empty():
		_first = s.duplicate()
	for k in s:
		_peak[k] = maxi(int(_peak.get(k, 0)), int(s[k]))
	if MatchLoopProfiler.active and game.match_loop != null:
		print(game.match_loop.prof.report())
	print("PERF t=%3.0fs v=%3d fps %5.1f | nos %4d draw %4d calls %4d | cpu-part %3d (emit %3d, mortas %3d) gpu %2d | sprite %3d anim %3d label %3d | tween %3d | proc %.1fms render cpu %.1fms gpu %.1fms" % [
		_elapsed, _last_beat, s.fps, s.nodes, s.draw, s.calls,
		s.cpu, s.cpu_emit, s.cpu_dead, s.gpu, s.sprite, s.anim, s.label, s.tween, s.proc_ms, s.render_cpu_ms, s.render_gpu_ms])

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("quad="):
			_quad = int(a.substr(5))
		elif a.begins_with("ts="):
			_ts = float(a.substr(3))
		elif a.begins_with("esconde="):
			_esconde = a.substr(8).split(",")
		elif a == "prof=1":
			MatchLoopProfiler.active = true
		elif a == "vsync=0":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			Engine.max_fps = 0
	super._ready()

func _sample() -> Dictionary:
	var s := {}
	s.nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	s.draw = int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	s.calls = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	s.proc_ms = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	s.render_cpu_ms = RenderingServer.viewport_get_measured_render_time_cpu(vp)
	s.render_gpu_ms = RenderingServer.viewport_get_measured_render_time_gpu(vp)
	s.tween = get_tree().get_processed_tweens().size()
	var cpu := game.find_children("*", "CPUParticles2D", true, false)
	s.cpu = cpu.size()
	s.cpu_emit = 0
	s.cpu_dead = 0
	for p in cpu:
		if p.emitting:
			s.cpu_emit += 1
		elif p.one_shot:
			s.cpu_dead += 1  # já soltou tudo e ninguém liberou
	s.gpu = game.find_children("*", "GPUParticles2D", true, false).size()
	s.sprite = game.find_children("*", "Sprite2D", true, false).size()
	s.anim = game.find_children("*", "AnimatedSprite2D", true, false).size()
	s.label = game.find_children("*", "Label", true, false).size()
	s.tilemaps = game.find_children("*", "TileMapLayer", true, false).size()
	return s

func _finish(motivo: String) -> void:
	if is_instance_valid(game):
		var last := _sample()
		print("PERF RESUMO (primeira -> última, pico):")
		for k in last:
			if k in ["proc_ms", "render_cpu_ms", "render_gpu_ms", "fps"]:
				continue
			print("  %-10s %5d -> %5d   pico %5d" % [k, int(_first.get(k, 0)), int(last[k]), int(_peak.get(k, 0))])
		_top_parents()
		_tilemap_inventory()
		_process_inventory()
	super._finish(motivo)

## Os pais com mais filhos diretos: é onde o acúmulo mora, se houver.
func _top_parents() -> void:
	var rows := []
	_walk(game, rows)
	rows.sort_custom(func(a, b): return a[1] > b[1])
	print("PERF PAIS COM MAIS FILHOS:")
	for i in mini(10, rows.size()):
		print("  %4d  %s" % [rows[i][1], rows[i][0]])

func _walk(n: Node, rows: Array) -> void:
	var c := n.get_child_count()
	if c >= 15:
		var kinds := {}
		for ch in n.get_children():
			kinds[ch.get_class()] = int(kinds.get(ch.get_class(), 0)) + 1
		rows.append([str(game.get_path_to(n)) + "  " + str(kinds), c])
	for ch in n.get_children():
		_walk(ch, rows)

## Inventário do chão: cada TileMapLayer, quantos tiles e quantos quadrantes.
func _tilemap_inventory() -> void:
	var by_parent := {}
	var total_cells := 0
	var total_quads := 0
	for tm in game.find_children("*", "TileMapLayer", true, false):
		var t := tm as TileMapLayer
		var cells := t.get_used_cells().size()
		var r := t.get_used_rect()
		var q := t.rendering_quadrant_size
		var quads := int(ceil(float(r.size.x) / q)) * int(ceil(float(r.size.y) / q)) if cells > 0 else 0
		total_cells += cells
		total_quads += quads
		var key := str(game.get_path_to(t.get_parent()))
		var e: Array = by_parent.get(key, [0, 0, 0, t.visible])
		e[0] += 1; e[1] += cells; e[2] += quads
		by_parent[key] = e
	print("PERF CHAO: %d tiles, ~%d quadrantes (itens) no total" % [total_cells, total_quads])
	for k in by_parent:
		var e: Array = by_parent[k]
		print("  %3d layers %6d tiles ~%5d quads vis=%s  %s" % [e[0], e[1], e[2], e[3], k])

## Quem tem _process/_physics_process ligado na árvore inteira (autoloads
## incluídos), agrupado por script — o laço da partida é só um dos processos.
func _process_inventory() -> void:
	var by := {}
	_walk_proc(get_tree().root, by)
	var rows := []
	for k in by:
		rows.append([k, by[k]])
	rows.sort_custom(func(a, b): return a[1] > b[1])
	print("PERF PROCESSOS LIGADOS (nós com _process ou _physics_process):")
	for r in rows:
		print("  %4d  %s" % [r[1], r[0]])

func _walk_proc(n: Node, by: Dictionary) -> void:
	if n.is_processing() or n.is_physics_processing() or n.is_processing_internal():
		var key := n.get_class()
		var sc = n.get_script()
		if sc != null:
			key += " " + str(sc.resource_path).get_file()
		if n.is_processing_internal() and not n.is_processing():
			key += " (internal)"
		by[key] = int(by.get(key, 0)) + 1
	for c in n.get_children():
		_walk_proc(c, by)
