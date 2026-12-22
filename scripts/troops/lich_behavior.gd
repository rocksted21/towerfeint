extends TroopBehavior
class_name LichBehavior
## lich_behavior.gd — Lich (especial do infernal). Só decide o projétil da
## skill de projétil (uma das 3 que ele alterna, ver "cast_duration" em
## troop_registry.gd e _resolve_pending_casts/_fire_lich_missile em
## troop_system.gd) — Grimório e Pilares de Fogo não usam este campo (o
## Grimório tem projétil PRÓPRIO fixo em troop_abilities.gd, Pilares de
## ver docs/notas/troops__lich_behavior.md#cabecalho

func _init() -> void:
	if projectile_scene == null:
		projectile_scene = preload("res://scenes/Projectiles/Projectile_Lich_Tornado_Fogo.tscn")
