extends Resource
class_name TroopBehavior
## troop_behavior.gd — base do "script por tropa" (Profundidade A do
## refactor, ver REFACTOR_NOTES.md). Tropas continuam sendo Dictionary
## dentro de troops: Array[Dictionary] em arcane_feint_match.gd — isso NÃO
## muda aqui. O que muda é ONDE mora o comportamento específico de um tipo:
## em vez de um "if hero == X" espalhado nas funções de combate, a tropa
## ver docs/notas/troops__troop_behavior.md#cabecalho

## Projétil PRÓPRIO desta tropa quando ataca à distância (ver…
## ver docs/notas/troops__troop_behavior.md#projectile-scene
@export var projectile_scene: PackedScene

func get_projectile_scene() -> PackedScene:
	return projectile_scene

## Chance (0.0-1.0) de, ao atirar, disparar uma SEGUNDA lança/flecha extra
## (ver _fire_beholder_projectiles em troop_system.gd) — 0.0 por padrão,
## nenhuma tropa tem arremesso duplo a menos que sobrescreva isto.
func get_extra_shot_chance() -> float:
	return 0.0
