extends Node2D
## vampire_bolt.gd — projétil da tropa Vampire à distância (2026-08-27,
## pedido do usuário: tirar o cajado emprestado do Beholder que ela usava
## de placeholder). Corpo desenhado em código (_draw, sem sprite, mesmo
## estilo do ghost_eye.gd): núcleo vermelho-sangue com névoa roxa
## arrastando atrás (nó "Trail"). A IDA reta é a genérica de sempre (ver
## _launch_boomerang_projectile em troop_abilities.gd).
##
## VOLTA (2026-08-30, pedido do usuário): quando a cobra vira, chama
## enter_heal_return() — corpo e rastro ficam VERDES e ela viaja até o
## aliado que recebeu a suga-vida, pra mostrar pro jogador quem foi curado.
## Sem sprite aqui também: só troca de cor das partículas + _draw. O estouro
## da chegada continua próprio daqui: play_impact() pra IDA que não volta,
## play_heal_arrival() pro fim da VOLTA.

@onready var trail: CPUParticles2D = $Trail
@onready var burst: CPUParticles2D = $Burst

const CORE_RADIUS := 4.0
const GLOW_RADIUS := 8.0
const COLOR_GLOW := Color(0.55, 0.05, 0.3, 0.35)
const COLOR_CORE := Color(0.8, 0.05, 0.2, 1.0)
const COLOR_CORE_EDGE := Color(0.25, 0.0, 0.15, 0.9)

# Paleta da VOLTA — verde "cura", pra ninguém confundir com o tiro que fere.
const COLOR_HEAL_GLOW := Color(0.1, 0.6, 0.25, 0.35)
const COLOR_HEAL_CORE := Color(0.2, 0.9, 0.4, 1.0)
const COLOR_HEAL_CORE_EDGE := Color(0.0, 0.35, 0.15, 0.9)
const COLOR_HEAL_TRAIL := Color(0.2, 0.85, 0.4, 0.8)

var _healing := false

func _draw() -> void:
	var glow := COLOR_HEAL_GLOW if _healing else COLOR_GLOW
	var core := COLOR_HEAL_CORE if _healing else COLOR_CORE
	var edge := COLOR_HEAL_CORE_EDGE if _healing else COLOR_CORE_EDGE
	draw_circle(Vector2.ZERO, GLOW_RADIUS, glow)
	draw_circle(Vector2.ZERO, CORE_RADIUS, core)
	draw_arc(Vector2.ZERO, CORE_RADIUS, 0.0, TAU, 16, edge, 1.2)


## A cobra virou pra volta: fica verde e passa a rumar pro aliado curado
## (ver _begin_boomerang_return em troop_abilities.gd).
func enter_heal_return() -> void:
	_healing = true
	if is_instance_valid(trail):
		trail.color = COLOR_HEAL_TRAIL
	queue_redraw()


## Estouro na chegada da IDA (usado quando a cobra NÃO volta) — sem isto o
## projétil só sumia sem nada.
func play_impact() -> void:
	set_process(false)
	burst.emitting = true
	get_tree().create_timer(0.25).timeout.connect(queue_free)


## Estouro VERDE no fim da VOLTA, em cima do aliado curado.
func play_heal_arrival() -> void:
	set_process(false)
	burst.color = COLOR_HEAL_CORE
	burst.emitting = true
	get_tree().create_timer(0.25).timeout.connect(queue_free)
