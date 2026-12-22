extends Node2D
## hero_drum_note.gd — uma notinha musical desenhada na hora (sem PixelLab), nascida do tambor
## do Gorlas: sobe, balança e some sozinha via Tween. Spawnada por hero_drum_aura.gd, um nó por
## nota. ver docs/notas/heroes__hero_skill_march.md#notas

var _color: Color = Color.WHITE
var _head: float = 6.0


func setup(color: Color, head_radius: float) -> void:
	_color = color
	_head = maxf(head_radius, 1.0)
	z_index = 19


## Sobe `rise` px em `life` s, balançando, e se apaga sozinha (nasce com prazo de morte).
func play(rise: float, life: float) -> void:
	position.x += randf_range(-_head, _head)
	var sway := randf_range(-0.3, 0.3)
	var tw := create_tween()
	tw.tween_property(self, "position:y", position.y - rise, life) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "rotation", sway, life)
	tw.parallel().tween_property(self, "modulate:a", 0.0, life * 0.6).set_delay(life * 0.4)
	tw.tween_callback(queue_free)


func _draw() -> void:
	var r := _head
	draw_circle(Vector2.ZERO, r, _color)
	var stem_x := r * 0.82
	var stem_top := Vector2(stem_x, -r * 3.4)
	draw_line(Vector2(stem_x, -r * 0.2), stem_top, _color, maxf(r * 0.32, 1.0))
	draw_line(stem_top, stem_top + Vector2(r * 1.3, r * 1.0), _color, maxf(r * 0.28, 1.0))
