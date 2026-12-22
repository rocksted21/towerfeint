extends Node2D
## night_glow_layer.gd — desenha a LUZ DE MENTIRA: um sprite de brilho SOMADO
## (blend ADD) no chão debaixo de cada fonte, mais um véu que escurece o chão.
## `_amount` (0 = pico do dia, 1 = pico da noite) segue um relógio de parede em
## loop de `TUNING.cycle_seconds` — nunca a fase do turno. Perto do pico do dia
## (amount quase 0) o _process sai cedo e a camada fica escondida.
## ver docs/notas/rendering__night_glow__night_glow_layer.md#cabecalho
const TUNING = preload("res://tuning/night_glow_tuning.tres")
const Sources = preload("res://scripts/rendering/night_glow/night_glow_sources.gd")
const VisualTheme = preload("res://scripts/data/visual_theme.gd")
const Shadows = preload("res://scripts/rendering/night_glow/night_glow_shadows.gd")

## Perto do pico do dia (amount abaixo disto) some: fill do véu em branco e brilhos
## em energia ~0 já são invisíveis, então pular o desenho não muda a imagem.
const _HIDDEN_AMOUNT := 0.02

var game: Node2D = null
## 0 = pico do dia, 1 = pico da noite. Função direta do tempo, sem alvo/passo.
var _amount := 0.0
var _epoch_ms := 0
var _next_scan_ms := 0
## Luzes paradas da última varredura: [{preset, team, pos}].
var _fixed: Array = []
var _sprites: Array[Sprite2D] = []
var _material: CanvasItemMaterial = null
## O VÉU: um retângulo que MULTIPLICA o chão. Mesmo z da camada, 1º filho: vem antes dos brilhos.
var _veil: Polygon2D = null
## Brilho POR CIMA da peça (caldeirão, núcleo): z 0 absoluto, logo acima delas (-1), abaixo do herói (+2).
var _over: Node2D = null
var _over_sprites: Array[Sprite2D] = []
## A sombra pintada do núcleo, que some na Noite (ver night_glow_shadows.gd).
var _shadows = Shadows.new()


func _ready() -> void:
	_material = CanvasItemMaterial.new()
	_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_veil = Polygon2D.new()
	_veil.name = "NightVeil"
	_veil.polygon = PackedVector2Array([Vector2(-4000, -4000), Vector2(4000, -4000), Vector2(4000, 4000), Vector2(-4000, 4000)])
	var mul := CanvasItemMaterial.new()
	mul.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_veil.material = mul
	add_child(_veil)
	_over = Node2D.new()
	_over.name = "NightGlowOver"
	_over.z_as_relative = false
	_over.z_index = 0
	add_child(_over)
	visible = false


func _process(_delta: float) -> void:
	if game == null:
		return
	if not TUNING.enabled or TUNING.texture == null or game.game_over:
		_hide()
		return
	var now: int = Time.get_ticks_msec()
	if _epoch_ms == 0:
		_epoch_ms = now
	var elapsed: float = float(now - _epoch_ms) / 1000.0
	_amount = 0.5 - 0.5 * cos(TAU * elapsed / TUNING.cycle_seconds)
	if _amount < _HIDDEN_AMOUNT:
		_hide()
		return
	if now >= _next_scan_ms:
		_next_scan_ms = now + int(TUNING.scan_seconds * 1000.0)
		_fixed = Sources.fixed(game, TUNING)
		if TUNING.core_shadow_off:
			_shadows.rescan(game)
	visible = true
	_veil.visible = TUNING.veil_enabled
	_veil.color = Color.WHITE.lerp(TUNING.veil_color, _amount)
	_shadows.apply(_amount if TUNING.core_shadow_off else 0.0)
	_paint(elapsed)


func _hide() -> void:
	if visible:
		visible = false
		_fixed.clear()
		_next_scan_ms = 0
		_shadows.release()


func _paint(t: float) -> void:
	var used := 0
	var over := 0
	for entry in _fixed:
		over += _place(used, over, entry.preset, str(entry.team), entry.pos, t)
		used += 1
	if Sources._on(TUNING.hero):
		for team in Sources.TEAMS:
			over += _place(used, over, TUNING.hero, team, Sources.hero_pos(game, team), t)
			used += 1
	for i in range(used, _sprites.size()):
		_sprites[i].visible = false
	for i in range(over, _over_sprites.size()):
		_over_sprites[i].visible = false


## A poça no chão e, se o preset pede, o brilho em cima da peça. Devolve 1 se usou o de cima.
func _place(index: int, over_index: int, preset, team: String, pos: Vector2, t: float) -> int:
	# Semente por posição: as duas panelas não tremem no mesmo compasso.
	var seed: float = fmod(pos.x * 0.137 + pos.y * 0.071, 97.0)
	var shake: float = _flicker(preset, t + seed)
	var flick: float = float(preset.flicker)
	var k: float = _amount * _breath(preset, t + seed) * (1.0 - 0.35 * flick * (0.5 + 0.5 * shake))
	var grow: float = 1.0 + 0.06 * shake * flick
	var c: Color = _color(preset, team)
	_put(_pooled(_sprites, self, index), pos + preset.offset, float(preset.radius) * grow, float(preset.squash), c, k * float(preset.energy))
	if float(preset.over_energy) <= 0.0:
		return 0
	_put(_pooled(_over_sprites, _over, over_index), pos + preset.over_offset, float(preset.over_radius) * grow, 1.0, c, k * float(preset.over_energy))
	return 1


func _put(sprite: Sprite2D, at: Vector2, radius: float, squash: float, c: Color, k: float) -> void:
	var tex: Vector2 = TUNING.texture.get_size()
	sprite.position = at
	sprite.scale = Vector2(radius * 2.0 / tex.x, radius * 2.0 * squash / tex.y)
	sprite.modulate = Color(c.r * k, c.g * k, c.b * k, 1.0)
	sprite.visible = true


## Respiração lenta: 1 no pico, 1 - depth no vale.
static func _breath(preset, t: float) -> float:
	if float(preset.breathe_depth) <= 0.0 or float(preset.breathe_hz) <= 0.0:
		return 1.0
	return 1.0 - float(preset.breathe_depth) * (0.5 - 0.5 * cos(TAU * float(preset.breathe_hz) * t))


## Tremida de chama em -1..1: três senos fora de compasso (sem ruído, sem alocação).
static func _flicker(preset, t: float) -> float:
	if float(preset.flicker) <= 0.0:
		return 0.0
	var hz: float = float(preset.flicker_hz)
	return sin(TAU * hz * t) * 0.5 + sin(TAU * hz * 1.73 * t + 1.3) * 0.3 + sin(TAU * hz * 0.61 * t + 2.1) * 0.2


static func _color(preset, team: String) -> Color:
	var team_color: Color = VisualTheme.RED if team == "red" else VisualTheme.BLUE
	return Color(preset.color).lerp(team_color, float(preset.team_tint))


## Pool: sprite nasce uma vez e é reaproveitado; os que sobram só se escondem.
func _pooled(pool: Array[Sprite2D], parent: Node, index: int) -> Sprite2D:
	while pool.size() <= index:
		var s := Sprite2D.new()
		s.texture = TUNING.texture
		s.material = _material
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if TUNING.pixel_filter else CanvasItem.TEXTURE_FILTER_LINEAR
		parent.add_child(s)
		pool.append(s)
	return pool[index]
