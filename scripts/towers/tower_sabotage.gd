extends RefCounted
## tower_sabotage.gd — SABOTAR (2026-10-03). É o ATAQUE inteiro (aviso, caminho, carga, DEFESA
## segura) com outra pancada: em vez de tirar vida, APAGA a torre (para de atirar, de soltar
## tropa e, se for mina, de pagar). Usa a contagem de torre calada do antigo PROFANAR
## (`game.disabled_towers`, X dourado + "n/N"). Preload, não class_name.
## ver docs/notas/towers__tower_sabotage.md

const TUNING = preload("res://tuning/tower_assault_tuning.tres")


## Ligado? (`.get` com rede: editor aberto com o recurso velho em cache lê null)
static func on() -> bool:
	return bool(TUNING.enabled) and TUNING.get("sabotage_enabled") != false


static func cost() -> int:
	var value: Variant = TUNING.get("sabotage_cost")
	return int(value) if value != null else 1


## A ordem de ATAQUE é uma sabotagem? (a marca viaja na própria ordem, host e cliente)
static func is_order(order: Dictionary) -> bool:
	return bool(order.get("sabotage", false))


## `cell` é torre do rival que o herói de `team` pode sabotar agora? (já apagada não conta)
static func can_target(game: Node2D, team: String, cell: Vector2i) -> bool:
	if not on() or game.tower_assault == null or game.tower_system == null:
		return false
	return game.tower_assault.can_target(team, cell) and not game.tower_system._is_tower_disabled(cell)


## Torres que a carta SABOTAGEM pode escolher agora (as que o herói já não está mirando).
static func targets(game: Node2D, team: String) -> Array:
	var out: Array = []
	for cell in game.towers:
		if can_target(game, team, cell) and not game.tower_assault.engaged(team, cell):
			out.append(cell)
	return out


## HOST: a pancada da sabotagem acertou — a torre apaga pelo resto desta virada + `sabotage_turns`.
## ver docs/notas/towers__tower_sabotage.md#apagao
static func land(game: Node2D, cell: Vector2i) -> void:
	var turns: Variant = TUNING.get("sabotage_turns")
	var beats: int = maxi(int(turns) if turns != null else 1, 0) + 1
	game.disabled_towers[cell] = maxi(int(game.disabled_towers.get(cell, 0)), beats)
	game.disabled_tower_span[cell] = maxi(int(game.disabled_tower_span.get(cell, 0)), beats)
	# Texto em PT cru: ele viaja no retrato e cada aparelho traduz no desenho (igual TORRE REATIVADA!).
	var word: Variant = TUNING.get("sabotage_alert")
	game.ritual_system._show_floating_alert(str(word) if word != null else "SABOTADA!", game.NEUTRAL, cell)


## A frase do balão quando a sabotagem sai (uma só, pra todo herói).
static func call_line() -> String:
	var line: Variant = TUNING.get("sabotage_call_line")
	return str(line) if line != null else "SABOTAGEM!"


static func icon_path() -> String:
	var path: Variant = TUNING.get("sabotage_icon")
	return str(path) if path != null else "res://ui/icones/botoes_ui/acao_sabotar.png"
