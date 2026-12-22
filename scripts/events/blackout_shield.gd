extends RefCounted
class_name BlackoutShield
## blackout_shield.gd — O GERADOR: a interação do APAGÃO TOTAL (2026-09-03).
## ver docs/notas/events__blackout_shield.md#cabecalho

## O prêmio, no formato que MapEventSystem já entende (ver PRIZES lá).
## `price` 0 pelo mesmo motivo dos outros: piso de leilão livre pra subir.
const PRIZE: Dictionary = {
	"id": "blackout_shield",
	"label": "GERADOR",
	"price": 0,
	"blackout_shield": true,
}

var game: Node2D

func _init(match_node: Node2D) -> void:
	game = match_node

## Este prêmio é o gerador? Usado pelos poucos ramos que MapEventSystem
## precisou ganhar — sempre por esta função, nunca por `prize.id == ...`.
static func is_shield(prize: Dictionary) -> bool:
	return bool(prize.get("blackout_shield", false))

## O evento vivo no tabuleiro AGORA é o gerador?
func is_open() -> bool:
	return not game.map_event.is_empty() and is_shield(game.map_event.get("prize", {}))

## Acende a célula. Chamado por TowerSystem._tick_blackout na virada em que o marcador…
## ver docs/notas/events__blackout_shield.md#spawn
func spawn(cell: Vector2i) -> void:
	if not game.map_event.is_empty():
		return
	game.blackout_immune_team = ""
	game.map_event = {
		"cell": cell,
		"prize": PRIZE,
		"born_beat": game.beat,
	}
	# Mesmo destaque de chão usado pelas células de atributo. O gerador nasce
	# por este caminho próprio, sem passar por MapEventSystem._begin_map_event.
	game.map_event_system._show_marker(cell)

## Linha de status da virada em que o marcador acende (dita por
## TowerSystem._tick_blackout, junto do letreiro "TUDO SE APAGA NO PRÓXIMO
## TURNO"): é o único lugar que ENSINA a interação, então diz o verbo inteiro.
func warning_status(silence: int) -> String:
	return "Vá ao GERADOR ou fique %d turnos sem atirar." % silence

## Alguém chegou (sozinho ou vencendo o leilão). O efeito inteiro do evento é
## esta linha: quem está aqui não apaga (ver game.blackout_hits).
func grant(team: String, cell: Vector2i) -> void:
	game.blackout_immune_team = team
	var color: Color = game.BLUE if team == "blue" else game.RED
	game.ritual_system._show_floating_alert("GERADOR LIGADO!", color, cell, true, 40.0)
	game.status = "%s religou o gerador." % game._team_name(team)

## Ninguém foi buscar. Não é castigo novo — é o apagão de sempre, nos dois
## lados; o aviso existe só pra ficar claro que a chance passou.
func lost(cell: Vector2i) -> void:
	game.ritual_system._show_floating_alert("GERADOR PERDIDO", game.GOLD, cell)
	game.status = "Ninguém religou o gerador. Apagão nos dois lados."

## Os dois heróis chegaram — texto do leilão (a mecânica é a mesma de sempre,
## ver MapEventSystem._open_contest).
func contest_status(cell: Vector2i) -> void:
	# Sem aviso flutuante na célula (2026-09-07): a disputa já abre o painel de
	# lance, e o pedido foi tirar o texto de cima do tabuleiro.
	game.status = "Os dois chegaram. Quem vencer o lance não apaga."

## O apagão acabou (ou um novo aviso começou): ninguém é imune até alguém
## conquistar de novo.
func clear_immunity() -> void:
	game.blackout_immune_team = ""
