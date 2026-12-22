extends RefCounted
class_name MatchEffects
## match_effects.gd — EFEITOS soltos da partida (quebra de
## arcane_feint_match.gd, 2026-09-09). O que sobrou de VFX no arquivo grande
## porque mais de um delegate usa: o pulso do núcleo quando ele apanha, o
## estouro do míssil e do osso, o nó do APAGÃO (criado tarde de propósito, ver
## furo #7 do checklist do ONLINE) e a atualização do estado de animação de
## ver docs/notas/match__match_effects.md#cabecalho
var game: Node2D

func _init(match_node: Node2D) -> void:
	game = match_node

## Cada camada animada agora decide sozinha quando se redesenha. Isso evita
## redesenhar avisos, barras e emblemas durante os trechos calmos da partida.
func _redraw_world() -> void:
	game.match_setup._update_grid_reference()
	# A obra em curso segura o adorno fora do mapa; quando ela acaba sem torre
	# (MENTIR revelado, ritual interrompido) o adorno volta. Ver
	# Mantido por compatibilidade; o módulo não altera tiles durante a ordem
	# agendada. A remoção visual acontece na criação efetiva da torre.
	if game.adorno_build_clear != null:
		game.adorno_build_clear.tick()
	game.queue_redraw()
	if game.hero_layer:
		game.hero_layer.queue_redraw_heroes()
	if game.tower_flag_layer:
		game.tower_flag_layer.queue_redraw()

func _update_animation_state(_delta: float) -> void:
	_update_hero_animation_modes()
	## ver arcane_feint_match_notes.md → remaining_fallen

	var remaining_fallen: Array[Dictionary] = []
	for fallen in game.fallen_troops:
		var elapsed: float = game.animation_clock - float(fallen.started)
		## ver arcane_feint_match_notes.md → hold
		var hold := maxf(game.troop_system._animation_duration(str(fallen.type), "death"), game.TROOP_DEATH_HOLD)
		hold = maxf(hold, float(fallen.get("min_hold", 0.0)))
		if elapsed < hold:
			remaining_fallen.append(fallen)
	game.fallen_troops = remaining_fallen

func _update_hero_animation_modes() -> void:
	for team in ["blue", "red"]:
		var state: Dictionary = game.hero_animation.get(team, {}).duplicate()
		var walking: bool = game.animation_clock < float(state.get("walk_until", 0.0))
		var project: Dictionary = game.ritual_system._project(team)
		var casting: bool = not project.is_empty() and game.ritual_system._hero_near(team, project.target, str(project.get("slot", "")))
		# ATAQUE À TORRE conta como golpe (ver tower_assault.gd).
		casting = casting or (game.tower_assault != null and game.tower_assault.hitting(team))
		# ATORDOADO ganha um modo próprio e ele vem PRIMEIRO: o herói de estrela na cabeça…
		# ver docs/notas/match__match_effects.md#stunned
		var stunned: bool = game.hero_stun != null and game.hero_stun.stunned(team)
		var desired_mode := "stun" if stunned else "walk" if walking else "attack" if casting else "idle"
		if str(state.get("mode", "idle")) != desired_mode:
			if desired_mode == "attack":
				MemProbe.mark("herói %s entrou em attack" % team)
			state.mode = desired_mode
			state.mode_started = game.animation_clock
		# PARADO NO CANTINHO OLHA PRA FRENTE (2026-09-06, pedido do usuário: "que eles…
		# ver docs/notas/match__match_effects.md#bloco-3
		if desired_mode == "idle" and game.match_geometry._hero_cell(team) == game.ritual_system._hero_home(team):
			state.facing = "down"
		game.hero_animation[team] = state

## Estouro de partículas do Míssil Arcano do Lich chegando no alvo (ver
## MISSILE_IMPACT_EFFECT_SCENE/_launch_lich_missile_arc em
## troop_system.gd), pedido do usuário 2026-08-22. Se autodestrói sozinha.
## O BAQUE DA LEVA DOBRADA (2026-09-14, ver scripts/match/wave_hold.gd): a
## mesma onda de choque do upgrade de torre, disparada na torre que está
## soltando o que ficou preso. Sem ela o oponente leva a onda na cara sem ligar
## uma coisa na outra — os pips diziam que vinha, isto diz que chegou.
## ver docs/notas/match__wave_hold.md#baque
func spawn_wave_release_shockwave(world_position: Vector2, team: String) -> void:
	var effect := game.TOWER_UPGRADE_SHOCKWAVE_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.position = world_position
	effect.z_index = 2
	game.add_child(effect)
	if effect.has_method("apply"):
		effect.apply(game.BLUE if team == "blue" else game.RED)
	# ONLINE: conclude_beat só roda no host, então sem este registro o cliente
	# nunca veria o baque (ver NetVfxReplay, kind "hwv").
	if game.net_match != null:
		game.net_match.record_wave_release(world_position, team)


func _spawn_missile_impact_effect(world_position: Vector2) -> void:
	var effect := game.MISSILE_IMPACT_EFFECT_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.position = world_position
	effect.z_index = 1
	game.add_child(effect)

## Mini explosão de ossos (ver BONE_IMPACT_EFFECT_SCENE) do esqueleto do
## Caixão elite do vampiro chegando no alvo. Se autodestrói sozinha.
func _spawn_bone_impact_effect(world_position: Vector2) -> void:
	var effect := game.BONE_IMPACT_EFFECT_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.position = world_position
	effect.z_index = 1
	game.add_child(effect)

## ver arcane_feint_match_notes.md → _ensure_blackout_node
func _ensure_blackout_node() -> Node2D:
	# 2026-09-08: o nó do apagão só existe na run em que ele foi sorteado (ver
	# TowerSystem._tick_blackout — um evento por run). "all" é o legado
	# (tutorial / turno zero desligado); NO_EVENT e as outras faces caem fora.
	var drawn := str(game.turn_zero_event_id)
	if drawn != TurnZeroSystem.LEGACY_ALL and drawn != "apagao":
		return null
	if game.blackout_node == null:
		var blackout_scene: PackedScene = game.blackout_scene()
		if blackout_scene == null:
			return null
		game.blackout_node = blackout_scene.instantiate() as Node2D
		game.blackout_node.z_index = 2
		game.blackout_node.position = game.match_geometry._cell_to_pos(game.blackout_cell)
		# NASCE ESCONDIDO. A cena vem com visible = true e quem decide de fato é o renderer…
		# ver docs/notas/match__match_effects.md#bloco-4
		game.blackout_node.visible = false
		game.add_child(game.blackout_node)
	return game.blackout_node

## ver arcane_feint_match_notes.md → _pulse_core
func _pulse_core(team: String, amount: int = 0, via_lane: bool = false) -> void:
	if team == "blue":
		game.blue_core_pulse_left = game.CORE_PULSE_DURATION
		game.blue_core_pulse_heat = minf(game.blue_core_pulse_heat + 1.0, game.CORE_PULSE_HEAT_MAX)
		game.blue_core_hit_amount = amount
		game.blue_core_pulse_via_lane = game.CORE_PULSE_DURATION if via_lane else 0.0
	else:
		game.red_core_pulse_left = game.CORE_PULSE_DURATION
		game.red_core_pulse_heat = minf(game.red_core_pulse_heat + 1.0, game.CORE_PULSE_HEAT_MAX)
		game.red_core_hit_amount = amount
		game.red_core_pulse_via_lane = game.CORE_PULSE_DURATION if via_lane else 0.0
	# SENSAÇÃO AUDITIVA DE "TOMANDO / ACERTANDO" (2026-09-06).
	# ver docs/notas/match__match_effects.md#bloco-5
	if amount > 0:
		AudioManager.play_core_hit(team == game.match_geometry._local_build_team())
