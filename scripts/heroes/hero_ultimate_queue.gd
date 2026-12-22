extends RefCounted
class_name HeroUltimateQueue
## hero_ultimate_queue.gd — A FILA DO ULTIMATE (2026-09-18, pedido do usuário:
## "se eu usar o ultimate pra chamar ele, daí o outro player pode usar
## também... e fica na fila, quando acabar a apresentação de um o outro
## entra").
##
## É o que faz o ultimate ser uma RESPOSTA em vez de uma coincidência: só
## entra na fila quem clicar DURANTE a apresentação do adversário. Clicou
## depois que a cena baixou, é um ultimate solo comum, pelo caminho de sempre.
##
## Um card de cada vez — era esse o problema que a fila resolveu (a alternativa
## era empilhar dois cards na tela de um celular).
## ver docs/notas/heroes__hero_ultimate_queue.md#cabecalho

var game: Node2D
## {team, band} do segundo golpe, esperando a cena do primeiro baixar.
var _pending: Dictionary = {}


func _init(match_node: Node2D) -> void:
	game = match_node


## Tem show de OUTRO time rolando agora? É a janela em que o clique vira
## resposta — e é ela que o botão do dock acende (ver HeroUltimateButtonFx).
## ver docs/notas/heroes__hero_ultimate_queue.md#janela
func window_open(team: String) -> bool:
	if game.hero_ultimate_active.is_empty():
		return false
	return str(game.hero_ultimate_active.get("team", "")) != team


func has_pending() -> bool:
	return not _pending.is_empty()


func pending_team() -> String:
	return str(_pending.get("team", ""))


## Guarda a resposta. Um por vez: quem já está na fila não é substituído.
func push(team: String, band: float) -> bool:
	if has_pending() or not window_open(team):
		return false
	_pending = {"team": team, "band": band}
	return true


## Chamado pelo fim da apresentação (HeroUltimateSystem._finish), depois de o
## herói do primeiro já ter virado tropa. O segundo entra agora.
## ver docs/notas/heroes__hero_ultimate_queue.md#release
func release() -> void:
	if _pending.is_empty():
		return
	var next := _pending.duplicate()
	_pending.clear()
	var team := str(next.get("team", ""))
	if team != "blue" and team != "red":
		return
	# `_activate_now` revalida tudo (uso gasto, fase, atordoado) — se a janela
	# fechou nesse meio tempo ele simplesmente não sai, sem estado pendurado.
	game.hero_ultimate_system._activate_now(team, float(next.get("band", -1.0)))


func clear() -> void:
	_pending.clear()
