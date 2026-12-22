extends Node

const AURA_SCENE: PackedScene = preload("res://scenes/Infernal/InfernalEmberAura.tscn")
const FORJA_SCENE: PackedScene = preload("res://scenes/effects/ForjaFogoFX.tscn")
const AURA_KEY := "res://scenes/Infernal/InfernalEmberAura.tscn::."
const FORJA_GLOW_KEY := "res://scenes/effects/ForjaFogoFX.tscn::Brilho"


func _ready() -> void:
	var original_override: int = PerformanceGovernor.TUNING.amount_overrides.get(AURA_KEY, -1)
	PerformanceGovernor.TUNING.amount_overrides.set(AURA_KEY, 1)
	var aura := AURA_SCENE.instantiate() as CPUParticles2D
	add_child(aura)
	await get_tree().process_frame
	await get_tree().process_frame

	var aura_entry: Dictionary = PerformanceGovernor._known_particles.get(aura.get_instance_id(), {})
	var key_matches: bool = PerformanceGovernor._particle_key(aura) == AURA_KEY
	var amount_matches: bool = aura.amount == 1
	var registered: bool = not aura_entry.is_empty()
	var forja := FORJA_SCENE.instantiate()
	add_child(forja)
	await get_tree().process_frame
	await get_tree().process_frame
	var glow := forja.find_child("Brilho", true, false)
	var child_path_matches: bool = glow != null and PerformanceGovernor._particle_key(glow) == FORJA_GLOW_KEY
	var master_before: bool = PerformanceGovernor._particles_enabled
	PerformanceGovernor._particles_enabled = false
	if registered:
		PerformanceGovernor._apply_particles(aura, aura_entry)
	var stopped_and_hidden: bool = not aura.emitting and not aura.visible
	PerformanceGovernor._particles_enabled = true
	if registered:
		PerformanceGovernor._apply_particles(aura, aura_entry)
	var loop_restored: bool = aura.emitting and aura.visible
	PerformanceGovernor._particles_enabled = master_before
	if registered:
		PerformanceGovernor._apply_particles(aura, aura_entry)

	var burst := CPUParticles2D.new()
	burst.one_shot = true
	burst.amount = 1
	burst.lifetime = 100.0
	burst.emitting = true
	add_child(burst)
	await get_tree().process_frame
	await get_tree().process_frame
	var burst_entry: Dictionary = PerformanceGovernor._known_particles.get(burst.get_instance_id(), {})
	PerformanceGovernor._particles_enabled = false
	if not burst_entry.is_empty():
		PerformanceGovernor._apply_particles(burst, burst_entry)
	PerformanceGovernor._particles_enabled = true
	if not burst_entry.is_empty():
		PerformanceGovernor._apply_particles(burst, burst_entry)
	var burst_not_replayed: bool = not burst.emitting
	PerformanceGovernor._particles_enabled = master_before
	if not burst_entry.is_empty():
		PerformanceGovernor._apply_particles(burst, burst_entry)
	if original_override < 0:
		PerformanceGovernor.TUNING.amount_overrides.erase(AURA_KEY)
	else:
		PerformanceGovernor.TUNING.amount_overrides.set(AURA_KEY, original_override)
	if registered:
		PerformanceGovernor._apply_particles(aura, aura_entry)

	var passed: bool = key_matches and child_path_matches and amount_matches and registered and stopped_and_hidden and loop_restored and burst_not_replayed
	print("Particle governor probe: root_key=%s child_key=%s amount=%s registered=%s toggle=%s one_shot_not_replayed=%s" % [
		str(key_matches), str(child_path_matches), str(amount_matches), str(registered), str(stopped_and_hidden and loop_restored), str(burst_not_replayed),
	])
	if not passed:
		push_error("Particle amount mapping or global toggle failed.")
		get_tree().quit(1)
	else:
		print("PASS: scene key/amount, global loop toggle, and one-shot non-replay.")
		get_tree().quit(0)
