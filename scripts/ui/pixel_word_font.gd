extends RefCounted
class_name PixelWordFont
## pixel_word_font.gd — compõe QUALQUER palavra a partir dos glifos soltos
## do pack res://ui/craftpix-net-610822-cyberpunk-pixel-art-font-effects/
## "1 Font/" (A-Z, 0-9, alguns sinais — pretos/silhueta, 50x50 cada, largura
## fixa/monoespaçada). Existe porque a pasta "2 Examples" DAQUELE MESMO pack
## (palavras prontas em INGLÊS: Good/Amazing/Wasted/Finish-him...) era só
## ver docs/notas/ui__pixel_word_font.md#cabecalho

const GLYPH_DIR := "res://ui/craftpix-net-610822-cyberpunk-pixel-art-font-effects/1 Font/"
const GLYPH_SIZE := 50.0

## Só o que as frases do jogo precisam (ver EmoteCatalog.EMOTES) — nenhuma
## delas usa acento, então o alfabeto sem acentuação + "!" já basta.
const GLYPH_FILES := {
	"0": "0.png", "1": "1.png", "2": "2.png", "3": "3.png", "4": "4.png",
	"5": "5.png", "6": "6.png", "7": "7.png", "8": "8.png", "9": "9.png",
	"A": "A.png", "B": "B.png", "C": "C.png", "D": "D.png", "E": "E.png",
	"F": "F.png", "G": "G.png", "H": "H.png", "I": "I.png", "J": "J.png",
	"K": "K.png", "L": "L.png", "M": "M.png", "N": "N.png", "O": "O.png",
	"P": "P.png", "Q": "Q.png", "R": "R.png", "S": "S.png", "T": "T.png",
	"U": "U.png", "V": "V.png", "W": "W.png", "X": "X.png", "Y": "Y.png",
	"Z": "Z.png", "!": "!.png", ":": "Colon.png", ",": "Comma.png",
	"-": "Dash.png", ".": "Dot.png",
}

## O pack não tem glifo acentuado nenhum, e caractere sem entrada em GLYPH_FILES é…
## ver docs/notas/ui__pixel_word_font.md#accent-fold
const ACCENT_FOLD := {
	"Á": "A", "À": "A", "Â": "A", "Ã": "A", "Ä": "A",
	"É": "E", "È": "E", "Ê": "E", "Ë": "E",
	"Í": "I", "Ì": "I", "Î": "I", "Ï": "I",
	"Ó": "O", "Ò": "O", "Ô": "O", "Õ": "O", "Ö": "O",
	"Ú": "U", "Ù": "U", "Û": "U", "Ü": "U",
	"Ç": "C", "Ñ": "N",
}

const RECOLOR_SHADER_CODE := "shader_type canvas_item;\nuniform vec4 word_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);\nvoid fragment() {\n\tfloat a = texture(TEXTURE, UV).a;\n\tCOLOR = vec4(word_color.rgb, a * word_color.a);\n}\n"
static var _shader: Shader = null

static func _recolor_material(color: Color) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = RECOLOR_SHADER_CODE
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("word_color", color)
	return mat

## Largura que `build(word, _, glyph_height)` vai ocupar, SEM montar nenhum glifo de…
## ver docs/notas/ui__pixel_word_font.md#measure-width
static func measure_width(word: String, glyph_height: float) -> float:
	word = Lang.t(word)
	var advance: float = glyph_height
	var space_advance: float = advance * 0.5
	var cursor := 0.0
	for raw_ch in word.to_upper():
		var ch: String = str(ACCENT_FOLD.get(raw_ch, raw_ch))
		if ch == " ":
			cursor += space_advance
			continue
		if not GLYPH_FILES.has(ch):
			continue
		cursor += advance
	return cursor

## Maior `glyph_height` (até `max_height`) que ainda cabe `word` dentro de `max_width`…
## ver docs/notas/ui__pixel_word_font.md#fit-height
static func fit_height(word: String, max_width: float, max_height: float) -> float:
	var unit_width := measure_width(word, 1.0)
	if unit_width <= 0.0:
		return max_height
	return minf(max_height, max_width / unit_width)

## ────────────────────────── LAYOUT SEM NÓ ────────────────────────── A conta de…
## ver docs/notas/ui__pixel_word_font.md#layout
static func layout(word: String, glyph_height: float) -> Array[Dictionary]:
	word = Lang.t(word)
	var out: Array[Dictionary] = []
	var advance: float = glyph_height
	var space_advance: float = advance * 0.5
	var cursor := 0.0
	for raw_ch in word.to_upper():
		var ch: String = str(ACCENT_FOLD.get(raw_ch, raw_ch))
		if ch == " ":
			cursor += space_advance
			continue
		var tex := glyph_texture(ch)
		if tex == null:
			continue
		out.append({
			"texture": tex,
			"offset": Vector2(cursor, 0.0),
			"extent": Vector2(advance, glyph_height),
		})
		cursor += advance
	return out

## Textura de um glifo já dobrado/maiúsculo, com cache — `load()` sozinho já
## bate no cache do ResourceLoader, mas isto evita o custo de montar o caminho
## e consultar por string dentro de um _draw() que roda todo frame.
static var _glyph_cache: Dictionary = {}

## As palavras do menu/BUILD e as da partida usam o mesmo compositor, mas não
## precisam dividir a vida inteira do processo. A fronteira de cena chama isto
## quando a tela que as desenhou já saiu da árvore.
static func release_cache() -> void:
	_glyph_cache.clear()
	_shader = null

static func glyph_texture(ch: String) -> Texture2D:
	if _glyph_cache.has(ch):
		return _glyph_cache[ch] as Texture2D
	var file: String = str(GLYPH_FILES.get(ch, ""))
	var tex: Texture2D = (load(GLYPH_DIR + file) as Texture2D) if file != "" else null
	_glyph_cache[ch] = tex
	return tex

## Monta `word` (maiúsculo automaticamente; espaço = respiro sem glifo) como um…
## ver docs/notas/ui__pixel_word_font.md#build
static func build(word: String, color: Color, glyph_height: float) -> Control:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := _recolor_material(color)
	for item in layout(word, glyph_height):
		var glyph := TextureRect.new()
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glyph.texture = item.texture
		glyph.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glyph.stretch_mode = TextureRect.STRETCH_SCALE
		glyph.material = material
		glyph.position = item.offset
		glyph.size = item.extent
		root.add_child(glyph)
	# A largura vem da MESMA conta do layout (measure_width já conta espaço
	# sem glifo no fim), não do último glifo desenhado.
	var cursor := measure_width(word, glyph_height)
	root.custom_minimum_size = Vector2(cursor, glyph_height)
	root.size = Vector2(cursor, glyph_height)
	return root
