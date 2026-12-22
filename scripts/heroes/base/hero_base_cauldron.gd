extends Node2D
## hero_base_cauldron.gd — o CALDEIRÃO da base: um objeto a mais compondo a
## base (não é o núcleo). Ferve com bolhas enquanto há preparo no fogo — os dois
## lados veem que tem, ninguém vê o quê. Sem _process: quem liga e desliga é o
## HeroPrepare, só quando o estado muda.
## ver docs/notas/heroes__base__hero_prepare.md#caldeirao

var _sprite: Sprite2D = null
var _bubbles: CPUParticles2D = null
var _brewing := false
## Pulso de brilho enquanto o anel da base está aberto (ver set_highlight).
var _glow: Tween = null
## Barra do CALDEIRÃO +OURO (0..1; -1 = sem barra). Redesenha só quando muda.
var _progress := -1.0
var _bar_size := Vector2(28.0, 6.0)
var _bar_offset := Vector2(0.0, -26.0)
var _bar_color := Color(1.0, 0.83, 0.42)


## `pos` em pixel de MUNDO; `mirror` vira a arte no lado vermelho.
func setup(tuning, pos: Vector2, mirror: bool) -> void:
	position = pos
	_bar_size = tuning.brew_bar_size
	_bar_offset = tuning.brew_bar_offset
	_bar_color = tuning.brew_bar_color
	_sprite = Sprite2D.new()
	_sprite.name = "Pot"
	_sprite.texture = tuning.cauldron_texture
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.flip_h = mirror
	# A panela desenha ATRÁS do _draw daqui: a barra do preparo fica por cima dela.
	_sprite.show_behind_parent = true
	add_child(_sprite)
	var top: float = -float(tuning.cauldron_texture.get_height()) * 0.35 if tuning.cauldron_texture != null else -8.0
	_bubbles = EmberParticles.make(tuning.bubble_amount, 0.9, 6.0, 14.0, tuning.bubble_color.lightened(0.4), tuning.bubble_color)
	_bubbles.name = "Bubbles"
	_bubbles.position = Vector2(0.0, top)
	_bubbles.spread = 25.0
	_bubbles.gravity = Vector2(0.0, -18.0)
	_bubbles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_bubbles.emission_rect_extents = Vector2(6.0, 1.0)
	add_child(_bubbles)


## Barra de preparo: chamada pelo HeroPrepare; só redesenha se o valor andou.
func set_progress(ratio: float) -> void:
	var next: float = snappedf(ratio, 0.02) if ratio >= 0.0 else -1.0
	if is_equal_approx(next, _progress):
		return
	_progress = next
	queue_redraw()


func _draw() -> void:
	if _progress < 0.0:
		return
	var origin: Vector2 = _bar_offset - Vector2(_bar_size.x * 0.5, _bar_size.y * 0.5)
	draw_rect(Rect2(origin - Vector2(2.0, 2.0), _bar_size + Vector2(4.0, 4.0)), Color(0.05, 0.03, 0.08, 0.95), true)
	draw_rect(Rect2(origin, _bar_size), Color("201827"), true)
	draw_rect(Rect2(origin, Vector2(_bar_size.x * _progress, _bar_size.y)), _bar_color, true)


func set_brewing(on: bool) -> void:
	if on == _brewing or _bubbles == null:
		return
	_brewing = on
	_bubbles.emitting = on


## O anel da base aberto: a panela pulsa (brilho, não moldura). Tween em laço
## que MORRE no fechamento — nada rodando com o anel fechado.
func set_highlight(on: bool, strength: float, seconds: float) -> void:
	if _sprite == null:
		return
	if _glow != null and _glow.is_valid():
		_glow.kill()
	_glow = null
	_sprite.modulate = Color.WHITE
	if not on:
		return
	var bright := Color(strength, strength, strength * 0.85, 1.0)
	_glow = create_tween()
	_glow.set_ignore_time_scale(true)
	_glow.set_loops()
	_glow.tween_property(_sprite, "modulate", bright, seconds * 0.5).set_trans(Tween.TRANS_SINE)
	_glow.tween_property(_sprite, "modulate", Color.WHITE, seconds * 0.5).set_trans(Tween.TRANS_SINE)

