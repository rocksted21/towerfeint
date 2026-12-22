class_name MatchBootstrap
extends RefCounted

## O _ready DA PARTIDA — extraído de arcane_feint_match.gd em 2026-09-06 (ver
## REFACTOR_NOTES.md). Só mudou de arquivo: cria os ~30 delegates na ORDEM que
## importa (o layout do tabuleiro primeiro, porque renderer/tropas/torres leem
## troop_lanes/inactive_row já no nascimento), monta a câmera por layout de
## mapa, pendura as camadas de z_index e faz o primeiro desenho.
## ver docs/notas/match__match_bootstrap.md#cabecalho

const CoreHitbox = preload("res://scripts/match/core_hitbox.gd")
## preload (e não class_name) porque arquivo novo só entra no cache de classes
## do editor depois da varredura.
const TargetVerbAimScript = preload("res://scripts/ui/target_verb_aim.gd")
const BoardRingScript = preload("res://scripts/ui/board_ring/board_ring.gd")
const HeroPrepareScript = preload("res://scripts/heroes/base/hero_prepare.gd")
const PROJECTILE_VISUAL_DEPTH_SCRIPT := preload("res://scripts/rendering/projectile_visual_depth.gd")

var game: Node2D

func _init(match_node: Node2D) -> void:
	game = match_node

func run() -> void:
	# Padroniza o plano de desenho de todos os projéteis, impactos e resíduos
	# instanciados durante a partida (ver projectile_visual_depth.gd).
	var projectile_visual_depth: Node = PROJECTILE_VISUAL_DEPTH_SCRIPT.new()
	projectile_visual_depth.name = "ProjectileVisualDepth"
	game.add_child(projectile_visual_depth)
	# Cache estático por PROCESSO: sem isto, a arte do núcleo da partida anterior
	# (já liberada) fica guardada e o hitbox da nova partida nasce apontando pro
	# nó morto até o _shape_for perceber e reconstruir.
	CoreHitbox.forget()
	MusicManager.play_match_start()
	game.match_started_ms = Time.get_ticks_msec()
	game.speed_clock.reset()
	# ANTES de qualquer sistema: renderer/tropas/torres leem troop_lanes e
	# inactive_row já no nascimento, então o layout do tabuleiro tem que estar
	# decidido aqui em cima.
	game.map_layout = MapLayout.new(game)
	game.map_layout._apply_map_layout()
	# A casa do herói depende de tower_rows (ver HeroMotion.home_cell), que
	# acabou de ser decidida — por isso as células iniciais são reescritas aqui
	# e não na declaração, lá em arcane_feint_match.gd.
	game.blue_cell = HeroMotion.home_cell(game, "blue")
	game.red_cell = HeroMotion.home_cell(game, "red")
	game.map_layout._apply_hero_terrain_skins()
	# Skin de HERÓI equipada (janela SKINS, 2026-09-20): a partida desenha o
	# herói por HeroAvatarArt.sheet, que lê a skin daqui em diante. Só a do
	# herói LOCAL (no cliente online o local é o vermelho = ai_hero).
	var local_is_red: bool = MatchConfig.online_active and MatchConfig.online_local_team == "red"
	HeroSkinCatalog.apply_for_match(str(MatchConfig.ai_hero if local_is_red else MatchConfig.player_hero))
	MemProbe.mark("entrada: arena+adorno")
	# Depois do terreno: as peças de adorno são varridas da camada que
	# _apply_hero_terrain_skins acabou de instanciar.
	game.terrain_adorno_sair = TerrainAdornoSair.new(game)
	game.adorno_build_clear = AdornoBuildClear.new(game)
	game.economy = EconomySystem.new(game)
	game.economy.apply_to_beat(game.beat)
	# A aula não ensina AÇÃO AGENDADA. Os dois cofres recebem o mesmo bônus —
	# inclusive no online — para a evolução caber na primeira janela e o retrato
	# continuar idêntico no novato e no veterano.
	if MatchConfig.first_match_coached or MatchConfig.teaching_match:
		game.blue_gold += MatchConfig.TUTORIAL_STARTING_GOLD_BONUS
		game.red_gold += MatchConfig.TUTORIAL_STARTING_GOLD_BONUS
	# Logo depois da economia: o INTERROMPER lê as duas coisas (a carga aqui e o
	# ouro lá) no mesmo clique, e order_planning/tower_context_menu já perguntam
	# pras duas no primeiro quadro da partida.
	game.interrupt_charges = InterruptCharges.new(game)
	game.wave_hold = WaveHold.new(game)
	game.speed2x_vote = Speed2xVote.new(game)
	game.war_hero = WarHero.new(game)
	game.tower_march = TowerMarch.new(game)
	game.hero_lane_unit = HeroLaneUnit.new(game)
	game.hero_skills = preload("res://scripts/heroes/hero_skills.gd").new(game)
	# HERÓI EM CAMPO (2026-09-26): desce pra lane em todo combate (ver hero_field.gd).
	game.hero_field = preload("res://scripts/match/hero_field.gd").new(game)
	# Placa "+1 HERÓI DE GUERRA" (ver scripts/ui/war_hero_banner.gd).
	WarHeroBanner.build(game)
	# Modal "TORRE ENVIADA" do ENVIAR TORRE (ver scripts/towers/tower_send_banner.gd).
	game.tower_send_banner = TowerSendBanner.build(game)
	# AVISO DE TELA do JUNTAR: camada própria (a da guia só existe na primeira
	# partida). Layer 7 — acima da HUD, abaixo da guia (8), do TutorialLayer (9)
	# e da tela de fim (10).
	# ver docs/notas/ui__wave_hold_plaque.md#camada
	var wave_hold_layer := CanvasLayer.new()
	wave_hold_layer.name = "WaveHoldNoticeLayer"
	wave_hold_layer.layer = 7
	game.add_child(wave_hold_layer)
	game.wave_hold_plaque = WaveHoldPlaque.new()
	game.wave_hold_plaque.name = "WaveHoldPlaque"
	game.wave_hold_plaque.game = game
	wave_hold_layer.add_child(game.wave_hold_plaque)
	game.hero_stun = HeroStun.new(game)
	# FICHA DO RIVAL (2026-09-23): entra no retrato online antes do net_match.
	game.bluff_record = BluffRecord.new(game)
	game.comeback_lane_system = ComebackLaneSystem.new(game)
	game.match_time_limit = MatchTimeLimit.new(game)
	# O fluxo novo da virada (2026-09-16): antes do beat_cycle/match_loop, que
	# são quem chama os dois.
	game.combat_phase = CombatPhase.new(game)
	game.decision_bank = DecisionBank.new(game)
	game.beat_cycle = BeatCycle.new(game)
	game.match_loop = MatchLoop.new(game)
	game._apply_debug_start_beat()
	game._grid_ref = game.get_node_or_null("GridReferencia") as CanvasItem
	## ver arcane_feint_match_notes.md → nota-101-displayserver-is-touchscreen-ava
	game._has_touchscreen = DisplayServer.is_touchscreen_available() and OS.get_name() in ["Android", "iOS"]
	game.renderer = MatchRenderer.new(game)
	game.troop_system = TroopSystem.new(game)
	game.tower_system = TowerSystem.new(game)
	game.ritual_system = RitualSystem.new(game)
	game.ritual_freeze = RitualFreeze.new(game)
	game.ritual_ai = RitualAI.new(game)
	game.ritual_orders = RitualOrders.new(game)
	game.ritual_progress = RitualProgress.new(game)
	game.ritual_contest = RitualContest.new(game)
	game.ritual_visuals = RitualVisuals.new(game)
	game.ritual_targeting = RitualTargeting.new(game)
	game.ritual_labels = RitualLabels.new(game)
	game.hero_ultimate_system = HeroUltimateSystem.new(game)
	game.emote_system = EmoteSystem.new(game)
	game.hero_anthem_system = HeroAnthemSystem.new(game)
	# PREPARAR na base (AFIAR/RECRUTAR/GUARDAR), ver hero_prepare.gd.
	game.hero_prepare = HeroPrepareScript.new(game)
	game.hero_homecoming = HeroHomecoming.new(game)
	game.order_planning = OrderPlanning.new(game)
	# Depois do order_planning (o ✓ chama place_pending_tower_at dele) e do
	# tower_system (é quem resolve âncora/footprint da mira). Os botões só
	# nascem em MatchUI._make_ui, quando a HUD existir.
	game.touch_place_aim = TouchPlaceAim.new(game)
	# A irmã dela pros verbos em torre de pé (EVOLUIR/ENVIAR/CAPTURAR/VENDER).
	# A barra que as duas usam nasce em MatchUI._make_ui, junto da HUD.
	game.target_verb_aim = TargetVerbAimScript.new(game)
	# O anel no tabuleiro (no lugar das docks). Decide aqui, 1x, se manda nesta
	# partida; a vista nasce em MatchUI._make_ui.
	game.board_ring = BoardRingScript.new(game)
	game.reveal_phase = RevealPhase.new(game)
	game.turn_phase = TurnPhase.new(game)
	# SÓ COMBATE (2026-09-26): a janela não abre — mesmo caminho dos testes de lógica.
	if game.turn_phase.combat_only():
		game.reveal_enabled = false
	game.live_orders = preload("res://scripts/match/live_orders.gd").new(game)
	game.cast_timer = preload("res://scripts/rituals/ritual_cast_timer.gd").new(game)
	game.hero_mana = preload("res://scripts/match/hero_mana.gd").new(game)
	# +MANA/+OURO (10-01): meditar e minerar em casa (ver hero_home_task.gd).
	game.hero_home_task = preload("res://scripts/heroes/base/hero_home_task.gd").new(game)
	# MINA DE OURO (10-02): torre de renda, igual pra todos (ver gold_mine.gd).
	game.gold_mine = preload("res://scripts/towers/gold_mine.gd").new(game)
	# XP E NÍVEL DO HERÓI (10-01): manda no ULT e no dano do ATAQUE (ver hero_xp.gd).
	game.hero_xp = preload("res://scripts/match/hero_xp.gd").new(game)
	# HERÓI ATACA TORRE: vida/escudo da torre e o ataque (ver tower_assault.gd).
	game.tower_health = preload("res://scripts/towers/tower_health.gd").new(game)
	game.tower_assault = preload("res://scripts/towers/tower_assault.gd").new(game)
	game.ai_brain = AIBrain.new(game)
	game.ai_interrupt_watch = AIInterruptWatch.new(game)
	game.match_ui = MatchUI.new(game)
	game.net_match = NetMatch.new(game)
	game.net_match.setup()
	# Depois do net_match (ele é quem o pulso consulta pra saber se a partida é
	# online) — ver scripts/net/net_freeze_pulse.gd.
	game.net_freeze_pulse = NetFreezePulse.new(game)
	# Quem segura o DESENHO da janela de decisão (o tempo do motor não segura
	# mais nada) — ver scripts/fx/world_animation_gate.gd.
	game.world_animation_gate = game.WorldAnimationGate.new(game)
	## ver arcane_feint_match_notes.md → nota-102-turno-zero-antes-do-mapeventsyst
	game.turn_zero_system = TurnZeroSystem.new(game)
	game.turn_zero_system.setup()
	MemProbe.mark("entrada: abertura turno zero / evento %s" % game.turn_zero_event_id)
	# Depois de _apply_map_layout (lá em cima): MapEventSystem.event_cell() lê
	# tower_rows, que só está decidido depois do layout escolhido.
	game.map_event_system = MapEventSystem.new(game)
	game.map_event_system.setup()
	MemProbe.mark("entrada: sistema de evento")
	# BAÚ DA ULTIMATE: usa a mesma célula de evento (ver scripts/events/ult_chest.gd).
	game.ult_chest = UltChest.new(game)
	game.ult_chest.setup()
	# GERADOR: a célula do apagão vira alvo clicável na janela de aviso (ver
	# scripts/events/blackout_shield.gd). Vive no mesmo slot game.map_event, por
	# isso nasce logo depois do sistema que é dono daquele slot.
	game.blackout_shield = BlackoutShield.new(game)
	# CHEGADA DE EVENTO (ver scripts/events/event_stage.gd): o cartaz "EVENTO", a janela…
	# ver docs/notas/match__match_bootstrap.md#bloco-2
	game.event_stage = EventStage.new(game)
	## ver arcane_feint_match_notes.md → nota-103-blackout-mora-na-mesma-c-lula-da
	game.blackout_cell = game.map_event_system.event_cell()
	game.blackout_turns_left = game.BLACKOUT_FIRST_BEAT
	## ver arcane_feint_match_notes.md → nota-104-o-n-do-apag-o-n-o-nasce-mais-aqu
	game._build_hero_troop_roster()
	MemProbe.mark("entrada: elenco de tropas")
	var camera := Camera2D.new()
	## ver arcane_feint_match_notes.md → camera_y
	var camera_y: float = game.CAMERA_Y_CLASSIC
	# Lanes largas (cena2) ocupam as 8 fileiras, igual aos dois flancos abertos
	# — mesmo enquadramento, pelo mesmo motivo.
	var camera_zoom: float = game.CAMERA_ZOOM_CLASSIC
	if game.wide_central_lane:
		camera_y = game.CAMERA_Y_BOTH_LANES
	elif game.footer_lane_active and game.top_lane_active:
		camera_y = game.CAMERA_Y_BOTH_LANES
	elif game.footer_lane_active:
		camera_y = game.CAMERA_Y_FOOTER
	# X = 176, o CENTRO de verdade do que está pintado: o tabuleiro tem 11 colunas…
	# ver docs/notas/match__match_bootstrap.md#bloco-3
	camera.position = Vector2(176, camera_y)
	camera.zoom = Vector2(camera_zoom, camera_zoom)
	game.add_child(camera)
	# Guardados pro zoom da RELÍQUIA (ver _update_event_dim_and_zoom) saber de
	# onde saiu e pra onde voltar — sem isso ela teria que reconstruir a mesma
	# conta de camera_y por layout que já rolou logo acima.
	game.world_camera = camera
	game.camera_base_position = camera.position
	game.camera_base_zoom = camera.zoom
	game.match_ui._make_event_dim_overlay()
	# Bandeja própria pro aviso flutuante ("TORRE NÍVEL 2!" etc) — ver
	# world_alert_overlay.gd. z_index acima da torre/tropa mais alta (ghost=5)
	# pra nunca mais nascer atrás de um sprite recém-colocado.
	game.world_alert_overlay = preload("res://scripts/world_alert_overlay.gd").new()
	game.world_alert_overlay.name = "WorldAlertOverlay"
	game.world_alert_overlay.z_index = 10
	game.world_alert_overlay.match_node = game
	game.add_child(game.world_alert_overlay)
	## ver arcane_feint_match_notes.md → nota-106-camada-s-do-her-i-ver-hero-layer
	game.hero_layer = preload("res://scripts/hero_layer.gd").new()
	game.hero_layer.name = "HeroLayer"
	game.hero_layer.z_index = 5
	game.hero_layer.match_node = game
	game.add_child(game.hero_layer)
	# RELIGAMENTO EM CASCATA (2026-09-06, ver scripts/fx/relight_wave.gd): o
	# relógio nasce ANTES das duas camadas que o leem — a do chão aqui embaixo
	# e a da dock, lá no _make_ui.
	game.relight_wave = RelightWave.new()
	# Camada da ZONA DE CONSTRUÇÃO acendendo (ver build_zone_relight_layer.gd).
	# A frente do penhasco é uma camada absoluta em z=0. O halo fica um degrau
	# acima dela para não ser escondido pela faixa, mas ainda abaixo da torre e
	# dos selos/níveis.
	game.build_zone_relight_layer = BuildZoneRelightLayer.new()
	game.build_zone_relight_layer.name = "BuildZoneRelightLayer"
	game.build_zone_relight_layer.z_as_relative = false
	game.build_zone_relight_layer.z_index = 1
	game.build_zone_relight_layer.match_node = game
	game.add_child(game.build_zone_relight_layer)
	# DICA DE FAIXA (2026-10-01): a metade da estrada que a torre alimenta,
	# acesa por cima do grid azul (ver march_band_hint_layer.gd).
	var band_hint_layer: Node2D = preload("res://scripts/rendering/march_band_hint_layer.gd").new()
	band_hint_layer.name = "MarchBandHintLayer"
	band_hint_layer.z_as_relative = false
	band_hint_layer.z_index = 2
	band_hint_layer.match_node = game
	game.add_child(band_hint_layer)
	# FOCO NA ZONA DE CONSTRUÇÃO (2026-09-08, ver build_focus.gd): o par do grid azul…
	# ver docs/notas/match__match_bootstrap.md#bloco-4
	game.build_focus = BuildFocus.new()
	game.build_focus.name = "BuildFocus"
	game.build_focus.match_node = game
	game.add_child(game.build_focus)
	# LUZ DE MENTIRA DA NOITE (2026-09-25): véu + brilho somado no chão, só na decisão.
	# z -2 absoluto: acima do terreno (-6..-3), abaixo de torre/núcleo/caldeirão (-1).
	var night_glow: Node2D = preload("res://scripts/rendering/night_glow/night_glow_layer.gd").new()
	night_glow.name = "NightGlowLayer"
	night_glow.z_as_relative = false
	night_glow.z_index = -2
	night_glow.game = game
	game.add_child(night_glow)
	## ver arcane_feint_match_notes.md → nota-107-camada-do-n-cleo-ver-core-gate-l
	game.core_gate_layer = preload("res://scripts/core_gate_layer.gd").new()
	game.core_gate_layer.name = "CoreGateLayer"
	game.core_gate_layer.z_index = 6
	game.core_gate_layer.match_node = game
	game.add_child(game.core_gate_layer)
	# Marcha tracejada da torre em ritual (ver ritual_dash_layer.gd).
	# ver docs/notas/match__match_bootstrap.md#bloco-5
	game.ritual_dash_layer = preload("res://scripts/rendering/ritual_dash_layer.gd").new()
	game.ritual_dash_layer.name = "RitualDashLayer"
	game.ritual_dash_layer.z_index = 0
	game.ritual_dash_layer.match_node = game
	game.add_child(game.ritual_dash_layer)
	# Selos parados (identidade + nível): camada separada para não redesenhar
	# todas as torres todo frame. A camada dinâmica vem logo depois, por cima.
	game.tower_static_badge_layer = preload("res://scripts/rendering/tower_static_badge_layer.gd").new()
	game.tower_static_badge_layer.name = "TowerStaticBadgeLayer"
	game.tower_static_badge_layer.z_as_relative = false
	game.tower_static_badge_layer.z_index = 4
	game.tower_static_badge_layer.match_node = game
	game.add_child(game.tower_static_badge_layer)
	## ver arcane_feint_match_notes.md → nota-108-camada-s-dos-selos-de-buff-da-to
	game.tower_badge_layer = preload("res://scripts/tower_badge_layer.gd").new()
	game.tower_badge_layer.name = "TowerBadgeLayer"
	game.tower_badge_layer.z_as_relative = false
	game.tower_badge_layer.z_index = 4
	game.tower_badge_layer.match_node = game
	game.add_child(game.tower_badge_layer)
	## ver arcane_feint_match_notes.md → nota-109-camada-s-das-bandeirinhas-de-tor
	game.tower_flag_layer = preload("res://scripts/tower_flag_layer.gd").new()
	game.tower_flag_layer.name = "TowerFlagLayer"
	game.tower_flag_layer.z_index = 7
	game.tower_flag_layer.match_node = game
	game.add_child(game.tower_flag_layer)
	# Camada só da animação de morte (ver fallen_troop_layer.gd) — mesmo z_index da tropa…
	# ver docs/notas/match__match_bootstrap.md#bloco-6
	game.fallen_troop_layer = preload("res://scripts/fallen_troop_layer.gd").new()
	game.fallen_troop_layer.name = "FallenTroopLayer"
	game.fallen_troop_layer.z_index = 2
	game.fallen_troop_layer.match_node = game
	game.add_child(game.fallen_troop_layer)
	# RASTRO DA MARCHA (ver scripts/rendering/march_wear_layer.gd): a lane
	# guarda onde se marchou e onde se caiu. z_index -1 = plano do tabuleiro,
	# acima do chão (-2) e do adorno, bem abaixo de tropa (2).
	game.march_wear_layer = preload("res://scripts/rendering/march_wear_layer.gd").new()
	game.march_wear_layer.name = "MarchWearLayer"
	game.march_wear_layer.z_index = -1
	game.march_wear_layer.match_node = game
	game.add_child(game.march_wear_layer)
	# LINHA DE DUELO (ver rendering/duel_line_layer.gd): tracejado entre os pares,
	# acima do rastro da marcha e DEBAIXO dos corpos (2).
	var duel_line_layer: Node2D = preload("res://scripts/rendering/duel_line_layer.gd").new()
	duel_line_layer.name = "DuelLineLayer"
	duel_line_layer.z_index = 1
	duel_line_layer.set("match_node", game)
	game.add_child(duel_line_layer)
	# LINHA DE ESCOLTA (ver rendering/escort_line_layer.gd): o alcance ligado
	# ao aliado que ele guarda — mesma camada da linha de duelo.
	var escort_line_layer: Node2D = preload("res://scripts/rendering/escort_line_layer.gd").new()
	escort_line_layer.name = "EscortLineLayer"
	escort_line_layer.z_index = 1
	escort_line_layer.set("match_node", game)
	game.add_child(escort_line_layer)
	# RASTRO DA ARRANCADA (ver rendering/win_rush_trail_layer.gd): risco de
	# velocidade atrás de quem venceu o 1x1 — mesma camada, debaixo dos corpos.
	var win_rush_trail_layer: Node2D = preload("res://scripts/rendering/win_rush_trail_layer.gd").new()
	win_rush_trail_layer.name = "WinRushTrailLayer"
	win_rush_trail_layer.z_index = 1
	win_rush_trail_layer.set("match_node", game)
	game.add_child(win_rush_trail_layer)
	# Corpos de tropa e torres compartilham esta ordenação: os pés definem
	# profundidade; o plano continua relativo ao mapa (z efetivo -1).
	## ver arcane_feint_match_notes.md → nota-110-camada-y-ordenada-dos-corpos-de
	game.troop_body_layer = Node2D.new()
	game.troop_body_layer.name = "TroopBodyLayer"
	game.troop_body_layer.z_as_relative = true
	game.troop_body_layer.z_index = 2
	game.troop_body_layer.y_sort_enabled = true
	game.add_child(game.troop_body_layer)
	## ver arcane_feint_match_notes.md → nota-111-camada-s-das-barras-de-vida-das
	game.troop_hp_bar_layer = preload("res://scripts/troop_hp_bar_layer.gd").new()
	game.troop_hp_bar_layer.name = "TroopHpBarLayer"
	game.troop_hp_bar_layer.z_index = 8
	# A coroa do herói de guerra é PNG pixel e mora nesta camada (ver WarHeroCrown).
	game.troop_hp_bar_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	game.troop_hp_bar_layer.match_node = game
	game.add_child(game.troop_hp_bar_layer)
	# Barra de vida e bolha do ESCUDO da torre: z 1, ABAIXO dos corpos (2) —
	# tropa passando por cima cobre a barra (pedido 2026-10-01).
	game.tower_health_layer = preload("res://scripts/rendering/tower_health_layer.gd").new()
	game.tower_health_layer.name = "TowerHealthLayer"
	game.tower_health_layer.z_index = 1
	game.tower_health_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	game.tower_health_layer.match_node = game
	game.add_child(game.tower_health_layer)
	# CAVEIRINHAS (10-01): a pancada carregando derruba a torre. z 4 (selos de torre): acima da
	# arte dela, que cobre a camada da barra (ver tower_hit_skulls.gd).
	var hit_skulls: Node2D = preload("res://scripts/rendering/tower_hit_skulls.gd").new()
	hit_skulls.name = "TowerHitSkulls"
	hit_skulls.z_index = 4
	hit_skulls.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hit_skulls.match_node = game
	game.add_child(hit_skulls)
	# CASA DO HERÓI (2026-09-29, ver hero_house_layer.gd): acima da tropa (2), abaixo do herói (5).
	var house_layer = preload("res://scripts/heroes/base/hero_house_layer.gd").new()
	house_layer.name = "HeroHouseLayer"
	house_layer.z_index = 3
	house_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	house_layer.match_node = game
	game.add_child(house_layer)
	# NÚMEROS DE DANO (ver scripts/troops/damage_numbers.gd). O módulo guarda a
	# lista; a camada só desenha. z_index 11 = teto do tabuleiro, acima do
	# aviso flutuante (10) — o número nunca sai atrás de nada.
	game.damage_numbers = DamageNumbers.new(game)
	game.damage_number_layer = preload("res://scripts/rendering/damage_number_layer.gd").new()
	game.damage_number_layer.name = "DamageNumberLayer"
	game.damage_number_layer.z_index = 11
	game.damage_number_layer.match_node = game
	game.add_child(game.damage_number_layer)
	# "+XP" voando até a barra e o LEVEL UP no herói (XP, 10-01): no teto, junto dos números.
	game.hero_xp_fx = preload("res://scripts/heroes/base/hero_xp_fx.gd").new()
	game.hero_xp_fx.name = "HeroXpFx"
	game.hero_xp_fx.z_index = 11
	game.hero_xp_fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	game.hero_xp_fx.match_node = game
	game.add_child(game.hero_xp_fx)
	# Camada do "modo de mira" (ver targeting_layer.gd). z_index 9: acima de
	# tudo do tabuleiro pro retículo aparecer SOBRE a torre-alvo; só abaixo
	# dos avisos flutuantes (10).
	game.targeting_layer = preload("res://scripts/rendering/targeting_layer.gd").new()
	game.targeting_layer.name = "TargetingLayer"
	game.targeting_layer.z_index = 9
	game.targeting_layer.match_node = game
	game.add_child(game.targeting_layer)
	MemProbe.mark("entrada: camadas visuais")
	for cell in game.towers:
		game.tower_system._register_tower_footprint(cell, game.tower_system._tower_slot(cell))
	game.tower_system._sync_tower_nodes()
	MemProbe.mark("entrada: torres")
	game.match_ui._make_ui()
	MemProbe.mark("entrada: HUD")
	# Os caldeirões da base nascem já na abertura (sem preparo, sem bolha).
	if game.hero_prepare != null:
		game.hero_prepare.sync_visuals()
	# Depois de _make_ui: a guia trava os botões da HUD, então
	# `buttons`/`tower_slot_buttons` já precisam existir quando ele nasce.
	# REGRAS DO GM (Opções → GM): a conta GM é relida aqui, uma vez por partida.
	MatchDebug.refresh_gm()
	# CHAVE DE OBRA (Opções → DEBUG): bolso cheio pra testar construção sem
	# esperar as viradas. Só contra a IA — ver scripts/ui/debug/match_debug.gd.
	if MatchDebug.rich_gold and MatchConfig.mode == MatchConfig.Mode.AI:
		game.blue_gold = MatchDebug.RICH_GOLD
	# MANA CHEIA (Opções → DEBUG): os dois lados abrem com a barra cheia. Só contra a IA.
	if MatchDebug.full_mana and MatchConfig.mode == MatchConfig.Mode.AI and game.hero_mana != null:
		for team in ["blue", "red"]:
			game.hero_mana.set_pips(team, float(game.hero_mana.max_pips()))
	# GUIA DA PRIMEIRA PARTIDA (cosmética, client-side — ver
	# scripts/ui/first_match/first_match_coach.gd). Nasce em TODA partida: a
	# placa "RITUAL DE TORRE" é o aviso padrão da preparação. O que é só do
	# novato fica atrás de MatchConfig.first_match_coached lá dentro.
	# APRENDIZ SEM O BOTÃO: a sala vira aula tanto pelo "Primeira vez" quanto
	# pelo progresso ainda trancado do convidado (ver lobby_screen
	# .peer_is_learner). No segundo caso o aparelho dele não tem
	# `first_match_coached` ligado — e sem a guia rodando aqui, nenhuma etapa
	# viaja e o dock do veterano ficaria trancado a partida inteira esperando
	# uma aula que nunca começa.
	if MatchConfig.teaching_match and not MatchConfig.teaching_as_veteran():
		MatchConfig.first_match_coached = true
	game.first_match_coach = FirstMatchCoach.new(game)
	# VETERANO: o coach do novato nasce em toda partida (a placa "RITUAL DE
	# TORRE" é o aviso padrão da preparação), mas no aparelho de quem está
	# ENSINANDO quem narra é a OpponentCoach logo abaixo — as duas dividem a
	# camada 8 e não podem desenhar juntas.
	if MatchConfig.teaching_as_veteran() and game.first_match_coach.layer != null:
		game.first_match_coach.layer.visible = false
	# O LADO DO OPONENTE (2026-09-09). No aparelho do VETERANO não existe coach
	# nenhum pra ler — a etapa da aula chega pela rede, no retrato do host (ver
	# net_match, chave "coach_stage"). Esta camada é o espelho cosmético dela:
	# placa narrando o que o novato está aprendendo e o dock trancado enquanto a
	# ai_brain joga por ele (ANTI-TROLL, ver beat_cycle).
	if MatchConfig.teaching_as_veteran():
		game.opponent_coach = OpponentCoach.new(game)
	game._apply_veteran_handicap()
	game._redraw_world()
	_mark_first_rendered_frames()


## O monitor RENDER_TEXTURE_MEM_USED é atualizado pelo renderer depois do
## desenho. Os marcos síncronos acima mostram quem passou a referenciar arte;
## estes dois mostram em qual dos primeiros frames a GPU efetivamente recebeu
## os uploads. Assim não se confunde "a cena foi criada" com "a textura subiu".
func _mark_first_rendered_frames() -> void:
	await game.get_tree().process_frame
	MemProbe.mark("entrada: primeiro quadro renderizado")
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	MemProbe.mark("entrada: terceiro quadro renderizado")
