@tool
extends Node2D
## hero_anim_scene.gd — o herói COMO CENA (uma por herói, geradas por
## tools/build_hero_anim_scenes.py).
## ver docs/notas/heroes__hero_anim_scene.md#cabecalho
class_name HeroAnimScene

const ImpactFrames := preload("res://scripts/data/impact_frames.gd")

## Emitido no instante em que a animação ENTRA no quadro do impacto — o mesmo
## instante em que o renderer resolve o dano em partida. É aqui que o FX do
## ultimate deve nascer.
signal impact_reached(frame_index: int)

## Chave do herói na tabela de impacto (orc / infernal / vampire / slime).
## O gerador preenche; não é pra editar na mão.
@export var hero_key := ""
## Qual animação tocar na bancada. Nomes: "<anim>_<direção>", ex. attack_side.
@export var animation := "attack_side":
	set(value):
		animation = value
		_apply_animation()
## Rebate o sprite no eixo X. A folha do LADO é desenhada olhando pra ESQUERDA
## (convenção da casa, ver match_renderer._draw_hero) — ligue isto pra ver o
## herói do lado direito, como o time vermelho aparece em campo.
@export var flip_h := false:
	set(value):
		flip_h = value
		_apply_animation()
## Ritmo do jogo (arcane_feint_match.SPRITE_FPS). Na velocidade errada o golpe
## parece cair em outro quadro — por isso é exportado, mas o padrão é o do jogo.
@export var fps := 12.0:
	set(value):
		fps = maxf(value, 0.1)
		_apply_animation()

var _sprite: AnimatedSprite2D
var _last_frame := -1


func _ready() -> void:
	_sprite = get_node_or_null(^"Sprite") as AnimatedSprite2D
	_apply_animation()


func _process(_delta: float) -> void:
	if _sprite == null:
		return
	var frame := _sprite.frame
	if frame != _last_frame:
		_last_frame = frame
		if frame == impact_frame_index():
			impact_reached.emit(frame)


func _apply_animation() -> void:
	if _sprite == null:
		return
	_sprite.flip_h = flip_h
	_sprite.speed_scale = fps / 12.0
	var frames := _sprite.sprite_frames
	if frames != null and frames.has_animation(animation):
		_sprite.play(animation)


## Quantos quadros tem a animação atual.
func frame_count() -> int:
	if _sprite == null or _sprite.sprite_frames == null:
		return 0
	if not _sprite.sprite_frames.has_animation(animation):
		return 0
	return _sprite.sprite_frames.get_frame_count(animation)


## Índice (base 0) do quadro em que o golpe acerta — MESMA conta do…
## ver docs/notas/heroes__hero_anim_scene.md#impact-frame-index
func impact_frame_index() -> int:
	if not animation.begins_with("attack"):
		return -1
	var total := frame_count()
	if total <= 0:
		return -1
	var default_number := maxi(int(round(float(total) * ImpactFrames.HERO_ATTACK_IMPACT_RATIO)), 1)
	var number := int(ImpactFrames.HERO_ATTACK_IMPACT_FRAMES.get(hero_key, default_number))
	return clampi(number - 1, 0, total - 1)


## Quanto tempo, em SEGUNDOS, do começo da animação até o golpe encostar.
## É este número que o ultimate precisa esperar antes de acender o efeito —
## disparar o FX em zero é o que fazia o efeito chegar depois da pancada.
func impact_time() -> float:
	var index := impact_frame_index()
	if index < 0:
		return 0.0
	return float(index) / maxf(fps, 0.1)


## Onde o golpe encosta, em coordenadas locais da cena (o Marker2D filho).
func impact_position() -> Vector2:
	var marker := get_node_or_null(^"ImpactPoint") as Marker2D
	return marker.position if marker != null else Vector2.ZERO
