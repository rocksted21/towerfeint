extends RefCounted
class_name MetaCard
## meta_card.gd — a PEÇA ÚNICA de "coisa que dá pra conquistar": variante de
## torre, ultimate, hino, provocação. O Codex e a janela de LOADOUT desenham
## exatamente o mesmo cartão (pedido do usuário 2026-09-03: "as duas sessões
## devem manter o mesmo padrão") — quem aprende a ler o cartão numa tela já
## sabe ler na outra.
## ver docs/notas/ui__kit__meta_card.md#cabecalho
const CARD_H := 96.0
const EXPANDED_CARD_H := 154.0
const CARD_MIN_W := 300.0
const ICON_BOX := 46.0
## Corpos de fonte do cartão, num lugar só pra não voltarem a divergir entre título…
## ver docs/notas/ui__kit__meta_card.md#title-font-size
## Corpos de 2026-09-10, quando o cartão trocou pra FONTE DO JOGO (ver
## UIKit.pixel_label): título e selo são PressStart2P — quadrada, cada letra
## ~1 corpo de largura — e por isso pedem número menor que a fonte
## proporcional que substituíram (22 -> 18, 17 -> 13) sem ficarem menores aos
## olhos. Só a DESCRIÇÃO continua na fonte padrão, e essa CRESCEU (18 -> 20):
## é o texto branco que o usuário apontou como pequeno demais no celular.
const TITLE_FONT_SIZE := 18
const BODY_FONT_SIZE := 20
const BADGE_FONT_SIZE := 13
## Entrelinha da descrição. Negativo porque a fonte cresceu e a altura do
## cartão não: o espaço que a letra maior pede sai do vão entre as linhas —
## o pedido do usuário de manter tudo simétrico e DENTRO da caixa ("o texto
## branco está fora da caixa").
const BODY_LINE_SPACING := -6
## Recuo do conteúdo até a borda.
## ver docs/notas/ui__kit__meta_card.md#pad-h
const PAD_H := 16.0
const PAD_V := 10.0

## Corpo do preço em cristais no canto do cartão (ver price_tag).
const PRICE_FONT_SIZE := 16
const CRYSTAL_ICON := "res://ui/mobile-ui/Textures/Buttons/Icons/Medium/Crystal.png"
const BODY_COLOR := Color(0.86, 0.84, 0.94)
const LOCKED_TITLE_COLOR := Color(0.78, 0.75, 0.86)

## `data` é o contrato de um cartão: title String nome, ou "???" quando travado body…
## ver docs/notas/ui__kit__meta_card.md#build
static func build(data: Dictionary) -> Control:
	var unlocked := bool(data.get("unlocked", true))
	var expanded := bool(data.get("expanded", false))
	var tint: Color = data.get("tint", UIKit.TINT_IDLE) if unlocked else UIKit.TINT_LOCKED
	var on_pressed: Callable = data.get("on_pressed", Callable())
	var clickable := on_pressed.is_valid() and unlocked
	var card_height := EXPANDED_CARD_H if expanded else CARD_H

	var root: Control = _shell(tint, clickable, bool(data.get("selected", false)), card_height)
	if clickable:
		(root as Button).pressed.connect(on_pressed)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = PAD_H
	row.offset_top = PAD_V
	row.offset_right = -PAD_H
	row.offset_bottom = -PAD_V
	row.add_theme_constant_override("separation", 12)
	root.add_child(row)

	var icon := _icon(data, unlocked, tint)
	if icon != null:
		row.add_child(icon)

	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)

	col.add_child(_head(data, unlocked, tint))

	var body := str(data.get("body", ""))
	if body != "":
		var body_label := UIKit.label(body, BODY_FONT_SIZE, BODY_COLOR)
		body_label.add_theme_constant_override("line_spacing", BODY_LINE_SPACING)
		body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# Duas linhas no máximo, com reticências: sem o teto, uma descrição
		# comprida empurraria o cartão pra fora da altura fixa e desalinharia
		# a coluna inteira — o defeito que esta peça existe pra evitar.
		body_label.max_lines_visible = -1 if expanded else 2
		body_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if expanded else TextServer.OVERRUN_TRIM_ELLIPSIS
		# Mínimo pequeno (e não a largura do texto): Label com autowrap dentro
		# de container pede, por padrão, a largura da frase inteira como
		# tamanho mínimo — o que faria a coluna inchar em vez de quebrar.
		body_label.custom_minimum_size = Vector2(80, 0)
		body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(body_label)

	# O TIQUE do canto direito (2026-09-10) — uma segunda escolha dentro do
	# mesmo cartão, que não é "equipar". Ver MetaCardToggle; hoje só a página
	# HINO manda um ("ULT").
	# "toggles" = vários tiques lado a lado (ULT + HINO na página HINO).
	if data.has("toggle"):
		row.add_child(MetaCardToggle.build(data.toggle))
	for toggle in data.get("toggles", []):
		row.add_child(MetaCardToggle.build(toggle))
	return root

## A casca: Button quando dá pra tocar, Panel quando é só leitura.
## ver docs/notas/ui__kit__meta_card.md#shell
static func _shell(tint: Color, clickable: bool, selected: bool, card_height: float = CARD_H) -> Control:
	var box := Vector2(CARD_MIN_W, card_height)
	var root: Control
	if clickable:
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		UIKit.wire_pill(button, tint, box)
		_square_off(button, tint, box)
		UISound.wire_button(button, "Selecionar")
		root = button
	else:
		var panel := Panel.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_theme_stylebox_override("panel", _block_style(tint, box, UIKit.PILL_NORMAL))
		root = panel
	root.custom_minimum_size = box
	# Cresce na largura, NUNCA na altura — ver o cabeçalho.
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if selected:
		# ACESO, não só de borda branca (2026-09-04, pedido do usuário olhando o print: "o…
		# ver docs/notas/ui__kit__meta_card.md#chosen
		var chosen := _block_style(tint, box, UIKit.PILL_SELECTED)
		chosen.border_color = Color.WHITE
		chosen.set_border_width_all(3)
		root.add_theme_stylebox_override("normal" if clickable else "panel", chosen)
	return root

## A MESMA moldura da pílula, com o canto do kit (ver UIKit.BLOCK_CORNER).
## ver docs/notas/ui__kit__meta_card.md#block-style
static func _block_style(tint: Color, box: Vector2, state: int) -> StyleBoxFlat:
	var sb := UIKit.pill_style(tint, box, state)
	sb.set_corner_radius_all(UIKit.BLOCK_CORNER)
	return sb

## O mesmo, pros quatro estados que `UIKit.wire_pill` acabou de escrever num Button.
## ver docs/notas/ui__kit__meta_card.md#square-off
static func _square_off(button: Button, tint: Color, box: Vector2) -> void:
	for pair in [["normal", UIKit.PILL_NORMAL], ["hover", UIKit.PILL_HOVER],
			["pressed", UIKit.PILL_PRESSED], ["disabled", UIKit.PILL_DISABLED]]:
		button.add_theme_stylebox_override(str(pair[0]), _block_style(tint, box, int(pair[1])))

## Ícone à esquerda. Devolve `null` quando não há o que mostrar — o cadeado só entra…
## ver docs/notas/ui__kit__meta_card.md#icon
static func _icon(data: Dictionary, unlocked: bool, tint: Color) -> Control:
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not unlocked:
		holder.add_child(UIKit.lock_badge(ICON_BOX, tint))
		return holder
	var icon_path := str(data.get("icon_path", ""))
	if icon_path == "" or not ResourceLoader.exists(icon_path):
		return null
	var art := UIKit.pixel_icon(icon_path, ICON_BOX)
	if data.has("icon_tint"):
		art.material = UIKit.tint_material(data.icon_tint, 0.15)
	holder.add_child(art)
	return holder

## A linha de cima: nome à esquerda, selo à direita. O selo é o "EQUIPADO"/
## "EM USO" quando liberado e o progresso "2 / 5" quando travado — os dois
## nunca aparecem juntos, então uma vaga só resolve os dois casos.
static func _head(data: Dictionary, unlocked: bool, tint: Color) -> Control:
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 8)

	var title := UIKit.pixel_label(str(data.get("title", "")), TITLE_FONT_SIZE, tint if unlocked else LOCKED_TITLE_COLOR)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.custom_minimum_size = Vector2(60, 0)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(title)

	# Selo NOVO (2026-09-10): entra ANTES do EQUIPADO porque os dois podem
	# aparecer juntos — a coisa acabou de abrir E já está equipada. Só quem
	# nasceu travado chega aqui com `new` (ver LoadoutNews).
	if bool(data.get("new", false)):
		head.add_child(UIKit.chip("NOVO", BADGE_FONT_SIZE, UIKit.TINT_GOLD, UIKit.TINT_GOLD, true))

	var badge := str(data.get("badge", ""))
	var need := int(data.get("need", 0))
	# PREÇO (2026-09-19, janela SKINS): cristal + número no lugar do selo.
	# Só chega aqui o que ainda não é do jogador — o comprado vira "EQUIPAR"/
	# "EQUIPADA" pelo `badge` de sempre.
	if int(data.get("price", 0)) > 0 and badge == "":
		head.add_child(price_tag(int(data.get("price", 0)), PRICE_FONT_SIZE))
	elif not unlocked and need > 0:
		head.add_child(UIKit.pixel_label(
			"%d / %d" % [int(data.get("have", 0)), need],
			BADGE_FONT_SIZE, UIKit.TINT_GOLD, HORIZONTAL_ALIGNMENT_RIGHT))
	elif badge != "":
		head.add_child(UIKit.pixel_label(badge, BADGE_FONT_SIZE, UIKit.TINT_SELECTED, HORIZONTAL_ALIGNMENT_RIGHT))
	return head

## Cristal + número, a moeda da janela SKINS. Ícone do pack, nunca símbolo
## unicode na fonte pixel (vira tofu no celular). `pulse` só onde o cristal é
## o assunto. ver docs/notas/ui__kit__crystal_icon.md#pulsar
static func price_tag(price: int, font_size: int = PRICE_FONT_SIZE, tint: Color = UIKit.TINT_GOLD, prefix: String = "", pulse: bool = false) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	# SEM tingir de dourado (mudado 2026-09-21): o multiply do neon_tint
	# achatava o sombreado e o cristal virava um losango chapado. A arte já
	# nasce quente — deixar a cor dela é o que faz parecer cristal.
	row.add_child(CrystalIcon.build(float(font_size) + 14.0, pulse))
	var amount := UIKit.pixel_label(prefix + str(price), font_size, tint, HORIZONTAL_ALIGNMENT_RIGHT)
	amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(amount)
	return row

## ─────────────────────── AS PEÇAS EM VOLTA ─────────────────────── Cabeçalho de…
## ver docs/notas/ui__kit__meta_card.md#header
static func header(title: String, note: String = "") -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	var title_label := UIKit.pixel_label(title, 18, UIKit.TINT_SELECTED)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title_label)
	if note != "":
		row.add_child(UIKit.pixel_label(note, 11, Color(0.74, 0.72, 0.84), HORIZONTAL_ALIGNMENT_RIGHT))
	return row

## A grade que recebe os cartões. UMA coluna desde 2026-09-10: com a fonte do
## jogo (quadrada) no título, duas colunas obrigavam a cortar nome com
## reticências — e a regra é letra grande, o jogo é de celular. Quem quiser
## duas passa o número na mão.
static func grid(columns: int = 1) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 10)
	return g
