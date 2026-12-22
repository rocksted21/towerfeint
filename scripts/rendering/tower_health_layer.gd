extends Node2D
## tower_health_layer.gd — a VIDA da torre (barra no pé, SEMPRE visível desde que
## ela nasce, pedido 2026-09-26) e a BOLHA do ESCUDO. Redesenha pelo portão de
## 20 Hz (UiRefresh), nunca por quadro. Os dados moram em tower_health.gd.
## ver docs/notas/towers__tower_health.md#desenho
const TUNING = preload("res://tuning/tower_assault_tuning.tres")
## O GOLPE NA BARRA (10-01): o pedaço que a pancada carregando vai tirar, piscando.
const HitPreview = preload("res://scripts/rendering/tower_hit_preview.gd")
const HP_PER_LEVEL_LIFE := 100.0

var match_node: Node2D = null
var _refresh := UiRefresh.new()
var _was_active := false
var _bubble: Texture2D = null
var _badge_scene: PackedScene = null
## célula -> selo do escudo vivo (nasce/morre só quando o escudo muda).
var _badges := {}


func _ready() -> void:
	var path := str(TUNING.shield_bubble)
	if path != "" and ResourceLoader.exists(path):
		_bubble = load(path)
	var badge := str(TUNING.shield_fx_scene)
	if badge != "" and ResourceLoader.exists(badge):
		_badge_scene = load(badge)


func _process(_delta: float) -> void:
	if match_node == null or match_node.tower_health == null:
		return
	var active: bool = not match_node.towers.is_empty()
	if active and _refresh.due():
		queue_redraw()
		_sync_badges()
	elif _was_active and not active:
		queue_redraw()
	_was_active = active


func _draw() -> void:
	if match_node == null or match_node.tower_health == null:
		return
	var health = match_node.tower_health
	# A torre evoluindo do rival mostra a barra do ROMPER no lugar desta (ver romper_bar.gd).
	var hand = match_node.board_ring.card_hand if match_node.board_ring != null else null
	for cell in match_node.towers.keys():
		if not health.can_be_hit(cell):
			continue
		# Pé = onde a ARTE pisa (a mesma conta que posiciona o nó da torre); o chão
		# reservado desce mais que a arte e jogava a barra pra fora da tela.
		var ts = match_node.tower_system
		var slot: String = ts._tower_slot(cell)
		var level: int = ts._tower_level(cell)
		var center: Vector2 = ts._tower_visual_position(cell, slot, level)
		var side_team := str(match_node.towers.get(cell, ""))
		var color: Color = match_node.BLUE if side_team == "blue" else match_node.RED
		if health.shielded(cell) and not health.cast.pending(cell):
			_draw_bubble(center)
		if hand != null and hand.covers_cell(cell):
			continue
		if health.guard != null and health.guard.covers_bar(cell):
			continue
		var preview: Dictionary = HitPreview.of(match_node, cell)
		if TUNING.bar_always or health.life(cell) < 0.999 or not preview.is_empty():
			var max_hp := roundi(health.level_life(cell) * HP_PER_LEVEL_LIFE)
			var current_hp := clampi(roundi(float(max_hp) * health.life(cell)), 0, max_hp)
			_draw_bar(bar_point(match_node, cell, slot, level, side_team), health.life(cell), color, health.shielded(cell), current_hp, max_hp, preview)


## Centro da barra de vida da torre `slot`/`level` em `cell` (coordenadas do tabuleiro).
## A barra do ROMPER usa a MESMA conta pra cair no mesmo lugar (ver romper_bar.gd).
static func bar_point(game: Node2D, cell: Vector2i, slot: String, level: int, team: String) -> Vector2:
	var foot: Vector2 = game.tower_system._tower_visual_position(cell, slot, level)
	var bar_offset: Vector2 = TUNING.bar_offset
	# A arte da Torre_Orc_Especial_Nivel3 fica bem acima do pé; os níveis
	# 1 e 2 precisam da barra 8 px abaixo da posição padrão.
	if game._hero_id_for_team(team) == "orc" and slot == "especial":
		if level == 3:
			bar_offset = Vector2(TUNING.bar_offset.x, -48.0)
		elif level == 1 or level == 2:
			bar_offset.y += 8.0
	# Especial nv3 do Religiosos: barra 8 px mais baixa (pedido 2026-10-01).
	elif game._hero_id_for_team(team) == "religiosos" and slot == "especial" and level == 3:
		bar_offset.y += 8.0
	return foot + bar_offset


func _draw_bar(at: Vector2, life: float, color: Color, shielded: bool, current_hp: int, max_hp: int, preview: Dictionary = {}) -> void:
	var w: float = TUNING.bar_width
	var h: float = TUNING.bar_height
	var origin := at - Vector2(w * 0.5, h * 0.5)
	var border: Color = Color(0.55, 0.85, 1.0) if shielded else TUNING.bar_border_color
	draw_rect(Rect2(origin - Vector2(2, 2), Vector2(w + 4, h + 4)), border, true)
	draw_rect(Rect2(origin, Vector2(w, h)), TUNING.bar_track_color, true)
	var fill := Color(color.r, color.g, color.b, 1.0).lerp(TUNING.bar_low_color, 1.0 - clampf(life, 0.0, 1.0))
	draw_rect(Rect2(origin, Vector2(w * clampf(life, 0.0, 1.0), h)), fill, true)
	if not preview.is_empty():
		HitPreview.draw_chunk(self, origin, w, h, life, preview)
	# Fio claro no topo, o mesmo volume das barras de tropa e do núcleo.
	draw_rect(Rect2(origin, Vector2(w * clampf(life, 0.0, 1.0), maxf(h * 0.3, 1.0))), Color(1, 1, 1, 0.35), true)
	var text := str(current_hp)
	var font: Font = GameLogo.pixel_font()
	var font_size := 8
	while font_size > 4 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > w - 4.0:
		font_size -= 1
	var text_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := origin.y + (h - font.get_height(font_size)) * 0.5 + font.get_ascent(font_size)
	var text_pos := Vector2(origin.x + (w - text_width) * 0.5, baseline)
	draw_string_outline(font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 1, TUNING.bar_border_color)
	draw_string(font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)


## Efeito do escudo por torre: nasce quando o escudo sobe, morre quando acaba (20 Hz).
func _sync_badges() -> void:
	if _badge_scene == null:
		return
	var health = match_node.tower_health
	for cell in _badges.keys():
		if not health.shielded(cell) or not match_node.towers.has(cell):
			if is_instance_valid(_badges[cell]):
				_badges[cell].queue_free()
			_badges.erase(cell)
	for cell in match_node.towers.keys():
		if _badges.has(cell) or not health.shielded(cell) or health.cast.pending(cell):
			continue
		var node := _badge_scene.instantiate() as Node2D
		if node == null:
			continue
		var ts = match_node.tower_system
		node.position = ts._tower_visual_position(cell, ts._tower_slot(cell), ts._tower_level(cell)) + TUNING.shield_fx_offset
		node.scale = Vector2.ONE * float(TUNING.shield_fx_scale)
		add_child(node)
		_badges[cell] = node


func _draw_bubble(center: Vector2) -> void:
	if _bubble == null:
		return
	var side: float = float(match_node.CELL) * TUNING.shield_bubble_cells
	var hz: float = TUNING.shield_pulse_hz
	var pulse: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 1000.0 * TAU * hz) if hz > 0.0 else 1.0
	var tint := Color(1, 1, 1, TUNING.shield_bubble_alpha * lerpf(0.8, 1.0, pulse))
	var rect := Rect2(center + TUNING.shield_bubble_offset - Vector2(side, side) * 0.5, Vector2(side, side))
	draw_texture_rect(_bubble, rect, false, tint)
