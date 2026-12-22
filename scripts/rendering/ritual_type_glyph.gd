extends RefCounted
class_name RitualTypeGlyph
## ritual_type_glyph.gd — o ÍCONE DE ARQUÉTIPO que acompanha a palavra do ritual
## em andamento ("Construindo"/"Evoluindo") sobre a torre (ver
## match_renderer._draw_ritual_action_word).
## ver docs/notas/rendering__ritual_type_glyph.md#cabecalho

## Cache de textura por caminho — o _draw() do overlay roda todo frame.
static var _icon_cache: Dictionary = {}

static func release_cache() -> void:
	_icon_cache.clear()

## O slot de arquétipo deste projeto, ou "" se ele não tem arquétipo…
## ver docs/notas/rendering__ritual_type_glyph.md#slot-of
static func slot_of(project: Dictionary, game: Node = null) -> String:
	match str(project.get("type", "")):
		"tower", "feint":
			return str(project.get("slot", ""))
		"upgrade", "feint_upgrade":
			if game != null:
				return str(game.tower_system._tower_slot(project.get("target", Vector2i(-1, -1))))
	return ""

static func _texture(path: String) -> Texture2D:
	if _icon_cache.has(path):
		return _icon_cache[path]
	var tex: Texture2D = null
	if path != "" and ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_icon_cache[path] = tex
	return tex

## Desenha o ícone centrado em (`center_x`, `center_y`) — quem chama passa o ponto…
## ver docs/notas/rendering__ritual_type_glyph.md#draw
static func draw(canvas: CanvasItem, center_x: float, center_y: float, slot: String, tuning: TowerBadgeTuning, alpha: float) -> void:
	if slot == "":
		return
	var tex: Texture2D = _texture(ProgressionCatalog.archetype_icon_path(slot))
	if tex == null:
		return
	var size: float = tuning.ritual_type_icon_size
	var rect := Rect2(center_x - size * 0.5, center_y - size * 0.5, size, size)
	# Sombra de 1px em oito direções — mesma leitura sem-caixa da palavra: o
	# ícone cruza arte clara e escura da torre na mesma cena.
	var shadow := Color(0.04, 0.03, 0.02, 0.7 * alpha)
	for off in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
		canvas.draw_texture_rect(tex, Rect2(rect.position + off, rect.size), false, shadow)
	canvas.draw_texture_rect(tex, rect, false, Color(1, 1, 1, alpha))
