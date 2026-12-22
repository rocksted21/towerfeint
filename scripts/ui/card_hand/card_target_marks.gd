extends Control
## card_target_marks.gd — com a carta de ATAQUE escolhida, cantos pulsando em
## volta de cada torre do rival que dá pra atacar: "toca numa destas". Desde
## 09-29 também a TRILHA DE SETAS da carta até cada uma (card_target_trail.gd).
## ver docs/notas/ui__card_hand__card_hand.md#alvo

const TUNING = preload("res://tuning/card_hand_tuning.tres")
const Trail = preload("res://scripts/ui/card_hand/card_target_trail.gd")

## Retângulos de tela das torres marcadas (a mão reescreve a 20 Hz).
var rects: Array = []
## A carta escolhida na tela (de onde a trilha sai). Vazio = sem trilha.
var source := Rect2()
## Quanto a trilha já andou, em px (a mão soma por quadro).
var phase := 0.0


func set_rects(next: Array) -> void:
	if next != rects:
		rects = next
		queue_redraw()


## Por quadro com o ATAQUE escolhido: carta onde está + trilha andando.
func flow(card: Rect2, dt: float) -> void:
	source = card
	phase += float(TUNING.trail_speed) * dt
	if TUNING.trail_enabled and not rects.is_empty():
		queue_redraw()


func _draw() -> void:
	var c: Color = TUNING.target_color
	for r in rects:
		var box: Rect2 = (r as Rect2).grow(4.0)
		corners(self, box, c)
		if TUNING.trail_enabled and source.has_area():
			Trail.draw(self, source, box, phase)


## Véu + os 4 cantos em volta de uma torre. Estático: o caminho do ataque do herói
## usa o mesmo desenho (assault_trail.gd).
static func corners(canvas: CanvasItem, box: Rect2, c: Color, fill_alpha: float = 0.22) -> void:
	var arm: float = minf(box.size.x, box.size.y) * 0.3
	var fill := c
	fill.a = fill_alpha
	canvas.draw_rect(box, fill)
	for corner in [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]:
		var sx: float = 1.0 if corner.x <= box.get_center().x else -1.0
		var sy: float = 1.0 if corner.y <= box.get_center().y else -1.0
		canvas.draw_line(corner, corner + Vector2(arm * sx, 0.0), c, 6.0)
		canvas.draw_line(corner, corner + Vector2(0.0, arm * sy), c, 6.0)
