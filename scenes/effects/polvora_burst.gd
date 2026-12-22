extends Node2D
## Partículas da explosão PÓLVORA.

const FADE_DURATION := 0.50
const FREE_PADDING := 0.12

var _elapsed := 0.0
var _longest_lifetime := 0.0
var _fading := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Ativa apenas as partículas que existem na cena; não depende de nomes
	# fixos como "Estilhacos", que é opcional.
	for child in get_children():
		if not child is CPUParticles2D:
			continue
		var particles := child as CPUParticles2D
		particles.emitting = true
		_longest_lifetime = maxf(_longest_lifetime, particles.lifetime * (1.0 + particles.lifetime_randomness))


func _process(delta: float) -> void:
	_elapsed += delta
	if not _fading and _elapsed >= _longest_lifetime + FREE_PADDING:
		_fading = true
		var fade := create_tween()
		fade.tween_property(self, "modulate:a", 0.0, FADE_DURATION)
		fade.tween_callback(queue_free)
