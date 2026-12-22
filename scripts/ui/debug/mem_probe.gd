extends CanvasLayer

## Sonda de memória pra caçar o leak que recarrega a aba no celular entre 3 e
## 6 min de partida (ver o problema do build web / ARRAY_BUFFER_ALLOCATION).
## ver docs/notas/ui__debug__mem_probe.md#cabecalho

const SETTINGS_PATH := "user://debug_settings.cfg"
const TextureAudit := preload("res://scripts/ui/debug/texture_audit.gd")
const FontCache := preload("res://scripts/ui/debug/font_cache_probe.gd")
const LazyArt := preload("res://scripts/data/lazy_art.gd")
## De quantos em quantos segundos atualiza o painel.
const SAMPLE_INTERVAL := 1.0
## A auditoria percorre a árvore inteira. Ela é menos frequente que o contador
## do renderer para não virar ela própria um custo no aparelho com a sonda ligada.
## 30 s, não 5 (2026-09-17): a varredura de textura da cena (TextureAudit
## anda por TODO nó e recurso) custa 1,4 s no LG G6 — era a "travada" que ele
## sentia com a sonda ligada. E `mark()` não varre mais; reusa a última.
## ver docs/notas/ui__mem_probe.md#varredura-cara
const SCENE_AUDIT_INTERVAL := 30.0
## De quantos em quantos segundos joga uma linha no console (dá pra ler o
## histórico no console do navegador enquanto a partida roda; some no reload).
const LOG_INTERVAL := 60.0
## Queda leve e persistente também interessa: abaixo de 58 FPS já fica abaixo
## do alvo de 60, mas exige persistência para não logar oscilações de um frame.
const RENDER_SPIKE_FPS_THRESHOLD := 58.0
const RENDER_SPIKE_RECOVERY_FPS := 59.5
const RENDER_SPIKE_HOLD_SECONDS := 1.5
const RENDER_SPIKE_REPEAT_SECONDS := 12.0
const FRAME_TIMING_WINDOW_SIZE := 180
const RESOURCE_LOAD_HISTORY_SIZE := 64
const FRAME_HITCH_THRESHOLD_MS := 25.0
const FRAME_HITCH_LOG_INTERVAL_USEC := 250000
var _label: Label
var _enabled := false
var _accum := 0.0
var _log_accum := 0.0
var _audit_accum := 0.0
var _baseline := {}

## Marcos comparáveis do boot. Eles vão para o console do navegador sem mudar
## nenhum recurso, para separar arena, torres e HUD no LG G6.
var _marks: Dictionary = {}
var _resource_loads: Array[Dictionary] = []
var _warned_invalid_memory_monitor := false
var _last_memory_mb: Dictionary = {}
var _last_sample_snapshot: Dictionary = {}
var _sample_serial := 0
var _invalid_memory_monitor: Dictionary = {}
var _scene_texture_count := 0
var _font_cache: Dictionary = {}
var _scene_texture_estimated_mb := 0.0
var _render_spike_active := false
var _render_spike_low_seconds := 0.0
var _render_spike_repeat_seconds := 0.0
var _last_frame_tick_usec := 0
var _last_frame_id := -1
var _last_hitch_log_usec := 0
var _recent_frame_ms: Array[Dictionary] = []


func _should_log_mark(label: String) -> bool:
	# Console do laboratório: só os pontos que permitem comparar boot, criação,
	# evolução e evento. O painel na tela continua atualizando todo segundo.
	return label.begins_with("abertura: tela") or \
		label.begins_with("entrada:") or \
		label.begins_with("torre criada") or \
		label.begins_with("torre upgrade iniciou") or \
		label.begins_with("torre evoluiu") or \
		label.begins_with("evento recompensa")


func _ready() -> void:
	layer = 512
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)

	_label = Label.new()
	_label.position = Vector2(8, 8)
	_label.add_theme_color_override("font_color", Color(0.6, 1.0, 0.7))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_label.add_theme_constant_override("outline_size", 6)
	_label.add_theme_font_size_override("font_size", 16)
	_label.visible = false
	add_child(_label)

	# Mesma regra do MatchDebug: no jogo EXPORTADO a sonda nunca liga, nem se a
	# preferência gravada em user:// disser que sim — a página DEBUG que a
	# ligava não existe lá (ver OptionsPages.pages).
	if not OS.is_debug_build():
		_enabled = false
		return
	_load_setting()
	if _enabled:
		_activate()


## Chamado pela tela de opções (CheckButton.toggled).
func set_enabled(value: bool) -> void:
	if value == _enabled:
		return
	_enabled = value
	_save_setting()
	if _enabled:
		_activate()
	else:
		_deactivate()


func is_enabled() -> bool:
	return _enabled


func mark(label: String) -> void:
	if not _enabled:
		return
	var snap := _snapshot()
	_marks[label] = snap


## LazyArt e TerrainArena chamam isto exatamente quando um recurso visual
## entra no cache. Assim o console do navegador mostra QUAL arquivo precedeu
## cada subida de textura, em vez de tentar adivinhar pelo turno.
func record_resource_load(kind: String, path: String) -> void:
	if not _enabled:
		return
	_resource_loads.append({"kind": kind, "path": path, "tick_usec": Time.get_ticks_usec()})
	if _resource_loads.size() > RESOURCE_LOAD_HISTORY_SIZE:
		_resource_loads.pop_front()


func _activate() -> void:
	# Com a sonda ligada, o cronômetro por bloco da partida fica ativo desde o
	# começo. Ele é desligado por padrão no jogo normal e só custa alguns
	# timestamps durante esta investigação.
	MatchLoopProfiler.active = true
	var current_scene := get_tree().current_scene
	var match_loop_value: Variant = current_scene.get("match_loop") if current_scene != null else null
	if match_loop_value != null and match_loop_value.get("prof") != null:
		match_loop_value.get("prof").reset_recent()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_refresh_scene_texture_audit()
	_baseline = _snapshot()
	_accum = 0.0
	_log_accum = 0.0
	_audit_accum = 0.0
	_last_frame_tick_usec = 0
	_last_frame_id = -1
	_last_hitch_log_usec = 0
	_recent_frame_ms.clear()
	_last_sample_snapshot = _baseline
	_sample_serial = 0
	_label.text = _fmt_multiline(_baseline)
	_label.visible = true
	set_process(true)
	print("[MemProbe] ligada. baseline: ", _fmt(_baseline))


func _deactivate() -> void:
	set_process(false)
	_label.visible = false
	MatchLoopProfiler.active = false
	print("[MemProbe] desligada.")


func _process(delta: float) -> void:
	_track_frame_interval()
	_check_render_spike(delta)
	_accum += delta
	_log_accum += delta
	_audit_accum += delta
	if _accum < SAMPLE_INTERVAL:
		return
	_accum = 0.0
	if _audit_accum >= SCENE_AUDIT_INTERVAL:
		_audit_accum = 0.0
		_refresh_scene_texture_audit()
	var snap := _snapshot()
	_sample_serial += 1
	_last_sample_snapshot = snap
	_label.text = _fmt_multiline(snap)
	if _log_accum >= LOG_INTERVAL:
		_log_accum = 0.0
		print("[MemProbe] ", _fmt(snap), "  Δ ", _fmt_delta(snap))

func _check_render_spike(delta: float) -> void:
	if not OS.is_debug_build():
		return
	var root := get_tree().current_scene
	var loop_value: Variant = root.get("match_loop") if root != null else null
	var live_troops: Variant = root.get("troops") if root != null else null
	# Loading/título também pode reportar FPS=1, mas não participa da partida.
	# Ignora também a transição inicial da arena: nesse momento o contador de
	# FPS ainda está aquecendo e pode disparar um falso positivo sem nenhuma
	# tropa viva (como acontece enquanto as cenas/tiles entram no cache).
	if root == null or loop_value == null or not (live_troops is Array) or live_troops.is_empty():
		_render_spike_active = false
		_render_spike_low_seconds = 0.0
		_render_spike_repeat_seconds = 0.0
		return
	var fps := float(Performance.get_monitor(Performance.TIME_FPS))
	if fps <= 0.0:
		return
	if fps >= RENDER_SPIKE_RECOVERY_FPS:
		_render_spike_active = false
		_render_spike_low_seconds = 0.0
		_render_spike_repeat_seconds = 0.0
		return
	if fps >= RENDER_SPIKE_FPS_THRESHOLD:
		return
	_render_spike_low_seconds += delta
	if _render_spike_active:
		_render_spike_repeat_seconds += delta
		if _render_spike_repeat_seconds < RENDER_SPIKE_REPEAT_SECONDS:
			return
	elif _render_spike_low_seconds < RENDER_SPIKE_HOLD_SECONDS:
		return
	_render_spike_active = true
	_render_spike_repeat_seconds = 0.0
	var snap := _snapshot()
	var inventory := _render_inventory(root)
	var troop_types := {}
	if live_troops is Array:
		for troop in live_troops:
			var key := "%s/%s" % [str(troop.get("team", "?")), str(troop.get("type", "?"))]
			troop_types[key] = floori(float(troop_types.get(key, 0))) + 1
	var recent_loads: Array[String] = []
	var first := maxi(_resource_loads.size() - 12, 0)
	for index in range(first, _resource_loads.size()):
		var entry: Dictionary = _resource_loads[index]
		recent_loads.append("%s %s" % [str(entry.get("kind", "?")), str(entry.get("path", ""))])
	# TIME_PROCESS é o tempo de quadro completo do motor, não só os scripts
	# _process da partida. O intervalo monotônico abaixo guarda a distribuição
	# recente e separa uma queda contínua de alguns frames muito longos.
	# Os monitores de Performance podem atrasar até 1s. O intervalo por relógio
	# monotônico em frame_window é a medição recente; este valor fica só como
	# referência do monitor interno do engine.
	var engine_frame_monitor_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var physics_ms := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var viewport_rid := get_viewport().get_viewport_rid()
	var render_cpu_ms := RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid)
	var render_gpu_ms := RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid)
	var beat_value: Variant = root.get("beat")
	var beat_text := "?" if beat_value == null else str(beat_value)
	var live_towers: Variant = root.get("towers")
	var tower_count := 0
	if live_towers is Dictionary or live_towers is Array:
		tower_count = live_towers.size()
	print("[RenderSpike] FPS baixo sustentado %.1f | beat=%s draw=%s calls=%s engine_frame_monitor(delayed)=%.1fms phys_monitor(delayed)=%.1fms render_cpu=%.1fms render_gpu=%.1fms obj=%s node=%s res=%s tex=%.1fMB troops=%d towers=%d types=%s" % [
		fps, beat_text, str(snap.draw_objs), str(snap.draw_calls), engine_frame_monitor_ms, physics_ms, render_cpu_ms, render_gpu_ms,
		str(snap.objects), str(snap.nodes), str(snap.resources), float(snap.tex_mb), live_troops.size(),
		tower_count, str(troop_types),
	])
	print("[RenderSpike] canvas=%s" % str(inventory.get("canvas", {})))
	print("[RenderSpike] cenas=%s" % str(inventory.get("scenes", {})))
	print("[RenderSpike] tilemaps=%s" % str(inventory.get("tilemaps", {})))
	print("[RenderSpike] particles=%s" % str(inventory.get("particles", {})))
	var callbacks: Dictionary = inventory.get("callbacks", {})
	print("[RenderSpike] callbacks _process=%d %s _physics_process=%d %s" % [
		int(callbacks.get("process_total", 0)), str(callbacks.get("process", [])),
		int(callbacks.get("physics_total", 0)), str(callbacks.get("physics", [])),
	])
	print("[RenderSpike] cargas_recentes=%s" % str(recent_loads))
	var profiler_value: Variant = loop_value.get("prof")
	if profiler_value != null:
		var profiler_snapshot: Dictionary = profiler_value.snapshot_recent(FRAME_TIMING_WINDOW_SIZE, 16)
		var aligned_frame_ids: Array[int] = profiler_snapshot.get("frame_ids", [])
		print("[RenderSpike] frame_window=%s" % _frame_window_report(aligned_frame_ids))
		print("[RenderSpike] loop=\n%s" % str(profiler_snapshot.get("text", "PROF sem dados")))
		print("[RenderSpike] lane_state=%s" % _lane_state_report(root))


func _track_frame_interval() -> void:
	var now_usec := Time.get_ticks_usec()
	if _last_frame_tick_usec > 0:
		var frame_ms := float(now_usec - _last_frame_tick_usec) / 1000.0
		# O delta medido entre dois callbacks pertence ao frame que acabou de
		# terminar, cujo ID foi guardado na chamada anterior. Usar o ID atual
		# deslocava a comparação com MatchLoopProfiler em um frame.
		_recent_frame_ms.append({
			"frame_id": _last_frame_id,
			"frame_ms": frame_ms,
			# CUSTO DE SCRIPT do quadro que acabou. Lido AQUI, no topo do
			# `_process`, de propósito: se fosse lido dentro de `_snapshot()`
			# ele mediria o quadro em que a PRÓPRIA sonda auditou textura e
			# fonte — foi assim que ele acusou 23-35 ms num quadro de 2,5 ms
			# (medido 2026-09-17). A mediana da janela cai em quadro normal.
			"proc_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		})
		if _recent_frame_ms.size() > FRAME_TIMING_WINDOW_SIZE + 2:
			_recent_frame_ms.pop_front()
		_log_frame_hitch(frame_ms, now_usec)
	_last_frame_tick_usec = now_usec
	_last_frame_id = Engine.get_process_frames()


func _log_frame_hitch(frame_ms: float, now_usec: int) -> void:
	if frame_ms < FRAME_HITCH_THRESHOLD_MS:
		return
	if now_usec - _last_hitch_log_usec < FRAME_HITCH_LOG_INTERVAL_USEC:
		return
	_last_hitch_log_usec = now_usec
	var root := get_tree().current_scene
	if root == null or root.get("match_loop") == null:
		return
	var beat_text := "?"
	var troop_count := 0
	if root != null:
		var beat_value: Variant = root.get("beat")
		if beat_value != null:
			beat_text = str(beat_value)
		var troops_value: Variant = root.get("troops")
		if troops_value is Array:
			troop_count = troops_value.size()
	var viewport_rid := get_viewport().get_viewport_rid()
	var engine_frame_monitor_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var physics_ms := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var render_cpu_ms := RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid)
	var render_gpu_ms := RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid)
	print("[FrameHitch] %.1fms | beat=%s troops=%d engine_frame_monitor(delayed)=%.1fms phys_monitor(delayed)=%.1fms render_cpu=%.1fms render_gpu=%.1fms loads_1s=%s" % [
		frame_ms, beat_text, troop_count, engine_frame_monitor_ms, physics_ms, render_cpu_ms,
		render_gpu_ms, _recent_resource_loads_report(now_usec),
	])


func _recent_resource_loads_report(now_usec: int) -> String:
	var recent: Array[String] = []
	for entry: Dictionary in _resource_loads:
		var age_usec := now_usec - int(entry.get("tick_usec", 0))
		if age_usec < 0 or age_usec > 1000000:
			continue
		recent.append("%s %s (%.0fms)" % [
			str(entry.get("kind", "?")), str(entry.get("path", "")), float(age_usec) / 1000.0,
		])
		if recent.size() > 8:
			recent.pop_front()
	if recent.is_empty():
		return "[]"
	return str(recent)


func _frame_window_report(aligned_frame_ids: Array[int] = []) -> String:
	if _recent_frame_ms.is_empty():
		return "sem amostras"
	var selected_frame_ms: Array[float] = []
	if aligned_frame_ids.is_empty():
		var first: int = maxi(_recent_frame_ms.size() - FRAME_TIMING_WINDOW_SIZE, 0)
		for index in range(first, _recent_frame_ms.size()):
			selected_frame_ms.append(float(_recent_frame_ms[index].get("frame_ms", 0.0)))
	else:
		var samples_by_id: Dictionary = {}
		for sample: Dictionary in _recent_frame_ms:
			samples_by_id[int(sample.get("frame_id", -1))] = float(sample.get("frame_ms", 0.0))
		for frame_id in aligned_frame_ids:
			if samples_by_id.has(frame_id):
				selected_frame_ms.append(float(samples_by_id[frame_id]))
	if selected_frame_ms.is_empty():
		return "sem frames em comum com o profiler"
	var ordered: Array = selected_frame_ms.duplicate()
	ordered.sort()
	var total_ms := 0.0
	var over_16_7 := 0
	var over_25 := 0
	var over_33 := 0
	for frame_interval_ms: float in selected_frame_ms:
		total_ms += frame_interval_ms
		if frame_interval_ms > 16.7:
			over_16_7 += 1
		if frame_interval_ms > 25.0:
			over_25 += 1
		if frame_interval_ms > 33.0:
			over_33 += 1
	var p95_index := clampi(ceili(float(ordered.size() - 1) * 0.95), 0, ordered.size() - 1)
	return "n=%d mean=%.2fms p95=%.2fms max=%.2fms >16.7=%d >25=%d >33=%d" % [
		ordered.size(), total_ms / selected_frame_ms.size(), float(ordered[p95_index]),
		float(ordered.back()), over_16_7, over_25, over_33,
	]


func _lane_state_report(root: Node) -> String:
	var comeback: Variant = root.get("comeback_lane_system")
	if comeback == null:
		return "sem sistema de faixa de virada"
	var elapsed := float(root.call("_match_elapsed_seconds")) if root.has_method("_match_elapsed_seconds") else -1.0
	var capture_contest: Variant = root.get("capture_contest")
	var lanes: Variant = root.get("troop_lanes")
	var reveal_phase: Variant = root.get("reveal_phase")
	var reveal_active: bool = reveal_phase != null and bool(reveal_phase.call("reveal_active"))
	return "wide=%s active=%s phase=%s open_beat=%s lane_row=%s elapsed=%.1fs trigger=%.1fs simplified=%s blockers={over=%s freeze=%s dual=%s contest=%s reveal=%s beat_pending=%s} lanes=%s" % [
		str(root.get("wide_central_lane")), str(comeback.get("active")), str(comeback.get("phase")),
		str(comeback.get("open_beat")), str(comeback.get("lane_row")), elapsed,
		float(ComebackLaneSystem.TUNING.trigger_seconds), str(MatchConfig.simplified_run()),
		str(root.get("game_over")), str(int(root.get("freeze_until_ms")) > 0),
		str(not str(root.get("dual_confirm_kind")).is_empty()), str(capture_contest),
		str(reveal_active), str(root.get("beat_resolve_pending")), str(lanes),
	]


func _render_inventory(root: Node) -> Dictionary:
	var canvas := {}
	var scenes := {}
	var tilemaps: Dictionary = {"total": 0, "visible": 0, "by_scene": {}}
	var particles: Dictionary = {"total": 0, "emitting": 0, "one_shot": 0, "by_scene": {}}
	var callbacks: Dictionary = {"process_total": 0, "physics_total": 0, "process": {}, "physics": {}}
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back() as Node
		var scene_path: String = str(node.scene_file_path)
		var attached_script := node.get_script() as Script
		var callback_key := str(attached_script.resource_path) if attached_script != null and not attached_script.resource_path.is_empty() else node.get_class()
		if node.is_processing() and node.has_method("_process"):
			callbacks.process_total = int(callbacks.process_total) + 1
			var process_counts: Dictionary = callbacks.process
			process_counts[callback_key] = int(process_counts.get(callback_key, 0)) + 1
		if node.is_physics_processing() and node.has_method("_physics_process"):
			callbacks.physics_total = int(callbacks.physics_total) + 1
			var physics_counts: Dictionary = callbacks.physics
			physics_counts[callback_key] = int(physics_counts.get(callback_key, 0)) + 1
		if node is CanvasItem:
			var canvas_class: String = node.get_class()
			canvas[canvas_class] = int(canvas.get(canvas_class, 0)) + 1
			if not scene_path.is_empty():
				scenes[scene_path] = int(scenes.get(scene_path, 0)) + 1
		if node is TileMapLayer:
			tilemaps.total = int(tilemaps.total) + 1
			if (node as TileMapLayer).is_visible_in_tree():
				tilemaps.visible = int(tilemaps.visible) + 1
			var tilemap_key: String = scene_path if not scene_path.is_empty() else str(root.get_path_to(node))
			var by_tilemap_scene: Dictionary = tilemaps.by_scene
			by_tilemap_scene[tilemap_key] = int(by_tilemap_scene.get(tilemap_key, 0)) + 1
		if node is CPUParticles2D:
			var particle: CPUParticles2D = node as CPUParticles2D
			particles.total = int(particles.total) + 1
			if particle.emitting:
				particles.emitting = int(particles.emitting) + 1
			if particle.one_shot:
				particles.one_shot = int(particles.one_shot) + 1
			var particle_key: String = scene_path if not scene_path.is_empty() else str(root.get_path_to(node))
			var by_scene: Dictionary = particles.by_scene
			var entry: Dictionary = by_scene.get(particle_key, {"count": 0, "emitting": 0, "one_shot": 0})
			entry.count = int(entry.get("count", 0)) + 1
			if particle.emitting:
				entry.emitting = int(entry.get("emitting", 0)) + 1
			if particle.one_shot:
				entry.one_shot = int(entry.get("one_shot", 0)) + 1
			by_scene[particle_key] = entry
		for child in node.get_children():
			stack.append(child)
	callbacks.process = _top_count_rows(callbacks.process, 12)
	callbacks.physics = _top_count_rows(callbacks.physics, 12)
	return {"canvas": canvas, "scenes": scenes, "tilemaps": tilemaps, "particles": particles, "callbacks": callbacks}


func _top_count_rows(counts: Dictionary, limit: int) -> Array:
	var rows: Array = []
	for key in counts:
		rows.append([str(key), int(counts[key])])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) > int(b[1]))
	return rows.slice(0, mini(limit, rows.size()))
func _visual_state_line() -> String:
	var root := get_tree().current_scene
	if root == null:
		return "cena=n/d"
	var names := ["TowerGhost", "TowerGrowPreview", "CastRing", "RouteMarker"]
	var states: Array[String] = []
	for name in names:
		var count := root.find_children(name, "Node", true, false).size()
		states.append("%s=%d" % [name, count])
	return ", ".join(states)


func _snapshot() -> Dictionary:
	# Barato (só percorre a lista de corpos); a conta de bytes tem freio próprio.
	_font_cache = FontCache.report(NameplateText.font())
	return {
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"resources": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"static_mb": _memory_monitor_mb(Performance.MEMORY_STATIC, "static_mb"),
		"tex_mb": _memory_monitor_mb(Performance.RENDER_TEXTURE_MEM_USED, "tex_mb"),
		# Estimativa independente: páginas que a cena ainda referencia. Não é
		# VRAM real; é a contraprova para leituras transitórias do Metal.
		"scene_tex_mb": _scene_texture_estimated_mb,
		"scene_texture_count": _scene_texture_count,
		"buf_mb": _memory_monitor_mb(Performance.RENDER_BUFFER_MEM_USED, "buf_mb"),
		# ATLAS DE GLIFO: não é Resource nem entra na TextureAudit (que varre a
		# cena), mas cobra RAM e VRAM. Corpo de fonte animado é o único jeito de
		# `corpos` subir sozinho no meio da partida — ver match_beat_flight.gd.
		"font_sizes": int(_font_cache.get("sizes", 0)),
		"font_pages": int(_font_cache.get("pages", 0)),
		"font_mb": float(_font_cache.get("mb", 0.0)),
		"draw_objs": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"fps": Performance.get_monitor(Performance.TIME_FPS),
		# OS TRÊS QUE SEPARAM A CAUSA (2026-09-17). Quem cai de FPS cai por UM
		# destes, e no aparelho dele (celular/Windows) não dá pra ler o console:
		#   quadro alto + rcpu/rgpu baixos -> o custo é CPU de SCRIPT
		#   rcpu alto -> é ENTREGA de desenho (item demais por quadro)
		#   rgpu alto -> é PINTURA (overdraw: camada em cima de camada)
		#
		# `quadro` é a MEDIANA do tempo de PAREDE entre dois `_process`. Ele só
		# diz a verdade quando o FPS está ABAIXO do teto — que é justamente o
		# caso que interessa (celular a 10-17 FPS). Com folga de CPU ele mostra
		# o período do vsync/`max_fps`, não o trabalho.
		# `Performance.TIME_PROCESS` NÃO serve aqui e não deve voltar: medido em
		# 2026-09-17, ele também inclui a espera do vsync (acusou 17,3 ms num
		# quadro de 16,7 ms cujo laço da partida custava 1,8 ms).
		# ver docs/notas/ui__mem_probe.md#os-tres-numeros
		"frame_ms": _median_frame_ms(),
		"troops": _troop_count(),
		# LAÇO = mediana do MatchLoop.process inteiro. `quadro - laço - rcpu` é
		# o que custa FORA do laço da partida (nós com _process próprio, física,
		# áudio no thread principal, o próprio WASM). Sem esse número a placa
		# só dizia quem é o maior bloco, não quanto do quadro o laço explica.
		"loop_ms": _loop_ms(),
		"rcpu_ms": _render_cpu_ms(),
		"rgpu_ms": _render_gpu_ms(),
	}


## Quantos blocos do laço da partida aparecem na placa.
const BOARD_BLOCK_COUNT := 8


## OS BLOCOS MAIS CAROS DO LAÇO, NA TELA (2026-09-17). A placa já dizia que o
## custo é de script (`quadro` alto, `rgpu` 0,0), mas não DE QUEM. O
## `MatchLoopProfiler` já mede isso e já liga junto com a sonda — só ia pro
## console, que no build web do celular não se lê.
## ver docs/notas/ui__mem_probe.md#blocos-na-placa
func _top_blocks_text(top: int) -> String:
	var root := get_tree().current_scene
	var loop_value: Variant = root.get("match_loop") if root != null else null
	if loop_value == null:
		return ""
	var profiler_value: Variant = loop_value.get("prof")
	if profiler_value == null:
		return ""
	var snapshot: Dictionary = profiler_value.snapshot_recent(FRAME_TIMING_WINDOW_SIZE, top)
	var text := str(snapshot.get("text", ""))
	if text == "":
		return ""
	# `snapshot_recent` devolve um cabeçalho e uma linha por bloco. Na placa só
	# interessam as linhas — o cabeçalho é longo e o jogo é de celular.
	var out := "\nLAÇO (ms/quadro)"
	var first := true
	for line in text.split("\n"):
		if first:
			first = false
			continue
		out += "\n" + str(line).strip_edges()
	return out


## Quantas tropas existem na lista da partida.
func _troop_count() -> int:
	var root := get_tree().current_scene
	var troops: Variant = root.get("troops") if root != null else null
	return (troops as Array).size() if troops is Array else 0


## Mediana do laço da partida (MatchLoop.process) por quadro na janela recente.
func _loop_ms() -> float:
	var root := get_tree().current_scene
	var loop_value: Variant = root.get("match_loop") if root != null else null
	if loop_value == null:
		return 0.0
	var profiler_value: Variant = loop_value.get("prof")
	if profiler_value == null:
		return 0.0
	return float(profiler_value.median_total_ms(FRAME_TIMING_WINDOW_SIZE))


## Mediana do tempo de parede por quadro na janela recente. Mediana, não média:
## um pico de carregamento não deve virar o número que se lê na tela.
func _median_frame_ms() -> float:
	return _mediana("frame_ms")


## Mediana do CUSTO DE SCRIPT por quadro na janela recente.
func _median_proc_ms() -> float:
	return _mediana("proc_ms")


func _mediana(chave: String) -> float:
	if _recent_frame_ms.is_empty():
		return 0.0
	var valores: Array[float] = []
	for entry in _recent_frame_ms:
		valores.append(float(entry.get(chave, 0.0)))
	valores.sort()
	return valores[valores.size() / 2]


## Tempo que o RENDERIZADOR gasta na CPU montando o quadro (entrega de item).
func _render_cpu_ms() -> float:
	var viewport := get_viewport()
	if viewport == null:
		return 0.0
	var rid := viewport.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	return RenderingServer.viewport_get_measured_render_time_cpu(rid)


## Tempo que a GPU gasta PINTANDO o quadro (fill rate, overdraw).
func _render_gpu_ms() -> float:
	var viewport := get_viewport()
	if viewport == null:
		return 0.0
	return RenderingServer.viewport_get_measured_render_time_gpu(viewport.get_viewport_rid())


func _refresh_scene_texture_audit() -> void:
	var textures := TextureAudit.snapshot(get_tree().current_scene)
	_scene_texture_count = textures.size()
	var total_bytes := 0
	for entry in textures.values():
		total_bytes += int(entry.get("bytes", 0))
	_scene_texture_estimated_mb = float(total_bytes) / 1048576.0


func _memory_monitor_mb(monitor: int, key: String) -> float:
	# Some macOS renderer backends expose unsupported memory counters as the
	# unsigned 64-bit sentinel (18446744073709551615). Converting that value
	# directly to MB produced the bogus 17-trillion-MB debug readings.
	var raw := float(Performance.get_monitor(monitor))
	if raw <= 0.0 or raw >= 9.0e18:
		_invalid_memory_monitor[key] = true
		if not _warned_invalid_memory_monitor:
			_warned_invalid_memory_monitor = true
			push_warning("MemProbe: monitor de memória indisponível neste renderer; exibindo n/d e o último valor.")
		# Durante a troca de cena alguns renderers deixam o contador
		# temporariamente indisponível. Não transformar isso em zero evita que
		# o painel pareça indicar que toda a textura foi liberada.
		return float(_last_memory_mb.get(monitor, 0.0))
	var value := raw / 1048576.0
	_invalid_memory_monitor[key] = false
	_last_memory_mb[monitor] = value
	return value


func _mb_text(snapshot: Dictionary, key: String) -> String:
	if _invalid_memory_monitor.get(key, false):
		return "n/d (últ %.1f)" % float(snapshot.get(key, 0.0))
	return "%.1f" % float(snapshot.get(key, 0.0))


func _fmt(s: Dictionary) -> String:
	return "obj=%d node=%d orphan=%d res=%d | static=%.1fMB tex=%.1fMB cena=%.1fMB/%d buf=%.1fMB | fonte=%d corpos/%d atlas/%.1fMB | draw=%d fps=%d" % [
		s.objects, s.nodes, s.orphans, s.resources,
		s.static_mb, s.tex_mb, s.scene_tex_mb, s.scene_texture_count, s.buf_mb,
		s.font_sizes, s.font_pages, s.font_mb, s.draw_objs, s.fps,
	]


func _fmt_delta(s: Dictionary) -> String:
	if _baseline.is_empty():
		return "-"
	return "obj=%+d node=%+d orphan=%+d res=%+d static=%+.1fMB tex=%+.1fMB fonte=%+d/%+.1fMB" % [
		s.objects - _baseline.objects,
		s.nodes - _baseline.nodes,
		s.orphans - _baseline.orphans,
		s.resources - _baseline.resources,
		s.static_mb - _baseline.static_mb,
		s.tex_mb - _baseline.tex_mb,
		s.font_sizes - _baseline.font_sizes,
		s.font_mb - _baseline.font_mb,
	]


func _fmt_multiline(s: Dictionary) -> String:
	var d := ""
	if not _baseline.is_empty():
		d = "\nΔ  " + _fmt_delta(s)
	return "MEM PROBE\n" + \
		"objetos %d   nós %d   ÓRFÃOS %d\n" % [s.objects, s.nodes, s.orphans] + \
		"recursos %d   draw %d   fps %d\n" % [s.resources, s.draw_objs, s.fps] + \
		"tropas %d   laço %.1f   resto %.1f ms\n" % [int(s.get("troops", 0)), float(s.get("loop_ms", 0.0)), maxf(float(s.get("frame_ms", 0.0)) - float(s.get("loop_ms", 0.0)) - float(s.get("rcpu_ms", 0.0)), 0.0)] + \
		"quadro %.1f   rcpu %.1f   rgpu %.1f ms\n" % [float(s.get("frame_ms", 0.0)), float(s.get("rcpu_ms", 0.0)), float(s.get("rgpu_ms", 0.0))] + \
		"static %s MB   gpu tex %s MB   buf %s MB\n" % [_mb_text(s, "static_mb"), _mb_text(s, "tex_mb"), _mb_text(s, "buf_mb")] + \
		"cena tex %.1f MB   páginas %d\n" % [float(s.scene_tex_mb), int(s.scene_texture_count)] + \
		"FONTE %d corpos   %d atlas   %.1f MB" % [int(s.font_sizes), int(s.font_pages), float(s.font_mb)] + \
		_top_blocks_text(BOARD_BLOCK_COUNT) + \
		d


func _save_setting() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)  # preserva outras chaves de debug, se houver
	config.set_value("mem_probe", "enabled", _enabled)
	config.save(SETTINGS_PATH)


func _load_setting() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	_enabled = config.get_value("mem_probe", "enabled", false)
