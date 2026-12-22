extends Node
## FOTO DA TELA DE LOADING (2026-09-12) — monta só o LoadingPanel (sem trocar
## de cena, sem rede) e salva um PNG por estado, pra conferir layout sem abrir
## o jogo.
##
##     "$GODOT" --path . res://tools/LoadShot.tscn
##
## Precisa de janela (não use --headless: sem renderer nada desenha).
## Os estados são os três que o jogador vê de verdade: etapa 1 no meio, etapa 2
## esperando o outro aparelho, e o "VAI" com as duas barras cheias.

const LoadingPanelScript := preload("res://scripts/ui/loading/loading_panel.gd")
const OUT := "res://tools/_shots/"

var _panel: LoadingPanel
var _last_ms := 0

func _ready() -> void:
	MemProbe.set_enabled(false)
	# A tela real nasce dentro de um Control de tela cheia (MatchLoading.tscn);
	# sem esta casca o painel fica com o tamanho do viewport lógico dentro de
	# uma janela maior e a foto mente sobre a centralização.
	var shell := Control.new()
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shell)
	_panel = LoadingPanelScript.new()
	shell.add_child(_panel)
	_panel.build(false, true)
	_panel.set_title("CARREGANDO")
	_panel.set_job(0.55, "")
	await _pump(60)
	await _shot("loading_0_abertura")
	_panel.queue_free()
	_panel = LoadingPanelScript.new()
	shell.add_child(_panel)
	_panel.build(true)
	_last_ms = Time.get_ticks_msec()

	await get_tree().process_frame
	print("[LoadShot] viewport=", get_viewport().get_visible_rect().size, " window=", DisplayServer.window_get_size(), " shell=", shell.size, " panel=", _panel.size)
	_panel.set_title("CARREGANDO")
	_panel.set_job(0.45, "MENU")
	await _pump(60)
	await _shot("loading_1_jogo")

	_panel.set_job(1.0, "PRONTO")
	_panel.set_title("AGUARDANDO")
	_panel.set_peer(0.6, "ESPERANDO")
	await _pump(60)
	await _shot("loading_2_jogador")

	_panel.set_title("VAI", false)
	_panel.set_peer(1.0, "PRONTO")
	await _pump(60)
	await _shot("loading_3_vai")

	get_tree().quit()

func _pump(frames: int) -> void:
	for _i in frames:
		await get_tree().process_frame
		var now := Time.get_ticks_msec()
		_panel.tick((now - _last_ms) / 1000.0)
		_last_ms = now

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("[LoadShot] ", name)
