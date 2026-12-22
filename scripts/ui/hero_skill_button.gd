extends RefCounted
## hero_skill_button.gd — BOTÃO DE SKILL (2026-09-27): um só, acima do ULTIMATE.
## Botão único com ícone da skill do herói local, relógio de recarga e trava de clique.
## Preload, não class_name.
## ver docs/notas/ui__hero_skill_button.md#cabecalho
const TUNING = preload("res://tuning/hero_skill_tuning.tres")
const RING = preload("res://tuning/board_ring_tuning.tres")
const InterruptSite = preload("res://scripts/ui/interrupt_on_site.gd")
const Option = preload("res://scripts/ui/board_ring/board_ring_option.gd")
const ReadyBanner = preload("res://scripts/ui/hero_skill_ready_banner.gd")
const CardHand = preload("res://scripts/ui/card_hand/card_hand.gd")

var game: Node2D
var _btn: Button = null
var _veil: ColorRect = null
var _count: Label = null
var _refresh := UiRefresh.new()
var _shown_skill := ""
var _shown_level := 0
## Relógio de jogo (animation_clock) em que a skill volta.
var _ready_at := 0.0
## Usou e o efeito ainda está no ar: a recarga só começa quando ele acaba (09-28).
var _waiting := false
var _fired_at := 0.0
var _seen_active := false
var _request_pending := false
## Recarga de abertura: trancada enquanto o Turno Zero segura a partida.
var _opening := false
## Estava pronta no tique anterior? (a placa "SKILL PRONTA" sai na virada de false pra true)
var _was_ready := true


func _init(match_node: Node2D) -> void:
	game = match_node


## Chamada 1x, no BoardRing.build (o ULTIMATE já está no canto).
func build() -> void:
	if not TUNING.enabled or game.hud == null:
		return
	var skill := _local_skill()
	_btn = Option.build({"id": "hero_skill", "icon": TUNING.icon_for(skill), "price": "", "enabled": true, "accent": RING.build_accent}, RING)
	_shown_skill = skill
	_btn.tooltip_text = TUNING.tooltip_for(skill)
	_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn.pressed.connect(_on_pressed)
	_veil = ColorRect.new()
	_veil.color = Color(0, 0, 0, 0.6)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_btn.add_child(_veil)
	_count = Label.new()
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count.size = _btn.size
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count.add_theme_font_size_override("font_size", 26)
	_count.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	_count.add_theme_constant_override("outline_size", 6)
	_btn.add_child(_count)
	game.hud.add_child(_btn)
	_opening = bool(TUNING.start_on_cooldown)
	tick()


## Do BoardRing.tick (uma vez por quadro); o trabalho roda no portão de 20 Hz.
func tick() -> void:
	if _btn == null or not _refresh.due():
		return
	var ult: Button = game.hero_skill_button
	var hus = game.hero_ultimate_system
	# MÃO DE CARTAS: o botão dorme escondido, mas a recarga continua contando aqui.
	var cards: bool = CardHand.owns(game, "skill")
	_btn.visible = not cards and ult != null and ult.visible and not game.game_over and (hus == null or not hus.in_preparation())
	_sync_skill_icon()
	if not _btn.visible and not cards:
		return
	var view: Vector2 = game.get_viewport_rect().size
	var margin: Vector2 = RING.ultimate_corner_margin
	# Com o ULTIMATE no canto direito (INTERROMPER na obra) a skill toma o canto esquerdo;
	# senão fica acima do ULTIMATE, com vão.
	var lift: float = 0.0
	if not InterruptSite.on() and ult != null:
		lift = (ult.offset_bottom - ult.offset_top) + float(TUNING.gap_above_ultimate)
	_btn.position = Vector2(margin.x, view.y - margin.y - lift - _btn.size.y)
	_update_opening()
	_update_wait()
	var left: float = maxf(_ready_at - float(game.animation_clock), 0.0)
	var full: float = game.hero_skills.cooldown(game._local_build_team()) if game.hero_skills != null else float(TUNING.cooldown_seconds)
	# Efeito no ar: véu cheio, sem número (a recarga ainda nem começou).
	var locked := _waiting or _opening
	_veil.size = Vector2(_btn.size.x, _btn.size.y * (1.0 if locked else clampf(left / maxf(full, 0.1), 0.0, 1.0)))
	_count.text = "%d" % ceili(left) if left > 0.0 and not locked else ""
	_btn.modulate = Color(1, 1, 1, 1.0 if _usable() else RING.disabled_alpha)
	# A RECARGA acabou de fechar (não "dá pra usar agora": isso pisca a cada virada): a placa.
	# Com preço em mana (09-29), "pronta" também é a mana ter chegado no preço.
	var ready: bool = not _opening and not _waiting and float(game.animation_clock) >= _ready_at \
		and (game.hero_skills == null or bool(game.hero_skills.mana_ok(game._local_build_team())))
	if ready and not _was_ready and game.hero_skills != null and game.hero_skills.skill_of(game._local_build_team()) != "":
		var anchor: Control = game.board_ring.card_hand.card("skill") if cards else _btn
		if anchor != null:
			ReadyBanner.show_for(game.hud, anchor, game.hero_skills.skill_of(game._local_build_team()), game._hero_id_for_team(game._local_build_team()))
	_was_ready = ready


func _local_skill() -> String:
	return game.hero_skills.skill_of(game._local_build_team()) if game.hero_skills != null else ""


func _sync_skill_icon() -> void:
	var skill := _local_skill()
	var level: int = game.hero_skills.level(game._local_build_team()) if game.hero_skills != null else 1
	if _request_pending and game.hero_skills != null and game.hero_skills.effect_active(game._local_build_team()):
		_request_pending = false
	if skill == _shown_skill and level == _shown_level:
		return
	_shown_skill = skill
	_shown_level = level
	var face := _btn.get_node_or_null("IconFace") as TextureRect
	if face != null:
		var path := TUNING.icon_for(skill)
		var icon: Texture2D = null
		if path != "" and ResourceLoader.exists(path):
			icon = load(path) as Texture2D
		face.texture = icon
	_btn.tooltip_text = game.hero_skills.PROGRESSION.description(skill, level) if game.hero_skills != null else TUNING.tooltip_for(skill)


## O host recusou o pedido do cliente; mantém a skill pronta e mostra o motivo.
func network_rejected(reason: String) -> void:
	if not _request_pending:
		return
	_waiting = false
	_request_pending = false
	_seen_active = false
	_ready_at = minf(_ready_at, float(game.animation_clock))
	_was_ready = true
	game.status = reason if reason != "" else "SKILL indisponível agora."
	AudioManager.play_ui("Erro")


## ABERTURA: a skill nasce em recarga; a conta cheia começa quando o Turno Zero acaba.
func _update_opening() -> void:
	if not _opening:
		return
	# Trancada só no TURNO ZERO (09-28): acabou a preparação (1ª torre plantada), a conta começa.
	if game.turn_zero_system != null and game.turn_zero_system.holding_time():
		return
	_opening = false
	var team: String = game._local_build_team()
	_ready_at = float(game.animation_clock) + (game.hero_skills.cooldown(team) if game.hero_skills != null else float(TUNING.cooldown_seconds))


## Esperando o efeito acabar: quando acaba, a recarga começa. No online, espera o snapshot
## confirmar o efeito ou a recusa persistente do host, sem contar a latência como recarga.
func _update_wait() -> void:
	if not _waiting or game.hero_skills == null:
		return
	var now := float(game.animation_clock)
	if game.hero_skills.effect_active(game._local_build_team()):
		_seen_active = true
		return
	if _request_pending:
		return
	if not _seen_active and now - _fired_at < 2.0:
		return
	_waiting = false
	_ready_at = now + game.hero_skills.cooldown(game._local_build_team())


## A MÃO DE CARTAS lê o estado daqui (o botão fica escondido). ver card_rules.gd
func has_skill() -> bool:
	return _btn != null


func usable() -> bool:
	return _usable()


## Segundos até a skill voltar (0 = pronta ou efeito no ar).
func cooldown_left() -> float:
	return maxf(_ready_at - float(game.animation_clock), 0.0)


## Efeito no ar ou abertura trancada: apagada sem número.
func is_locked() -> bool:
	return _waiting or _opening


## O toque da carta: o mesmo do botão (usa ou diz por que não).
func press(band: float = -1.0) -> void:
	_on_pressed(band)


## Dá pra usar agora? Recarregada, combate rodando e herói de pé.
func _usable() -> bool:
	if _opening or _waiting or float(game.animation_clock) < _ready_at or game.game_over:
		return false
	if game.combat_phase == null or not game.combat_phase.live():
		return false
	var team: String = game._local_build_team()
	if game.hero_stun != null and game.hero_stun.stunned(team):
		return false
	# A mana o cliente também tem (retrato): sem ela nem pede.
	if game.hero_skills != null and not game.hero_skills.mana_ok(team):
		return false
	# Com efeito, só acende quando o herói pode mesmo marchar (livre, em casa). O cliente
	# faz a mesma conta pelo retrato (herói em campo, ocupado, ultimate) e o host confirma.
	return game.hero_skills != null and game.hero_skills.can_use(team)


func _on_pressed(band: float = -1.0) -> void:
	if not _usable():
		AudioManager.play_ui("Erro")
		var message := _blocked_message()
		game.status = message
		if game.hero_skills != null:
			game.hero_skills._show_fuse_failure(game._local_build_team(), message)
		return
	fire(band)


func _blocked_message() -> String:
	if _opening:
		return "SKILL será liberada na próxima virada."
	if _waiting:
		return "SKILL já está em andamento."
	var left := maxf(_ready_at - float(game.animation_clock), 0.0)
	if left > 0.0:
		return "SKILL em recarga: %d s." % ceili(left)
	if game.game_over:
		return "A partida já terminou."
	if game.combat_phase == null or not game.combat_phase.live():
		return "A SKILL só pode ser usada durante o combate."
	var team: String = game._local_build_team()
	if game.hero_stun != null and game.hero_stun.stunned(team):
		return "Herói está atordoado."
	if game.hero_skills != null and not game.hero_skills.mana_ok(team):
		return "Sem mana pra SKILL."
	if game.hero_skills != null and not game.hero_skills.can_use(team):
		return game.hero_skills.fail_text()
	return "SKILL indisponível agora."


## O EFEITO é a skill do herói (hero_skills.gd: tambor/encanto/chamado/fusão). Host decide; o cliente
## pede (`hero_skill`), como o ESCUDO.
func fire(band: float = -1.0) -> void:
	var team: String = game._local_build_team()
	if game.net_match != null and game.net_match.is_client():
		game.net_match.client_send_hero_skill(band)
	elif game.hero_skills == null or not game.hero_skills.use(team, band):
		AudioManager.play_ui("Erro")
		game.status = game.hero_skills.fail_text() if game.hero_skills != null else "SKILL indisponível agora."
		return
	_waiting = true
	_seen_active = false
	_request_pending = game.net_match != null and game.net_match.is_client()
	_fired_at = float(game.animation_clock)
	AudioManager.play_ui("Sucesso")
	tick()
