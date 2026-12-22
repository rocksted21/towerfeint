extends RefCounted
class_name UIKit
## ui_kit.gd — as peças de tela reaproveitáveis da METAPROGRESSÃO: moldura,
## retrato de herói, slot, barra de XP, selo de cadeado e chip de texto.
## Usado pela tela de escolha de herói (scripts/ui/hero_select/) e pelo codex
## (scripts/ui/codex/) — os dois desenham a mesma linguagem visual, e ela
## mora aqui pra não ser escrita duas vezes.
## ver docs/notas/ui__kit__ui_kit.md#cabecalho

const TEX_DIR := "res://ui/mobile-ui/Textures/"

const CARD_BG := TEX_DIR + "Levels/LevelFrame_Background.png"
const CARD_ACTIVE := TEX_DIR + "Levels/LevelFrame_Active.png"
const LOCK_BADGE := TEX_DIR + "Levels/LevelFrame_Locked.png"
const SLOT_BG := TEX_DIR + "Spell Slot/SpellSlot_Background.png"
const SLOT_OVERLAY := TEX_DIR + "Spell Slot/SpellSlot_Overlay.png"
const AVATAR_BG := TEX_DIR + "Unit Frame/UnitFrame_Avatar_Background.png"
const AVATAR_OVERLAY := TEX_DIR + "Unit Frame/UnitFrame_Avatar_Overlay.png"
const BAR_BG := TEX_DIR + "Loading Bar/LoadingBar_Background.png"
const BAR_FILL := TEX_DIR + "Loading Bar/LoadingBar_Fill.png"

const MARGIN_CARD := 43
const MARGIN_SLOT := 43
const MARGIN_BAR := 43
const MARGIN_BAR_FILL := 55

## Cores de estado. Base roxa (a NEUTRAL do jogo), ciano pra seleção (o mesmo ciano do…
## ver docs/notas/ui__kit__ui_kit.md#block-corner
const BLOCK_CORNER := 14

const TINT_IDLE := Color("c9a8ff")
const TINT_SELECTED := Color("54c9ff")
const TINT_LOCKED := Color(0.42, 0.38, 0.52)
const TINT_GOLD := Color("ffd36b")

## O `lift` do shader — o quanto o MIOLO escuro da moldura puxa a cor.
## ver docs/notas/ui__kit__ui_kit.md#lift-idle
const LIFT_IDLE := 0.08
const LIFT_HOVER := 0.48
const LIFT_PRESS := 0.62
## Acendimento de REPOUSO de um botão ESCOLHIDO (2026-09-04, queixa do usuário…
## ver docs/notas/ui__kit__ui_kit.md#lift-selected
const LIFT_SELECTED := 0.46

## Fundo escuro do jogo (o ColorRect que já existe em Title/HeroSelect).
const INK := Color(0.035, 0.025, 0.085, 1)

static var _shader: Shader = null

## Materiais já presos a um Control continuam válidos até ele sair da árvore;
## por isso esta limpeza só acontece na tela de transição, depois da troca.
static func release_cache() -> void:
	_shader = null

## Versão pública do material de tinta, pra quem já tem o próprio TextureRect montado…
## ver docs/notas/ui__kit__ui_kit.md#tint-material
static func tint_material(tint: Color, lift: float = 0.0) -> ShaderMaterial:
	return _neon_material(tint, lift)

static func _neon_material(tint: Color, lift: float = 0.0, strength: float = 1.0) -> ShaderMaterial:
	if _shader == null:
		_shader = load("res://shaders/neon_tint.gdshader") as Shader
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("lift", lift)
	mat.set_shader_parameter("strength", strength)
	return mat

## Moldura 9-patch genérica.
## ver docs/notas/ui__kit__ui_kit.md#frame
static func frame(path: String, margin: int, tint: Color, lift: float = 0.0, box: Vector2 = Vector2.ZERO, margin_v: int = -1) -> NinePatchRect:
	var np := NinePatchRect.new()
	np.texture = load(path) as Texture2D
	var h := margin
	var v := margin if margin_v < 0 else margin_v
	if box.x > 0.0:
		h = mini(h, maxi(int(box.x / 2.0) - 1, 0))
	if box.y > 0.0:
		v = mini(v, maxi(int(box.y / 2.0) - 1, 0))
	np.patch_margin_left = h
	np.patch_margin_right = h
	np.patch_margin_top = v
	np.patch_margin_bottom = v
	np.material = _neon_material(tint, lift)
	np.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return np

## Cartão (um herói, uma variante, um emote). Miolo escuro de propósito: o
## conteúdo por cima é que tem que puxar o olho. `box` = o tamanho do botão
## que vai recebê-la (ver o aviso em frame sobre não clampar sozinho).
static func card(tint: Color = TINT_IDLE, box: Vector2 = Vector2.ZERO) -> NinePatchRect:
	return frame(CARD_BG, MARGIN_CARD, tint, LIFT_IDLE, box)

## Quadro de seleção — só a borda acesa, sem miolo. Vai POR CIMA do card pra
## marcar o escolhido sem repintar nada.
static func selection_ring(tint: Color = TINT_SELECTED, box: Vector2 = Vector2.ZERO) -> NinePatchRect:
	return frame(CARD_ACTIVE, MARGIN_CARD, tint, 0.0, box)

## Slot quadrado (ultimate no loadout, emote equipado).
static func slot(tint: Color = TINT_IDLE, box: Vector2 = Vector2.ZERO) -> NinePatchRect:
	return frame(SLOT_BG, MARGIN_SLOT, tint, LIFT_IDLE, box)

static func slot_overlay(tint: Color = TINT_IDLE, box: Vector2 = Vector2.ZERO) -> NinePatchRect:
	return frame(SLOT_OVERLAY, MARGIN_SLOT, tint, 0.0, box)

## Selo de cadeado. É uma peça INTEIRA (não 9-patch): um cadeado desenhado
## dentro de um quadro. Vai centralizado onde estaria a arte do item travado.
static func lock_badge(size_px: float, tint: Color = TINT_LOCKED) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load(LOCK_BADGE) as Texture2D
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(size_px, size_px)
	tr.material = _neon_material(tint, 0.0)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

## Retrato: fundo redondo do pack + o sprite do herói recortado dentro + o aro por…
## ver docs/notas/ui__kit__ui_kit.md#portrait
static func portrait(art: Texture2D, box: float, tint: Color, content: Control = null) -> Control:
	var root := Control.new()
	root.custom_minimum_size = Vector2(box, box)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg := TextureRect.new()
	bg.texture = load(AVATAR_BG) as Texture2D
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.material = _neon_material(tint, 0.05)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)

	if content != null or art != null:
		var inset := box * 0.14
		var hole := Control.new()
		hole.clip_contents = true
		hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(hole)
		# Ancorado (e não posicionado): o retrato mora dentro de containers
		# que redimensionam o card, e um recorte com posição fixa
		# desalinharia do aro assim que o layout mudasse.
		hole.set_anchors_preset(Control.PRESET_FULL_RECT)
		hole.offset_left = inset
		hole.offset_top = inset
		hole.offset_right = -inset
		hole.offset_bottom = -inset
		if content != null:
			content.set_anchors_preset(Control.PRESET_FULL_RECT)
			content.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hole.add_child(content)
		else:
			var sprite := TextureRect.new()
			sprite.texture = art
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			sprite.set_anchors_preset(Control.PRESET_FULL_RECT)
			sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hole.add_child(sprite)

	var ring := TextureRect.new()
	ring.texture = load(AVATAR_OVERLAY) as Texture2D
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.material = _neon_material(tint)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ring)
	return root

## Ícone pixel-art solto (variante de torre, arquétipo) dentro de um slot.
static func pixel_icon(path: String, box: float) -> TextureRect:
	var tr := TextureRect.new()
	if path != "" and ResourceLoader.exists(path):
		tr.texture = load(path) as Texture2D
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(box, box)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

## Barra de progresso (XP da conta, "7/12 construções").
## ver docs/notas/ui__kit__ui_kit.md#bar
static func bar(ratio: float, height: float, tint: Color = TINT_GOLD) -> Control:
	var root := Control.new()
	root.custom_minimum_size = Vector2(0, height)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg := frame(BAR_BG, MARGIN_BAR, Color(0.5, 0.45, 0.62), 0.03, Vector2.ZERO, 0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)

	var fill := frame(BAR_FILL, MARGIN_BAR_FILL, tint, 0.25, Vector2.ZERO, 0)
	fill.name = "Fill"
	fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	fill.anchor_right = clampf(ratio, 0.0, 1.0)
	fill.offset_right = 0.0
	root.add_child(fill)
	return root

static func set_bar_ratio(bar_root: Control, ratio: float) -> void:
	var fill := bar_root.get_node_or_null("Fill") as Control
	if fill != null:
		fill.anchor_right = clampf(ratio, 0.0, 1.0)
		fill.offset_right = 0.0

## Chip de texto pequeno (as tags "Dano / Defesa" do card, o "NÍVEL 7").
## ver docs/notas/ui__kit__ui_kit.md#chip
static func chip(text: String, font_size: int, color: Color, tint: Color = TINT_IDLE, pixel: bool = false) -> Control:
	var root := PanelContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_stylebox_override("panel", chip_style(tint))
	if pixel:
		root.add_child(pixel_label(text, font_size, color, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		root.add_child(label(text, font_size, color, HORIZONTAL_ALIGNMENT_CENTER))
	return root

static func chip_style(tint: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(tint.r * 0.16, tint.g * 0.14, tint.b * 0.22, 0.92)
	sb.border_color = Color(tint.r, tint.g, tint.b, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	return sb

## Rótulo com o contorno preto que o jogo usa em todo texto sobre arte —
## legibilidade no celular é o motivo de existir (fonte grande + contorno).
static func label(text: String, font_size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## ─── A FONTE DO JOGO NO KIT (2026-09-10) ───
## Pedido do usuário olhando a janela de BUILDS: "troca todas as fontes desse
## menu pra fonte do meu jogo; deixa a letra padrão apenas pra textos
## menores" — ou seja, título, selo e rótulo de botão são PIXEL (a mesma
## PressStart2P da marca, ver GameLogo.pixel_font), e só o texto corrido de
## descrição continua na fonte proporcional, que é onde ela ganha.
##
## PressStart2P é QUADRADA: cada letra ocupa ~1 corpo de largura. Um rótulo
## em pixel 14 é tão largo quanto uns 22 da fonte padrão — por isso os corpos
## aqui são menores que os que eles substituem, e por isso rótulo comprido
## vira rótulo CURTO em vez de fonte pequena (REGRA ZERO do CLAUDE.md).
static func pixel_label(text: String, font_size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := label(fold_accents(text), font_size, color, align)
	l.add_theme_font_override("font", GameLogo.pixel_font())
	# Contorno mais grosso: o traço da PressStart2P é fino e some no fundo
	# escuro com o outline 5 do label() normal (mesmo motivo do GameLogo).
	l.add_theme_constant_override("outline_size", 6)
	return l

## MAIÚSCULA ACENTUADA VIRA MAIÚSCULA SECA (2026-09-10). A PressStart2P não
## tem Á/Ó/Ú maiúsculos: ela cai no glifo MINÚSCULO acentuado, e "PÓLVORA"
## sai escrito "PóLVORA", que parece erro de digitação. Tirar o acento é o
## que jogo retrô faz — e vale só aqui, no rótulo em pixel: a descrição (fonte
## proporcional) e os dados continuam acentuados.
const ACCENT_FOLD := {
	"Á": "A", "À": "A", "Â": "A", "Ã": "A", "Ä": "A",
	"É": "E", "Ê": "E", "È": "E",
	"Í": "I", "Î": "I", "Ì": "I",
	"Ó": "O", "Ô": "O", "Õ": "O", "Ò": "O", "Ö": "O",
	"Ú": "U", "Û": "U", "Ù": "U", "Ü": "U",
	"Ç": "C", "Ñ": "N",
}

static func fold_accents(text: String) -> String:
	var out := text
	for key in ACCENT_FOLD:
		if out.contains(str(key)):
			out = out.replace(str(key), str(ACCENT_FOLD[key]))
	return out

## O mesmo, pro TEXTO DE UM BOTÃO (que não é Label — o texto mora no tema).
static func pixel_button_font(button: Button, font_size: int) -> void:
	button.text = fold_accents(button.text)
	button.add_theme_font_override("font", GameLogo.pixel_font())
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_constant_override("outline_size", 6)

## Botão sem pintura própria — a moldura vem de card()/slot() por baixo.
## ver docs/notas/ui__kit__ui_kit.md#ghost-button
static func ghost_button(min_size: Vector2, sound: String = "Selecionar") -> Button:
	var b := Button.new()
	b.custom_minimum_size = min_size
	b.pivot_offset = min_size / 2.0
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	UISound.wire_button(b, sound)
	return b

## Botão em PÍLULA — comprido e baixo (JOGAR/ONLINE/CODEX do título, o JOGAR…
## ver docs/notas/ui__kit__ui_kit.md#pill-button
static func pill_button(text: String, tint: Color, size: Vector2, font_size: int, on_pressed: Callable, sound: String = "Selecionar") -> Button:
	var b := Button.new()
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", tint)
	b.add_theme_color_override("font_hover_color", tint.lerp(Color.WHITE, 0.5))
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	b.add_theme_constant_override("outline_size", 4)
	wire_pill(b, tint, size)
	b.pressed.connect(on_pressed)
	UISound.wire_button(b, sound)
	return b

## A mesma pílula, com o rótulo na FONTE DO JOGO (2026-09-12). Existe porque
## pill_button + pixel_button_font viraram duas linhas repetidas em toda tela
## que o usuário mandou pro pixel — e porque o acento tem que ser dobrado
## ANTES de o botão aparecer (ver fold_accents).
##
## `font_size` é corpo de PIXEL, que é mais largo por letra: um rótulo que era
## 20 na fonte padrão pede ~14 aqui.
static func pixel_pill_button(text: String, tint: Color, size: Vector2, font_size: int, on_pressed: Callable, sound: String = "Selecionar") -> Button:
	var b := pill_button(text, tint, size, font_size, on_pressed, sound)
	pixel_button_font(b, font_size)
	return b

## Só a MOLDURA em pílula (StyleBoxFlat normal/hover/pressed), sem texto nem som — pra…
## ver docs/notas/ui__kit__ui_kit.md#bloco-12
enum { PILL_NORMAL, PILL_HOVER, PILL_PRESSED, PILL_DISABLED, PILL_SELECTED }

static func wire_pill(button: Button, tint: Color, size: Vector2) -> void:
	button.add_theme_stylebox_override("normal", pill_style(tint, size, PILL_NORMAL))
	button.add_theme_stylebox_override("hover", pill_style(tint, size, PILL_HOVER))
	button.add_theme_stylebox_override("pressed", pill_style(tint, size, PILL_PRESSED))
	# O estado DESABILITADO faltava aqui (bug encontrado 2026-09-03 no print do usuário)…
	# ver docs/notas/ui__kit__ui_kit.md#bloco-13
	button.add_theme_stylebox_override("disabled", pill_style(tint, size, PILL_DISABLED))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


## A moldura em pílula de UM estado.
## ver docs/notas/ui__kit__ui_kit.md#pill-style
static func pill_style(tint: Color, size: Vector2, state: int = PILL_NORMAL) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(int(size.y / 2.0))
	match state:
		PILL_HOVER:
			sb.bg_color = FILL_IDLE.lerp(tint, FILL_HOVER_MIX)
			sb.border_color = tint.lerp(Color.WHITE, 0.4)
			sb.set_border_width_all(3)
			sb.shadow_color = Color(tint.r, tint.g, tint.b, 0.75)
			sb.shadow_size = 12
		PILL_PRESSED:
			sb.bg_color = FILL_IDLE.lerp(tint, FILL_HOVER_MIX).lerp(Color.WHITE, 0.15)
			sb.border_color = Color.WHITE
			sb.set_border_width_all(3)
			sb.shadow_color = Color(tint.r, tint.g, tint.b, 0.9)
			sb.shadow_size = 18
		PILL_SELECTED:
			# Entre o parado e o hover: miolo aceso a meio caminho, borda cheia e um halo menor…
			# ver docs/notas/ui__kit__ui_kit.md#bloco-15
			sb.bg_color = FILL_IDLE.lerp(tint, FILL_HOVER_MIX * 0.6)
			sb.border_color = tint.lerp(Color.WHITE, 0.25)
			sb.set_border_width_all(3)
			sb.shadow_color = Color(tint.r, tint.g, tint.b, 0.55)
			sb.shadow_size = 9
		PILL_DISABLED:
			# Travado é o MESMO desenho, só apagado: miolo mais fundo e borda
			# fraca. Continua sendo uma pílula da mesma altura e do mesmo raio
			# que a liberada ao lado — é o que mantém a coluna alinhada.
			sb.bg_color = FILL_IDLE.darkened(0.25)
			sb.border_color = Color(tint.r, tint.g, tint.b, 0.5)
			sb.set_border_width_all(2)
		_:
			sb.bg_color = FILL_IDLE
			sb.border_color = Color(tint.r, tint.g, tint.b, 0.85)
			sb.set_border_width_all(2)
	return sb

## ═══════════════════════ REAÇÃO AO MOUSE E AO TOQUE ═══════════════════════ Um botão…
## ver docs/notas/ui__kit__ui_kit.md#hover-scale
const HOVER_SCALE := 1.11
const PRESS_SCALE := 0.90
const STATE_TIME := 0.09

## O hover CLAREIA a cor de base em vez de trocá-la.
## ver docs/notas/ui__kit__ui_kit.md#hover-tint-lift
const HOVER_TINT_LIFT := 0.55

## Terceiro reforço, mesmo dia (os dois primeiros — clarear a moldura, depois uma…
## ver docs/notas/ui__kit__ui_kit.md#fill-inset
const FILL_INSET := 12.0
const FILL_IDLE := Color(0.075, 0.06, 0.13, 0.95)
const FILL_PRESS_LIFT := 0.55

## Reforço #4 (mesmo dia, relato do usuário: "ta muito fraco, poe mais força"): o…
## ver docs/notas/ui__kit__ui_kit.md#fill-hover-mix
const FILL_HOVER_MIX := 0.6
## Quanto do fundo de HOVER o botão escolhido segura no repouso — ver
## LIFT_SELECTED. A moldura sozinha acendendo não bastava: o miolo escuro
## continuava lendo como apagado. 0.45 -> 0.75 em 2026-09-04, no mesmo reforço.
const FILL_SELECTED_MIX := 0.75
## O HALO (sombra colorida em volta) do escolhido parado.
## ver docs/notas/ui__kit__ui_kit.md#shadow-selected-alpha
const SHADOW_SELECTED_ALPHA := 0.8
const FILL_SHADOW_SIZE := 22.0

## `hover_tint` com alfa 0 = "calcula o padrão" (clarear a cor de base). Não dá
## pra usar null num parâmetro tipado Color, e alfa 0 nunca é uma cor de
## moldura válida, então serve de sentinela sem inventar outro parâmetro.
static func wire_interaction(button: Button, frame: NinePatchRect, idle_tint: Color, hover_tint: Color = Color(0, 0, 0, 0)) -> void:
	var hover_c := idle_tint.lerp(Color.WHITE, HOVER_TINT_LIFT) if hover_tint.a <= 0.0 else hover_tint
	frame.set_meta("idle_tint", idle_tint)
	frame.set_meta("hover_tint", hover_c)
	frame.set_meta("_kit_fill", _make_fill(button, frame, hover_c))
	# A moldura guardada NO BOTÃO pra `set_selected_glow` achá-la sem o chamador
	# precisar carregar as duas referências (a moldura não tem nome de nó).
	button.set_meta("_kit_frame", frame)
	button.mouse_entered.connect(_apply_state.bind(button, frame, 1))
	button.mouse_exited.connect(_apply_state.bind(button, frame, 0))
	button.button_down.connect(_apply_state.bind(button, frame, 2))
	button.button_up.connect(_apply_state.bind(button, frame, 0))

## Painel de cor LISA (StyleBoxFlat, não textura) atrás da moldura, encolhido…
## ver docs/notas/ui__kit__ui_kit.md#make-fill
static func _make_fill(button: Button, frame: NinePatchRect, hover_c: Color) -> Panel:
	var fill := Panel.new()
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	fill.offset_left = FILL_INSET
	fill.offset_top = FILL_INSET
	fill.offset_right = -FILL_INSET
	fill.offset_bottom = -FILL_INSET
	var sb := StyleBoxFlat.new()
	sb.bg_color = FILL_IDLE
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(hover_c.r, hover_c.g, hover_c.b, 0.0)
	sb.shadow_size = 0
	fill.add_theme_stylebox_override("panel", sb)
	fill.set_meta("idle_bg", FILL_IDLE)
	# Fundo de hover: a cor do herói MISTURADA forte no fundo — não é mais um
	# tapa-olho sutil, é pra ler como "outra cor" na hora, igual o tema faz.
	fill.set_meta("hover_bg", FILL_IDLE.lerp(hover_c, FILL_HOVER_MIX))
	fill.set_meta("hover_shadow", Color(hover_c.r, hover_c.g, hover_c.b, 0.9))
	button.add_child(fill)
	button.move_child(fill, frame.get_index())
	return fill

## Liga/desliga o acendimento de REPOUSO de um botão escolhido (ver LIFT_SELECTED).
## ver docs/notas/ui__kit__ui_kit.md#set-selected-glow
static func set_selected_glow(button: Button, selected: bool) -> void:
	var frame := button.get_meta("_kit_frame", null) as NinePatchRect
	if frame == null or not is_instance_valid(frame):
		return
	frame.set_meta("selected_glow", selected)
	_apply_state(button, frame, 0)

## state: 0 parado, 1 hover, 2 apertado.
## ver docs/notas/ui__kit__ui_kit.md#apply-state
static func _apply_state(button: Button, frame: NinePatchRect, state: int) -> void:
	if not is_instance_valid(button) or not is_instance_valid(frame):
		return
	if button.disabled:
		return
	if not button.has_meta("_kit_rest_modulate"):
		button.set_meta("_kit_rest_modulate", button.modulate)
	var rest_modulate: Color = button.get_meta("_kit_rest_modulate")
	var tint: Color = frame.get_meta("idle_tint", TINT_IDLE)
	var target_scale := 1.0
	var target_lift := LIFT_IDLE
	var bright := 1.0
	var target_modulate := rest_modulate
	var fill_bg: Color = FILL_IDLE
	# ESCOLHIDO parado: continua aceso, a meio caminho do hover (ver
	# LIFT_SELECTED / set_selected_glow). Só vale no estado 0 — no hover e no
	# apertado os valores de baixo, mais fortes, mandam.
	var selected := bool(frame.get_meta("selected_glow", false))
	if state == 0 and selected:
		# Cor CHEIA de hover, não a meio caminho: a meio caminho o dourado do
		# Orc saía lavado e a luz perdia a identidade do herói.
		tint = frame.get_meta("hover_tint", TINT_SELECTED)
		target_lift = LIFT_SELECTED
		bright = 1.5
	if state == 1:
		tint = frame.get_meta("hover_tint", TINT_SELECTED)
		target_scale = HOVER_SCALE
		target_lift = LIFT_HOVER
		bright = 1.6
		target_modulate = rest_modulate.lerp(Color.WHITE, 0.6)
	elif state == 2:
		tint = frame.get_meta("hover_tint", TINT_SELECTED)
		target_scale = PRESS_SCALE
		target_lift = LIFT_PRESS
		bright = 1.9
		target_modulate = rest_modulate.lerp(Color.WHITE, 0.6)
	# Mata a animação anterior antes de abrir outra: passar o mouse rápido por
	# vários cards deixaria várias brigando pelas mesmas propriedades.
	# has_meta antes do get_meta: o valor padrão do get_meta NÃO evita o erro
	# "does not have any 'meta' values with the key" no primeiro toque de cada
	# botão — ele só devolve o padrão DEPOIS de reclamar.
	if button.has_meta("_kit_state_tween"):
		var previous: Variant = button.get_meta("_kit_state_tween")
		if previous is Tween and previous.is_valid():
			previous.kill()
	var tween := button.create_tween().set_parallel()
	tween.tween_property(button, "scale", Vector2.ONE * target_scale, STATE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "modulate", target_modulate, STATE_TIME)
	tween.tween_property(frame, "modulate", Color(bright, bright, bright, 1.0), STATE_TIME)
	# Fundo sólido (ver _make_fill): no apertado o mesmo hover_bg fica mais
	# claro ainda (FILL_PRESS_LIFT), pro "afundar" continuar tendo reação
	# própria e não parecer o mesmo estado do hover.
	var fill: Panel = frame.get_meta("_kit_fill", null)
	if fill != null and is_instance_valid(fill):
		var sb := fill.get_theme_stylebox("panel") as StyleBoxFlat
		if sb != null:
			var shadow_alpha := 0.0
			var shadow_size := 0.0
			if state == 0:
				fill_bg = fill.get_meta("idle_bg", FILL_IDLE)
				# Escolhido parado segura uma FRAÇÃO do fundo e da sombra de
				# hover — a moldura acesa sozinha não bastava, o miolo escuro
				# continuava lendo como apagado.
				if selected:
					fill_bg = fill_bg.lerp(fill.get_meta("hover_bg", FILL_IDLE), FILL_SELECTED_MIX)
					shadow_alpha = SHADOW_SELECTED_ALPHA
					shadow_size = FILL_SHADOW_SIZE
			else:
				fill_bg = fill.get_meta("hover_bg", FILL_IDLE)
				var shadow_c: Color = fill.get_meta("hover_shadow", Color(0, 0, 0, 0))
				shadow_alpha = shadow_c.a
				shadow_size = FILL_SHADOW_SIZE
				if state == 2:
					fill_bg = fill_bg.lerp(Color.WHITE, FILL_PRESS_LIFT * 0.3)
					shadow_size = FILL_SHADOW_SIZE * 1.3
			tween.tween_property(sb, "bg_color", fill_bg, STATE_TIME)
			tween.tween_property(sb, "shadow_color:a", shadow_alpha, STATE_TIME)
			tween.tween_property(sb, "shadow_size", shadow_size, STATE_TIME)
	# Cor e acendimento também ANIMAM, não trocam secos: trocar a cor no susto enquanto a…
	# ver docs/notas/ui__kit__ui_kit.md#mat
	var mat := frame.material as ShaderMaterial
	if mat != null:
		var from_tint: Color = mat.get_shader_parameter("tint")
		var from_lift := float(mat.get_shader_parameter("lift"))
		# Lambdas em VARIÁVEL, não inline dentro da chamada: lambda de várias
		# linhas como argumento é onde o parser do GDScript tropeça.
		var set_tint := func(value: Color) -> void: mat.set_shader_parameter("tint", value)
		var set_lift := func(value: float) -> void: mat.set_shader_parameter("lift", value)
		tween.tween_method(set_tint, from_tint, tint, STATE_TIME)
		tween.tween_method(set_lift, from_lift, target_lift, STATE_TIME)
	button.set_meta("_kit_state_tween", tween)
