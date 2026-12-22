extends Node2D
## Símbolo persistente da Consagração: desenho estático, sem _process.

static func sync(body: Node2D, troop: Dictionary) -> void:
	var active := bool(troop.get("religious_consecrated", false)) and int(troop.get("hp", 0)) > 0
	if not active and not body.has_meta(&"religious_consecration_mark"):
		return
	var mark: Node2D = body.get_meta(&"religious_consecration_mark") if body.has_meta(&"religious_consecration_mark") else null
	if not is_instance_valid(mark):
		mark = load("res://scenes/effects/religious_consecration_mark.gd").new()
		mark.name = "ConsecrationMark"
		mark.z_index = 21
		body.add_child(mark)
		body.set_meta(&"religious_consecration_mark", mark)
	mark.visible = active

func _draw() -> void:
	var gold := Color("ffd36b")
	var dark := Color("503c28")
	# Halo acima do contador da Penitência; duas asas indicam ataque carregado.
	var at := Vector2(0, -40)
	draw_arc(at, 8, 0, TAU, 20, dark, 5)
	draw_arc(at, 8, 0, TAU, 20, gold, 2)
	draw_line(at + Vector2(0, -5), at + Vector2(0, 5), Color("fffbe2"), 3)
	draw_line(at + Vector2(-4, -1), at + Vector2(4, -1), Color("fffbe2"), 3)
	for side in [-1.0, 1.0]:
		draw_polyline(PackedVector2Array([at + Vector2(side * 9, 1), at + Vector2(side * 16, -3), at + Vector2(side * 12, 4)]), gold, 2)
	draw_arc(Vector2(0, 10), 12, 0, PI, 16, gold, 2)
