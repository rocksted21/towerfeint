extends Node
## Ajusta apenas o acabamento visual quando o aparelho não sustenta a partida.
## A simulação nunca é reduzida: ordem, dano e rede continuam exatamente iguais.

signal quality_changed(level: int)
signal particles_enabled_changed(enabled: bool)

const TUNING: ParticleEffectsTuning = preload("res://tuning/particle_effects_tuning.tres")
const SETTINGS_PATH := "user://particle_fx_settings.cfg"
const PARTICLE_FALLBACK_SCAN_SECONDS := 10.0

# 0 = completo, 1 = amount reduzido, 2 = partículas desligadas por FPS baixo.
var quality_level := 0
var _particles_enabled := true
var _elapsed := 0.0
var _particle_scan_elapsed := 0.0
var _bad_samples := 0
var _good_samples := 0
var _known_particles: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_particles_enabled = _load_particles_enabled()
	var tree := get_tree()
	if not tree.node_added.is_connected(_on_node_added):
		tree.node_added.connect(_on_node_added)
	if not tree.scene_changed.is_connected(_on_scene_changed):
		tree.scene_changed.connect(_on_scene_changed)
	call_deferred("_scan_particles")


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < TUNING.sample_seconds:
		return
	var sampled_seconds: float = _elapsed
	_elapsed = 0.0
	_particle_scan_elapsed += sampled_seconds
	if _particle_scan_elapsed >= PARTICLE_FALLBACK_SCAN_SECONDS:
		_particle_scan_elapsed = 0.0
		_scan_particles()
	else:
		_prune_dead_particles()
	if not TUNING.adaptive_quality_enabled:
		return
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	if fps > 0.0 and fps < TUNING.drop_fps:
		_bad_samples += 1
		_good_samples = 0
		if _bad_samples >= TUNING.bad_samples_to_drop and quality_level < 2:
			_set_quality(quality_level + 1)
			_bad_samples = 0
		return
	_bad_samples = 0
	if fps >= TUNING.recover_fps:
		_good_samples += 1
		if _good_samples >= TUNING.good_samples_to_recover and quality_level > 0:
			_set_quality(quality_level - 1)
			_good_samples = 0
	else:
		_good_samples = 0


func quality_name() -> String:
	match quality_level:
		1: return "FX reduzidos"
		2: return "FX mínimos"
		_: return "FX completos"


func is_particles_enabled() -> bool:
	return _particles_enabled


func set_particles_enabled(enabled: bool) -> void:
	if _particles_enabled == enabled:
		return
	_particles_enabled = enabled
	var config := ConfigFile.new()
	config.set_value("particles", "enabled", _particles_enabled)
	var error := config.save(SETTINGS_PATH)
	if error != OK:
		push_warning("[PerformanceGovernor] não salvou preferência de partículas: %s" % error_string(error))
	_apply_all_particles()
	particles_enabled_changed.emit(_particles_enabled)
	print("[PerformanceGovernor] partículas ", "ligadas" if enabled else "desligadas")


func _load_particles_enabled() -> bool:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		return bool(config.get_value("particles", "enabled", TUNING.particles_enabled_by_default))
	return TUNING.particles_enabled_by_default


## SEM argumento: SceneTree.scene_changed do Godot 4.7 não passa a cena (a
## assinatura com `_scene: Node` dava "Method expected 1 argument(s), but
## called with 0" em toda troca de tela — visível em build exportada).
func _on_scene_changed() -> void:
	call_deferred("_scan_particles")


func _on_node_added(node: Node) -> void:
	if node is CPUParticles2D or node is GPUParticles2D:
		# Passe só o instance id: efeitos de teste/cenas curtas podem ser
		# removidos antes do deferred e não devem deixar um Object inválido na fila.
		call_deferred("_register_particle_by_id", node.get_instance_id())


func _register_particle_by_id(instance_id: int) -> void:
	var node := instance_from_id(instance_id) as Node
	if node != null:
		_register_particle(node)


func _scan_particles() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	for node in scene.find_children("", "CPUParticles2D", true, false):
		_register_particle(node)
	for node in scene.find_children("", "GPUParticles2D", true, false):
		_register_particle(node)
	_prune_dead_particles()


func _register_particle(node: Node) -> void:
	if not is_instance_valid(node) or not (node is CPUParticles2D or node is GPUParticles2D):
		return
	var id: int = node.get_instance_id()
	if _known_particles.has(id):
		_apply_particles(node, _known_particles[id])
		return
	var canvas := node as CanvasItem
	var key := _particle_key(node)
	var entry := {
		"node": weakref(node),
		"amount": int(node.get("amount")),
		"emitting": bool(node.get("emitting")),
		"visible": canvas.visible if canvas != null else true,
		"one_shot": bool(node.get("one_shot")),
		"key": key,
		"forced_off": false,
		"resume_emitting": false,
		"resume_visible": true,
	}
	_known_particles[id] = entry
	_apply_particles(node, entry)


func _particle_key(node: Node) -> String:
	var scene_root: Node = node
	var scene_path := ""
	var current: Node = node
	while current != null:
		var candidate_path := current.scene_file_path
		if candidate_path != "":
			scene_path = candidate_path
			scene_root = current
			var parent := current.get_parent()
			while parent != null and parent.scene_file_path == scene_path:
				scene_root = parent
				parent = parent.get_parent()
			break
		current = current.get_parent()
	if scene_path == "":
		var main_scene := get_tree().current_scene
		if main_scene != null:
			scene_root = main_scene
			scene_path = "runtime"
		else:
			return "runtime::%s" % node.get_path()
	var relative_path := "." if is_same(scene_root, node) else str(scene_root.get_path_to(node))
	return "%s::%s" % [scene_path, relative_path]


func _set_quality(level: int) -> void:
	quality_level = clampi(level, 0, 2)
	_apply_all_particles()
	quality_changed.emit(quality_level)
	print("[PerformanceGovernor] ", quality_name())


func _apply_all_particles() -> void:
	for entry in _known_particles.values():
		var node := (entry["node"] as WeakRef).get_ref() as Node
		if node != null:
			_apply_particles(node, entry)


func _apply_particles(node: Node, entry: Dictionary) -> void:
	var original_amount := int(entry["amount"])
	var configured_amount: int = TUNING.amount_for(str(entry["key"]), original_amount)
	var disabled_by_override := configured_amount <= 0
	if configured_amount > 0:
		var multiplier := TUNING.reduced_amount_multiplier if quality_level == 1 else 1.0
		var novo_amount := maxi(1, ceili(float(configured_amount) * multiplier))
		# SÓ ESCREVE SE MUDOU (2026-09-18). Escrever "amount" num
		# CPUParticles2D REDIMENSIONA o buffer e APAGA as partículas vivas.
		# Como isto roda um quadro depois do efeito nascer (node_added ->
		# call_deferred) e de novo a cada reescaneio, todo burst one_shot com
		# explosiveness 1.0 — que cospe tudo no primeiro quadro e não repõe —
		# era varrido em ~2 quadros. Emissor contínuo reenchia e disfarçava.
		# Reescrever o MESMO valor não mudava nada de performance e custava o
		# efeito inteiro.
		if int(node.get("amount")) != novo_amount:
			node.set("amount", novo_amount)

	var should_be_off: bool = not _particles_enabled or quality_level >= 2 or disabled_by_override
	var canvas := node as CanvasItem
	if should_be_off:
		if not bool(entry["forced_off"]):
			entry["resume_emitting"] = bool(node.get("emitting"))
			entry["resume_visible"] = canvas.visible if canvas != null else true
			entry["forced_off"] = true
		node.set("emitting", false)
		if canvas != null:
			canvas.visible = false
		return

	if bool(entry["forced_off"]):
		# Efeito one-shot já interrompido não deve explodir de novo quando o
		# jogador religar partículas ou o FPS se recuperar.
		if not bool(entry["one_shot"]):
			node.set("emitting", bool(entry["resume_emitting"]))
		if canvas != null:
			canvas.visible = bool(entry["resume_visible"])
		entry["forced_off"] = false


func _prune_dead_particles() -> void:
	for id in _known_particles.keys():
		var entry: Dictionary = _known_particles[id]
		if (entry["node"] as WeakRef).get_ref() == null:
			_known_particles.erase(id)
