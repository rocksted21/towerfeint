extends Node
## Autoload global: abre/fecha Options.tscn com ESC (ação embutida
## "ui_cancel") de qualquer tela — Título, Seleção, partida. Também é quem
## SettingsButton chama pra abrir, pra nunca existirem dois overlays de
## opções abertos ao mesmo tempo (ex.: clicou na engrenagem e apertou ESC
## logo em seguida).
## ver docs/notas/ui__menu_hotkey.md#cabecalho

const OPTIONS_SCENE := preload("res://scenes/ui/Options.tscn")

var _open_overlay: CanvasLayer

func _ready() -> void:
	# O painel de opções pausa a árvore (ver options_screen.gd); este autoload
	# precisa continuar ouvindo o ESC pra conseguir FECHAR o painel com a árvore
	# pausada.
	process_mode = Node.PROCESS_MODE_ALWAYS

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		# Se Opções já está aberta, ESC continua fechando ela primeiro.
		if is_instance_valid(_open_overlay):
			toggle_options()
			get_viewport().set_input_as_handled()
			return
		# Na seleção de personagens, BUILDS e SKINS são telas internas. O
		# primeiro ESC volta para a grade de personagens; só o segundo abre
		# Opções, quando a seleção está realmente sem uma janela aberta.
		var scene := get_tree().current_scene
		if scene != null and scene.has_method("close_open_modal_on_escape") \
				and scene.close_open_modal_on_escape():
			get_viewport().set_input_as_handled()
			return
		toggle_options()
		get_viewport().set_input_as_handled()

func toggle_options() -> void:
	if is_instance_valid(_open_overlay):
		_open_overlay.queue_free()
		_open_overlay = null
		return
	_open_overlay = OPTIONS_SCENE.instantiate()
	get_tree().root.add_child(_open_overlay)
