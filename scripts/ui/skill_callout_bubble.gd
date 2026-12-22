extends PanelContainer
## skill_callout_bubble.gd — o BALÃO DE QUADRINHO da skill (2026-09-28): o herói
## "fala" a frase dela, preso na cabeça dele, nos dois aparelhos. Vive `life`
## segundos de PAREDE (mundo parado não congela a fala) e se apaga sozinho.
## ver docs/notas/ui__skill_callout_bubble.md#cabecalho
const INK := Color(0.10, 0.07, 0.12)
const PAPER := Color(0.98, 0.95, 0.86)
const MARGIN := 16.0

var game: Node2D
var team := "blue"
var life := 2.2
var lift := Vector2(0.0, -44.0)
var tail := 12.0
var border: Color = Color.WHITE
var _born_ms := 0
var _tail_node: Polygon2D = null
var _tail_edge: Polygon2D = null


## `icon` (opcional): ícone à ESQUERDA da frase, em escala 1 (o ATAQUE usa, ver tower_assault_call.gd).
func setup(match_node: Node2D, who: String, text: String, font_size: int, color: Color, icon: Texture2D = null) -> void:
	game = match_node
	team = who
	border = color
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAPER
	sb.border_color = border
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(UIKit.BLOCK_CORNER)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	add_theme_stylebox_override("panel", sb)
	var label := UIKit.pixel_label(text, font_size, INK, HORIZONTAL_ALIGNMENT_CENTER)
	label.add_theme_constant_override("outline_size", 0)
	if icon == null:
		add_child(label)
	else:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		var pic := TextureRect.new()
		pic.texture = icon
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.expand_mode = TextureRect.EXPAND_KEEP_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
		row.add_child(label)
		add_child(row)
	# Rabinho do balão apontando pro herói: borda na cor do time + papel por cima.
	_tail_edge = Polygon2D.new()
	_tail_edge.color = border
	_tail_node = Polygon2D.new()
	_tail_node.color = PAPER
	add_child(_tail_edge)
	add_child(_tail_node)
	_born_ms = Time.get_ticks_msec()
	modulate = Color(1, 1, 1, 0)


func _process(_delta: float) -> void:
	var age: float = float(Time.get_ticks_msec() - _born_ms) / 1000.0
	if game == null or not is_instance_valid(game) or age >= life:
		queue_free()
		return
	# Pop de quadrinho: cresce passando do ponto e assenta; some no último 0,3 s.
	var pop: float = clampf(age / 0.16, 0.0, 1.0)
	var s: float = lerpf(0.4, 1.12, pop) if age < 0.16 else lerpf(1.12, 1.0, clampf((age - 0.16) / 0.08, 0.0, 1.0))
	scale = Vector2.ONE * s
	modulate.a = minf(clampf(age / 0.1, 0.0, 1.0), clampf((life - age) / 0.3, 0.0, 1.0))
	_follow()


## Em cima da cabeça do herói (na base ou já em campo), sem sair da tela.
func _follow() -> void:
	var head: Vector2 = game.get_global_transform_with_canvas() * (HeroMotion.draw_pos(game, team) + lift)
	var view: Vector2 = get_viewport_rect().size
	var box: Vector2 = size
	pivot_offset = Vector2(box.x * 0.5, box.y + tail)
	var x: float = clampf(head.x - box.x * 0.5, MARGIN, maxf(view.x - box.x - MARGIN, MARGIN))
	var y: float = clampf(head.y - box.y - tail, MARGIN, maxf(view.y - box.y - MARGIN, MARGIN))
	position = Vector2(x, y)
	# O rabinho acompanha o herói mesmo quando o balão encosta na borda.
	var tip_x: float = clampf(head.x - x, 18.0, box.x - 18.0)
	var base_y: float = box.y - 4.0
	_tail_edge.polygon = PackedVector2Array([Vector2(tip_x - 12.0, base_y), Vector2(tip_x + 12.0, base_y), Vector2(tip_x, base_y + tail + 5.0)])
	_tail_node.polygon = PackedVector2Array([Vector2(tip_x - 7.0, base_y - 1.0), Vector2(tip_x + 7.0, base_y - 1.0), Vector2(tip_x, base_y + tail - 1.0)])
