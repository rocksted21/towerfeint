extends RefCounted
class_name TurnZeroScreen
## turn_zero_screen.gd — a TELA do turno zero, 2026-09-03.
## ver docs/notas/ui__turn_zero__turn_zero_screen.md#cabecalho

const BackdropScript = preload("res://scripts/ui/turn_zero/turn_zero_backdrop.gd")
const ChestScript = preload("res://scripts/ui/turn_zero/turn_zero_chest.gd")

## 960x540 é o viewport do projeto (ver project.godot). A tela é montada em
## coordenadas fixas porque a HUD inteira do jogo já é assim.
## Tela lógica (project.godot). Era 960 até 2026-09-24 — muda junto se mudar lá.
const SCREEN := Vector2(1080.0, 540.0)

const GOLD := Color("ffd36b")
const BONE := Color(0.96, 0.94, 0.90, 1.0)
const PREP_HEIGHT := 74.0

## ONDE a faixa de preparação mora.
## ver docs/notas/ui__turn_zero__turn_zero_screen.md#prep-strip-y
const PREP_STRIP_Y := (SCREEN.y - PREP_HEIGHT) * 0.5

## E ela para ANTES dos docks laterais da HUD (2026-09-05, 2ª passada: a 1ª versão…
## ver docs/notas/ui__turn_zero__turn_zero_screen.md#prep-dock-width
const PREP_DOCK_WIDTH := 118.0
const PREP_STRIP_X := PREP_DOCK_WIDTH + 8.0
const PREP_STRIP_WIDTH := SCREEN.x - 2.0 * PREP_STRIP_X

## A cartela atrás de cada herói: paralelogramo tombado, igual ao mockup.
const PLATE_SIZE := Vector2(244.0, 292.0)
const PLATE_SLANT := 34.0
const PLATE_TOP := 148.0
const PLATE_LEFT_X := 66.0
const PLATE_RIGHT_X := SCREEN.x - PLATE_LEFT_X - PLATE_SIZE.x

## X do bloco de nome da direita (caixa de 500 alinhada à direita, margem 24).
const NAME_RIGHT_X := SCREEN.x - 24.0 - 500.0

## O ponto central que o "VS" e o BAÚ dividem.
const CENTER_BOX := Vector2(190.0, 190.0)

## A REGRA do evento sorteado (2026-09-03, pedido do usuário: "aumente mais a fonte e…
## ver docs/notas/ui__turn_zero__turn_zero_screen.md#rule-font-size
const RULE_FONT_SIZE := 18
const RULE_BLINK_HZ := 1.6
const RULE_BLINK_FLOOR := 0.4


static func build(game: Node2D, on_ready_pressed: Callable) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = "TurnZeroLayer"
	# Acima da HUD (MatchHUD.tscn está em layer 5) — o splash tem que cobrir
	# os docks, senão o jogador lê o tabuleiro antes da apresentação.
	layer.layer = 20
	game.add_child(layer)

	var blocker := Control.new()
	blocker.name = "Blocker"
	blocker.position = Vector2.ZERO
	blocker.size = SCREEN
	# STOP e não IGNORE: enquanto a abertura está no ar, o toque morre aqui —
	# mas SEM nenhum efeito colateral (não existe mais pular por toque).
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(blocker)

	var backdrop := Control.new()
	backdrop.set_script(BackdropScript)
	backdrop.name = "Backdrop"
	backdrop.position = Vector2.ZERO
	backdrop.size = SCREEN
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blocker.add_child(backdrop)

	_build_splash(game, blocker)
	_build_center(game, blocker)
	_build_prep(layer, on_ready_pressed)
	return layer


## ───────────────────────────── TIPOGRAFIA ───────────────────────────── Toda letra…
## ver docs/notas/ui__turn_zero__turn_zero_screen.md#pixel-label
static func _pixel_label(text: String, font_size: int, color: Color, align: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", GameLogo.pixel_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", maxi(int(font_size * 0.28), 6))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	label.add_theme_constant_override("shadow_offset_x", maxi(int(font_size * 0.12), 3))
	label.add_theme_constant_override("shadow_offset_y", maxi(int(font_size * 0.14), 4))
	return label


## ───────────────────────────── SPLASH ───────────────────────────── O time AZUL fica…
## ver docs/notas/ui__turn_zero__turn_zero_screen.md#build-splash
static func _build_splash(game: Node2D, root: Control) -> void:
	var splash := Control.new()
	splash.name = "Splash"
	splash.position = Vector2.ZERO
	splash.size = SCREEN
	splash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(splash)

	var blue_id: String = game._hero_id_for_team("blue")
	var red_id: String = game._hero_id_for_team("red")

	# UM GRUPO POR HERÓI (2026-09-03): cada lado ENTRA na tela na sua vez, com o nome…
	# ver docs/notas/ui__turn_zero__turn_zero_screen.md#blue
	var blue := _hero_group(splash, "HeroBlue")
	var red := _hero_group(splash, "HeroRed")

	# Cartela primeiro, retrato por cima: a ordem de filho É a ordem de
	# desenho aqui (nada de z_index espalhado).
	_add_plate(blue, "PlateBlue", blue_id, Vector2(PLATE_LEFT_X, PLATE_TOP), false)
	_add_plate(red, "PlateRed", red_id, Vector2(PLATE_RIGHT_X, PLATE_TOP), true)
	_add_portrait(blue, "PortraitBlue", blue_id, Vector2(PLATE_LEFT_X + 12.0, PLATE_TOP + 34.0))
	_add_portrait(red, "PortraitRed", red_id, Vector2(PLATE_RIGHT_X + 8.0, PLATE_TOP + 34.0))

	# Nome do AZUL no alto à esquerda, do VERMELHO embaixo à direita — a
	# diagonal é o que faz os dois caberem sem disputar o meio da tela (onde
	# ficam o VS e o baú), e é como os prints de referência resolvem.
	_add_name_block(blue, "Blue", blue_id, Vector2(24.0, 28.0), HORIZONTAL_ALIGNMENT_LEFT)
	_add_name_block(red, "Red", red_id, Vector2(NAME_RIGHT_X, 408.0), HORIZONTAL_ALIGNMENT_RIGHT)
	# ONLINE: nome de quem joga embaixo do herói (ver turn_zero_rivalry.gd).
	TurnZeroRivalry.add_player_name(blue, "blue", Vector2(24.0, 112.0), HORIZONTAL_ALIGNMENT_LEFT)
	TurnZeroRivalry.add_player_name(red, "red", Vector2(NAME_RIGHT_X, 490.0), HORIZONTAL_ALIGNMENT_RIGHT)


## O grupo de um herói. Nasce INVISÍVEL (alpha 0): quem acende é a entrada, e
## uma tela que já abre com os dois prontos jogaria fora a apresentação.
static func _hero_group(parent: Control, node_name: String) -> Control:
	var group := Control.new()
	group.name = node_name
	group.position = Vector2.ZERO
	group.size = SCREEN
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.modulate = Color(1, 1, 1, 0)
	parent.add_child(group)
	return group


## A cartela colorida atrás do herói (o "vermelho e verde" do mockup).
## ver docs/notas/ui__turn_zero__turn_zero_screen.md#add-plate
static func _add_plate(parent: Control, node_name: String, hero_id: String, at: Vector2, mirrored: bool) -> void:
	var tint: Color = HeroUltimates.color_for(hero_id)
	var w: float = PLATE_SIZE.x
	var h: float = PLATE_SIZE.y
	var plate := Polygon2D.new()
	plate.name = node_name
	plate.position = at
	# Tombada pra dentro da tela dos dois lados: a de baixo puxa pro centro.
	if mirrored:
		plate.polygon = PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(w - PLATE_SLANT, 0.0),
			Vector2(w, h), Vector2(PLATE_SLANT, h)])
	else:
		plate.polygon = PackedVector2Array([
			Vector2(PLATE_SLANT, 0.0), Vector2(w, 0.0),
			Vector2(w - PLATE_SLANT, h), Vector2(0.0, h)])
	var top: Color = tint.darkened(0.72)
	var bottom: Color = tint.darkened(0.15)
	plate.vertex_colors = PackedColorArray([top, top, bottom, bottom])
	parent.add_child(plate)


## Retrato ANIMADO (2026-09-04, era um frame parado) — idle-de-frente em loop, sem…
## ver docs/notas/ui__turn_zero__turn_zero_screen.md#add-portrait
static func _add_portrait(parent: Control, node_name: String, hero_id: String, at: Vector2) -> void:
	var preview := HeroSelectCard.build_preview(hero_id)
	preview.name = node_name
	preview.position = at
	preview.size = Vector2(PLATE_SIZE.x - 20.0, PLATE_SIZE.y - 60.0)
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(preview)


## Epíteto pequeno em cima, nome grande embaixo — a gramática dos prints. O
## epíteto sai de MatchConfig.HERO_EPITHETS; herói sem epíteto cadastrado
## simplesmente não mostra a linha de cima (o bloco não quebra).
static func _add_name_block(parent: Control, suffix: String, hero_id: String, at: Vector2, align: int) -> void:
	var epithet_text := str(MatchConfig.HERO_EPITHETS.get(hero_id, "")).to_upper()
	var epithet := _pixel_label(epithet_text, 12, BONE, align)
	epithet.name = "Epithet" + suffix
	epithet.position = at
	epithet.size = Vector2(500.0, 22.0)
	epithet.visible = epithet_text != ""
	parent.add_child(epithet)

	var name_text := str(MatchConfig.HERO_DISPLAY_NAMES.get(hero_id, hero_id)).to_upper()
	# Press Start 2P é monoespaçada e larga (1 caractere ≈ 1 em). "REINO
	# HUMANO" a 30 já passaria de 360px; encolher por comprimento é mais
	# simples e mais previsível que apertar o espaçamento.
	var name_size: int = 30 if name_text.length() <= 7 else 22
	var name_label := _pixel_label(name_text, name_size, HeroUltimates.color_for(hero_id), align)
	name_label.name = "Name" + suffix
	name_label.position = at + Vector2(0.0, 26.0)
	name_label.size = Vector2(500.0, 56.0)
	parent.add_child(name_label)


## ─────────────────────── ENTRADA DOS HERÓIS ─────────────────────── De onde cada…
## ver docs/notas/ui__turn_zero__turn_zero_screen.md#hero-slide-in
const HERO_SLIDE_IN := 90.0

## Fração da entrada gasta ACENDENDO (alpha) e a gasta apagando o ESTALO branco.
## ver docs/notas/ui__turn_zero__turn_zero_screen.md#hero-fade-in
const HERO_FADE_IN := 0.30
const HERO_FLASH_OUT := 0.45

## Quanto o estalo clareia. Vai como modulate ACIMA de 1 (o CanvasItem aceita,
## e é o jeito de clarear sem um retângulo branco por cima que também cobriria
## o fundo).
const HERO_FLASH_GAIN := 1.8

## `progress` 0..1 é a entrada do herói: 0 = ainda fora da tela, 1 = assentado.
## `side` é -1 pro que entra da esquerda e +1 pro da direita.
static func _apply_hero_intro(splash: Control, node_name: String, progress: float, side: float) -> void:
	var group := splash.get_node_or_null(node_name) as Control
	if group == null:
		return
	var t: float = clampf(progress, 0.0, 1.0)
	# Freada quadrática: entra rápido e encosta devagar, em vez de deslizar a
	# velocidade constante (que lê como painel de UI, não como apresentação).
	var slide: float = (1.0 - t) * (1.0 - t)
	group.position = Vector2(side * HERO_SLIDE_IN * slide, 0.0)
	var flash: float = clampf(1.0 - t / HERO_FLASH_OUT, 0.0, 1.0)
	var gain: float = 1.0 + flash * HERO_FLASH_GAIN
	group.modulate = Color(gain, gain, gain, clampf(t / HERO_FADE_IN, 0.0, 1.0))


## Troca o ícone do prêmio quando o evento sorteado muda debaixo dos pés.
## ver docs/notas/ui__turn_zero__turn_zero_screen.md#rebuild-icon
static func rebuild_icon(layer: CanvasLayer, game: Node2D) -> void:
	if layer == null:
		return
	var center := layer.get_node_or_null("Blocker/Center") as Control
	if center == null:
		return
	var fresh := EventIcon.build(game)
	if fresh == null:
		return
	var old := center.get_node_or_null("EventIcon")
	if old != null:
		# free() e não queue_free(): o nome "EventIcon" precisa estar livre AGORA
		# pro nó novo, senão o Godot renomeia pra "@EventIcon@2" e o update
		# seguinte não acha mais nenhum dos dois.
		center.remove_child(old)
		old.queue_free()
	fresh.name = "EventIcon"
	fresh.position = CENTER_BOX * 0.5
	fresh.visible = false
	center.add_child(fresh)


## ─────────────────── A REVELAÇÃO DO PRÊMIO ─────────────────── A escala em que o…
## ver docs/notas/ui__turn_zero__turn_zero_screen.md#reveal-icon-scale
const REVEAL_ICON_SCALE := CENTER_BOX.x / 64.0

## O quanto ele passa do tamanho final antes de assentar. O estouro é o que
## vende "saiu de dentro do baú" — sem ele o ícone só aparece.
const REVEAL_OVERSHOOT := 0.35


static func _apply_reveal(icon: Node2D, reveal: float) -> void:
	icon.visible = reveal > 0.0
	if not icon.visible:
		return
	# Estouro: cresce passando do alvo e volta. sin(pi*t) vale 0 nas duas
	# pontas e 1 no meio, então o excesso nasce e morre sozinho.
	var overshoot: float = sin(PI * reveal) * REVEAL_OVERSHOOT
	var grow: float = (reveal + overshoot) * REVEAL_ICON_SCALE
	icon.scale = Vector2(grow, grow)
	# SEM esmaecer (2026-09-04, pedido do usuário: "o evento está com alpha…
	# ver docs/notas/ui__turn_zero__turn_zero_screen.md#bloco-14
	icon.modulate = Color(1, 1, 1, 1.0)


## ─────────────────────── O SOCO DO "VS" ─────────────────────── De que tamanho ele…
## ver docs/notas/ui__turn_zero__turn_zero_screen.md#vs-slam-scale
const VS_SLAM_SCALE := 3.2

## Fração da entrada gasta com o texto ainda transparente/branco. Bem curta: o
## soco tem que bater JUNTO com o tambor, não depois dele.
const VS_FADE_IN := 0.22
const VS_FLASH_OUT := 0.5
const VS_FLASH_GAIN := 2.4

## `intro` 0..1 é a chegada (0 = ainda não apareceu, 1 = assentado); `fade` é o sumiço…
## ver docs/notas/ui__turn_zero__turn_zero_screen.md#apply-vs-intro
static func _apply_vs_intro(vs: Label, intro: float, fade: float) -> void:
	var t: float = clampf(intro, 0.0, 1.0)
	# Freada cúbica: despenca do tamanho grande e para seco no 1.0. É o mesmo
	# desenho de curva da entrada dos heróis, só mais violento.
	var landing: float = (1.0 - t) * (1.0 - t) * (1.0 - t)
	var scale_now: float = 1.0 + (VS_SLAM_SCALE - 1.0) * landing
	vs.scale = Vector2(scale_now, scale_now)
	var flash: float = clampf(1.0 - t / VS_FLASH_OUT, 0.0, 1.0)
	var gain: float = 1.0 + flash * VS_FLASH_GAIN
	var alpha: float = clampf(t / VS_FADE_IN, 0.0, 1.0) * clampf(fade, 0.0, 1.0)
	vs.modulate = Color(gain, gain, gain, alpha)


## ─────────────────────── CENTRO: VS e BAÚ ───────────────────────
## Os dois ocupam o MESMO ponto, e é essa a ideia: o VS some em alpha e o baú
## nasce no lugar dele.
static func _build_center(game: Node2D, root: Control) -> void:
	var center := Control.new()
	center.name = "Center"
	center.position = Vector2((SCREEN.x - CENTER_BOX.x) * 0.5, (SCREEN.y - CENTER_BOX.y) * 0.5)
	center.size = CENTER_BOX
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	var vs := _pixel_label("VS", 56, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	vs.name = "Vs"
	vs.position = Vector2(0.0, CENTER_BOX.y * 0.5 - 40.0)
	vs.size = Vector2(CENTER_BOX.x, 80.0)
	# Pivô no CENTRO: sem isto o soco do VS (ver _apply_vs_intro) cresceria a
	# partir do canto superior esquerdo e ele sairia andando pela tela em vez de
	# inchar no lugar.
	vs.pivot_offset = vs.size * 0.5
	center.add_child(vs)
	TurnZeroRivalry.add_score(center, CENTER_BOX)

	var chest := Control.new()
	chest.set_script(ChestScript)
	chest.name = "Chest"
	chest.position = Vector2.ZERO
	chest.size = CENTER_BOX
	chest.modulate = Color(1, 1, 1, 0)
	chest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(chest)

	# O PRÊMIO DE VERDADE, no mesmo ponto do baú.
	# ver docs/notas/ui__turn_zero__turn_zero_screen.md#icon
	var icon := EventIcon.build(game)
	if icon != null:
		icon.name = "EventIcon"
		icon.position = CENTER_BOX * 0.5
		icon.visible = false
		center.add_child(icon)

	# O nome do evento fica ACIMA do baú e, durante o sorteio, é ele que
	# "roda": o texto troca cada vez mais devagar até parar no sorteado.
	var event_name := _pixel_label("", 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	event_name.name = "EventName"
	event_name.position = Vector2(-260.0, -52.0)
	event_name.size = Vector2(CENTER_BOX.x + 520.0, 34.0)
	center.add_child(event_name)

	# A REGRA, embaixo. Só aparece no resultado — antes disso ela entregaria o sorteio.
	# ver docs/notas/ui__turn_zero__turn_zero_screen.md#event-rule
	var event_rule := _pixel_label("", RULE_FONT_SIZE, BONE, HORIZONTAL_ALIGNMENT_CENTER)
	event_rule.name = "EventRule"
	event_rule.position = Vector2(-260.0, CENTER_BOX.y + 10.0)
	event_rule.size = Vector2(CENTER_BOX.x + 520.0, 34.0)
	center.add_child(event_rule)


## ──────────────────────── FAIXA DE PREPARAÇÃO ────────────────────────
## A faixa "PREPARACAO" (título + barra de tempo + botão PRONTO) foi REMOVIDA
## em 2026-09-09 (pedido do usuário: o aviso é a placa "ERGA SUA TORRE" no
## halo, e o tempo é o contador regressivo ao lado dela — ver
## build_call_plaque.gd + TurnZeroSystem.prep_seconds_left). Sem o PRONTO a
## preparação sempre corre o tempo cheio (TurnZeroTuning.prep_seconds); no
## online os dois lados esperam esse tempo, não dá mais pra pular marcando
## pronto. Sobra só um nó "PrepStrip" invisível: update() ainda o procura por
## nome pra saber que a tela de abertura está montada.
## ver docs/notas/ui__turn_zero__turn_zero_screen.md#build-prep
static func _build_prep(layer: CanvasLayer, on_ready_pressed: Callable) -> void:
	var strip_layer := CanvasLayer.new()
	strip_layer.name = "PrepStripLayer"
	strip_layer.layer = 4
	layer.add_child(strip_layer)

	var strip := Panel.new()
	strip.name = "PrepStrip"
	strip.visible = false
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip_layer.add_child(strip)

	# A preparação não exige mais construir a primeira torre, mas ainda tem um
	# caminho explícito para encerrá-la. Sem isto, quem quer testar um turno
	# vazio fica preso ao cronômetro inteiro.
	var pass_button := Button.new()
	pass_button.name = "PassButton"
	pass_button.text = "PASSAR  [ESPAÇO]"
	pass_button.position = Vector2(SCREEN.x * 0.5 - 100.0, SCREEN.y - 58.0)
	pass_button.size = Vector2(200.0, 34.0)
	pass_button.add_theme_font_override("font", GameLogo.pixel_font())
	pass_button.add_theme_font_size_override("font_size", 12)
	pass_button.tooltip_text = "Começar sem construir torre"
	pass_button.pressed.connect(on_ready_pressed)
	strip_layer.add_child(pass_button)


## ───────────────────────────── ATUALIZAÇÃO ───────────────────────────── Chamada…
## ver docs/notas/ui__turn_zero__turn_zero_screen.md#update
static func update(layer: CanvasLayer, state: Dictionary) -> void:
	if layer == null:
		return
	var blocker := layer.get_node_or_null("Blocker") as Control
	var strip := layer.get_node_or_null("PrepStripLayer/PrepStrip") as Panel
	if blocker == null or strip == null:
		return
	var phase := str(state.get("phase", "off"))
	var in_prep: bool = phase == "prep"
	var done: bool = phase == "done" or phase == "off"
	# A tela SAI EM ALPHA (2026-09-03, pedido do usuário: "tá muito abrupta a saída").
	# ver docs/notas/ui__turn_zero__turn_zero_screen.md#screen-alpha
	var screen_alpha: float = clampf(float(state.get("screen_alpha", 1.0)), 0.0, 1.0)
	blocker.modulate = Color(1, 1, 1, screen_alpha)
	# O limiar evita deixar um Control invisível recebendo layout/desenho o
	# resto da preparação inteira.
	blocker.visible = screen_alpha > 0.004 and not done
	blocker.mouse_filter = Control.MOUSE_FILTER_IGNORE if in_prep else Control.MOUSE_FILTER_STOP
	# A faixa "PREPARACAO" saiu (ver _build_prep) — o nó existe só pra este
	# lookup não falhar. O contador de tempo agora é da placa "ERGA SUA TORRE".
	strip.visible = false
	var pass_button := layer.get_node_or_null("PrepStripLayer/PassButton") as Button
	if pass_button != null:
		pass_button.visible = in_prep and not bool(state.get("tutorial_input_locked", false))
		pass_button.disabled = bool(state.get("local_ready", false))
	if done:
		return

	var backdrop := blocker.get_node_or_null("Backdrop") as Control
	if backdrop != null:
		# O fundo recua um pouco quando o baú entra, pra o ouro dele e o nome
		# do evento não competirem com as rajadas.
		backdrop.set("intensity", 1.0 if phase == "splash" else 0.8)

	var splash := blocker.get_node_or_null("Splash") as Control
	if splash != null:
		_apply_hero_intro(splash, "HeroBlue", float(state.get("intro_blue", 1.0)), -1.0)
		_apply_hero_intro(splash, "HeroRed", float(state.get("intro_red", 1.0)), 1.0)

	var center := blocker.get_node_or_null("Center") as Control
	if center != null:
		var vs := center.get_node_or_null("Vs") as Label
		if vs != null:
			_apply_vs_intro(
				vs,
				float(state.get("vs_intro", 1.0)),
				float(state.get("vs_alpha", 1.0)))
		TurnZeroRivalry.update(center, vs)
		# REVELAÇÃO: 0 = o baú ainda sorteando; 1 = o prêmio inteiro no lugar
		# dele. Os dois dividem o mesmo ponto e a mesma rampa, um abrindo
		# caminho pro outro — igual o VS fez pelo baú um momento antes.
		var reveal: float = clampf(float(state.get("reveal", 0.0)), 0.0, 1.0)
		var chest := center.get_node_or_null("Chest") as Control
		if chest != null:
			# O baú entra na MESMA rampa em que o VS sai — um substitui o outro
			# no mesmo ponto, que é o efeito que o usuário pediu.
			var chest_alpha: float = (1.0 - float(state.get("vs_alpha", 1.0))) * (1.0 - reveal)
			chest.modulate = Color(1, 1, 1, chest_alpha)
			chest.set("progress", float(state.get("chest", 0.0)))
			chest.set("settled", bool(state.get("settled", false)))
			# A coluna (qual dos 10 baús da folha) vem do sistema, que é quem
			# tem o .tres do Inspector — ver TurnZeroTuning.chest_column.
			chest.set("column", int(state.get("chest_column", 3)))
		var icon := center.get_node_or_null("EventIcon") as Node2D
		if icon != null:
			_apply_reveal(icon, reveal)
		var event_name := center.get_node_or_null("EventName") as Label
		if event_name != null:
			event_name.text = str(state.get("event_name", ""))
		var event_rule := center.get_node_or_null("EventRule") as Label
		if event_rule != null:
			var rule_text := str(state.get("event_rule", ""))
			event_rule.text = rule_text
			# Relógio de PAREDE: esta função é estática e não guarda estado, e o
			# piscar não pode depender do delta do jogo (o cliente online desenha
			# por client_tick, que não recebe um).
			var wave: float = 0.5 + 0.5 * sin(
				Time.get_ticks_msec() / 1000.0 * TAU * RULE_BLINK_HZ)
			var alpha: float = lerpf(RULE_BLINK_FLOOR, 1.0, wave) if rule_text != "" else 0.0
			event_rule.modulate = Color(1, 1, 1, alpha)

	# (A barra de tempo e o "ADVERSÁRIO PRONTO" da antiga faixa saíram com ela
	# em 2026-09-09 — ver _build_prep.)
