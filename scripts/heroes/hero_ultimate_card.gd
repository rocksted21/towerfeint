extends Control
class_name HeroUltimateCard
## hero_ultimate_card.gd — O CARTÃO DE APRESENTAÇÃO DO HERÓI: a faixa que
## atravessa a tela na abertura do ultimate, com linhas de velocidade na cor
## dele, o nome do golpe e o herói estourando pra fora da faixa.
## ver docs/notas/heroes__hero_ultimate_card.md#cabecalho

const HeroAnthems := preload("res://scripts/data/hero_anthems.gd")

## ─────────────────────── GEOMETRIA DA FAIXA ─────────────────────── Altura da faixa…
## ver docs/notas/heroes__hero_ultimate_card.md#band-height
const BAND_HEIGHT := 200.0
const BAND_CENTER := 0.42
## Inclinação da faixa, em radianos (~1,5°). É o que tira o cheiro de "barra de
## UI" e deixa cheiro de cartaz.
const BAND_TILT := -0.026
## A faixa é mais larga que a tela pra que, inclinada, as pontas não deixem
## triângulos vazios nos cantos.
const BAND_OVERSCAN := 1.25

## ─────────────────────── RISCOS DE VELOCIDADE ───────────────────────
const STREAK_COUNT := 34
const STREAK_SPEED := 420.0
const STREAK_MIN := 40.0
const STREAK_MAX := 300.0

## ─────────────────────── TEMPOS (segundos) ───────────────────────
## Quanto dura cada tranco. Curtos de propósito: o que dá o ritmo é a MÚSICA,
## estes números só dizem quão seco é cada entrada.
const SLAM_SECONDS := 0.14
const POP_SECONDS := 0.16
const EXIT_SECONDS := 0.22
## Sem batida anotada, é este o espaçamento dos três tempos.
const FALLBACK_BEAT := 0.55

## ─────────────────────── O NOME DO GOLPE ───────────────────────
## Quanto a cor do herói é clareada pra virar letra, e a sombra dura atrás
## dela (ver _build).
const TITLE_LIGHTEN := 0.62
## Quanto o TEXTO (nome do herói + nome do golpe) se adianta em relação ao estouro do…
## ver docs/notas/heroes__hero_ultimate_card.md#title-lead-seconds
const TITLE_LEAD_SECONDS := 0.38
## O quão seco é o deslize do texto (equivalente ao POP_SECONDS do herói).
const TITLE_POP_SECONDS := 0.18
const TITLE_SHADOW_COLOR := Color(0.06, 0.03, 0.08)
const TITLE_SHADOW_OFFSET := Vector2(4.0, 4.0)

var _hero_id := ""
var _title := ""
var _color := Color.WHITE
var _age := 0.0
## Instantes dos três tempos, em segundos desde a abertura da cena.
var _t_band := 0.0
var _t_pop := 0.0
## O texto entra antes do herói (ver TITLE_LEAD_SECONDS), sem passar do momento
## em que a faixa começou a chegar.
var _t_title := 0.0
var _t_out := 1.7
var _dismissed := false

var _band: Control = null
var _art: Control = null
var _name_word: Control = null
var _title_word: Control = null
var _title_shadow: Control = null
var _name_material: ShaderMaterial = null
var _title_material: ShaderMaterial = null
var _title_shadow_material: ShaderMaterial = null


## Monta o cartão e o pendura em `parent` (a camada da frente da cena).
## `entry_seconds` é quanto dura a abertura inteira — o cartão sai de tela
## exatamente no fim dela, que é o instante do pouso e da batida forte.
static func spawn(parent: Node, hero_id: String, title: String, color: Color, entry_seconds: float, beat: float) -> HeroUltimateCard:
	var card := HeroUltimateCard.new()
	card._hero_id = hero_id
	card._title = title
	card._color = color
	var step: float = beat if beat > 0.0 else FALLBACK_BEAT
	card._t_out = maxf(entry_seconds, step)
	card._t_pop = maxf(card._t_out - step, 0.0)
	card._t_band = maxf(card._t_pop - step, 0.0)
	card._t_title = maxf(card._t_pop - TITLE_LEAD_SECONDS, card._t_band)
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(card)
	card._build()
	return card


func _build() -> void:
	_band = Control.new()
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# clip_contents: os riscos são desenhados num retângulo e a faixa inteira é
	# girada depois, então o corte sai limpo nas bordas inclinadas sem ninguém
	# ter que recortar polígono na mão.
	_band.clip_contents = true
	_band.rotation = BAND_TILT
	_band.draw.connect(_draw_band)
	add_child(_band)

	_art = _build_art()
	add_child(_art)

	_name_word = PixelWordFont.build(HeroAnthems.hero_name_of(_hero_id).to_upper(), Color.WHITE, 20.0)
	_name_material = _word_material(_name_word)
	add_child(_name_word)
	# O NOME DO GOLPE, LEGÍVEL (2026-09-07, relato do usuário: "a cor da letra do nome do…
	# ver docs/notas/heroes__hero_ultimate_card.md#bloco-4
	_title_shadow = PixelWordFont.build(_title, TITLE_SHADOW_COLOR, 40.0)
	_title_shadow_material = _word_material(_title_shadow)
	add_child(_title_shadow)
	_title_word = PixelWordFont.build(_title, _color.lightened(TITLE_LIGHTEN), 40.0)
	_title_material = _word_material(_title_word)
	add_child(_title_word)
	_apply(0.0)


## A ARTE DO HERÓI no cartão.
## ver docs/notas/heroes__hero_ultimate_card.md#build-art
func _build_art() -> Control:
	var bust_path := "res://ui/retratos/%s_busto.png" % _hero_id
	if ResourceLoader.exists(bust_path):
		var bust := TextureRect.new()
		bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bust.texture = load(bust_path)
		bust.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bust.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bust.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		return bust
	var sprite := HeroSpritePreview.new()
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sprite.hero_id = _hero_id
	sprite.animation = "attack"
	sprite.facing = "side"
	return sprite


## Os glifos do PixelWordFont são silhueta recolorida por shader, e esse shader…
## ver docs/notas/heroes__hero_ultimate_card.md#word-material
func _word_material(word: Control) -> ShaderMaterial:
	if word == null or word.get_child_count() == 0:
		return null
	var glyph := word.get_child(0) as CanvasItem
	return glyph.material as ShaderMaterial if glyph != null else null


func _set_word_alpha(word: Control, material: ShaderMaterial, color: Color, alpha: float) -> void:
	if word == null or not is_instance_valid(word):
		return
	word.modulate = Color(1, 1, 1, alpha)
	if material != null:
		material.set_shader_parameter("word_color", Color(color.r, color.g, color.b, alpha))


## Um frame da animação, em tempo de PAREDE (ver o cabeçalho). Devolve false
## quando o cartão já saiu — o dono pode largar a referência.
func tick(delta: float) -> bool:
	if _dismissed:
		return false
	_age += delta
	_apply(_age)
	if _age >= _t_out + EXIT_SECONDS:
		dismiss()
		return false
	return true


## Some agora (fim de partida no meio da cena, teardown).
func dismiss() -> void:
	if _dismissed:
		return
	_dismissed = true
	queue_free()


## ─────────────────────── A COREOGRAFIA ───────────────────────
## Tudo desenha em função de UM número (a idade), sem estado acumulado: assim um
## engasgo de quadro não deixa o cartão parado num meio-caminho.
func _apply(age: float) -> void:
	var view: Vector2 = size
	if view.x <= 0.0:
		view = Vector2(960, 540)
	var center_y: float = view.y * BAND_CENTER
	# 0 antes de entrar, 1 assentada, e de volta a 0 na saída.
	var band_in: float = _ease_out(_progress(age, _t_band, SLAM_SECONDS))
	var out: float = _progress(age, _t_out, EXIT_SECONDS)
	var band_shown: float = band_in * (1.0 - out)
	_band.size = Vector2(view.x * BAND_OVERSCAN, BAND_HEIGHT)
	_band.pivot_offset = _band.size * 0.5
	# Entra voando da DIREITA e sai pela ESQUERDA: a faixa passa, não pisca.
	var slide: float = (1.0 - band_in) * view.x + out * view.x * 1.4
	_band.position = Vector2(
		(view.x - _band.size.x) * 0.5 + slide,
		center_y - BAND_HEIGHT * 0.5
	)
	_band.modulate = Color(1, 1, 1, clampf(band_shown * 3.0, 0.0, 1.0))
	_band.visible = band_shown > 0.001
	_band.queue_redraw()

	# HERÓI: estoura da direita com passada larga, ultrapassa e assenta.
	var pop: float = _ease_out(_progress(age, _t_pop, POP_SECONDS))
	# 1.7 e não 2.0: com a faixa mais gorda, manter o multiplicador antigo
	# jogaria a arte pra fora da tela em cima e embaixo. Ela continua estourando
	# as duas bordas da faixa, que é a graça.
	var art_side: float = BAND_HEIGHT * 1.7
	_art.size = Vector2(art_side, art_side)
	var art_rest := Vector2(view.x * 0.60, center_y - art_side * 0.52)
	_art.position = art_rest + Vector2((1.0 - pop) * view.x * 0.55 + out * view.x * 1.2, 0.0)
	_art.modulate = Color(1, 1, 1, clampf(pop * (1.0 - out) * 2.0, 0.0, 1.0))
	_art.visible = pop > 0.001 and out < 0.999

	# TEXTO: entra pela ESQUERDA, contra o herói — é o encontro dos dois no meio que faz…
	# ver docs/notas/heroes__hero_ultimate_card.md#title-in
	var title_in: float = _ease_out(_progress(age, _t_title, TITLE_POP_SECONDS))
	var text_x: float = view.x * 0.07 - (1.0 - title_in) * view.x * 0.35 - out * view.x * 0.9
	var alpha: float = clampf(title_in * (1.0 - out) * 2.0, 0.0, 1.0)
	if _name_word != null:
		_name_word.position = Vector2(text_x, center_y - BAND_HEIGHT * 0.30)
		_set_word_alpha(_name_word, _name_material, Color.WHITE, alpha)
	if _title_word != null:
		# Nome comprido não invade a arte do herói: encolhe o suficiente pra
		# caber na metade esquerda da faixa (é isso, e não cortar letra, que
		# mantém o cartão legível com "NOITE DE SANGUE" ou coisa maior).
		var max_width: float = view.x * 0.48
		var word_width: float = maxf(_title_word.size.x, 1.0)
		var word_scale: float = minf(1.0, max_width / word_width)
		var title_at := Vector2(text_x, center_y - BAND_HEIGHT * 0.30 + 26.0)
		if _title_shadow != null:
			_title_shadow.scale = Vector2.ONE * word_scale
			_title_shadow.position = title_at + TITLE_SHADOW_OFFSET
			_set_word_alpha(_title_shadow, _title_shadow_material, TITLE_SHADOW_COLOR, alpha)
		_title_word.scale = Vector2.ONE * word_scale
		_title_word.position = title_at
		_set_word_alpha(_title_word, _title_material, _color.lightened(TITLE_LIGHTEN), alpha)


## 0 → 1 em `span` segundos a partir de `start` (0 antes, 1 depois).
func _progress(age: float, start: float, span: float) -> float:
	if age <= start:
		return 0.0
	return clampf((age - start) / maxf(span, 0.01), 0.0, 1.0)


## Desaceleração forte: o tranco chega inteiro no primeiro terço e assenta.
func _ease_out(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)


## O fundo da faixa: escuro embaixo, cor do herói por cima, e os riscos de
## velocidade correndo pra esquerda (o rastro de quem entrou pela direita).
func _draw_band() -> void:
	var rect := Rect2(Vector2.ZERO, _band.size)
	var dark := Color(0.04, 0.035, 0.10, 1.0)
	var deep: Color = _color.darkened(0.55)
	deep.a = 1.0
	_band.draw_rect(rect, dark)
	# Faixa de cor por cima do escuro, em três degraus — degradê de verdade
	# pediria shader, e três faixas de altura desigual já leem como profundidade.
	var bands := [0.62, 0.34, 0.16]
	for i in bands.size():
		var h: float = _band.size.y * float(bands[i])
		var tint: Color = deep.lerp(_color, float(i) * 0.34)
		tint.a = 0.55
		_band.draw_rect(Rect2(0.0, (_band.size.y - h) * 0.5, _band.size.x, h), tint)
	# Os riscos. Determinísticos (o índice é a semente), então eles CORREM em
	# vez de cintilar aleatoriamente a cada quadro.
	for i in STREAK_COUNT:
		var seed_a: float = fmod(float(i) * 97.13, 1.0)
		var seed_b: float = fmod(float(i) * 41.71, 1.0)
		var y: float = (float(i) + 0.5) / float(STREAK_COUNT) * _band.size.y
		var length: float = lerpf(STREAK_MIN, STREAK_MAX, seed_a)
		var travel: float = _band.size.x + length
		var x: float = travel - fmod(_age * STREAK_SPEED * (0.6 + seed_b) + seed_a * travel, travel)
		var tint: Color = Color.WHITE.lerp(_color, seed_b)
		tint.a = lerpf(0.10, 0.45, seed_a)
		_band.draw_line(Vector2(x, y), Vector2(x + length, y), tint, lerpf(1.0, 3.0, seed_b))
