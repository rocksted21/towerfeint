extends Node
## FOTO DA PÁGINA DEBUG DAS OPÇÕES (2026-09-11) — monta OptionsLayout e abre
## direto a página DEBUG, pra conferir os botões novos sem clicar no jogo.
##
##     "$GODOT" --path . res://tools/OptionsDebugShot.tscn

var _layout: Control
var _frames := 0


func _ready() -> void:
	_layout = OptionsLayout.build(false, "VOLTAR")
	add_child(_layout)
	_layout.call("_open_page", "debug")


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 30:
		get_viewport().get_texture().get_image().save_png("user://opcoes_debug.png")
		print("FOTO salva em user://opcoes_debug.png")
		get_tree().quit()
