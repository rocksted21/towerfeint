extends RefCounted
class_name HeroBody
## hero_body.gd — O HERÓI OCUPA ESPAÇO. Quem está no caminho dele sai do
## caminho: andando ele EMPURRA, parado as tropas CONTORNAM.
## ver docs/notas/heroes__hero_body.md#cabecalho

const TUNING: HeroBodyTuning = preload("res://tuning/hero_body_tuning.tres")
const TEAMS := ["blue", "red"]


## O corpo do herói de `team` em coordenadas de TABULEIRO (coluna, fileira contínuas)…
## ver docs/notas/heroes__hero_body.md#hero-at
static func _hero_at(game: Node2D, team: String) -> Vector2:
	return (HeroMotion.draw_pos(game, team) - game.ORIGIN) / float(game.CELL)


## O herói está DANDO UM PASSO agora? Mesmo teste que o desenho usa pra escolher
## a animação de caminhada (ver match_renderer._draw_hero).
static func _walking(game: Node2D, team: String) -> bool:
	var state: Dictionary = game.hero_animation.get(team, {})
	return game.animation_clock < float(state.get("walk_until", 0.0))


## HERÓI EM CAMPO (ver HeroLaneUnit): enquanto ele é uma TROPA, quem cuida do
## espaço dele é a separação de tropas (`separation_radius_px`) — se o empurrão
## de herói continuasse valendo ele jogaria pra fora justamente o inimigo com
## quem está duelando, e a vaga de briga nunca fecharia.
## ver docs/notas/heroes__hero_body.md#heroi-em-campo
static func _is_unit(game: Node2D, team: String) -> bool:
	return game.hero_lane_unit != null and game.hero_lane_unit.deployed(team)


## O quanto esta tropa está encavalada NESTE herói: 0 = fora do corpo dele,
## 1 = exatamente por cima. -1 quando nem vale olhar.
static func _overlap(game: Node2D, ts, troop: Dictionary, at: Vector2) -> float:
	var dx: float = absf(float(troop.get("x", 0.0)) - at.x)
	if dx > TUNING.radius_cells:
		return -1.0
	var dy: float = absf(ts._troop_row(troop) - at.y)
	if dy > TUNING.radius_rows:
		return -1.0
	# A força é a MAIOR das duas sobreposições, não a distância euclidiana:
	# quem está em cima dele no eixo da marcha e meio corpo acima ainda tem que
	# sair, e uma média deixaria esse caso quase parado.
	return maxf(1.0 - dx / TUNING.radius_cells, 1.0 - dy / TUNING.radius_rows)


## Pra que lado esta tropa sai. Longe do herói; empatada na mesma altura exata,
## o desempate é o mesmo das tropas entre si (quem está à frente na marcha sobe)
## — assim dois corpos empatados nunca escolhem o mesmo lado.
static func _escape_dir(game: Node2D, ts, troop: Dictionary, at: Vector2) -> float:
	var gap: float = ts._troop_row(troop) - at.y
	if not is_zero_approx(gap):
		return signf(gap)
	return 1.0 if float(troop.get("x", 0.0)) >= at.x else -1.0


## Aplica o deslocamento vertical, respeitando a faixa da lane.
static func _slide(game: Node2D, ts, troop: Dictionary, rows: float) -> void:
	var span: float = maxf(float(game._lane_row_span(int(troop.get("lane", 0)))), 1.0)
	var mine: float = float(troop.get("wide_offset", 0.0))
	troop["wide_offset"] = TroopBandLock.clamp_to_home(game, ts, troop, mine + rows / span)


## HERÓI ANDANDO: ele passa e o corpo sai voando pro lado.
## ver docs/notas/heroes__hero_body.md#shove
static func shove(game: Node2D, ts, troop: Dictionary, delta: float) -> bool:
	if not TUNING.enabled or not game.wide_central_lane:
		return false
	if not TUNING.shove_reaches_fighters and ts._is_engaged(troop):
		return false
	var moved := false
	for team in TEAMS:
		if _is_unit(game, str(team)):
			continue
		if not _walking(game, str(team)):
			continue
		var at := _hero_at(game, str(team))
		var overlap := _overlap(game, ts, troop, at)
		if overlap < 0.0:
			continue
		_slide(game, ts, troop, _escape_dir(game, ts, troop, at) * overlap * TUNING.shove_speed_rows * delta)
		moved = true
	return moved


## HERÓI PARADO (construindo, castando, esperando a virada): quem vem marchando…
## ver docs/notas/heroes__hero_body.md#step-around
static func step_around(game: Node2D, ts, troop: Dictionary, delta: float) -> bool:
	if not TUNING.enabled or not game.wide_central_lane:
		return false
	var moved := false
	for team in TEAMS:
		if _is_unit(game, str(team)):
			continue
		if _walking(game, str(team)):
			continue
		var at := _hero_at(game, str(team))
		var overlap := _overlap(game, ts, troop, at)
		if overlap < 0.0:
			continue
		_slide(game, ts, troop, _escape_dir(game, ts, troop, at) * overlap * TUNING.step_aside_speed_rows * delta)
		moved = true
	return moved
