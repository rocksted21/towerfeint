extends Node
## BANCADA DE MENU (2026-09-09) — instancia UMA tela de menu, espera uns
## frames pro layout assentar e salva um PNG. Sem clicar no jogo.
##
##     "$GODOT" --path . res://tools/MenuShot.tscn -- cena=res://scenes/ui/Lobby.tscn
##     "$GODOT" --path . res://tools/MenuShot.tscn -- cena=res://scenes/ui/Lobby.tscn estado=sala
##
## args (depois do --):
##   cena=<res://...>   a tela a fotografar (padrão: Lobby.tscn)
##   estado=livre|sala|pronto   só pro Lobby: força o estado da sala
##   nome=<prefixo>     nome do arquivo de saída (padrão: derivado da cena)
##
## O PNG sai na pasta de dados do usuário (caminho impresso no começo).

const OUT := "user://"

var _scene_path := "res://scenes/ui/Lobby.tscn"
var _estado := ""
var _nome := ""
## rolagem=fim desce a lista até o fim antes da foto (pra ver o último cartão).
var _rolagem := ""
var _screen: Node
var _frames := 0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("cena="):
			_scene_path = arg.substr(5)
		elif arg.begins_with("estado="):
			_estado = arg.substr(7)
		elif arg.begins_with("rolagem="):
			_rolagem = arg.substr(8)
		elif arg.begins_with("nome="):
			_nome = arg.substr(5)
	if _nome == "":
		_nome = _scene_path.get_file().get_basename().to_lower()

	# Tela que PAUSA a árvore (Options.tscn põe get_tree().paused = true)
	# congelava o _process desta bancada e ela nunca chegava na foto.
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().size = Vector2i(960, 540)
	if _scene_path == "builds":
		# A janela de BUILDS (LoadoutModal) não é cena: nasce em código dentro
		# do hero_select. Instancia direto e abre num herói.
		MatchConfig.player_hero = "orc"
		_fake_save()
		_screen = load("res://scripts/ui/hero_select/loadout_modal.gd").new()
		add_child(_screen)
		_screen.open("orc")
		# estado=<categoria> abre a página direto (hino, tropas, ultimates...).
		if _estado != "":
			_screen._on_category_picked(_estado)
			_estado = ""
	else:
		_screen = load(_scene_path).instantiate()
		add_child(_screen)
	print("cena=%s estado=%s | PNG em: %s" % [_scene_path, _estado, ProjectSettings.globalize_path(OUT)])


func _process(_delta: float) -> void:
	_frames += 1
	# Uns 50 frames pro _ready da tela montar em código, os containers
	# resolverem o layout e as fontes carregarem.
	if _frames == 40 and _estado != "":
		_force_state()
	if _frames == 45 and _rolagem == "fim":
		for node in _screen.find_children("", "ScrollContainer", true, false):
			(node as ScrollContainer).scroll_vertical = 99999
	if _frames < 55:
		return
	var img := get_viewport().get_texture().get_image()
	var path := "%s%s.png" % [OUT, _nome]
	img.save_png(path)
	print("shot salvo: %s (%dx%d)" % [ProjectSettings.globalize_path(path), img.get_width(), img.get_height()])
	get_tree().quit()


## Save de MENTIRA pra foto do BUILDS: desvia o arquivo (o progresso de
## verdade fica intacto), destrava tudo e esquece o que já foi visto, pra a
## página sair cheia e com o selo NOVO aceso.
func _fake_save() -> void:
	Progression.store.path = "user://progression_shot.cfg"
	Progression.store.hero_wins["orc"] = 99
	Progression.store.xp = 999999
	for slot in ProgressionCatalog.archetype_slots():
		Progression.store.tower_builds[str(slot)] = 999
	Progression.store.seen_in_builds = PackedStringArray()
	# Tique ULT ligado no 1º hino, pra a foto mostrar o estado ACESO.
	Progression.store.chosen_ultimate_music["orc"] = 0

## Força um estado da sala no Lobby sem passar pela rede — só pra fotografar o
## desenho de cada estado (ver LobbyLayout.set_room_state).
func _force_state() -> void:
	# Opções: estado=<id da página> abre a sub-tela direto (debug, luz...).
	var layout = _screen.find_children("", "OptionsLayout", true, false)
	if not layout.is_empty():
		layout[0]._open_page(_estado)
		return
	if not _screen.has_method("get") or _screen.get("ui") == null:
		return
	var ui: Dictionary = _screen.ui
	var LobbyLayout = load("res://scripts/ui/lobby/lobby_layout.gd")
	match _estado:
		"sala":
			LobbyLayout.set_room_state(ui, "sala", true)
			var code: Label = ui.get("code")
			if code != null:
				code.text = "4821"
			var copy: Button = ui.get("copy")
			if copy != null:
				copy.visible = true
			var hs: Label = ui.get("host_status")
			if hs != null:
				hs.text = "Passe o código pro amigo."
		"pronto":
			LobbyLayout.set_room_state(ui, "pronto", true)
			var code2: Label = ui.get("code")
			if code2 != null:
				code2.text = "4821"
			var st: Label = ui.get("status")
			if st != null:
				st.text = "Jogador conectado. Aperte COMEÇAR."
			var md: Label = ui.get("mode")
			if md != null:
				md.text = "Partida completa."
