extends TroopBehavior
class_name OrcHunterBehavior
## orc_hunter_behavior.gd — script do Caçador Orc (goblin de lança), o
## primeiro caso migrado pro padrão "um script por tropa" (ver
## troop_behavior.gd). Antes disto era só uma entrada num Dictionary
## genérico (TROOP_PROJECTILE_SCENES) — agora é um script de verdade,
## pronto pra ganhar mais comportamento próprio no futuro sem precisar
## ver docs/notas/troops__orc_hunter_behavior.md#cabecalho

## Arremesso duplo (pedido 2026-08-22): de vez em quando ele joga uma
## segunda lança quase junto da primeira, em vez de sempre uma só (ver
## get_extra_shot_chance / _fire_beholder_projectiles).
const EXTRA_SHOT_CHANCE := 0.3

func _init() -> void:
	if projectile_scene == null:
		projectile_scene = preload("res://scenes/Projectiles/Projectile_spear1.tscn")

func get_extra_shot_chance() -> float:
	return EXTRA_SHOT_CHANCE
