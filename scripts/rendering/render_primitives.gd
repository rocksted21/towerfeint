extends RefCounted
class_name RenderPrimitives
## render_primitives.gd — DESENHO CRU compartilhado (quebra de
## match_renderer.gd, 2026-09-09). Texto com contorno, linha de ícone+número,
## retângulo girado e o recorte de um quadro de spritesheet (textura, linha da
## direção, se a animação repete). Nenhuma regra de jogo mora aqui — só as
## primitivas que as outras camadas reusam.
## ver docs/notas/rendering__render_primitives.md#cabecalho
var game: Node2D
var core: MatchRenderer

func _init(match_node: Node2D, renderer: MatchRenderer) -> void:
	game = match_node
	core = renderer

## Texto com contorno preto (8 cópias deslocadas + a cor de cima) — molde único pra…
## ver docs/notas/rendering__render_primitives.md#draw-outlined-text
func _draw_outlined_text(pos: Vector2, text: String, font_size: int, color: Color = Color("fff7df"), canvas: CanvasItem = null) -> void:
	var target: CanvasItem = canvas if canvas != null else game
	var font := ThemeDB.fallback_font
	var outline := Color("1c1526")
	for offset in [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1)]:
		target.draw_string(font, pos + offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline)
	target.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

## Ícone + número com contorno (ver _draw_outlined_text), sem fundo/moldura.
## ver docs/notas/rendering__render_primitives.md#draw-icon-count
func _draw_icon_count(icon_center_x: float, y: float, texture: Texture2D, count: int) -> Vector2:
	var icon_rect := Rect2(Vector2(icon_center_x - game.STATUS_ICON_SIZE / 2.0, y - game.STATUS_ICON_SIZE / 2.0), Vector2(game.STATUS_ICON_SIZE, game.STATUS_ICON_SIZE))
	game.draw_texture_rect(texture, icon_rect, false)
	var text_pos := Vector2(icon_rect.end.x + game.STATUS_ICON_TEXT_GAP, y + 3.5)
	_draw_outlined_text(text_pos, str(count), game.STATUS_COUNT_FONT_SIZE)
	return Vector2(_icon_count_width(count), game.STATUS_ROW_STEP)

## Largura do bloco ícone+número, sem desenhar nada — a coluna de buffs
## permanentes precisa saber onde o bloco MAIS LARGO termina antes de qualquer
## fileira ser desenhada.
func _icon_count_width(count: int) -> float:
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, game.STATUS_COUNT_FONT_SIZE)
	return game.STATUS_ICON_SIZE + game.STATUS_ICON_TEXT_GAP + text_size.x

func _draw_character_frame(character_type: String, animation: String, facing: String, center: Vector2, size: Vector2, started: float, color: Color, flip_h: bool, frame_override: int = -1, loop_animation: bool = false, canvas: CanvasItem = null, fps_scale: float = 1.0) -> void:
	var texture := _character_texture(character_type, animation)
	if texture == null:
		return
	var target: CanvasItem = canvas if canvas != null else game
	var frame_count: int = game.troop_system._animation_frame_count(character_type, animation)
	var frame := frame_override
	if frame < 0:
		var elapsed_frames := int(floor((game.animation_clock - started) * game.SPRITE_FPS * fps_scale))
		# O módulo precisa acontecer ANTES do limite do último frame. O contrário
		# congela a animação no final e impede idle/attack de repetir.
		if loop_animation or _animation_loops(animation):
			frame = int(posmod(float(elapsed_frames), float(frame_count)))
		else:
			frame = mini(elapsed_frames, frame_count - 1)
	var row := _direction_row(facing, character_type)
	var frame_size := _character_frame_size(character_type)
	var source := Rect2(float(frame) * frame_size.x, float(row) * frame_size.y, frame_size.x, frame_size.y)
	if flip_h and facing == "side":
		target.draw_set_transform(center, 0.0, Vector2(-1.0, 1.0))
		target.draw_texture_rect_region(texture, Rect2(-size * 0.5, size), source, color)
		target.draw_set_transform(Vector2.ZERO)
		return
	target.draw_texture_rect_region(texture, Rect2(center - size * 0.5, size), source, color)

func _character_frame_size(raw_character_type: String) -> Vector2:
	var entry: Dictionary = game.HERO_AVATAR_ART.get(game.troop_system._troop_render_alias(raw_character_type), {})
	var size := int(entry.get("frame_size", 64))
	return Vector2(size, size)

func _character_texture(character_type: String, animation: String) -> Texture2D:
	return game.hero_sheet(game.troop_system._troop_render_alias(character_type), animation)

func _animation_loops(animation: String) -> bool:
	return animation == "idle" or animation == "walk" or animation == "run"

## A maioria dos packs segue a ordem de linha padrão (down/up/side).
## ver docs/notas/rendering__render_primitives.md#direction-row
func _direction_row(facing: String, character_type: String = "") -> int:
	var alias: String = game.troop_system._troop_render_alias(character_type)
	if alias in game.SWORDSMAN_ART_TYPES or character_type in game.SWORDSMAN_ART_TYPES:
		return 3 if facing == "up" else 1 if facing == "side" else 0
	return 1 if facing == "up" else 2 if facing == "side" else 0

func _draw_rotated_rect(center: Vector2, size: Vector2, angle: float, color: Color) -> void:
	var half := size * 0.5
	var corners := [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)]
	var points := PackedVector2Array()
	for corner in corners:
		points.append(center + Vector2(corner).rotated(angle))
	game.draw_colored_polygon(points, color)
