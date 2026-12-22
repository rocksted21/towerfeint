extends Node2D
## tower_hit_skulls.gd — CAVEIRINHAS (2026-10-01): a pancada que o herói rival está carregando
## DERRUBA a torre → caveirinhas pulando logo acima da barra de vida dela, olhos acendendo junto
## com o pisca da barra. Camada própria (z 4, a dos selos de torre) porque a da barra fica embaixo
## da arte da torre. Redesenha a 20 Hz só com caveira no ar.
## ver docs/notas/rendering__tower_hit_preview.md#caveiras
const TUNING = preload("res://tuning/tower_assault_tuning.tres")
const Preview = preload("res://scripts/rendering/tower_hit_preview.gd")
const HealthLayer = preload("res://scripts/rendering/tower_health_layer.gd")
## A caveira 7×7: # osso, o olho, n nariz. O contorno escuro (1 px em volta) vai na textura.
const SKULL := [".#####.", "#######", "#oo#oo#", "#oo#oo#", "###n###", ".#####.", ".#.#.#."]
const INK := Color(0.03, 0.02, 0.06)

var match_node: Node2D = null
var _refresh := UiRefresh.new()
## Torres com caveira agora (a pancada carregando derruba).
var _cells: Array = []
var _tex: ImageTexture = null
var _tex_bone := Color.TRANSPARENT


func _process(_delta: float) -> void:
	if match_node == null or not _refresh.due():
		return
	var cells: Array = Preview.lethal_cells(match_node)
	if not cells.is_empty() or not _cells.is_empty():
		queue_redraw()
	_cells = cells


func _draw() -> void:
	var count: int = int(_num("hit_preview_skulls", 3.0))
	if count <= 0 or _cells.is_empty():
		return
	var hand = match_node.board_ring.card_hand if match_node.board_ring != null else null
	var ts = match_node.tower_system
	for cell in _cells:
		# A barra do ROMPER cobre a de vida desta torre: sem caveira em cima dela.
		if hand != null and hand.covers_cell(cell):
			continue
		var team := str(match_node.towers.get(cell, ""))
		_draw_row(HealthLayer.bar_point(match_node, cell, ts._tower_slot(cell), ts._tower_level(cell), team), count)


## A fileira centrada logo acima da barra (meia altura + borda de 2 + 1 de folga), cada uma pulando.
func _draw_row(bar: Vector2, count: int) -> void:
	var tex := _texture()
	var px: float = maxf(_num("hit_preview_skull_px", 1.0), 0.5)
	var size: Vector2 = Vector2(tex.get_size()) * px
	var gap: float = px
	var total: float = size.x * float(count) + gap * float(count - 1)
	var base := Vector2(bar.x - total * 0.5, bar.y - float(TUNING.bar_height) * 0.5 - 3.0 - size.y)
	var nudge: Variant = TUNING.get("hit_preview_skull_nudge")
	if nudge is Vector2:
		base += nudge
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	var bob: float = _num("hit_preview_skull_bob", 2.0)
	var eye_tone: Variant = TUNING.get("hit_preview_eye_color")
	var eye: Color = Color(0.16, 0.04, 0.06).lerp(eye_tone if eye_tone is Color else Color("ff6579"), Preview.blink())
	for i in count:
		var hop: float = absf(sin(t * TAU * 1.5 + float(i) * 0.9)) * bob
		var at: Vector2 = (base + Vector2(float(i) * (size.x + gap), -hop)).round()
		draw_texture_rect(tex, Rect2(at, size), false)
		# Olhos por cima, 2×2 cada (colunas 1 e 4 da caveira, fileira 2; +1 do contorno).
		for col in [2.0, 5.0]:
			draw_rect(Rect2(at + Vector2(col, 3.0) * px, Vector2(2.0, 2.0) * px), eye)


## Osso, nariz e contorno numa textura 9×9, refeita só se a cor do osso mudar no Inspector.
func _texture() -> ImageTexture:
	var tone: Variant = TUNING.get("hit_preview_bone_color")
	var bone: Color = tone if tone is Color else Color("fff4d1")
	if _tex != null and bone == _tex_bone:
		return _tex
	_tex_bone = bone
	var img := Image.create_empty(9, 9, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for pass_index in 2:
		for row in SKULL.size():
			var line: String = SKULL[row]
			for col in line.length():
				var mark: String = line[col]
				if mark == ".":
					continue
				if pass_index == 0:
					for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
						img.set_pixelv(Vector2i(col + 1, row + 1) + step, INK)
				else:
					img.set_pixel(col + 1, row + 1, bone if mark == "#" else INK)
	_tex = ImageTexture.create_from_image(img)
	return _tex


## `.get` com rede: editor aberto com o recurso velho em cache lê null.
func _num(key: String, fallback: float) -> float:
	var value: Variant = TUNING.get(key)
	return float(value) if value != null else fallback
