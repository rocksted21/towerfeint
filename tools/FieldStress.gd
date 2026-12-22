extends "res://tools/PerfProbe.gd"
## BANCADA DE CAMPO CHEIO (2026-09-16, auditoria de FPS) — PerfProbe com as duas
## zonas lotadas de torre (níveis 1/2/3 e variantes misturados) e leva de reforço
## forçada até cada time ter `alvo` tropas vivas. Núcleos ficam cheios.
## ver HANDOFF_2026-09-16_FPS.md
##
##   "$G" --path . --rendering-driver metal res://tools/FieldStress.tscn -- orc vampire 42 22 ts=1 vsync=0 alvo=40
##
## Knobs além dos da PerfProbe (ts=, prof=1, vsync=0):
##   alvo=N       tropas vivas por time (padrão 40; dá ~80-90 em campo)
##   onda=S       segundos entre levas forçadas
##   nivel=1|2|3  todas as torres no mesmo nível (padrão: misto)
##   semtorre=1   não planta torre
##   rede=1       a cada 4 s mede quanto custaria o retrato online das tropas
##   sem=a,b      desliga pra comparar: particula, fisica, anim, torrefx, todos
## FPS comparável: rodar pelo menos 40 s e olhar a MEDIANA das linhas PERF depois
## de t=12s — a quantidade de tropa varia bastante entre rodadas.
var _alvo := 40
var _onda := 1.5
var _nivel := "misto"
var _semtorre := false
var _rede := false
var _sem: PackedStringArray = []
var _seeded := false
var _frames_seen := 0
var _wave_accum := 0.0
var _rede_accum := 0.0
var _sem_accum := 0.0

const BLUE_LAYOUT := [
	# [slot, âncora, nível no modo misto, índice da variante]
	["melee_base", Vector2i(0, 1), 3, 0],
	["melee_especial", Vector2i(1, 1), 1, 1],
	["alcance", Vector2i(2, 1), 2, 2],
	["melee_base", Vector2i(4, 1), 1, 3],
	["especial", Vector2i(0, 7), 3, 0],
	["alcance", Vector2i(3, 7), 3, 0],
]
const RED_LAYOUT := [
	["melee_base", Vector2i(10, 1), 2, 1],
	["melee_especial", Vector2i(9, 1), 3, 0],
	["alcance", Vector2i(7, 1), 1, 1],
	["melee_base", Vector2i(6, 1), 3, 2],
	["especial", Vector2i(8, 7), 2, 1],
	["alcance", Vector2i(6, 7), 3, 2],
]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("alvo="):
			_alvo = int(a.substr(5))
		elif a.begins_with("onda="):
			_onda = float(a.substr(5))
		elif a.begins_with("nivel="):
			_nivel = a.substr(6)
		elif a == "semtorre=1":
			_semtorre = true
		elif a == "rede=1":
			_rede = true
		elif a.begins_with("sem="):
			_sem = a.substr(4).split(",")
	super._ready()


func _process(delta: float) -> void:
	super._process(delta)
	if game == null or not is_instance_valid(game):
		return
	_frames_seen += 1
	game.blue_core = game.CORE_MAX_HP
	game.red_core = game.CORE_MAX_HP
	if _frames_seen < 10:
		return
	if not _seeded:
		_seeded = true
		if not _semtorre:
			_seed("blue", BLUE_LAYOUT)
			_seed("red", RED_LAYOUT)
		print("STRESS: torres=%d nivel=%s alvo=%d" % [game.towers.size(), _nivel, _alvo])
	var wall_delta := delta / maxf(_ts, 0.001)
	if _rede:
		_rede_accum += wall_delta
		if _rede_accum >= 4.0:
			_rede_accum = 0.0
			_probe_snapshot()
	if not _sem.is_empty():
		_sem_accum += wall_delta
		if _sem_accum >= 0.5:
			_sem_accum = 0.0
			_apply_sem()
	_wave_accum += wall_delta
	if _wave_accum < _onda:
		return
	_wave_accum = 0.0
	var counts := {"blue": 0, "red": 0}
	for t in game.troops:
		counts[str(t.team)] = int(counts.get(str(t.team), 0)) + 1
	if int(counts.blue) < _alvo or int(counts.red) < _alvo:
		game.tower_system._spawn_tower_reinforcements()


func _seed(team: String, layout: Array) -> void:
	for entry in layout:
		var slot: String = entry[0]
		var anchor: Vector2i = entry[1]
		if game.towers.has(anchor) or not game.tower_system.geometry._is_tower_footprint_free(anchor, slot):
			print("STRESS: pulei %s %s %s (ocupado)" % [team, slot, str(anchor)])
			continue
		var level: int = int(entry[2]) if _nivel == "misto" else int(_nivel)
		game.towers[anchor] = team
		game.tower_levels[anchor] = level
		game.tower_archetypes[anchor] = slot
		if game.TOWER_VARIANTS.has(slot):
			var keys: Array = game.TOWER_VARIANTS[slot].keys()
			game.tower_variants[anchor] = keys[int(entry[3]) % keys.size()]
		game.tower_feeder_row[anchor] = anchor.y
		game.tower_system._register_tower_footprint(anchor, slot)
		game.tower_system._sync_tower_node(anchor)
		print("STRESS: %s %s %s nv%d var=%s" % [team, slot, str(anchor), level, str(game.tower_variants.get(anchor, "-"))])


## Quanto custaria o retrato de rede das tropas AGORA (o host monta ~15/s).
func _probe_snapshot() -> void:
	var nm = NetMatch.new(game) if game.net_match == null else game.net_match
	var t0 := Time.get_ticks_usec()
	var total_bytes := 0
	var worst_bytes := 0
	for troop in game.troops:
		var bytes := var_to_bytes(nm._sanitize(troop)).size()
		total_bytes += bytes
		worst_bytes = maxi(worst_bytes, bytes)
	print("SNAPSHOT tropas=%d sanitize=%.1fms bytes_total=%d pior_tropa=%d" % [
		game.troops.size(), float(Time.get_ticks_usec() - t0) / 1000.0, total_bytes, worst_bytes])


## Desliga grupos de nó pra medir quanto cada um custa (ver `sem=` no cabeçalho).
func _apply_sem() -> void:
	var all_on := "todos" in _sem
	if all_on or "particula" in _sem:
		for n in game.find_children("*", "CPUParticles2D", true, false):
			n.emitting = false
			n.visible = false
			n.process_mode = Node.PROCESS_MODE_DISABLED
	if all_on or "anim" in _sem:
		for n in game.find_children("*", "AnimatedSprite2D", true, false):
			n.process_mode = Node.PROCESS_MODE_DISABLED
	if all_on or "fisica" in _sem:
		for n in game.find_children("*", "CollisionObject2D", true, false):
			n.collision_layer = 0
			n.collision_mask = 0
			if n is Area2D:
				n.monitoring = false
				n.monitorable = false
		for n in game.find_children("*", "CollisionShape2D", true, false):
			n.disabled = true
	if all_on or "torrefx" in _sem:
		for n in game.find_children("*", "Node2D", true, false):
			var sc = n.get_script()
			if sc != null and str(sc.resource_path).ends_with("tower_level_fx.gd"):
				n.set_process(false)
