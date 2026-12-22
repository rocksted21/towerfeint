extends RefCounted
## hero_base.gd — ONDE fica a base do herói: as 2 colunas de cada lado do grid
## de fora do tabuleiro (x -2/-1 no azul, COLS/COLS+1 no vermelho). Casa do
## herói, caldeirão e "este toque caiu na base?". Só geometria, sem estado.
## ver docs/notas/heroes__base__hero_base.md#cabecalho
const TUNING = preload("res://tuning/hero_base_tuning.tres")
const RingMode = preload("res://scripts/ui/board_ring/board_ring_mode.gd")

## Quantas colunas a base tem de cada lado. Com a tela de 1080 sobraram 3, e o
## tabuleiro de 13 (zonas recuadas) comeu 1: ficam 2 (x -2/-1 no azul).
const COLUMNS := 2


## A base manda nesta partida? Precisa do anel: com a dock na tela a base fica
## embaixo dela.
static func on() -> bool:
	return TUNING.enabled and RingMode.on()


## Espelha uma célula do azul pro lado do time (o vermelho mora do outro lado).
static func side_cell(game: Node2D, blue_cell: Vector2i, team: String) -> Vector2i:
	if team == "blue":
		return blue_cell
	return Vector2i(int(game.COLS) - 1 - blue_cell.x, blue_cell.y)


## A casa do herói na base.
static func home_cell(game: Node2D, team: String) -> Vector2i:
	if TUNING.home_in_center:
		if TUNING.split_homes and team != "blue":
			return TUNING.red_home_cell
		return TUNING.center_home_cell
	return side_cell(game, TUNING.home_cell, team)


## Descida de DESENHO do herói nesta célula: só na casa, pra alinhar com a panela.
static func draw_drop(game: Node2D, cell: Vector2i, team: String) -> float:
	if not on() or cell != home_cell(game, team):
		return 0.0
	return TUNING.home_draw_drop


## Deslocamento de desenho em casa. No meio os dois dividem a célula: cada um pro seu lado.
static func draw_offset(game: Node2D, cell: Vector2i, team: String) -> Vector2:
	if not on() or cell != home_cell(game, team):
		return Vector2.ZERO
	if TUNING.home_in_center and TUNING.split_homes:
		return TUNING.split_draw_offset if team == "blue" else TUNING.split_draw_offset_red
	if TUNING.home_in_center:
		var o: Vector2 = TUNING.center_draw_offset
		return Vector2(-o.x if team == "blue" else o.x, o.y)
	return Vector2(0.0, TUNING.home_draw_drop)


static func cauldron_cell(game: Node2D, team: String) -> Vector2i:
	return side_cell(game, TUNING.cauldron_cell, team)


## Onde a panela é desenhada (mundo). O empurrão fino espelha no vermelho: somado cru,
## o +8 que traz a azul pra dentro da tela jogava a vermelha pra fora (2026-09-25).
static func cauldron_pos(game: Node2D, team: String) -> Vector2:
	var push: Vector2 = TUNING.cauldron_offset
	if team != "blue":
		push.x = -push.x
	return game._cell_to_pos(cauldron_cell(game, team)) + push


## `cell` é chão da base de `team`? (Fora do grid de jogo, nas colunas que a
## dock cobria.)
static func is_base_cell(game: Node2D, cell: Vector2i, team: String) -> bool:
	if cell.y < 0 or cell.y >= int(game.ROWS):
		return false
	if team == "blue":
		return cell.x < 0 and cell.x >= -COLUMNS
	return cell.x >= int(game.COLS) and cell.x < int(game.COLS) + COLUMNS
