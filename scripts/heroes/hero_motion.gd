extends RefCounted
class_name HeroMotion
## hero_motion.gd — POSIÇÃO DE DESENHO do herói, interpolada entre a célula de
## onde ele saiu e a que ele ocupa agora (2026-09-01, pedido do usuário:
## "remover completamente o movimento de quadro a quadro do herói, isso tá
## deixando a sombra feia — deixar o andar fluido, normal").
## ver docs/notas/heroes__hero_motion.md#cabecalho

## Acima disto (em CÉLULAS) a interpolação é abandonada e a posição vira a da célula…
## ver docs/notas/heroes__hero_motion.md#max-interpolated-cells
const MAX_INTERPOLATED_CELLS := 1.5

## O recuo em Y que match_renderer._draw_hero (e hero_nameplate_layer, e…
## ver docs/notas/heroes__hero_motion.md#home-drop
const HOME_DROP := 20.0

## A base do herói (colunas liberadas pela dock), ver scripts/heroes/base/hero_base.gd.
const HeroBase = preload("res://scripts/heroes/base/hero_base.gd")

static func draw_pos(game: Node2D, team: String) -> Vector2:
	# INVESTIDA DO INTERROMPER (2026-09-05, ver scripts/rituals/interrupt_dash.gd): o…
	# ver docs/notas/heroes__hero_motion.md#bloco-4
	if InterruptDash.is_dashing(game, team):
		return InterruptDash.draw_pos(game) + lift(game)
	# DEFESA EM PESSOA (tower_guard.gd): a mesma investida, com o jogo rodando.
	var guard_run: Dictionary = guard_run_of(game, team)
	if not guard_run.is_empty():
		return guard_run.from.lerp(guard_run.to, InterruptDash.eased_of(guard_run.dash, guard_run.elapsed)) + lift(game)
	# HERÓI EM CAMPO (2026-09-18, ver scripts/heroes/hero_lane_unit.gd): o
	# ultimate o colocou na faixa como tropa. A posição de desenho é a da
	# TROPA — contínua — e não a interpolação célula-a-célula daqui, senão ele
	# andaria em degraus de 32px no meio de uma linha que desliza.
	if game.hero_lane_unit != null and game.hero_lane_unit.deployed(team):
		# O lift abaixo é exclusivo do herói estacionado no platô. Reaplicá-lo
		# deixava o corpo em campo acima do chão das tropas.
		return game.hero_lane_unit.world_pos(team)
	var cell: Vector2i = game._hero_cell(team)
	var target: Vector2 = _cell_draw_pos(game, team, cell)
	var state: Dictionary = game.hero_animation.get(team, {})
	return _walk_base(game, team, cell, target, state) + lift(game)


## A corrida da DEFESA EM PESSOA no ar: {dash, elapsed, from, to} com as pontas em posição de
## desenho (chão, com a descida da casa). {} = ele não está correndo pra defender.
static func guard_run_of(game: Node2D, team: String) -> Dictionary:
	if game.tower_health == null or game.tower_health.guard == null:
		return {}
	var run: Dictionary = game.tower_health.guard.run(team)
	if run.is_empty():
		return {}
	run["from"] = _cell_draw_pos(game, team, run.dash.from)
	run["to"] = _cell_draw_pos(game, team, run.dash.to)
	return run


## Centro da célula + a descida da casa da base (HeroBase.draw_drop). Entra nas
## DUAS pontas do passo, então ele desce/sobe deslizando ao entrar/sair.
static func _cell_draw_pos(game: Node2D, team: String, cell: Vector2i) -> Vector2:
	return game._cell_to_pos(cell) + HeroBase.draw_offset(game, cell, team)


## ─────────── O HERÓI SOBE (2026-09-08, HeroMovementTuning.draw_lift) ─────────── Um…
## ver docs/notas/heroes__hero_motion.md#lift
static func lift(game: Node2D) -> Vector2:
	var tuning = game.HERO_MOVEMENT_TUNING
	if tuning == null:
		return Vector2.ZERO
	return Vector2(0.0, tuning.draw_lift)


## A posição interpolada entre a célula de onde o herói saiu e a que ele ocupa
## agora. Era o corpo inteiro de draw_pos até 2026-09-08 — separada pra o
## deslocamento de estacionar entrar por fora, sem mexer nesta conta.
static func _walk_base(game: Node2D, team: String, cell: Vector2i, target: Vector2, state: Dictionary) -> Vector2:
	if not state.has("walk_from"):
		return target
	var elapsed: float = game.animation_clock - float(state.get("walk_started", 0.0))
	# Passo terminado — o caso comum, ele está parado a maior parte do tempo.
	if elapsed >= game.HERO_STEP_TIME:
		return target
	var from_cell: Vector2i = state.walk_from
	if Vector2(cell - from_cell).length() > MAX_INTERPOLATED_CELLS:
		return target
	# PASSO QUE AINDA NÃO COMEÇOU (elapsed < 0) — a posição é a de ORIGEM, não a de…
	# ver docs/notas/heroes__hero_motion.md#bloco-6
	if elapsed <= 0.0:
		return _cell_draw_pos(game, team, from_cell)
	return _cell_draw_pos(game, team, from_cell).lerp(target, elapsed / game.HERO_STEP_TIME)


## ─────────────── ESTACIONADO NO CANTO DO DOCK (2026-09-08) ─────────────── Verdade…
## ver docs/notas/heroes__hero_motion.md#parked
static func parked(game: Node2D, team: String) -> bool:
	if InterruptDash.is_dashing(game, team) or not guard_run_of(game, team).is_empty():
		return false
	var home: Vector2i = home_cell(game, team)
	return game._hero_cell(team) == home and _park_ok(game, team, home)


## Vale quando o herói está assentado em casa OU dando o último passo pra entrar — a…
## ver docs/notas/heroes__hero_motion.md#park-ok
static func _park_ok(game: Node2D, team: String, home: Vector2i) -> bool:
	if _park_blocked(game, team):
		return false
	if game.ritual_system == null:
		return false
	if game.ritual_system._hero_is_idle(team):
		return true
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	if not active.is_empty():
		return false
	var path: Array = game.blue_path if team == "blue" else game.red_path
	return not path.is_empty() and path[path.size() - 1] == home


## CENAS EM QUE O HERÓI NÃO ESTACIONA, ponto: atordoado, comemorando ou no meio do…
## ver docs/notas/heroes__hero_motion.md#park-blocked
static func _park_blocked(game: Node2D, team: String) -> bool:
	if game.hero_stun != null and (game.hero_stun.stunned(team) or game.hero_stun.celebrating(team)):
		return true
	return not game.hero_ultimate_active.is_empty() \
		and str(game.hero_ultimate_active.get("team", "")) == team


## Progresso 0..1 do passo que está rodando agora. 1 quando não há passo (ou já
## acabou), que é o caso comum — ele está parado.
static func _step_t(game: Node2D, state: Dictionary) -> float:
	var elapsed: float = game.animation_clock - float(state.get("walk_started", 0.0))
	return clampf(elapsed / maxf(game.HERO_STEP_TIME, 0.001), 0.0, 1.0)


## ─────────── A CASA DO HERÓI É UMA CÉLULA DE VERDADE (2026-09-08) ─────────── O…
## ver docs/notas/heroes__hero_motion.md#home-cell
static func home_cell(game: Node2D, team: String) -> Vector2i:
	# A BASE (2026-09-24): com o anel no tabuleiro a casa é a coluna que a dock
	# liberou. Todo retorno do herói passa por aqui, então muda tudo junto.
	if HeroBase.on():
		return HeroBase.home_cell(game, team)
	var corner: Vector2i = game.HERO_HOME_BLUE if team == "blue" else game.HERO_HOME_RED
	var tuning = game.HERO_MOVEMENT_TUNING
	if tuning == null or not tuning.park_enabled:
		return corner
	var off: Vector2i = tuning.park_cell_blue if team == "blue" else tuning.park_cell_red
	var row: int = clampi(_park_row(game, corner) + off.y, int(game.min_active_row), corner.y)
	return Vector2i(clampi(corner.x + off.x, 0, int(game.COLS) - 1), row)


## POSIÇÃO DE CHEGADA da tropa-herói, ajustada para coincidir com o desenho do herói
## já estacionado na base. `formation_offset` é o deslocamento que a tropa adiciona
## ao corpo; `body_lift_px` é o ajuste do AnimatedSprite em campo.
static func lane_body_home_troop_pos(game: Node2D, team: String, body_lift_px: float, formation_offset: Vector2) -> Vector2:
	var home: Vector2i = home_cell(game, team)
	var draw_origin := _cell_draw_pos(game, team, home) + lift(game)
	var sprite_center := draw_origin + Vector2(0.0, -12.0 + cell_drop(game, home))
	return sprite_center - Vector2(0.0, body_lift_px) - formation_offset


## ─────────── A POSIÇÃO DO HERÓI PRA QUEM DESENHA NO CHÃO ─────────── Os pés do herói…
## ver docs/notas/heroes__hero_motion.md#ground-pos
static func ground_pos(game: Node2D, team: String) -> Vector2:
	return draw_pos(game, team) - lift(game) + Vector2(0.0, cell_drop(game, game._hero_cell(team)))


## A mesma régua pra uma célula GUARDADA — a de quem desenha a partir de um
## instantâneo em vez do estado de agora (a entrada da revelação, em
## match_renderer._draw_reveal_entry).
static func cell_ground_pos(game: Node2D, cell: Vector2i) -> Vector2:
	return game._cell_to_pos(cell) + Vector2(0.0, cell_drop(game, cell))


## O recuo de desenho da fileira da zona sul (ver HOME_DROP e
## match_renderer._draw_hero), pra ninguém repetir o `>= HERO_HOME_BLUE.y` na mão.
static func cell_drop(game: Node2D, cell: Vector2i) -> float:
	return HOME_DROP if cell.y >= game.HERO_HOME_BLUE.y else 0.0


## A FILEIRA em que o herói estacionado é DESENHADO: a de CIMA da zona de construção…
## ver docs/notas/heroes__hero_motion.md#park-row
static func _park_row(game: Node2D, home: Vector2i) -> int:
	var rows: Array = game.tower_rows
	if rows.size() < 3:
		return home.y
	return clampi(int(rows[2]) - 1, int(game.min_active_row), home.y)
