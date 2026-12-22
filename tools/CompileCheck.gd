extends Node
## CONFERIDOR DE COMPILAÇÃO (2026-09-07) — diz se os arquivos abaixo compilam
## DE VERDADE, com os autoloads carregados.
##
##     "$GODOT" --path . res://tools/CompileCheck.tscn
##
## Existe porque os dois caminhos óbvios MENTEM (ver [[reference_godot_binary]]):
## `--check-only --script` roda sem autoload e reprova tudo em cascata com
## "Identifier not found: AudioManager"; e `--editor --quit` headless não
## reporta erro de script NENHUM — passa limpo com o arquivo quebrado.
##
## O truque é recompilar o fonte na mão, APAGANDO a linha `class_name`: um
## source com classe global já registrada dá "hides a global script class"
## (erro 43), que não é o que se quer medir.
##
## LIMITAÇÃO CONHECIDA (2026-09-09): FACHADA que instancia os próprios módulos
## com `Modulo.new(node, self)` SEMPRE dá "ERRO 43" aqui, e é falso positivo —
## sem a linha `class_name`, o `self` recompilado deixa de ser `TowerSystem`/
## `MatchRenderer`/... e o argumento tipado do módulo recusa. Hoje são 6
## (tower_system, match_renderer, MatchUI, troop_combat, troop_movement,
## troop_abilities). Quem julga fachada é `--editor --quit` (esse SIM reporta
## Parse Error de verdade, ao contrário do que a nota antiga dizia) e as
## bancadas que rodam o jogo (tools/SmokeRun.tscn, tools/UiPoke.tscn).
##
## Editar FILES conforme o que você mexeu.
const FILES := [
	"res://scripts/towers/orc_tower.gd",
	"res://scripts/towers/orc_brute_swing.gd",
	"res://scripts/towers/tower_combat.gd",
]
func _ready() -> void:
	var bad := 0
	for path in FILES:
		var src := FileAccess.get_file_as_string(path)
		if src.is_empty():
			print("VAZIO/NAO LIDO: ", path); bad += 1; continue
		var lines := src.split("\n")
		var clean := PackedStringArray()
		for line in lines:
			clean.append("" if line.begins_with("class_name ") else line)
		var gd := GDScript.new()
		gd.source_code = "\n".join(clean)
		var err := gd.reload(true)
		if err != OK:
			print("ERRO %d em %s" % [err, path]); bad += 1
	print("=== COMPILE CHECK: %d arquivo(s) com erro de %d ===" % [bad, FILES.size()])
	get_tree().quit()
