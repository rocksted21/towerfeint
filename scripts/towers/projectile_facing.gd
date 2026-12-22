extends RefCounted
## projectile_facing.gd — vira o projétil de torre pro alvo, no host
## (tower_projectile_flight) e no cliente (net_vfx_replay). Padrão: gira.
## Com metadata/upright a arte é de PERFIL (pomba do relicário) e só espelha,
## senão voaria de cabeça pra baixo indo pra esquerda.
## ver docs/notas/towers__projectile_facing.md


static func aim(node: Node2D, direction: Vector2) -> void:
	if direction.is_zero_approx():
		return
	if not bool(node.get_meta("upright", false)):
		node.rotation = direction.angle()
		return
	node.rotation = 0.0
	for child in node.get_children():
		if child is AnimatedSprite2D or child is Sprite2D:
			child.flip_h = direction.x < 0.0
