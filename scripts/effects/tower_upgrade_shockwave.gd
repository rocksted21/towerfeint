extends Node2D
## Clarão que ESTOURA saindo da torre no instante em que um upgrade termina —
## pedido do usuário 2026-08-28: "igual a explosão da estrela da morte de star
## wars". Puramente visual, sem barra de progresso, sem dano. Autodestrói
## sozinho: quem instancia (ver ritual_system._complete_project) não precisa
## dar queue_free().
## ver docs/notas/effects__tower_upgrade_shockwave.md#cabecalho

## Folga depois do lifetime da partícula mais longa, pra não cortar o rabo do
## clarão no último quadro.
const FREE_PADDING := 0.35
## Só usado quando a cena não tem partícula nenhuma pra medir.
const FALLBACK_LIFETIME := 1.0
var _started_ms := -1
var _longest_lifetime := FALLBACK_LIFETIME


func _particle_nodes() -> Array[CPUParticles2D]:
	var out: Array[CPUParticles2D] = []
	for child in get_children():
		if child is CPUParticles2D:
			out.append(child)
	return out


## color = cor do time (BLUE/RED do game). Chamada por
## ritual_system._spawn_tower_upgrade_shockwave ANTES do nó entrar na árvore
## em alguns caminhos, então não depende de @onready.
func apply(color: Color) -> void:
	for p in _particle_nodes():
		p.color = Color(color.r, color.g, color.b, p.color.a)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_started_ms = Time.get_ticks_msec()
	var particles := _particle_nodes()
	if particles.is_empty():
		# Cena sem nada pra mostrar: some em silêncio em vez de ficar pendurada
		# na árvore pra sempre.
		queue_free()
		return
	for p in particles:
		p.emitting = true
		_longest_lifetime = maxf(_longest_lifetime, p.lifetime * (1.0 + p.lifetime_randomness))


func _process(_delta: float) -> void:
	if _started_ms < 0:
		return
	var elapsed := float(Time.get_ticks_msec() - _started_ms) / 1000.0
	# Durante a revelação Engine.time_scale fica em zero. Repreenche a idade
	# visual da partícula com relógio de parede para o clarão não congelar.
	if Engine.time_scale <= 0.0:
		for p in _particle_nodes():
			p.preprocess = minf(elapsed, p.lifetime)
			p.restart()
			p.emitting = elapsed < p.lifetime
	if elapsed >= _longest_lifetime + FREE_PADDING:
		queue_free()
