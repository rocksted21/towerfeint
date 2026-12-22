extends RefCounted
class_name EliteFanCadence
## elite_fan_cadence.gd — o LEQUE da elite sai ESPALHADO no tempo, nunca todos
## no mesmo quadro (2026-09-18). Alivia o pico de spawn e desenha o leque.
## ver docs/notas/towers__elite_fan_cadence.md#cabecalho
const BASELINE := preload("res://tuning/tower_baseline_tuning.tres")


## Segundos entre um tiro e o próximo numa salva de `count` tiros. A salva
## inteira cabe numa FRAÇÃO da recarga, então 3 e 9 tiros levam o mesmo tempo
## total — é isso que impede uma salva de atropelar a seguinte quando o teto do
## nível sobe.
## ver docs/notas/towers__elite_fan_cadence.md#step-for
static func step_for(core: TowerSystem, cell: Vector2i, count: int) -> float:
	if count <= 1:
		return 0.0
	var cooldown := float(core._tower_stats(cell).get("cooldown", 1.4))
	return cooldown * BASELINE.elite_fan_spread_of_cooldown / float(count)


## Chama `shot` uma vez por item de `targets` — o primeiro AGORA, os outros
## espaçados por `step_for`. `shot` recebe o item (tropa ou célula).
static func fire(game: Node2D, core: TowerSystem, cell: Vector2i, owner: String, targets: Array, shot: Callable) -> void:
	if targets.is_empty():
		return
	shot.call(targets[0])
	var step := step_for(core, cell, targets.size())
	if is_zero_approx(step):
		for index in range(1, targets.size()):
			shot.call(targets[index])
		return
	for index in range(1, targets.size()):
		# Lambda captura por VALOR (ver feedback_gdscript_lambda_capture): o
		# alvo tem que sair do array AQUI, nunca dentro do corpo do lambda.
		var target = targets[index]
		var timer := game.get_tree().create_timer(step * float(index))
		timer.timeout.connect(func() -> void: _delayed(game, core, cell, owner, target, shot))


## A torre pode ser destruída, capturada ou apagada entre um tiro e o próximo.
static func _delayed(game: Node2D, core: TowerSystem, cell: Vector2i, owner: String, target, shot: Callable) -> void:
	if not is_instance_valid(game):
		return
	if str(game.towers.get(cell, "neutral")) != owner or core._is_tower_disabled(cell):
		return
	if game.blackout_hits(owner):
		return
	shot.call(target)
