extends Control
## season_screen.gd — a tela TEMPORADA (botão debaixo do RANQUEADA no ONLINE):
## quanto falta, onde você está, o que o seu PICO já garantiu e o top 3.
## ver docs/notas/ui__season_screen.md#cabecalho

const SeasonLayoutScript = preload("res://scripts/ui/season/season_layout.gd")

var ui := {}

func _ready() -> void:
	MusicManager.preparar_menu()
	MusicManager.play("Menu")
	# A virada pode ter acontecido com o jogo fechado: roda antes de desenhar,
	# senão a tela mostra a temporada velha. ver ranking__season.md#cabecalho
	Ranking.refresh_season()
	ui = SeasonLayoutScript.build(self, {"back": _on_back})
	VersionMark.attach(self)
	SeasonPrizeModal.maybe_open(self)
	Ranking.top_received.connect(_on_top_received)
	_set_top([SeasonLayoutScript.note("CARREGANDO")])
	Ranking.request_top()

## Só os três primeiros: aqui é vitrine, a lista inteira é a tela RANKING.
func _on_top_received(entries: Array) -> void:
	if entries.is_empty():
		_set_top([SeasonLayoutScript.note(RankingEmptyText.para_lista())])
		return
	var linhas: Array = []
	for entry in entries.slice(0, 3):
		linhas.append(SeasonLayoutScript.top_row(entry))
	_set_top(linhas)

func _set_top(linhas: Array) -> void:
	var holder: Control = ui.get("top")
	if not is_instance_valid(holder):
		return
	for child in holder.get_children():
		child.queue_free()
	for linha in linhas:
		holder.add_child(linha)

func _on_back() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/Lobby.tscn")
