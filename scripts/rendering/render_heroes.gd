extends RefCounted
class_name RenderHeroes
## render_heroes.gd — camada do HERÓI (quebra de match_renderer.gd,
## 2026-09-09). O herói inteiro: sprite por direção/estado (parado, andando,
## atacando, dançando o HINO), o quadro do contato do golpe, os selos de buff
## e as falas que saem da cabeça dele.
## ver docs/notas/rendering__render_heroes.md#cabecalho
const ChargeFx = preload("res://scripts/rendering/assault_charge_fx.gd")
const HomeTaskFx = preload("res://scripts/heroes/base/hero_home_task_fx.gd")
var game: Node2D
var core: MatchRenderer
## time -> {hero, center, size, pose} do herói carregando, pra camada do brilho (sem shader).
var charge_fx := {}
## time -> {center, size, toward, flash} do herói de guarda (DEFESA EM PESSOA), pro escudo.
var guard_fx := {}
## time -> {center, size, pose} do herói meditando/minerando, pra camada do efeito (sem shader).
var home_fx := {}

func _init(match_node: Node2D, renderer: MatchRenderer) -> void:
	game = match_node
	core = renderer

## Índice de frame (base 0) do golpe do herói num dado andamento da preparação: corre…
## ver docs/notas/rendering__render_heroes.md#hero-attack-impact-frame
func _hero_attack_impact_frame(character_type: String, progress: float) -> int:
	# QUAL é o quadro do contato mora em HeroSwingClock desde 2026-09-07 (uma fonte só: o…
	# ver docs/notas/rendering__render_heroes.md#impact-index
	var impact_index: int = core.SwingClock.impact_index(game, character_type)
	return clampi(int(round(clampf(progress, 0.0, 1.0) * float(impact_index))), 0, impact_index)

func _draw_hero(team: String, pos: Vector2, canvas: CanvasItem = null) -> void:
	# HERÓI EM CAMPO COM CORPO-CENA (2026-09-18, scripts/heroes/
	# hero_lane_body.gd): enquanto o ultimate o deixa na faixa, quem desenha é
	# um AnimatedSprite2D de verdade dentro da HeroLayer. Desenhar aqui também
	# daria DOIS heróis no mesmo ponto.
	if game.hero_lane_unit != null and game.hero_lane_unit.body_active(team):
		return
	# INVESTIDA DO INTERROMPER (scripts/rituals/interrupt_dash.gd): com o mundo…
	# ver docs/notas/rendering__render_heroes.md#bloco-4
	if InterruptDash.is_dashing(game, team):
		InterruptDash.draw_hero(core, team, canvas)
		return
	# DEFESA EM PESSOA (tower_guard.gd): a investida do antigo INTERROMPER, sem parar o tempo.
	var guard_run: Dictionary = HeroMotion.guard_run_of(game, team)
	if not guard_run.is_empty():
		guard_fx.erase(team)
		var lift: Vector2 = HeroMotion.lift(game)
		var run_from: Vector2i = guard_run.dash.from
		var run_to: Vector2i = guard_run.dash.to
		InterruptDash.draw_run(core, team, canvas, guard_run.dash, float(guard_run.elapsed),
			guard_run.from + lift, guard_run.to + lift,
			20.0 if run_from.y >= game.HERO_HOME_BLUE.y else 0.0, 20.0 if run_to.y >= game.HERO_HOME_BLUE.y else 0.0)
		return
	# COMEMORAÇÃO DE CONQUISTA DE EVENTO (scripts/events/event_grab.gd): o herói fica na…
	# ver docs/notas/rendering__render_heroes.md#celebrating
	# BAÚ SURPRESA: quem levou dança enquanto o prêmio é revelado (ver UltChest).
	var celebrating: bool = EventGrab.is_celebrating(game, team) \
		or (game.ult_chest != null and game.ult_chest.celebrating(team))
	# Sem círculo azul/vermelho de time sob o herói — o lado do tabuleiro já
	# deixa claro de quem é.
	var state: Dictionary = game.hero_animation.get(team, {})
	var walking: bool = game.animation_clock < float(state.get("walk_until", 0.0))
	var project: Dictionary = game.ritual_system._project(team)
	var casting: bool = not project.is_empty() and game.ritual_system._hero_near(team, project.target, str(project.get("slot", "")))
	# OBRA (ritual) usa a pose "build"; ataque à torre/escudo seguem no "attack" (2026-09-28).
	var building: bool = casting and str(project.get("type", "")) != "hero_anthem"
	# ATAQUE À TORRE: o mesmo golpe do ritual, virado pra torre do rival (ver tower_assault.gd).
	if not casting and game.tower_assault != null and game.tower_assault.hitting(team):
		project = {"target": game.tower_assault.target(team)}
		casting = true
	# ESCUDO NA TORRE: o herói faz o golpe e arremessa o escudo (ver tower_shield_cast.gd).
	if not casting and game.tower_health != null and game.tower_health.cast.swinging(team):
		project = {"target": game.tower_health.cast.target(team)}
		casting = true
	var assault_idle: bool = not casting and game.tower_assault != null and game.tower_assault.busy(team)
	# EMOTE DO HINO (scripts/heroes/hero_anthem_system.gd): herói chegou na célula do…
	# ver docs/notas/rendering__render_heroes.md#dancing
	var dancing: bool = casting and str(project.get("type", "")) == "hero_anthem"
	# ATORDOADO POR MORDER BLEFE (scripts/match/hero_stun.gd): pose parada com estrelinha…
	# ver docs/notas/rendering__render_heroes.md#character-type
	var character_type := str(MatchConfig.player_hero if team == "blue" else MatchConfig.ai_hero)
	var stunned: bool = game.hero_stun != null and game.hero_stun.stunned(team)
	# A pose de atordoado é uma EMENDA (queda de death + laço de stun) e o quadro é…
	# ver docs/notas/rendering__render_heroes.md#stun-pose
	var stun_pose: Dictionary = game.hero_stun.pose(character_type, team) if stunned else {}
	# O OUTRO LADO DA CENA: quem blefou comemora encarando o caído (ver
	# HeroStun.celebrating). Mesmo relógio de parede, e de propósito o MESMO
	# instante zero — as duas poses são uma cena só.
	var gloating: bool = game.hero_stun != null and game.hero_stun.celebrating(team)
	var gloat_pose: Dictionary = game.hero_stun.victory_pose(character_type, team) if gloating else {}
	var animation: String = str(state.get("mode", "idle"))
	# A atualização do modo acontece em game._process. Estes fallbacks fazem a
	# primeira frame aparecer já no mesmo frame de uma chegada/virada.
	if stunned:
		animation = str(stun_pose.get("animation", "idle"))
	elif gloating:
		animation = str(gloat_pose.get("animation", "attack"))
	elif walking:
		animation = "walk"
	elif assault_idle:
		animation = "idle"
	elif casting:
		animation = "build" if building and game.HeroAvatarArt.has_anim(character_type, "build") else "attack"
	else:
		animation = "idle"
	# Parado, o herói repousa olhando pra baixo. Durante o ritual vira pro alvo e
	# repete o ataque, deixando claro qual torre está sendo afetada.
	var facing: String = game._facing_from_vector(Vector2(project.target - game._hero_cell(team))) if casting else str(state.get("facing", "down")) if walking else "down"
	if assault_idle:
		facing = game._facing_from_vector(Vector2(game.tower_assault.target(team) - game._hero_cell(team)))
	if dancing:
		animation = "attack"
		facing = "down"
	# PREPARAR (ver scripts/heroes/base/hero_prepare.gd): em casa com preparo no
	# fogo, ele mexe o caldeirão — ataque em laço, de lado, virado pra panela.
	var stirring: bool = not walking and not casting and not stunned and not gloating \
		and game.hero_prepare != null and game.hero_prepare.stirring(team)
	if stirring:
		animation = "attack"
		facing = "side"
	# Atordoado encara a TELA: as estrelas giram acima da cabeça e o jogador
	# precisa vê-las. É a mesma escolha da dança do hino e da comemoração.
	if stunned:
		facing = "down"
	# Quem comemora encara A TELA — obrigatoriamente.
	# ver docs/notas/rendering__render_heroes.md#bloco-9
	if gloating:
		facing = "down"
	# flip_h decide qual lado o sprite "side" olha (só importa quando facing == "side"; o…
	# ver docs/notas/rendering__render_heroes.md#flip-h
	var flip_h: bool = bool(state.get("flip_h", team == "blue")) if walking else team == "blue"
	if casting and not dancing:
		var cast_dx := float(project.target.x - game._hero_cell(team).x)
		if cast_dx != 0.0:
			flip_h = cast_dx > 0.0
	elif assault_idle:
		var assault_dx := float(game.tower_assault.target(team).x - game._hero_cell(team).x)
		if assault_dx != 0.0:
			flip_h = assault_dx > 0.0
	if stirring:
		var pot_dx := float(game.hero_prepare.cauldron_cell(team).x - game._hero_cell(team).x)
		if pot_dx != 0.0:
			flip_h = pot_dx > 0.0
	# Espelha o corpo pro lado do caído. Só isso: a linha sul é a única que
	# existe no sheet de vitória (ver o bloco de facing acima).
	if gloating:
		var gloat_dx := float(game._hero_cell("red" if team == "blue" else "blue").x - game._hero_cell(team).x)
		if gloat_dx != 0.0:
			flip_h = gloat_dx > 0.0
	var started := float(state.get("walk_started", game.animation_clock)) if walking else float(state.get("mode_started", game.animation_clock))
	# O Turno Zero segura o relógio de simulação durante a preparação, e a
	# introdução do combate congela o campo para compor a cena. Os heróis, porém,
	# devem continuar respirando em idle nesses dois momentos: o frame deles é
	# calculado pelo animation_clock compartilhado, que não avança enquanto o
	# resto do mundo está parado. Reancora só o início do idle no relógio real;
	# caminhada, ataque e todas as animações do campo continuam congeladas.
	var held_intro: bool = game.combat_intro_active() or (
		game.turn_zero_system != null and game.turn_zero_system.holding_time()
	)
	if animation == "idle" and held_intro:
		started = game.animation_clock - float(Time.get_ticks_msec()) / 1000.0
	# ULTIMATE DE HERÓI (hero_ultimate_system.gd): o show inteiro é "ataque" em
	# loop, virado pro lado inimigo. Prioridade sobre TUDO abaixo (inclusive o
	# windup do INTERROMPER).
	var ultimate_active: bool = not game.hero_ultimate_active.is_empty() \
		and str(game.hero_ultimate_active.get("team", "")) == team
	# ...mas só ENQUANTO ele está de fato golpeando (hero_ultimate_system.
	# hero_is_striking): passado o último golpe ele só fica plantado encarando o
	# inimigo até a cena baixar.
	var ultimate_striking: bool = ultimate_active and game.hero_ultimate_system.hero_is_striking()
	if ultimate_active:
		animation = "attack" if ultimate_striking else "idle"
		facing = "side"
		flip_h = team == "blue"
		# O fecho do Orc é um golpe VIRADO PRA TRÁS, pro lado do próprio núcleo
		# (OrcUltimate.on_finish) — o único instante em que o herói não encara o
		# inimigo.
		if game.hero_ultimate_system.hero_faces_back():
			flip_h = not flip_h
	# O GOLPE do INTERROMPER (game.CANCEL_WINDUP_SECONDS): quem cancelou vira pro alvo e…
	# ver docs/notas/rendering__render_heroes.md#windup
	var windup := {} if ultimate_active else _hero_windup(team)
	var frame_override := -1
	var loop_animation := casting or ultimate_active or stirring
	# OBRA: a arte só tem o LADO (virado pra torre pelo flip_h); a entrada toca 1x.
	if animation == "build":
		facing = "side"
		frame_override = _build_frame(character_type, started)
	# ULTIMATE: o quadro do golpe é decidido pelo MOTOR (ver…
	# ver docs/notas/rendering__render_heroes.md#bloco-12
	if ultimate_striking:
		var swing_frame: int = game.hero_ultimate_system.swing_pose_frame(character_type)
		if swing_frame >= 0:
			frame_override = swing_frame
			loop_animation = false
	if stunned:
		frame_override = int(stun_pose.get("frame", -1))
		loop_animation = bool(stun_pose.get("loop", true))
	elif gloating:
		frame_override = int(gloat_pose.get("frame", -1))
		loop_animation = true
	if not windup.is_empty():
		animation = "attack"
		var windup_target: Vector2i = windup.target
		facing = game._facing_from_vector(Vector2(windup_target - game._hero_cell(team)))
		var windup_dx := float(windup_target.x - game._hero_cell(team).x)
		if windup_dx != 0.0:
			flip_h = windup_dx > 0.0
		# Preparação -> contato (onde o projétil sai da mão) -> recuperação. Os
		# três tempos moram em CancelStrike.pose_frame porque é o mesmo arquivo
		# que decide QUANDO o projétil é lançado.
		frame_override = CancelStrike.pose_frame(game, core, character_type, float(windup.get("age", 0.0)))
		loop_animation = false
	# ATAQUE CARREGADO (assault_charge.gd): ergue, segura energizando e solta — virado pra
	# torre (lado, sul ou norte; a folha de ataque tem as três fileiras).
	var charge_pose: Dictionary = {} if ultimate_active or stunned or celebrating or game.tower_assault == null \
		else game.tower_assault.charge_pose(team)
	if not charge_pose.is_empty():
		animation = str(charge_pose.get("anim", "attack"))  # folhas próprias (Revoada) ou a de ataque
		var to_tower: Vector2i = game.tower_assault.target(team) - game._hero_cell(team)
		facing = game._facing_from_vector(Vector2(to_tower))
		if to_tower.x != 0:
			flip_h = to_tower.x > 0
		frame_override = int(charge_pose.frame)
		loop_animation = false
	# DEFESA EM PESSOA: de guarda do lado da torre, virado pro rival (o escudo sai na camada sem shader).
	var guard_pose: Dictionary = {} if ultimate_active or stunned or celebrating or game.tower_health == null \
		or game.tower_health.guard == null else game.tower_health.guard.pose(team)
	if not guard_pose.is_empty():
		animation = "idle"
		var toward: Vector2 = guard_pose.toward
		facing = game._facing_from_vector(toward)
		if absf(toward.x) > 0.01:
			flip_h = toward.x > 0.0
		frame_override = -1
		loop_animation = true
		# Folha própria de DEFESA (escudo/asas/capa/gelatina): congela na rebatida durante o estouro.
		var guard_sheet: Array = game.HeroAvatarArt.guard_frames(character_type)
		if not guard_sheet.is_empty():
			animation = "guard"
			frame_override = game.tower_health.guard.guard_frame(team, int(guard_sheet[0]), int(guard_sheet[1]))
			loop_animation = false
	# COMEMORAÇÃO DE CONQUISTA: prioridade sobre windup/cast. Encara a tela; o
	# quadro sai do relógio de parede porque game.animation_clock está parado.
	if celebrating:
		# DANÇA (2026-09-07): o sheet de vitória do herói, em laço, a virada
		# inteira — ver EventGrab.victory_animation. Antes era o ciclo de
		# "attack" preso na janela de congelamento de 2s que não existe mais.
		animation = EventGrab.victory_animation(game, character_type)
		facing = "down"
		flip_h = team == "blue"
		loop_animation = true
		var victory_frames: int = maxi(game.troop_system._animation_frame_count(character_type, animation), 1)
		frame_override = EventGrab.pose_frame(game, victory_frames)
	# Na fileira 7 (cantinho decorativo dos heróis) o sprite desce um pouco mais
	# pra não encostar na arte da torre da zona sul. Só afeta o desenho.
	var home_drop := 20.0 if game._hero_cell(team).y >= game.HERO_HOME_BLUE.y else 0.0
	# Heróis desenhados maiores, "nível 3" (a torre mais avançada é bem maior que
	# a nível 1). HERO_DRAW_SIZE dá o tamanho padrão pra todos.
	var draw_size: Vector2 = core.HERO_DRAW_SIZE.get(character_type, core.HERO_DRAW_SIZE_DEFAULT)
	# ULTIMATE: durante o golpe o herói CRESCE e se move em pixel dentro da célula…
	# ver docs/notas/rendering__render_heroes.md#ultimate-offset
	var ultimate_offset := Vector2.ZERO
	if ultimate_active:
		var grown: Vector2 = draw_size * game.hero_ultimate_system.hero_draw_scale()
		ultimate_offset = game.hero_ultimate_system.hero_draw_offset() - Vector2(0.0, (grown.y - draw_size.y) * 0.5)
		draw_size = grown
	var hero_center: Vector2 = pos + Vector2(0, -12.0 + home_drop) + ultimate_offset
	# Pulinho + squash da comemoração (EventGrab.hero_hop_offset/hero_scale). O
	# meio-quadro a mais em Y é devolvido pra os pés não afundarem, igual ao
	# ultimate.
	if celebrating:
		var celebrate_size: Vector2 = draw_size * EventGrab.hero_scale(game)
		hero_center += EventGrab.hero_hop_offset(game) - Vector2(0.0, (celebrate_size.y - draw_size.y) * 0.5)
		draw_size = celebrate_size
	# Balanço da dança do hino (mundo rodando — game.animation_clock).
	if dancing:
		hero_center += game.hero_anthem_system.dance_bob_offset()
	# RASTRO do ultimate (hero_ultimate_echo.gd): cópias congeladas deste mesmo quadro…
	# ver docs/notas/rendering__render_heroes.md#bloco-14
	if ultimate_striking and game.hero_ultimate_system.wants_echo():
		HeroUltimateEcho.spawn(
			game, character_type, animation, facing, started,
			hero_center, draw_size, flip_h, game.hero_ultimate_system.hero_color()
		)
	var hero_tint := Color.WHITE
	# O brilho NÃO é desenhado aqui: este canvas tem o shader de contorno do time e o halo
	# virava um quadrado azul/vermelho. Só anota onde o herói está (assault_charge_layer.gd).
	if not charge_pose.is_empty():
		hero_center += ChargeFx.shake(charge_pose)
		hero_tint = ChargeFx.tint(character_type, charge_pose)
		charge_fx[team] = {"hero": character_type, "center": hero_center, "size": draw_size, "pose": charge_pose}
	else:
		charge_fx.erase(team)
	# +MANA/+OURO (10-01): meditando flutua azul, minerando dá a martelada (ver hero_home_task_fx.gd).
	var home_pose: Dictionary = {} if ultimate_active or not charge_pose.is_empty() or game.hero_home_task == null \
		else game.hero_home_task.pose(team)
	if not home_pose.is_empty():
		hero_center += HomeTaskFx.body_offset(home_pose, float(game.animation_clock))
		hero_tint = HomeTaskFx.tint(home_pose, float(game.animation_clock))
		home_fx[team] = {"center": hero_center, "size": draw_size, "pose": home_pose}
	else:
		home_fx.erase(team)
	if not guard_pose.is_empty():
		guard_fx[team] = {"center": hero_center, "size": draw_size, "toward": guard_pose.toward, "flash": guard_pose.flash}
	else:
		guard_fx.erase(team)
	core.prims._draw_character_frame(
		character_type,
		animation,
		facing,
		hero_center,
		draw_size,
		started,
		hero_tint,
		flip_h,
		frame_override,
		loop_animation,
		canvas,
		# Só o ciclo de caminhada acelera (game.HERO_WALK_ANIM_SPEED). A DANÇA do
		# hino usa sua própria velocidade (HeroAnthemTuning.dance_anim_speed).
		game.HERO_WALK_ANIM_SPEED if animation == "walk" else (game.hero_anthem_system.dance_anim_speed() if dancing else 1.0)
	)
	# _draw_hero_buff_badge NÃO é mais chamado daqui: os buffs acima da cabeça
	# empilhavam em cima do CastRing/selo de torre. Os dois times mudaram pra
	# MatchUI._update_hero_buff_row, dentro do LeftDock (azul) e do RightDock.

## Quadro da OBRA: os `build_intro` primeiros (puxa o martelo) tocam 1x, o resto em laço.
## -1 = sem entrada, laço normal. ver docs/notas/data__hero_avatar_art.md#build
func _build_frame(character_type: String, started: float) -> int:
	var entry: Dictionary = game.HERO_AVATAR_ART.get(character_type, {})
	var intro: int = int(entry.get("build_intro", 0))
	var total: int = int(entry.get("frames", {}).get("build", 1))
	if intro <= 0 or total <= intro:
		return -1
	var n := int(floor((game.animation_clock - started) * game.SPRITE_FPS))
	return maxi(n, 0) if n < intro else intro + posmod(n - intro, total - intro)

## Ícone da célula de atributo carregada acima do herói (game.hero_buff)…
## ver docs/notas/rendering__render_heroes.md#hero-buff-icon-order
const HERO_BUFF_ICON_ORDER := ["forca", "defesa", "velocidade"]

func _draw_hero_buff_badge(team: String, pos: Vector2, canvas: CanvasItem = null) -> void:
	var buffs: Dictionary = game.hero_buff.get(team, {})
	if buffs.is_empty():
		return
	var target: CanvasItem = canvas if canvas != null else game
	var size := 14.0
	var gap := 3.0
	# Fileira HORIZONTAL centrada acima do herói — até 3 ícones cabem sem
	# disputar espaço com a barra de vida que já mora ali.
	var present: Array[String] = []
	for attr in HERO_BUFF_ICON_ORDER:
		if buffs.has(attr):
			present.append(attr)
	var total_width: float = float(present.size()) * size + float(maxi(present.size() - 1, 0)) * gap
	var cursor_x: float = pos.x - total_width / 2.0
	var badge_y: float = pos.y - 34.0
	for attr in present:
		var texture: Texture2D = game.BUFF_ICON_TEXTURES.get(attr) as Texture2D
		if texture != null:
			target.draw_texture_rect(texture, Rect2(Vector2(cursor_x, badge_y - size / 2.0), Vector2(size, size)), false)
		cursor_x += size + gap

## O herói deste time está no meio do golpe de um INTERROMPER?
## ver docs/notas/rendering__render_heroes.md#hero-windup
func _hero_windup(team: String) -> Dictionary:
	var now := Time.get_ticks_msec()
	var pose_span: float = game.CANCEL_WINDUP_SECONDS + game.BAR_SHATTER_SECONDS
	for entry in game.cancel_marks:
		if str(entry.get("payer", "")) != team:
			continue
		var age := float(now - int(entry.started_ms)) / 1000.0
		if age < 0.0 or age >= pose_span:
			continue
		# `age` cru vai junto: a POSE precisa dos três tempos do golpe
		# (CancelStrike.pose_frame), e `progress` sozinho satura em 1 no contato.
		return {"progress": CancelScene.windup_progress(game, age), "target": entry.target, "age": age}
	return {}

## Fala provocativa em cima da cabeça de um herói, letra por letra dançando…
## ver docs/notas/rendering__render_heroes.md#draw-hero-taunts
func _draw_hero_taunts() -> void:
	var font := ThemeDB.fallback_font
	for taunt in game.hero_taunts:
		# taunt.age carrega o atraso embutido (game.HERO_TAUNT_DELAY) — os
		# primeiros segundos de vida não desenham nada, só esperam a caixa de
		# aviso da torre (se houver) já ter aparecido.
		var elapsed_total: float = (game.HERO_TAUNT_DURATION + game.HERO_TAUNT_DELAY) - float(taunt.age)
		if elapsed_total < game.HERO_TAUNT_DELAY:
			continue
		var elapsed: float = elapsed_total - game.HERO_TAUNT_DELAY
		# Entra rápido, segura, e só desmancha no final.
		var alpha := minf(1.0, elapsed / 0.12) * minf(1.0, float(taunt.age) / 0.35)
		if alpha <= 0.0:
			continue
		var color: Color = game.BLUE if str(taunt.team) == "blue" else game.RED
		var text := Lang.t(str(taunt.text))
		var anchor: Vector2 = HeroMotion.draw_pos(game, str(taunt.team)) + Vector2(0.0, -54.0 - elapsed * game.HERO_TAUNT_RISE)
		var total_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, game.HERO_TAUNT_FONT_SIZE).x
		var cursor_x: float = anchor.x - total_width / 2.0
		for i in text.length():
			var letter := text[i]
			var letter_width := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, game.HERO_TAUNT_FONT_SIZE).x
			if letter != " ":
				# Cada letra balança fora de compasso das vizinhas (fase por
				# índice) — é o que lê como riso/deboche, não como legenda.
				var phase := float(i) * 0.85
				var bob: float = sin(elapsed * 10.0 + phase) * game.HERO_TAUNT_BOB
				var tilt := sin(elapsed * 8.5 + phase) * 0.12
				game.draw_set_transform(Vector2(cursor_x + letter_width / 2.0, anchor.y + bob), tilt, Vector2.ONE)
				core.prims._draw_outlined_text(Vector2(-letter_width / 2.0, 4.0), letter, game.HERO_TAUNT_FONT_SIZE, Color(color.r, color.g, color.b, alpha))
				game.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			cursor_x += letter_width
