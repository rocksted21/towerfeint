extends RefCounted
class_name TroopEntryFade
## troop_entry_fade.gd — a tropa MATERIALIZANDO conforme entra no tabuleiro.
## ver docs/notas/troops__troop_entry_fade.md#cabecalho

const TUNING: TroopEntryTuning = preload("res://tuning/troop_entry_tuning.tres")


## 0 = ainda invisível lá fora, 1 = inteira em cena.
static func alpha(game: Node2D, troop: Dictionary) -> float:
	if TUNING.fade_cells <= 0.0:
		return 1.0
	# CORREDOR da faixa de virada (2026-09-13, ver TroopRunnerRoute): a rota
	# dele passa DE PROPÓSITO por fora do tabuleiro (sobe e desce pelas margens
	# pra não atropelar a zona de construção), e a conta abaixo lia isso como
	# "ainda não entrou" — ele subia o flanco inteiro a 10% de alpha, invisível
	# justo no trecho que o jogador precisa ver. Pra ele não existe entrada em
	# cena: ele já nasceu dentro do jogo, no próprio núcleo.
	if TroopRunnerRoute.is_runner(troop):
		return 1.0
	var x := float(troop.get("x", 0.0))
	var outside: float = -x if str(troop.get("team", "blue")) == "blue" else x - float(game.COLS - 1)
	if outside <= 0.0:
		return 1.0
	return clampf(1.0 - outside / TUNING.fade_cells, 0.0, 1.0)


## Atalho pra quem só quer saber se dá pra pular o desenho todo (barra de vida,
## contador ×N): enquanto ela está materializando, esses enfeites não entram —
## número flutuando sobre um corpo meio transparente é pior que nada.
static func fully_in(game: Node2D, troop: Dictionary) -> bool:
	return alpha(game, troop) >= 0.999
