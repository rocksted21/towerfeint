extends Node
## display_settings.gd — autoload (ver project.godot [autoload]).
## ver docs/notas/ui__display_settings.md#cabecalho
const SETTINGS_PATH := "user://display_settings.cfg"

## Metade de 60: um quadro desenhado, um pulado. Ver set_low_fps.
const LOW_FPS := 30

## Emitido quando a tela cheia muda por QUALQUER caminho (caixinha ou
## ALT+ENTER) — é assim que a caixinha das opções fica certa quando o jogador
## usa o atalho com o painel aberto. Ver options_screen.gd.
signal fullscreen_changed(enabled: bool)

signal low_fps_changed(enabled: bool)

var _fullscreen := false
## CELULAR FRACO — ver set_low_fps.
var _low_fps := false

func _ready() -> void:
	# O painel de opções pausa a árvore (ver options_screen.gd); igual ao
	# menu_hotkey, este autoload precisa continuar ouvindo o teclado ali.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Idioma antes da primeira tela (ver Lang.boot).
	Lang.boot()
	_load_settings()
	_apply_window_mode()
	_apply_fps_cap()

func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if not key.alt_pressed:
		return
	if key.keycode != KEY_ENTER and key.keycode != KEY_KP_ENTER:
		return
	set_fullscreen(not _fullscreen)
	get_viewport().set_input_as_handled()

## CELULAR FRACO (2026-09-12, pedido do usuário: "pular 1 frame entre um e
## outro pra sobrecarregar menos a CPU"). É exatamente isto: Engine.max_fps =
## LOW_FPS desenha metade dos quadros e deixa o aparelho velho respirar.
##
## O JOGO NÃO FICA MAIS LENTO: a física continua no passo de
## physics/common/physics_ticks_per_second (60) e a rede não olha pra taxa de
## desenho nenhuma — o que cai é só quantas vezes por segundo a imagem é
## remontada, que é justo o trabalho de CPU mais caro em celular antigo.
## Não confundir com PerformanceGovernor: aquele é automático e mexe em
## PARTÍCULA; este é escolha do jogador e mexe no RITMO de desenho.
func is_low_fps() -> bool:
	return _low_fps

func set_low_fps(value: bool) -> void:
	if value == _low_fps:
		return
	_low_fps = value
	_apply_fps_cap()
	_save_settings()
	low_fps_changed.emit(_low_fps)

## 0 = sem teto (o padrão do Godot, que segue o vsync do aparelho).
func _apply_fps_cap() -> void:
	Engine.max_fps = LOW_FPS if _low_fps else 0

func is_fullscreen() -> bool:
	return _fullscreen

func set_fullscreen(value: bool) -> void:
	if value == _fullscreen:
		return
	_fullscreen = value
	_apply_window_mode()
	_save_settings()
	fullscreen_changed.emit(_fullscreen)

## O modo de JANELA ao sair da tela cheia é MAXIMIZED, não WINDOWED: é o que
## project.godot já usa como modo inicial (window/size/mode=2), então voltar
## pra ele devolve o jogo exatamente ao tamanho com que ele abre.
##
## EXCLUSIVE_FULLSCREEN, não FULLSCREEN comum (2026-09-10): no macOS o
## FULLSCREEN comum troca de Space com a animação de zoom do SO, que tira
## foto da janela ainda com a tela de título antiga (antes do title_screen.gd
## trocar tudo pra UIKit) e esse zoom é o "pisca tela antiga" que o usuário
## via ao abrir com Cmd+R — cosmético do SO, não bug do jogo. Exclusive troca
## na hora, sem Space novo, sem animação.
## ver docs/notas/ui__display_settings.md#exclusive-fullscreen
func _apply_window_mode() -> void:
	var mode := (DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if _fullscreen
		else DisplayServer.WINDOW_MODE_MAXIMIZED)
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("display", "fullscreen", _fullscreen)
	config.set_value("display", "low_fps", _low_fps)
	config.save(SETTINGS_PATH)

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	_fullscreen = config.get_value("display", "fullscreen", false)
	_low_fps = config.get_value("display", "low_fps", false)
