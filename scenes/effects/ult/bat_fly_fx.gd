extends Node2D
## bat_fly_fx.gd — MORCEGO da REVOADA (Velara, 2026-10-05): voa de um ponto a outro batendo
## asa. Quem move é o tween de quem o criou (host ou replay do cliente); ele só vira pro lado
## em que anda. Arte do morcego do Caixão (morcego.png, cabeça pra direita).
## ver docs/notas/heroes__ult_strikes.md#revoada

const TEXTURE := preload("res://tilesets/torres_recorte/Torre_Vampire_MeleeBase_Morcego/morcego.png")
const FRAME := 32
const FRAMES := 5

@export var fps := 16.0
@export var size := 0.75
## Prazo de segurança: se ninguém o apagar, some sozinho.
@export var max_life := 2.5

var _sprite: Sprite2D
var _last := Vector2.INF
var _life := 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = TEXTURE
	_sprite.hframes = FRAMES
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2.ONE * size
	_sprite.frame = randi() % FRAMES
	add_child(_sprite)


func _process(delta: float) -> void:
	_life += delta
	if _life >= max_life:
		queue_free()
		return
	_sprite.frame = int(_life * fps) % FRAMES
	if _last != Vector2.INF and absf(position.x - _last.x) > 0.05:
		_sprite.flip_h = position.x < _last.x
	_last = position
