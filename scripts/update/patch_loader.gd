extends Node
## patch_loader.gd — PRIMEIRO autoload do jogo exportado. No _init monta o
## pacote de atualização guardado antes de os outros autoloads carregarem.
## Não mora no project.godot do editor: os build_*.sh o põem em 1º no clone
## (garante_patch_loader.py). ver docs/notas/update__pck_updater.md#patch-loader

func _init() -> void:
	preload("res://scripts/update/pck_updater.gd").apply_cached()
