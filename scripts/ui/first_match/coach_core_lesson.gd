extends RefCounted
## coach_core_lesson.gd — as peças da aula do CORE (INTERROMPER x MENTIR) que
## não são a máquina de etapas: a plaquinha que o holofote recorta, a carga que
## a guia acerta pra o cartão dizer a verdade e a IA didática depois da aula.
## A máquina continua em first_match_coach.gd. (2026-09-25)
## ver docs/notas/ui__first_match__coach_core_lesson.md#cabecalho

const TUNING: FirstMatchCoachTuning = preload("res://tuning/first_match_coach_tuning.tres")


## DEPOIS DA AULA a IA do tutorial SEMPRE morde a mentira — só com carga na
## mão, senão a plaquinha dele mentiria.
static func post_lesson_bite(coach) -> bool:
	var game = coach.game
	if game == null or game.game_over or not coach.coach_finished() or not TUNING.post_lesson_bite:
		return false
	if game.interrupt_charges == null or game.interrupt_charges.charges(coach._foe_team()) <= 0:
		return false
	return local_feint_live(game)


## O blefe do jogador local está de pé (ou o herói indo pra ele)?
static func local_feint_live(game) -> bool:
	var team: String = game._local_build_team()
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	var project: Dictionary = game.ritual_system._project(team)
	return str(project.get("type", "")).begins_with("feint") \
		or str(active.get("type", "")).begins_with("feint")


## A cena do golpe (freeze de cancelamento/investida) ainda está no ar?
static func scene_freeze_running(game) -> bool:
	return game.freeze_until_ms > 0 and str(game.freeze_kind) != "reveal"


## A PLAQUINHA CONTA A HISTÓRIA DO CARTÃO: a sua com carga pro INTERROMPER; a
## dele com UMA só, pra a mordida zerar a régua. Partida guiada é solo.
static func stage_charges(coach, stage: String) -> void:
	var game = coach.game
	var ammo = game.interrupt_charges if game != null else null
	if ammo == null or not MatchConfig.first_match_coached:
		return
	match stage:
		"interrupt":
			var me: String = game._local_build_team()
			if ammo.charges(me) <= 0:
				ammo.lesson_set(me, 1)
		"charge_foe":
			ammo.lesson_set(coach._foe_team(), 1)


## TEATRO do cartão SUA CARGA (2026-09-26, pedido do usuário): na plaquinha
## dele a régua acende 1 carga por passo até fechar 1 INTERROMPER, pisca e
## recomeça. Só desenho — o estoque de verdade não muda.
static func charge_demo(coach, team: String, real: Dictionary) -> Dictionary:
	var game = coach.game
	if coach.combat_stage() != "charge_mine" or team != game._local_build_team():
		return real
	var total: int = maxi(int(real.beats_total), 1)
	var step: float = TUNING.charge_demo_step_seconds
	var cycle: float = step * float(total + 1) + TUNING.charge_demo_hold_seconds
	var t: float = fmod(float(Time.get_ticks_msec() - coach._combat_stage_ms) / 1000.0, cycle)
	var lit: int = clampi(int(t / step), 0, total)
	var out: Dictionary = real.duplicate()
	var base: int = int(real.charges)
	if lit >= total:
		out.charges = mini(base + 1, int(real.max))
		out.beats_done = total
		# Pisca o "pronto" uma vez por volta, igual à carga de verdade.
		var lap: int = int(float(Time.get_ticks_msec() - coach._combat_stage_ms) / 1000.0 / cycle)
		if int(game.get_meta("charge_demo_lap", -1)) != lap:
			game.set_meta("charge_demo_lap", lap)
			game.interrupt_charges._ready_cue_ms[team] = Time.get_ticks_msec()
	else:
		out.charges = base
		out.beats_done = lit
	return out


## TUTORIAL COMEÇA COM UMA TORRE DE CADA LADO (2026-09-26, pedido do
## usuário). Devolve as células plantadas — a aula ignora elas no "já construiu".
static func plant_starters(coach) -> Array:
	var game = coach.game
	var planted: Array = []
	for team in ["blue", "red"]:
		var cell: Vector2i = _starter_cell(game, team, TUNING.starter_slot)
		if cell.x < 0:
			continue
		game.ritual_progress._complete_project(team, {"type": "tower", "target": cell,
			"slot": TUNING.starter_slot, "progress": game.PROJECT_TICKS, "started_beat": game.beat})
		planted.append(cell)
	return planted


## 1ª casa livre da zona do time, começando do lado do PRÓPRIO núcleo.
static func _starter_cell(game, team: String, slot: String) -> Vector2i:
	var xs: Array = range(0, game.blue_zone_max_x() + 1) if team == "blue" else range(game.COLS - 1, game.red_zone_min_x() - 1, -1)
	for y in game.tower_rows:
		for x in xs:
			var anchor: Vector2i = game.tower_system._resolve_tower_anchor(slot, Vector2i(int(x), int(y)), team)
			if anchor.x >= 0 and game.tower_system._is_tower_footprint_free(anchor, slot):
				return anchor
	return Vector2i(-1, -1)


## A caixa da plaquinha de `team` no MUNDO, carimbada por HeroStatusStrip.draw
## (Rect2 vazio = ainda não desenhada).
static func plate_world_rect(game, team: String) -> Rect2:
	if game == null:
		return Rect2()
	var rect: Variant = game.hero_plate_rect.get(team)
	return rect if rect is Rect2 else Rect2()


## A mesma caixa em coordenadas de TELA (onde as caixinhas de dica moram).
static func plate_screen_rect(game, team: String) -> Rect2:
	var world: Rect2 = plate_world_rect(game, team)
	if world.size.x <= 0.0:
		return Rect2()
	var xform: Transform2D = game.get_global_transform_with_canvas()
	return Rect2(xform * world.position, world.size * xform.get_scale().abs())
