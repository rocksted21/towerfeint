extends Control
## title_screen.gd — tela de título. A cena (Title.tscn) é do usuário: o
## botão JOGAR nasce lá como Button de tema puro; o modo é escolhido depois,
## junto da seleção de herói.
## ver docs/notas/ui__title_screen.md#cabecalho

## Derrubar uma sala online esquecida ao voltar ao menu — ver _ready().
const HeroSelectOnlineSyncScript = preload("res://scripts/ui/hero_select_online_sync.gd")

@onready var play_button: Button = %PlayButton

func _ready() -> void:
	# MÚSICA SOB DEMANDA (2026-09-10): solta o que a partida tinha fixado
	# (hinos, ultimates) antes de tocar o Menu — ver docs/notas/audio__lazy_audio.md.
	MusicManager.preparar_menu()
	MusicManager.play("Menu")
	# Cinto de segurança do ONLINE (2026-09-05): a partida online não derruba mais a sala…
	# ver docs/notas/ui__title_screen.md#bloco-3
	HeroSelectOnlineSyncScript.leave_session()
	_replace_title_with_logo()
	_restore_codex_button()
	_insert_studio_mark()
	VersionMark.attach(self)
	# Bandeira do idioma no canto oposto à engrenagem — ver docs/notas/ui__lang__lang_flag_button.md
	LangFlagButton.attach(self)
	# FONTE DO JOGO (2026-09-11): pedido do usuário olhando este print contra o…
	# ver docs/notas/ui__title_screen.md#pixel-buttons
	_replace_with_kit_button(play_button, "JOGAR", UIKit.TINT_GOLD, 22, _on_play_pressed, true)
	call_deferred("_debug_mark_screen_ready")


func _debug_mark_screen_ready() -> void:
	await get_tree().process_frame
	if is_inside_tree():
		MemProbe.mark("tela: título pronta")

## O CODEX voltou como manual de regras (2026-09-13): BUILDS continua sendo a
## coleção de variantes, ultimates e provocações; CODEX explica o que acontece
## dentro da partida e não duplica a janela de loadout.
func _restore_codex_button() -> void:
	var old := get_node_or_null("Center/VBox/CodexButton") as Button
	if old != null:
		_replace_with_kit_button(old, "CODEX", UIKit.TINT_IDLE, 18, _on_codex_pressed)

## Troca o texto solto "TOWER FEINT" pela marca de verdade (GameLogo, ver…
## ver docs/notas/ui__title_screen.md#replace-title-with-logo
func _replace_title_with_logo() -> void:
	var old := get_node_or_null("Center/VBox/TitleLabel") as Label
	if old == null:
		return
	var parent := old.get_parent()
	var index := old.get_index()
	var logo_slot := HBoxContainer.new()
	logo_slot.custom_minimum_size = Vector2(476.0, 280.0)
	logo_slot.add_theme_constant_override("separation", 0)
	logo_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var logo := TextureRect.new()
	logo.texture = load("res://ui/logo/sabotowers_logo_v3.png") as Texture2D
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.custom_minimum_size = Vector2(420.0, 280.0)
	logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Sem o espaçador `balance`: ele compensava a arte antiga, torta no PNG — ver nota.
	logo_slot.add_child(logo)
	parent.add_child(logo_slot)
	parent.move_child(logo_slot, index)
	old.queue_free()

## Troca um Button de tema (da cena do usuário) por um botão UIKit — moldura 9-patch +…
## ver docs/notas/ui__title_screen.md#replace-with-kit-button
## `solid` = a PÍLULA ACESA (SolidButton.pill): só a ação principal da tela
## (regra de cor de 2026-09-25, ver docs/notas/ui__title_screen.md#regra-de-cor).
func _replace_with_kit_button(old: Button, text: String, tint: Color, font_size: int, on_pressed: Callable, solid: bool = false) -> void:
	var parent := old.get_parent()
	if parent == null:
		return
	var index := old.get_index()
	var size: Vector2 = old.custom_minimum_size

	# UIKit.pill_button, não card()+wire_interaction: estes botões são compridos e…
	# ver docs/notas/ui__title_screen.md#button
	var button: Button
	if solid:
		button = SolidButton.pill(text, tint, size, font_size, on_pressed)
	else:
		button = UIKit.pill_button(text, tint, size, font_size, on_pressed)
		# FONTE DO JOGO (2026-09-11) — ver docs/notas/ui__title_screen.md#pixel-buttons.
		UIKit.pixel_button_font(button, font_size)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	parent.add_child(button)
	parent.move_child(button, index)
	old.queue_free()

## A assinatura do estúdio (BAIT GAMES) no rodapé, fechada em 2026-09-13. Fica
## fora da VBox central de propósito: sua posição no rodapé não depende da
## quantidade de conteúdo no menu.
## ver docs/notas/ui__title_screen.md#studio-mark
const STUDIO_MARK_SCALE := 2
const STUDIO_MARK_MARGIN := 12.0

func _insert_studio_mark() -> void:
	if get_node_or_null("StudioMark") != null:
		return
	var mark := StudioMark.build(STUDIO_MARK_SCALE)
	add_child(mark)
	mark.set_anchors_preset(Control.PRESET_BOTTOM_WIDE, true)
	mark.offset_top = -(StudioMark.height(STUDIO_MARK_SCALE) + STUDIO_MARK_MARGIN)
	mark.offset_bottom = -STUDIO_MARK_MARGIN
	mark.offset_left = 0.0
	mark.offset_right = 0.0


func _on_play_pressed() -> void:
	MatchConfig.mode = MatchConfig.Mode.AI
	var warmed := MatchConfig.take_pre_warmed_hero_select()
	if warmed != null:
		warmed.visible = true
		warmed.process_mode = Node.PROCESS_MODE_INHERIT
		call_deferred("_swap_to_warmed_hero_select", warmed)
		return
	get_tree().change_scene_to_file("res://scenes/ui/HeroSelect.tscn")

## SceneTree não tem `change_scene_to_node` — só `change_scene_to_file` e
## `change_scene_to_packed`, que sempre instanciam uma cena NOVA (e jogariam
## fora a árvore que o boot já aqueceu). O jeito real de assumir um nó pronto
## como cena atual é o mesmo par que essas funções usam por baixo:
## `root.add_child()` + `set_current_scene()`. `call_deferred` imita o
## `call_deferred("_change_scene", …)` interno do motor, pra não trocar a
## árvore no meio da propagação deste próprio clique.
func _swap_to_warmed_hero_select(warmed: Control) -> void:
	var tree := get_tree()
	if tree == null or not is_instance_valid(warmed):
		return
	var old_scene := tree.current_scene
	tree.root.add_child(warmed)
	tree.set_current_scene(warmed)
	if old_scene != null:
		old_scene.queue_free()

func _on_codex_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/Codex.tscn")
