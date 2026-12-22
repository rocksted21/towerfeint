extends Control
## hero_select.gd — a tela de escolha de herói. Monta tudo em runtime a partir
## de MatchConfig.HERO_IDS; trocar o elenco em MatchConfig.HERO_ROSTERS não
## exige tocar na cena (HeroSelect.tscn, que é do usuário e continua sendo só
## a casca: fundo, título, grade vazia e os toggles).
## ver docs/notas/ui__hero_select.md#cabecalho

const ACCENT := Color(0.788235, 0.658824, 1, 1)
## JOGAR e ONLINE dividem a largura da fileira (504) lado a lado; sozinho,
## o botão ocupa a linha inteira.
const PLAY_SIZE := Vector2(200, 56)
const PLAY_FONT_SIZE := 22
const STORE_SIZE := Vector2(200, 44)
const STORE_FONT_SIZE := 18
## Vão entre o palco e a fileira.
const STAGE_GAP := 20

@onready var hero_grid: GridContainer = %HeroGrid
## Seletor de dificuldade: ficou escondido entre 2026-08-28 e 2026-08-30 (período em…
## ver docs/notas/ui__hero_select.md#difficulty-label
@onready var difficulty_label: Label = %DifficultyLabel
@onready var difficulty_row: HBoxContainer = %DifficultyRow
@onready var difficulty_easy: Button = %DifficultyNormal
@onready var difficulty_hard: Button = %DifficultyHard
@onready var difficulty_unused: Button = %DifficultyVeryHard

## PALCO + FILEIRA (2026-09-22): o herói escolhido grande à esquerda e os
## retratos paginados à direita, com JOGAR/ONLINE embaixo da fileira.
## ver docs/notas/ui__hero_select.md#palco-e-fileira
var _stage: HeroStage
var _roster: HeroRoster
var _right: VBoxContainer
## Janela de LOADOUT (ver loadout_modal.gd, 2026-09-02) — ULTIMATE + HINO viviam…
## ver docs/notas/ui__hero_select.md#loadout-modal
var _loadout_modal: LoadoutModal
## Janela de SKINS (2026-09-19, ver skins/skins_modal.gd) — os cosméticos
## saíram de BUILDS pra cá; mesma raiz, mesma regra de nascer por cima.
var _skins_modal: SkinsModal

## Aperto de mão pós-partida online — ver hero_select_online_sync.gd. Some
## sozinho quando não há sessão viva por baixo (fluxo normal: Title -> aqui ->
## Lobby, ninguém conectado ainda).
const HeroSelectOnlineSyncScript = preload("res://scripts/ui/hero_select_online_sync.gd")
## LOJA (2026-09-25) — abre por cima desta tela, ver scripts/ui/store/store_screen.gd.
const StoreScreenScript = preload("res://scripts/ui/store/store_screen.gd")
var _online_sync = null
var _play_button: Button = null
var _online_button: Button = null
var _status_label: Label = null
var _first_match_holder: Control = null
var _online_room_entry := false

func _ready() -> void:
	# MÚSICA SOB DEMANDA: ver docs/notas/audio__lazy_audio.md.
	MusicManager.preparar_menu()
	MusicManager.play("Menu")
	var column := hero_grid.get_parent() as VBoxContainer
	column.add_theme_constant_override("separation", 14)
	_style_title(column)
	HeroSkinCatalog.apply_equipped()
	_build_layout(column)
	# BUILDS e SKINS NÃO nascem mais junto da seleção. Mesmo invisíveis, as
	# duas janelas construíam todas as suas páginas, vitrines e cards no frame
	# do JOGAR. Elas são criadas no primeiro toque que realmente as usa (ver
	# _ensure_*_modal), sem atrasar a entrada na escolha de herói.
	_refresh_news()

	_setup_difficulty()
	# O atalho de PRIMEIRA PARTIDA mora no menu DEBUG das Opções.
	_online_room_entry = MatchConfig.mode == MatchConfig.Mode.ONLINE and not NetManager.has_remote_peer()
	_right.add_child(_make_play_row())
	# LOJA embaixo do ONLINE, na metade esquerda (o TUTORIAL que ficava à direita saiu em 2026-09-28).
	if not _online_room_entry:
		_right.add_child(_make_store_row())
	_refresh_debug_first_match_button(_right)
	_add_back_button()
	# A seleção de heróis é uma tela única: a rolagem e as setas pertencem
	# exclusivamente à janela de BUILDS (LoadoutModal).
	if MatchConfig.mode == MatchConfig.Mode.ONLINE:
		_setup_online_sync(_right)
	# _add_debug_start_beat_toggle() — desligado em 2026-09-02 (limpeza da tela pedida…
	# ver docs/notas/ui__hero_select.md#bloco-4
	MatchConfig.debug_start_beat = 0
	# O herói de entrada é o da última partida (MatchConfig.player_hero
	# sobrevive à troca de cena) — quem só quer jogar de novo com o mesmo
	# exército toca JOGAR e pronto.
	var start := _valid_start_hero()
	_select(start)
	_roster.reveal(start)
	_apply_builds_jump()
	Account.changed.connect(_on_account_changed)
	call_deferred("_debug_mark_screen_ready")


## O login pode terminar depois da montagem da tela. Reavalia o herói no
## palco e os botões assim que a conta ganha/perde acesso GM.
func _on_account_changed() -> void:
	if _stage != null and not _stage.hero_id.is_empty():
		_select(_stage.hero_id)


## A grade da cena (HeroGrid) fica vazia e escondida: no lugar dela entra a
## linha palco | fileira, montada em código pra não tocar na cena do usuário.
func _build_layout(column: VBoxContainer) -> void:
	hero_grid.visible = false
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", STAGE_GAP)
	column.add_child(row)
	column.move_child(row, hero_grid.get_index())
	_stage = HeroStage.new()
	_stage.builds_pressed.connect(_open_loadout)
	_stage.skins_pressed.connect(_open_skins)
	row.add_child(_stage)
	_right = VBoxContainer.new()
	_right.add_theme_constant_override("separation", 12)
	row.add_child(_right)
	_roster = HeroRoster.new()
	_right.add_child(_roster)
	_roster.build(MatchConfig.HERO_IDS, _on_card_pressed)


## VER BUILDS da janela de desbloqueio (ver BuildsJump): chega com o herói no
## palco e, quando a novidade mora no BUILDS, com a janela aberta na página.
func _apply_builds_jump() -> void:
	var jump := BuildsJump.take()
	var hero := str(jump.get("hero", ""))
	if not MatchConfig.HERO_IDS.has(hero):
		return
	_select(hero)
	_roster.reveal(hero)
	var category := str(jump.get("category", ""))
	if category != "" and not HeroCardLock.is_locked(hero):
		_ensure_loadout_modal().open_on.call_deferred(hero, category, str(jump.get("slot", "")))


func _debug_mark_screen_ready() -> void:
	await get_tree().process_frame
	if is_inside_tree():
		MemProbe.mark("tela: seleção de herói pronta")

## Título maior e com respiro: no celular ele é a primeira coisa que se lê.
## ver docs/notas/ui__hero_select.md#style-title
func _style_title(column: VBoxContainer) -> void:
	var title := column.get_node_or_null("TitleLabel") as Label
	if title == null:
		return
	# A fonte pixel não tem Ó maiúsculo: sem isto sai "HERóI" (ver UIKit.fold_accents).
	title.text = UIKit.fold_accents(title.text)
	title.add_theme_font_override("font", GameLogo.pixel_font())
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_constant_override("outline_size", 6)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))

## O herói salvo pode não estar mais na lista (MatchConfig.HERO_IDS muda
## conforme heróis ficam prontos) — nesse caso cai no primeiro da lista em vez
## de deixar a tela sem nenhum card marcado.
func _valid_start_hero() -> String:
	if MatchConfig.mode == MatchConfig.Mode.AI and MatchDebug.elite_vs_porrada_test and Progression.hero_unlocked("vampire"):
		return "vampire"
	var saved := str(MatchConfig.player_hero)
	if MatchConfig.HERO_IDS.has(saved) and Progression.hero_unlocked(saved):
		return saved
	# TRANCADO (2026-09-09): o card não abre a partida, então a tela também não
	# pode NASCER com ele marcado — ver scripts/ui/hero_select/hero_card_lock.gd.
	for hero_id in MatchConfig.HERO_IDS:
		if Progression.hero_unlocked(str(hero_id)):
			return str(hero_id)
	return str(MatchConfig.HERO_IDS[0])

func _on_card_pressed(hero_id: String) -> void:
	_select(hero_id)

## Trancado também sobe ao palco (silhueta + meta), mas não vira a escolha:
## JOGAR/ONLINE apagam até tocar num herói que já é seu.
func _select(hero_id: String) -> void:
	_stage.show_hero(hero_id)
	_roster.set_selected(hero_id)
	_stage.set_new(LoadoutNews.has_new_for_hero(hero_id))
	var locked: bool = HeroCardLock.is_locked(hero_id)
	_set_play_enabled(not locked)
	if locked:
		return
	MatchConfig.player_hero = hero_id
	# Ultimate/hino escolhidos deste herói (antes lido dentro de…
	# ver docs/notas/ui__hero_select.md#bloco-6
	MatchConfig.player_ultimate_index = Progression.selected_ultimate_index(hero_id)
	MatchConfig.player_anthem_index = Progression.selected_anthem_index(hero_id)
	# A BUILD DE TROPAS do herói entra aqui pelo mesmo motivo (2026-09-04, desde que a…
	# ver docs/notas/ui__hero_select.md#bloco-7
	MatchConfig.player_tower_variants = Progression.selected_variants(hero_id)

## Botão LOADOUT de um card (ver hero_card.gd) — seleciona o herói (se ainda
## não era o escolhido) e abre a janela por cima com ULTIMATE + HINO dele.
## O pontinho no botão BUILDS de cada card: acende sozinho quando alguma
## página da janela daquele herói tem coisa que ele ainda não foi ver (ver
## LoadoutNews). É o único aviso que aparece SEM abrir a janela.
func _refresh_news() -> void:
	for id in MatchConfig.HERO_IDS:
		_roster.set_new(str(id), LoadoutNews.has_new_for_hero(str(id)))
	if _stage.hero_id != "":
		_stage.set_new(LoadoutNews.has_new_for_hero(_stage.hero_id))

func _set_play_enabled(enabled: bool) -> void:
	if is_instance_valid(_play_button):
		_play_button.disabled = not enabled
	if is_instance_valid(_online_button):
		_online_button.disabled = not enabled

func _open_loadout(hero_id: String) -> void:
	if MatchConfig.player_hero != hero_id:
		_select(hero_id)
	_ensure_loadout_modal().open(hero_id)

## Botão SKINS de um card (ver hero_card.gd) — mesma regra do BUILDS.
func _open_skins(hero_id: String) -> void:
	if MatchConfig.player_hero != hero_id:
		_select(hero_id)
	_ensure_skins_modal().open(hero_id)


## As modais são pesadas porque geram todas as páginas em _ready(), mesmo
## quando ficam invisíveis. Construir sob demanda preserva seu comportamento,
## mas tira esse trabalho da transição Title -> HeroSelect.
func _ensure_loadout_modal() -> LoadoutModal:
	if is_instance_valid(_loadout_modal):
		return _loadout_modal
	_loadout_modal = LoadoutModal.new()
	_loadout_modal.closed.connect(_refresh_news)
	add_child(_loadout_modal)
	return _loadout_modal


func _ensure_skins_modal() -> SkinsModal:
	if is_instance_valid(_skins_modal):
		return _skins_modal
	_skins_modal = SkinsModal.new()
	# Skin equipada vale no card, na janela e na partida.
	_skins_modal.closed.connect(HeroSkinCatalog.apply_equipped)
	add_child(_skins_modal)
	return _skins_modal


## ESC fecha primeiro as telas internas da seleção. Só quando não há BUILDS nem
## SKINS abertas o atalho global deve abrir o menu de Opções.
func close_open_modal_on_escape() -> bool:
	if _skins_modal != null and _skins_modal.visible:
		_skins_modal.close()
		return true
	if _loadout_modal != null and _loadout_modal.visible:
		_loadout_modal.close()
		return true
	return false

## Mesma regra da torre extra: escolher dificuldade só faz sentido contra a IA
## (no ONLINE quem joga de vermelho é outra pessoa).
func _setup_difficulty() -> void:
	var against_ai := MatchConfig.mode == MatchConfig.Mode.AI
	difficulty_label.visible = against_ai
	difficulty_row.visible = against_ai
	difficulty_unused.visible = false
	# Escondida em 2026-09-02 (mesmo pedido de limpeza da torre extra acima): o padrão…
	# ver docs/notas/ui__hero_select.md#bloco-8
	difficulty_label.visible = false
	difficulty_row.visible = false
	if not against_ai:
		return
	difficulty_label.text = "DIFICULDADE"
	difficulty_label.add_theme_font_size_override("font_size", 18)
	difficulty_easy.text = MatchConfig.DIFFICULTY_DISPLAY_NAMES[MatchConfig.Difficulty.FACIL]
	difficulty_hard.text = MatchConfig.DIFFICULTY_DISPLAY_NAMES[MatchConfig.Difficulty.DIFICIL]
	difficulty_easy.tooltip_text = "A IA de sempre: abertura fixa e reações previsíveis."
	difficulty_hard.tooltip_text = "Ela pensa cada virada, blefa, interrompe, disputa relíquia e aprende como você joga."
	# Alvo de toque grande nos dois: no celular um botão de 16px de fonte com
	# a folga padrão do tema é menor que um dedo.
	for b in [difficulty_easy, difficulty_hard]:
		b.custom_minimum_size = Vector2(150, 46)
		b.add_theme_font_size_override("font_size", 18)
	var hard := MatchConfig.ai_difficulty == MatchConfig.Difficulty.DIFICIL
	difficulty_easy.button_pressed = not hard
	difficulty_hard.button_pressed = hard
	difficulty_easy.pressed.connect(_on_difficulty_picked.bind(MatchConfig.Difficulty.FACIL))
	difficulty_hard.pressed.connect(_on_difficulty_picked.bind(MatchConfig.Difficulty.DIFICIL))
	UISound.wire_button(difficulty_easy, "Selecionar")
	UISound.wire_button(difficulty_hard, "Selecionar")

func _on_difficulty_picked(level: MatchConfig.Difficulty) -> void:
	MatchConfig.ai_difficulty = level

## JOGAR (entra na partida) e ONLINE (lobby) lado a lado sob a fileira.
## ver docs/notas/ui__hero_select.md#make-play-button
func _make_play_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	# REGRA DE COR (2026-09-25): dourado CHEIO só na ação principal; online é azul.
	if _online_room_entry:
		_play_button = UIKit.pixel_pill_button("SALAS ONLINE", UIKit.TINT_SELECTED, PLAY_SIZE, PLAY_FONT_SIZE, _on_play_pressed)
	else:
		_play_button = SolidButton.pill("JOGAR", UIKit.TINT_GOLD, PLAY_SIZE, PLAY_FONT_SIZE, _on_play_pressed)
	_play_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_play_button)
	if not _online_room_entry:
		_online_button = UIKit.pixel_pill_button(
			"ONLINE", UIKit.TINT_SELECTED, PLAY_SIZE, PLAY_FONT_SIZE, _on_online_pressed)
		_online_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(_online_button)
	return row

func _make_store_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var store := _make_store_button()
	store.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(store)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.custom_minimum_size = STORE_SIZE
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	return row

## LOJA: cristal PULSANDO colado no texto (o ícone do Button ficava lá na borda) — os dois centrados juntos.
func _make_store_button() -> Button:
	var button := UIKit.pixel_pill_button("", UIKit.TINT_IDLE, STORE_SIZE,
		STORE_FONT_SIZE, _open_store)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 10)
	var gem := CrystalIcon.build(30.0, true)
	gem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(gem)
	var label := UIKit.pixel_label("LOJA", STORE_FONT_SIZE, UIKit.TINT_IDLE)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	button.add_child(row)
	return button

func _open_store() -> void:
	var store = StoreScreenScript.open(self)
	store.closed.connect(_on_store_closed)

## Compra na LOJA já equipa: o palco tem que mostrar a skin nova.
func _on_store_closed() -> void:
	HeroSkinCatalog.apply_equipped()
	if _stage.hero_id != "":
		_select(_stage.hero_id)

## Botão de teste liberado por Opções > DEBUG. Fora do DEBUG ele não existe,
## mantendo a tela normal com somente JOGAR e ONLINE.
func _make_first_match_button() -> Control:
	if not MatchConfig.FIRST_MATCH_COACH_ENABLED:
		return Control.new()
	var holder := CenterContainer.new()
	var button := UIKit.pill_button(
		"PRIMEIRA PARTIDA", UIKit.TINT_SELECTED, Vector2(320, 52), 18,
		_on_first_match_online_pressed)
	UIKit.pixel_button_font(button, 18)
	holder.add_child(button)
	return holder

## Atalho do DEBUG: procura uma sala online como aprendiz. A decisão de aula
## segue para o lobby e é enviada ao host junto do perfil do jogador.
func _on_first_match_online_pressed() -> void:
	MatchConfig.mode = MatchConfig.Mode.ONLINE
	_start_selected_match(true)

func _refresh_debug_first_match_button(column: VBoxContainer = null) -> void:
	if not MatchConfig.FIRST_MATCH_COACH_ENABLED:
		return
	if _first_match_holder != null and is_instance_valid(_first_match_holder):
		_first_match_holder.queue_free()
		_first_match_holder = null
	if not MatchConfig.debug_first_match_coached:
		return
	if column == null:
		column = _right
	_first_match_holder = _make_first_match_button()
	column.add_child(_first_match_holder)

## Só existe alguma coisa pra fazer aqui quando `NetManager.has_remote_peer()` já é…
## ver docs/notas/ui__hero_select.md#setup-online-sync
func _setup_online_sync(column: VBoxContainer) -> void:
	_online_sync = HeroSelectOnlineSyncScript.new()
	_online_sync.both_ready.connect(_on_online_both_ready)
	_online_sync.peer_gone.connect(_on_online_peer_gone)
	if not _online_sync.in_active_session:
		return
	_status_label = Label.new()
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Mesmo corpo do texto branco da janela de BUILDS (MetaCard.BODY_FONT_SIZE)
	# — padronização de fonte pedida pelo usuário 2026-09-11.
	_status_label.add_theme_font_size_override("font_size", MetaCard.BODY_FONT_SIZE)
	_status_label.add_theme_color_override("font_color", ACCENT)
	_status_label.visible = false
	column.add_child(_status_label)

func _start_online_ready_wait() -> void:
	if is_instance_valid(_play_button):
		_play_button.disabled = true
	if is_instance_valid(_status_label):
		_status_label.text = "Aguardando o outro jogador escolher..."
		_status_label.visible = true
	_online_sync.mark_ready()

## Os dois escolheram. NÃO troca de cena aqui: quem troca é `match_starting`, que só…
## ver docs/notas/ui__hero_select.md#on-online-both-ready
func _on_online_both_ready() -> void:
	if is_instance_valid(_status_label):
		_status_label.text = "Começando a partida..."
		_status_label.visible = true

## O outro lado saiu (ou a conexão caiu) enquanto eu ainda estava aqui
## escolhendo — não tem com quem recomeçar, então esta sessão também acaba de
## verdade e volto pro menu.
func _on_online_peer_gone(message: String) -> void:
	HeroSelectOnlineSyncScript.leave_session()
	AudioManager.play_ui("Erro")
	if is_instance_valid(_play_button):
		_play_button.disabled = true
	if is_instance_valid(_status_label):
		_status_label.text = message + " Voltando ao menu."
		_status_label.visible = true
	await get_tree().create_timer(2.0, true, false, true).timeout
	if is_inside_tree():
		get_tree().change_scene_to_file("res://scenes/ui/Title.tscn")

func _exit_tree() -> void:
	if _online_sync != null:
		_online_sync.teardown()

## Botão VOLTAR pra tela inicial (Title), canto superior esquerdo — espelha o…
## ver docs/notas/ui__hero_select.md#add-back-button
func _add_back_button() -> void:
	# Mesmo "← VOLTAR" das outras telas (2026-09-25: era "Voltar" em caixa mista).
	var button := UIKit.pixel_pill_button("← VOLTAR", UIKit.TINT_IDLE, Vector2(130, 44), 18, _on_back_pressed)
	button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	button.position = Vector2(8, 8)
	add_child(button)

## CORREÇÃO 2026-09-04: este botão saía direto pro Title sem nunca chamar…
## ver docs/notas/ui__hero_select.md#on-back-pressed
func _on_back_pressed() -> void:
	if MatchConfig.mode == MatchConfig.Mode.ONLINE:
		HeroSelectOnlineSyncScript.leave_session()
	get_tree().change_scene_to_file("res://scenes/ui/Title.tscn")

## Atalho de TESTE: começar a partida já na virada MatchConfig.DEBUG_START_BEAT (ver…
## ver docs/notas/ui__hero_select.md#add-debug-start-beat-toggle
func _add_debug_start_beat_toggle() -> void:
	MatchConfig.debug_start_beat = 0
	if MatchConfig.mode != MatchConfig.Mode.AI:
		return
	var toggle := CheckButton.new()
	toggle.text = "DEBUG: começar na virada %d" % MatchConfig.DEBUG_START_BEAT
	toggle.tooltip_text = "Só pra teste: pula o relógio até a virada %d (com a renda dos turnos pulados) pra ver a FAIXA DE VIRADA sem esperar os 4 minutos." % MatchConfig.DEBUG_START_BEAT
	toggle.add_theme_font_size_override("font_size", 13)
	toggle.add_theme_color_override("font_color", ACCENT)
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	toggle.position = Vector2(8, -40)
	toggle.button_pressed = false
	toggle.toggled.connect(_on_debug_start_beat_toggled)
	UISound.wire_button(toggle, "Selecionar")
	add_child(toggle)

func _on_debug_start_beat_toggled(enabled: bool) -> void:
	MatchConfig.debug_start_beat = MatchConfig.DEBUG_START_BEAT if enabled else 0

## O JOGAR normal força o modo solo e consome o atalho de guia do DEBUG, se
## estiver ligado. ONLINE usa a mesma preparação, mas segue para o lobby.
func _on_play_pressed(coached: bool = false) -> void:
	_play_now(coached)

func _play_now(coached: bool) -> void:
	if MatchConfig.mode != MatchConfig.Mode.ONLINE:
		MatchConfig.mode = MatchConfig.Mode.AI
	_start_selected_match(coached)

func _start_selected_match(coached: bool = false) -> void:
	# Botão TUTORIAL saiu em 2026-09-28 (as dicas de ação ensinam jogando); a
	# guia só liga pelo atalho do DEBUG, atrás de FIRST_MATCH_COACH_ENABLED.
	MatchConfig.first_match_coached = MatchConfig.mode == MatchConfig.Mode.AI \
		and (coached or (MatchConfig.FIRST_MATCH_COACH_ENABLED and MatchConfig.debug_first_match_coached))
	MatchConfig.debug_first_match_coached = false
	# PARTIDA DE ENSINO: quem carimba é o lobby, no COMEÇAR (ver
	# scripts/ui/lobby/teaching_room.gd). Zerar aqui evita que a aula de uma
	# sala anterior vaze pra próxima partida deste aparelho.
	MatchConfig.teaching_match = false
	var elite_porrada_test := MatchConfig.mode == MatchConfig.Mode.AI and MatchDebug.elite_vs_porrada_test
	MatchConfig.ai_hero = "orc" if elite_porrada_test else MatchConfig.pick_random_ai_hero(MatchConfig.player_hero)
	if elite_porrada_test:
		print("[CENARIO ELITE-PORRADA] Jogador=%s | Gorlas=Orc | torres vermelhas: uma PORRADA | veja [ALVO ELITE] no Output." % str(MatchConfig.player_hero))
	# Reafirma o ultimate escolhido na hora de entrar: entre a escolha e o
	# JOGAR o jogador pode ter voltado, aberto o codex e trocado de herói.
	MatchConfig.player_ultimate_index = Progression.selected_ultimate_index(MatchConfig.player_hero)
	match MatchConfig.mode:
		MatchConfig.Mode.AI:
			# Cinto de segurança: a partida online não desliga mais a sessão ao trocar de cena (a…
			# ver docs/notas/ui__hero_select.md#bloco-15
			HeroSelectOnlineSyncScript.leave_session()
			MatchLoad.abrir(get_tree())
		MatchConfig.Mode.ONLINE:
			# Sessão da Fusion já viva (voltando de um fim de partida, ver
			# hero_select_online_sync.gd): não passa pelo lobby de novo, só
			# sincroniza a escolha com o outro lado.
			if _online_sync != null and _online_sync.in_active_session:
				_start_online_ready_wait()
			else:
				get_tree().change_scene_to_file("res://scenes/ui/Lobby.tscn")

## Entrar no online não pergunta mais nada (2026-09-20). O nome vem do Google
## ou sai sorteado; quem quiser trocar usa o botão NOME lá dentro.
func _on_online_pressed() -> void:
	_go_online()

func _go_online() -> void:
	PlayerProfile.ensure_name()
	_enter_online_lobby()

func _enter_online_lobby() -> void:
	MatchConfig.mode = MatchConfig.Mode.ONLINE
	_start_selected_match()
