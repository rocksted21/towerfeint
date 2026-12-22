extends Node2D
## core_health_bar_behind.gd — a barra de vida do núcleo como FILHA do invólucro
## da arte, na frente da fila de filhos: desenha antes da arte, então fica atrás
## dela (2026-09-16). O invólucro já anda com a tremida do golpe.

const CoreGate = preload("res://scripts/rendering/core_gate.gd")
const CoreHealthBar = preload("res://scripts/rendering/core_health_bar.gd")

var game: Node2D = null
var team: String = "blue"


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if game == null or not is_instance_valid(game):
		return
	var tuning: Resource = CoreGate.TUNING
	if not bool(tuning.bar_behind_art):
		return
	var life: float = CoreGate.life_ratio(game, team)
	var t: float = CoreGate.pulse_t(game, team)
	var amount: int = int(game.blue_core_hit_amount if team == "blue" else game.red_core_hit_amount)
	var ghost: float = clampf(life + float(amount) / maxf(float(game.CORE_MAX_HP), 1.0), 0.0, 1.0)
	var color: Color = game.BLUE if team == "blue" else game.RED
	CoreHealthBar.draw(self, tuning, Vector2.ZERO, life, ghost, t, color, 1.0 if team == "blue" else -1.0)
