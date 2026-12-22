extends Node2D
## destaque.gd — o brilho da célula NÃO congela junto com a virada
## (Engine.time_scale = 0 no início do evento — ver EventStage.begin).

## Imune a get_tree().paused também (menu de opções), mesmo espírito do
## NetManager (PROCESS_MODE_ALWAYS) — não custa nada e evita surpresa se algum
## dia isto rodar por trás de uma pausa de tela.
func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

## A cada intervalo de PAREDE, refaz o truque de "nasce com uma vida inteira
## já simulada" que EventCellSpotlight._preload_particles usa só uma vez no
## nascimento — aqui em loop, pra fingir movimento contínuo enquanto
## Engine.time_scale = 0 zera o delta de TODO MUNDO (mesma armadilha do
## [[feedback_frozen_block_wall_clock]]). Com tempo normal o motor já anima
## sozinho, então isto fica de fora.
const REFRESH_SECONDS := 0.08

var _particles: Array[CPUParticles2D] = []
var _last_refresh_ms := 0


func _ready() -> void:
	for child in get_children():
		var particles := child as CPUParticles2D
		if particles != null:
			_particles.append(particles)
	_last_refresh_ms = Time.get_ticks_msec()


func _process(_delta: float) -> void:
	if Engine.time_scale > 0.0:
		return
	var now := Time.get_ticks_msec()
	if float(now - _last_refresh_ms) < REFRESH_SECONDS * 1000.0:
		return
	_last_refresh_ms = now
	var wall_elapsed := float(now) / 1000.0
	for particles in _particles:
		var lifetime := maxf(particles.lifetime, 0.001)
		particles.preprocess = fmod(wall_elapsed, lifetime)
		particles.restart()
