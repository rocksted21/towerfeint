extends Node2D
## hero_home_task_layer.gd — onde o efeito do +MANA/+OURO é desenhado: canvas SEM o shader de
## contorno do herói (mesmo motivo da assault_charge_layer). Duas na HeroLayer: a de trás (aura,
## pó) e a da frente (faíscas). Só redesenha por quadro com alguém meditando/minerando.
## ver docs/notas/heroes__base__hero_home_task.md#efeito
const Fx = preload("res://scripts/heroes/base/hero_home_task_fx.gd")

var match_node: Node2D = null
## true = faíscas (na frente do herói); false = aura/pó (atrás dele).
var front := false
var _was_busy := false


func _process(_delta: float) -> void:
	var task = match_node.hero_home_task if match_node != null else null
	var busy: bool = task != null and (task.active("blue") or task.active("red"))
	if busy or _was_busy:
		queue_redraw()
	_was_busy = busy


func _draw() -> void:
	if match_node == null or match_node.renderer == null or match_node.hero_home_task == null:
		return
	# Onde o herói foi desenhado com tarefa (render_heroes grava a cada desenho dele).
	var spots: Dictionary = match_node.renderer.heroes.home_fx
	var clock: float = float(match_node.animation_clock)
	for team in spots.keys():
		if match_node.hero_home_task.pose(team).is_empty():
			spots.erase(team)
			continue
		var spot: Dictionary = spots[team]
		if front:
			Fx.draw_front(self, spot.center, spot.size, spot.pose, clock, str(team))
			_draw_exposed_towers(str(team), spot.pose, clock)
		else:
			Fx.draw_back(self, spot.center, spot.size, spot.pose, clock)


## SEM DEFESA Ns nas torres de quem medita PRESO — só pro RIVAL (10-02). Desde 10-03 os segundos
## já descontam o tempo do golpe: some quando sair agora não chega antes da DEFESA dele.
## ver docs/notas/heroes__base__hero_home_task.md#sem-defesa
func _draw_exposed_towers(team: String, pose: Dictionary, clock: float) -> void:
	if not bool(pose.get("rival", false)) or not bool(pose.get("exposed", false)) or str(Fx.TUNING.exposed_label) == "":
		return
	var ts = match_node.tower_system
	var open = match_node.hero_home_task.open
	for cell in match_node.towers:
		if str(match_node.towers[cell]) != team:
			continue
		var secs: float = open.left(team, cell) if open != null else float(pose.get("left", 0.0))
		if secs <= 0.0:
			continue
		var foot: Vector2 = ts._tower_visual_position(cell, ts._tower_slot(cell), ts._tower_level(cell))
		Fx.draw_exposed_tag(self, foot, secs, clock)
