extends RefCounted
## marked_tower_lock.gd — TORRE MARCADA CONGELA (2026-09-30). Do aviso do ATAQUE até a pancada,
## o dono não VENDE, não ENVIA e não EVOLUI a torre alvo: a resposta é a DEFESA. Chave
## `marked_tower_lock` no tower_assault_tuning. Preload, não class_name.
## ver docs/notas/towers__marked_tower_lock.md#cabecalho

const TUNING = preload("res://tuning/tower_assault_tuning.tres")
## Ordens do DONO sobre a própria torre que a marca segura; obra já em curso espera para concluir.
const FROZEN_ORDERS := ["upgrade", "feint_upgrade", "sell", "feint_sell", "send", "feint_send"]
const ALERT := "SOB ATAQUE"


## Ligado? (`.get`: editor aberto com o recurso velho em cache lê null)
static func on() -> bool:
	return bool(TUNING.enabled) and TUNING.get("marked_tower_lock") != false


## A torre `cell` está marcada pelo herói rival (vindo, avisando ou carregando, antes da pancada)?
static func locked(game: Node2D, cell: Vector2i) -> bool:
	if not on() or game.tower_assault == null:
		return false
	var owner := str(game.towers.get(cell, ""))
	if owner != "blue" and owner != "red":
		return false
	var foe := "red" if owner == "blue" else "blue"
	return game.tower_assault.engaged(foe, cell) and not game.tower_assault.struck(foe)


## A ordem `order` de `team` bate na trava? Só verbo do dono sobre a torre dele.
static func blocks(game: Node2D, order: Dictionary, team: String) -> bool:
	if not str(order.get("type", "")) in FROZEN_ORDERS:
		return false
	var cell: Variant = order.get("target", Vector2i(-1, -1))
	if not cell is Vector2i or str(game.towers.get(cell, "")) != team:
		return false
	return locked(game, cell)


## O aviso em cima da torre (só pra quem joga neste aparelho).
static func alert(game: Node2D, cell: Vector2i) -> void:
	game.status = "Torre sob ataque: só a DEFESA salva agora."
	game.ritual_contest._show_floating_alert(ALERT, game.RED, cell)
