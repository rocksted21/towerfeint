extends Control
class_name HeroSpritePreview
## hero_sprite_preview.gd — mostra um herói (HERO_AVATAR_ART, ver
## scripts/data/hero_avatar_art.gd) animando dentro de um Control de UI,
## fora de uma partida. Nasceu pra colocar o Zarak (infernal) rodando na
## Title.tscn — "vamos ver como fica" — então tudo exportado pro Inspector
## em vez de const (ver feedback_tunable_via_inspector), pra trocar herói/
## ver docs/notas/ui__hero_sprite_preview.md#cabecalho

const HeroAvatarArt := preload("res://scripts/data/hero_avatar_art.gd")
const LazyArt := preload("res://scripts/data/lazy_art.gd")

const SPRITE_FPS := 12.0

signal animation_finished

@export var hero_id: String = "infernal"
@export var animation: String = "idle"
@export_enum("down", "up", "side") var facing: String = "down"
@export var flip_h: bool = false
@export var loop: bool = true

## SKIN (2026-09-19): tabela de arte no formato de HERO_AVATAR_ART que
## substitui a do herói — é como a janela SKINS mostra uma skin de herói
## (ver HeroSkinCatalog.art). Vazia = a arte normal do herói.
var art_override: Dictionary = {}

var _elapsed: float = 0.0
var _finished_emitted: bool = false


## Troca de animação reiniciando o relógio (senão o frame inicial da nova animação…
## ver docs/notas/ui__hero_sprite_preview.md#play
func play(anim: String, do_loop: bool = true) -> void:
	animation = anim
	loop = do_loop
	_elapsed = 0.0
	_finished_emitted = false


func _art() -> Dictionary:
	return art_override if not art_override.is_empty() else HeroAvatarArt.HERO_AVATAR_ART.get(hero_id, {})


func _sheet() -> Texture2D:
	if art_override.is_empty():
		return HeroAvatarArt.sheet(hero_id, animation)
	return LazyArt.texture(str(art_override.get(animation, art_override.get("idle", ""))))


func _frame_count() -> int:
	return int(_art().get("frames", {}).get(animation, 1))


func _process(delta: float) -> void:
	_elapsed += delta
	if not loop and not _finished_emitted:
		var elapsed_frames := int(floor(_elapsed * SPRITE_FPS))
		if elapsed_frames >= _frame_count() - 1:
			_finished_emitted = true
			animation_finished.emit()
	queue_redraw()


func _draw() -> void:
	var art: Dictionary = _art()
	if art.is_empty():
		return
	var texture: Texture2D = _sheet()
	if texture == null:
		return

	var frame_size: float = float(art.get("frame_size", 64))
	var frame_count: int = _frame_count()
	var elapsed_frames := int(floor(_elapsed * SPRITE_FPS))
	var frame: int = int(posmod(float(elapsed_frames), float(frame_count))) if loop else mini(elapsed_frames, frame_count - 1)

	var row := 1 if facing == "up" else 2 if facing == "side" else 0
	var source := Rect2(float(frame) * frame_size, float(row) * frame_size, frame_size, frame_size)

	# Quadrado centralizado em `size` (equivalente ao STRETCH_KEEP_ASPECT_CENTERED
	# de um TextureRect) -- os frames são sempre quadrados, mas a caixa que este
	# Control ocupa nem sempre é (ver TurnZeroScreen._add_portrait).
	var side: float = minf(size.x, size.y)
	var dest := Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side))
	if flip_h:
		draw_set_transform(size * 0.5, 0.0, Vector2(-1.0, 1.0))
		draw_texture_rect_region(texture, Rect2(-dest.size * 0.5, dest.size), source)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect_region(texture, dest, source)
