extends RefCounted
class_name InterruptDash
## interrupt_dash.gd — A INVESTIDA DO INTERROMPER (2026-09-05).
## ver docs/notas/rituals__interrupt_dash.md#cabecalho

const TUNING: HeroMovementTuning = preload("res://tuning/hero_movement_tuning.tres")

var game: Node2D
## Quando a última investida POUSOU.
## ver docs/notas/rituals__interrupt_dash.md#landed-ms
var _landed_ms := -99999

func _init(match_node: Node2D) -> void:
	game = match_node

## Começa a investida. Devolve false quando NÃO deu pra congelar agora — o
## chamador (ritual_system._begin_order) cai de volta na caminhada normal, que
## continua funcionando exatamente como antes.
func start(team: String, order: Dictionary, destination: Vector2i) -> bool:
	if game.freeze_until_ms > 0:
		# FASE DE REVELAÇÃO: ela roda em TODA virada e a HUD continua clicável durante ela de…
		# ver docs/notas/rituals__interrupt_dash.md#bloco-3
		if game.freeze_kind == "reveal":
			game.ritual_system._thaw()
		else:
			# Relíquia / cancelamento / ultimate no ar: são cenas com clímax
			# próprio, cortar no meio delas estraga as duas. O herói vai a pé.
			return false
	var from: Vector2i = game._hero_cell(team)
	if from == destination:
		return false
	var hero_id: String = game._hero_id_for_team(team)
	var distance := float(absi(destination.x - from.x) + absi(destination.y - from.y))
	var base := float(TUNING.dash_seconds_by_hero.get(hero_id, TUNING.dash_seconds))
	var travel: float = minf(base + distance * TUNING.dash_seconds_per_cell, TUNING.dash_seconds_max)
	game.interrupt_dash = {
		"team": team,
		"from": from,
		"to": destination,
		"target": order.get("target", destination),
		"order": order.duplicate(),
		"travel": travel,
		"hold": TUNING.dash_hold_seconds,
	}
	# `bluff`/`bluff_hero` vazios: quem descobre se o ritual era blefe é a cena
	# de cancelamento lá na frente, depois de o golpe acertar. Aqui ninguém
	# sabe ainda — nem o jogador.
	game.ritual_system._begin_dramatic_freeze(
		game.interrupt_dash.target, false, "", travel + TUNING.dash_hold_seconds, "dash", hero_id
	)
	return true

## Chamada por ritual_system._update_freeze quando o congelamento da investida
## vence (já descongelado, com o dicionário salvo antes do _thaw limpar).
func finish(dash: Dictionary) -> void:
	var team := str(dash.get("team", ""))
	if team == "":
		return
	var to: Vector2i = dash.get("to", game._hero_cell(team))
	var order: Dictionary = dash.get("order", {})
	_landed_ms = Time.get_ticks_msec()
	# A CÉLULA LÓGICA muda aqui, de uma vez só — o herói já foi DESENHADO
	# fazendo o caminho durante a pausa. Mesmo princípio do ultimate (ver
	# hero_ultimate_system), que também escreve a célula direto.
	if team == "blue":
		game.blue_cell = to
	else:
		game.red_cell = to
	_settle_animation(team, dash)
	# Zera ordem ativa e caminho ANTES de resolver: a ordem viva já está na
	# cópia em `order`, e deixar um caminho velho aqui faria o herói tentar
	# "continuar andando" de uma célula que ele não ocupa mais.
	game.ritual_system._clear_active_order(team)
	game.ritual_system._resolve_interrupt_order(team, order)
	# Sem cancelamento na sequência (sem ouro, ou o inimigo ainda não começou a canalizar…
	# ver docs/notas/rituals__interrupt_dash.md#bloco-4
	if game.freeze_until_ms == 0:
		MusicManager.unduck_music()

## Pousa o sprite: sem resto de caminhada (senão HeroMotion interpolaria a
## partir de uma célula do outro lado do mapa) e virado pro alvo, que é pra
## onde o golpe do cancelamento vai sair no frame seguinte.
func _settle_animation(team: String, dash: Dictionary) -> void:
	var from: Vector2i = dash.get("from", Vector2i.ZERO)
	var to: Vector2i = dash.get("to", from)
	var state: Dictionary = game.hero_animation.get(team, {}).duplicate()
	state.erase("walk_from")
	state.erase("walk_until")
	state.erase("walk_started")
	var delta := Vector2(to - from)
	state.facing = game._facing_from_vector(delta)
	if delta.x != 0.0:
		state.flip_h = delta.x > 0.0
	state.mode = "idle"
	state.mode_started = game.animation_clock
	game.hero_animation[team] = state

## Ver _landed_ms.
func just_landed() -> bool:
	return Time.get_ticks_msec() - _landed_ms < 400


# ─────────────────────────── DESENHO ─────────────────────────── Estático de…
# ver docs/notas/rituals__interrupt_dash.md#is-dashing

static func is_dashing(match_node: Node2D, team: String) -> bool:
	var dash: Dictionary = match_node.interrupt_dash
	return not dash.is_empty() and str(dash.get("team", "")) == team

## 0 → 1 ao longo do TRECHO DE VIAGEM (a pausinha do fim, `hold`, fica em 1).
static func travel_t(match_node: Node2D) -> float:
	var dash: Dictionary = match_node.interrupt_dash
	if dash.is_empty():
		return 1.0
	return travel_t_of(dash, _freeze_elapsed(match_node))

## A PAUSINHA DO POUSO (TUNING.dash_hold_seconds): 1 durante a viagem, caindo
## a 0 ao longo dela. É o que faz o rastro DISSIPAR em cima do alvo em vez de
## ficar pendurado no mapa esperando a cena de cancelamento começar.
static func hold_fade(match_node: Node2D) -> float:
	var dash: Dictionary = match_node.interrupt_dash
	if dash.is_empty():
		return 0.0
	return hold_fade_of(dash, _freeze_elapsed(match_node))

## Curva da investida (ver TUNING.dash_ease): sai como um tiro e desacelera na
## chegada, deixando o último instante parado em cima do alvo.
static func eased_t(match_node: Node2D) -> float:
	return 1.0 - pow(1.0 - travel_t(match_node), TUNING.dash_ease)

## Posição DESENHADA do herói durante a investida. Linha reta entre as duas
## células, não o caminho de Manhattan: ele não está andando, está atravessando.
static func draw_pos(match_node: Node2D) -> Vector2:
	var dash: Dictionary = match_node.interrupt_dash
	var from: Vector2 = match_node._cell_to_pos(dash.get("from", Vector2i.ZERO))
	var to: Vector2 = match_node._cell_to_pos(dash.get("to", Vector2i.ZERO))
	return from.lerp(to, eased_t(match_node))

## OS CLONES — carimbos, não cópias arrastadas.
## ver docs/notas/rituals__interrupt_dash.md#ghost-specs
static func ghost_specs(match_node: Node2D) -> Array[Dictionary]:
	var dash: Dictionary = match_node.interrupt_dash
	if dash.is_empty():
		var none: Array[Dictionary] = []
		return none
	var from: Vector2 = match_node._cell_to_pos(dash.get("from", Vector2i.ZERO))
	var to: Vector2 = match_node._cell_to_pos(dash.get("to", Vector2i.ZERO))
	return ghosts_of(dash, _freeze_elapsed(match_node), from, to)


## Cor do rastro daquele herói (ver TUNING.ghost_use_hero_color).
static func ghost_tint(match_node: Node2D, hero_id: String) -> Color:
	if not TUNING.ghost_use_hero_color:
		return TUNING.ghost_color
	return HeroUltimates.color_for(hero_id)

## Quadro do ciclo de corrida num dado INSTANTE da investida (segundos desde o começo…
## ver docs/notas/rituals__interrupt_dash.md#frame-at
static func frame_at(match_node: Node2D, seconds: float, frame_count: int) -> int:
	return frame_at_of(match_node, match_node.interrupt_dash, seconds, frame_count)

## O quadro de AGORA (o do herói de verdade).
static func run_frame(match_node: Node2D, frame_count: int) -> int:
	return frame_at(match_node, _freeze_elapsed(match_node), frame_count)

## O risco ligando os clones (ver TUNING.streak_*). Desenhado ANTES deles, na
## altura do tronco do herói — na altura dos pés ele lê como sombra.
static func draw_streak(match_node: Node2D, target: CanvasItem, tint: Color) -> void:
	var dash: Dictionary = match_node.interrupt_dash
	if dash.is_empty():
		return
	var from: Vector2 = match_node._cell_to_pos(dash.get("from", Vector2i.ZERO))
	var to: Vector2 = match_node._cell_to_pos(dash.get("to", Vector2i.ZERO))
	streak_of(target, tint, dash, _freeze_elapsed(match_node), from, to)

## O HERÓI EM INVESTIDA, inteiro: risco + clones + o corpo por cima.
## ver docs/notas/rituals__interrupt_dash.md#draw-hero
static func draw_hero(renderer, team: String, canvas: CanvasItem) -> void:
	var match_node: Node2D = renderer.game
	var dash: Dictionary = match_node.interrupt_dash
	if dash.is_empty():
		return
	var from: Vector2i = dash.get("from", Vector2i.ZERO)
	var to: Vector2i = dash.get("to", from)
	# A fileira 7 é o cantinho decorativo dos heróis, onde o sprite é desenhado mais…
	# ver docs/notas/rituals__interrupt_dash.md#drop-from
	var drop_from := 20.0 if from.y >= match_node.HERO_HOME_BLUE.y else 0.0
	var drop_to := 20.0 if to.y >= match_node.HERO_HOME_BLUE.y else 0.0
	draw_run(renderer, team, canvas, dash, _freeze_elapsed(match_node),
		match_node._cell_to_pos(from), match_node._cell_to_pos(to), drop_from, drop_to)


# ─────────── O MESMO DESENHO SEM PARAR O TEMPO (2026-09-29) ───────────
## A DEFESA EM PESSOA (towers/tower_guard.gd) corre com esta mesma investida — clones, rastro,
## curva — com o jogo rodando. As contas abaixo recebem o `dash` ({from, to, travel, hold}) e
## os segundos desde o começo, sem ler o congelamento; as de cima as chamam com o relógio dele.
## ver docs/notas/rituals__interrupt_dash.md#sem-time-stop

## Segundos desde que o tempo parou (o relógio da investida do INTERROMPER).
static func _freeze_elapsed(match_node: Node2D) -> float:
	return float(Time.get_ticks_msec() - match_node.freeze_started_ms) / 1000.0

static func travel_t_of(dash: Dictionary, elapsed: float) -> float:
	return clampf(elapsed / maxf(float(dash.get("travel", 0.3)), 0.001), 0.0, 1.0)

static func hold_fade_of(dash: Dictionary, elapsed: float) -> float:
	var travel := maxf(float(dash.get("travel", 0.3)), 0.001)
	var hold := float(dash.get("hold", 0.0))
	if hold <= 0.0:
		return 1.0
	return 1.0 - clampf((elapsed - travel) / hold, 0.0, 1.0)

static func eased_of(dash: Dictionary, elapsed: float) -> float:
	return 1.0 - pow(1.0 - travel_t_of(dash, elapsed), TUNING.dash_ease)

## Os clones de `from` a `to` (posições de desenho): cada um nasce quando o corpo passa por ali.
## ver docs/notas/rituals__interrupt_dash.md#birth
static func ghosts_of(dash: Dictionary, elapsed: float, from: Vector2, to: Vector2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var count: int = maxi(TUNING.ghost_count, 0)
	if count == 0 or dash.is_empty():
		return out
	var travel := maxf(float(dash.get("travel", 0.3)), 0.001)
	var life := maxf(TUNING.ghost_life, 0.001)
	for i in range(count):
		var f := float(i + 1) / float(count + 1)
		# QUANDO o herói passou por esta fração — a inversa da curva de desaceleração.
		var birth: float = (1.0 - pow(1.0 - f, 1.0 / maxf(TUNING.dash_ease, 0.001))) * travel
		var age := elapsed - birth
		if age < 0.0 or age >= life:
			continue
		var u := age / life
		out.append({
			"pos": from.lerp(to, f),
			"alpha": TUNING.ghost_alpha * (1.0 - u) * (1.0 - u),
			"scale": 1.0 + TUNING.ghost_grow * u,
			# O quadro que o herói mostrava QUANDO passou por aqui.
			"frame_at": birth,
		})
	return out

## Quadro da corrida `seconds` depois do começo; trava no fim da viagem (ele chegou).
static func frame_at_of(match_node: Node2D, dash: Dictionary, seconds: float, frame_count: int) -> int:
	if frame_count <= 0:
		return 0
	var travel := maxf(float(dash.get("travel", 0.3)), 0.001)
	var advanced: float = minf(seconds, travel) * float(match_node.SPRITE_FPS) * TUNING.walk_anim_speed * TUNING.dash_anim_speed
	return int(posmod(floor(advanced), float(frame_count)))

## O risco, na altura do tronco (14 px acima do chão), cobrindo só o trecho com clone vivo.
## ver docs/notas/rituals__interrupt_dash.md#life
static func streak_of(target: CanvasItem, tint: Color, dash: Dictionary, elapsed: float, from: Vector2, to: Vector2) -> void:
	if not TUNING.streak_enabled or dash.is_empty():
		return
	var head := eased_of(dash, elapsed)
	if head <= 0.001:
		return
	var lift := Vector2(0.0, -14.0)
	var life := maxf(TUNING.ghost_life, 0.001)
	var travel := maxf(float(dash.get("travel", 0.3)), 0.001)
	var tail_t: float = clampf(travel_t_of(dash, elapsed) - life / travel, 0.0, 1.0)
	var tail: float = 1.0 - pow(1.0 - tail_t, TUNING.dash_ease)
	var color := Color(tint.r, tint.g, tint.b, TUNING.streak_alpha * hold_fade_of(dash, elapsed))
	target.draw_line(from.lerp(to, tail) + lift, from.lerp(to, head) + lift, color, TUNING.streak_width)

## Risco + clones + o corpo correndo de `from` a `to` (posições de desenho do chão). O corpo
## sobe 12 px e desce `drop_*` na fileira da casa, igual ao desenho normal do herói.
static func draw_run(renderer, team: String, canvas: CanvasItem, dash: Dictionary, elapsed: float, from: Vector2, to: Vector2, drop_from: float, drop_to: float) -> void:
	var match_node: Node2D = renderer.game
	var target: CanvasItem = canvas if canvas != null else match_node
	var hero_id: String = match_node._hero_id_for_team(team)
	var character_type := str(MatchConfig.player_hero if team == "blue" else MatchConfig.ai_hero)
	var tint := ghost_tint(match_node, hero_id)
	streak_of(target, tint, dash, elapsed, from, to)
	var delta: Vector2 = to - from
	var facing: String = match_node._facing_from_vector(delta)
	# Mesma regra de _draw_character_frame: flip_h só vale de perfil, e a arte
	# base olha pra ESQUERDA sem flip.
	var flip_h: bool = delta.x > 0.0
	var draw_size: Vector2 = renderer.HERO_DRAW_SIZE.get(character_type, renderer.HERO_DRAW_SIZE_DEFAULT)
	var frame_count: int = maxi(match_node.troop_system._animation_frame_count(character_type, "walk"), 1)
	var head := eased_of(dash, elapsed)
	var body_offset := Vector2(0.0, -12.0 + lerpf(drop_from, drop_to, head))
	for ghost in ghosts_of(dash, elapsed, from, to):
		var ghost_frame: int = frame_at_of(match_node, dash, float(ghost.frame_at), frame_count)
		renderer._draw_character_frame(
			character_type, "walk", facing,
			ghost.pos + body_offset, draw_size * float(ghost.scale),
			0.0, Color(tint.r, tint.g, tint.b, float(ghost.alpha)), flip_h,
			ghost_frame, true, target
		)
	renderer._draw_character_frame(
		character_type, "walk", facing,
		from.lerp(to, head) + body_offset, draw_size,
		0.0, Color.WHITE, flip_h,
		frame_at_of(match_node, dash, elapsed, frame_count), true, target
	)
