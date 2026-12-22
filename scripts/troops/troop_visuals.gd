extends RefCounted
class_name TroopVisuals
const ReligiousConsecrationMark = preload("res://scenes/effects/religious_consecration_mark.gd")

## troop_visuals.gd — bloco de RENDERIZAÇÃO tirado de troop_system.gd no
## split de 2026-08-22 (o arquivo tinha passado de 1900 linhas). Aqui mora só
## o que decide COMO uma tropa aparece na tela: posição mundial, sincronização
## dos nós visuais reais, escolha de animação/frame, flip, tint. Nada aqui
## decide dano ou movimento de jogo — isso é troop_combat.gd/troop_movement.gd,
## ver docs/notas/troops__troop_visuals.md#cabecalho
const TroopHurtArtScript := preload("res://scripts/data/troop_hurt_art.gd")
const IMP_VOANDO_ANIMATION_BY_FACING := {
	"down": "down_voando",
	"up": "up_voando",
	"side": "voando_side",
}

var game: Node2D
var ts: TroopSystem

func _init(match_node: Node2D, troop_system: TroopSystem) -> void:
	game = match_node
	ts = troop_system


func _troop_world_position(troop: Dictionary) -> Vector2:
	return Vector2(game.ORIGIN.x + float(troop.x) * game.CELL, game.ORIGIN.y + game._troop_visual_row(troop) * game.CELL) + _group_formation_offset(troop)


## Balanço vertical independente de cada corpo DENTRO do mesmo pelotão (2026-08-27…
## ver docs/notas/troops__troop_visuals.md#member-bob-amplitude
const MEMBER_BOB_AMPLITUDE := 1.6
const MEMBER_BOB_SPEED := 1.7

func _member_bob_offset(troop: Dictionary, attacking: bool) -> Vector2:
	if attacking:
		return Vector2.ZERO
	# Fase própria por tropa (visual_phase, sorteado no nascimento em
	# ts._make_troop) — duas vizinhas não balançam em uníssono.
	var phase := float(troop.get("visual_phase", 0))
	var t := float(game.animation_clock) * MEMBER_BOB_SPEED + phase
	return Vector2(0.0, sin(t) * MEMBER_BOB_AMPLITUDE)


func _sync_troop_visuals() -> void:
	for troop in game.troops:
		var nodes: Array = troop.get("visual_nodes", [])
		if nodes.is_empty():
			continue
		# UMA leitura por tropa e por frame (ver _refresh_marching): ela consome a posicao do…
		# ver docs/notas/troops__troop_visuals.md#bloco-4
		troop["marching"] = _refresh_marching(troop)
		# Mesma ideia do "marching" acima: UMA leitura por tropa e por frame, não uma por…
		# ver docs/notas/troops__troop_visuals.md#bloco-5
		troop["blocked_visual"] = _refresh_blocked_visual(troop)
		# Um corpo por tropa (o pelotão saiu em 2026-09-17): montar o estado uma
		# vez e posicionar o único nó.
		var visual_state := _build_visual_state(troop)
		_update_troop_visual_node(nodes[0], troop, _member_bob_offset(troop, bool(visual_state["attacking"])), visual_state)


func _build_visual_state(troop: Dictionary) -> Dictionary:
	var status_entries: Dictionary = {}
	for buff in troop.get("buffs", []):
		status_entries[str(buff.get("icon", ""))] = buff
	var fury_entry: Dictionary = status_entries.get(TroopCombat.FURY_STATUS, {})
	var fury_stacks := int(fury_entry.get("stacks", 0))
	var fury_speed := 1.0 if fury_stacks <= 0 else 1.0 + TroopCombat.FURY_ANIM_SPEED_PER_STACK * float(fury_stacks)
	var attack_speed := fury_speed * float(troop.get("variant_animation_speed", 1.0))
	var attack_started := float(troop.get("attack_started", -1.0))
	var attacking: bool = attack_started >= 0.0 and game.animation_clock - attack_started < _animation_duration(str(troop.type), "attack") / attack_speed
	return {
		"status_entries": status_entries,
		"fury_stacks": fury_stacks,
		"attack_anim_speed": attack_speed,
		"attacking": attacking,
	}


## Duração e altura do "pulinho" de quem é pego pelo slam em área do Gnoll de Pedra…
## ver docs/notas/troops__troop_visuals.md#hit-hop-duration
const HIT_HOP_DURATION := 0.34
const HIT_HOP_HEIGHT := 14.0

func _hit_hop_offset(troop: Dictionary) -> Vector2:
	var started := float(troop.get("hit_hop_started", -1.0))
	if started < 0.0:
		return Vector2.ZERO
	var elapsed: float = float(game.animation_clock) - started
	if elapsed < 0.0 or elapsed >= HIT_HOP_DURATION:
		return Vector2.ZERO
	var t: float = elapsed / HIT_HOP_DURATION
	var arc: float = 4.0 * t * (1.0 - t)
	var shove: Vector2 = troop.get("hit_hop_shove", Vector2.ZERO)
	return Vector2(0.0, -HIT_HOP_HEIGHT * arc) + shove * arc

## Investida do Caçador Orc antes do arremesso (2026-09-03, evolução do antigo…
## ver docs/notas/troops__troop_visuals.md#hunter-charge-tuning
const HUNTER_CHARGE_TUNING: OrcHunterChargeTuning = preload("res://tuning/orc_hunter_charge_tuning.tres")

## Único ponto que sabe os 3 recortes de tempo da investida (ver comentário acima)…
## ver docs/notas/troops__troop_visuals.md#hunter-charge-phase
func _hunter_charge_phase(troop: Dictionary) -> Dictionary:
	if str(troop.get("type", "")) != "orc_hunter":
		return {"phase": ""}
	var started := float(troop.get("attack_started", -1.0))
	if started < 0.0:
		return {"phase": ""}
	var elapsed: float = float(game.animation_clock) - started
	var impact_delay := ts._troop_attack_impact_delay(troop)
	if impact_delay <= 0.0:
		return {"phase": ""}
	var tuning := HUNTER_CHARGE_TUNING
	var hold_end := impact_delay + tuning.hit_hold_duration
	var total_duration := hold_end + tuning.recover_duration
	if elapsed < 0.0 or elapsed >= total_duration:
		return {"phase": ""}
	if elapsed <= impact_delay:
		return {"phase": "advance", "elapsed": elapsed, "impact_delay": impact_delay, "hold_end": hold_end}
	if elapsed <= hold_end:
		return {"phase": "hold", "elapsed": elapsed, "impact_delay": impact_delay, "hold_end": hold_end}
	return {"phase": "recover", "elapsed": elapsed, "impact_delay": impact_delay, "hold_end": hold_end}

func _hunter_charge_offset(troop: Dictionary) -> Vector2:
	var state := _hunter_charge_phase(troop)
	var phase: String = str(state.get("phase", ""))
	if phase == "":
		return Vector2.ZERO
	var forward_dir := 1.0 if troop.team == "blue" else -1.0
	var tuning := HUNTER_CHARGE_TUNING
	var offset_x: float
	match phase:
		"advance":
			# Acelera do parado até o pico da investida — o pico cai
			# EXATAMENTE no instante do arremesso.
			var impact_delay: float = float(state.impact_delay)
			var t: float = float(state.elapsed) / impact_delay if impact_delay > 0.0 else 1.0
			offset_x = tuning.charge_distance_px * (t * t)
		"hold":
			# Travadinha no pico: sinaliza que a lança já saiu.
			offset_x = tuning.charge_distance_px
		_: # "recover"
			var span: float = tuning.recover_duration
			var t: float = (float(state.elapsed) - float(state.hold_end)) / span if span > 0.0 else 1.0
			offset_x = tuning.charge_distance_px * (1.0 - sin(t * PI * 0.5))
	return Vector2(offset_x * forward_dir, 0.0)

## Ver comentário de _hunter_charge_phase acima — só true durante a volta
## pro lugar de origem, depois da travadinha do arremesso.
func _hunter_is_recovering(troop: Dictionary) -> bool:
	return str(_hunter_charge_phase(troop).get("phase", "")) == "recover"

## Subida do Diabrete nível 3 durante o ataque voador (ver "imp_flying"/…
## ver docs/notas/troops__troop_visuals.md#imp-flight-height
const IMP_FLIGHT_HEIGHT := 14.0
const IMP_FLIGHT_SCALE_MULT := 1.2
const IMP_FLIGHT_RISE_DURATION := 0.18
const IMP_FLIGHT_DESCEND_DURATION := 0.18

## 0 = no chão, 1 = altura/tamanho cheios.
## ver docs/notas/troops__troop_visuals.md#imp-flight-fraction
func _imp_flight_fraction(troop: Dictionary) -> float:
	if bool(troop.get("imp_flying", false)):
		var started := float(troop.get("imp_flying_started", -1.0))
		if started < 0.0:
			return 0.0
		var elapsed: float = float(game.animation_clock) - started
		return clampf(elapsed / IMP_FLIGHT_RISE_DURATION, 0.0, 1.0)
	var landed_at := float(troop.get("imp_landed_at", -1.0))
	if landed_at < 0.0:
		return 0.0
	var since_landed: float = float(game.animation_clock) - landed_at
	var attack_duration := _animation_duration(str(troop.type), "attack")
	if since_landed < attack_duration:
		return 1.0
	return 1.0 - clampf((since_landed - attack_duration) / IMP_FLIGHT_DESCEND_DURATION, 0.0, 1.0)

func _imp_flight_offset(troop: Dictionary) -> Vector2:
	return Vector2(0.0, -IMP_FLIGHT_HEIGHT * _imp_flight_fraction(troop))

## Metade do tamanho pro filhote da Divisão do Slime (ver
## TroopAbilities._resolve_slime_split), pedido do usuário 2026-08-28.
const SLIME_SPLIT_VISUAL_SCALE := 0.5

## O Gnoll de Pedra é um GIGANTE — desenhado maior que a tropa "especial" já é…
## ver docs/notas/troops__troop_visuals.md#giant-body-scale
const GIANT_BODY_SCALE := {"stone_gnoll": 1.2}
const GIANT_BODY_LIFT := {"stone_gnoll": -7.0}

## Escala BASE de cada nível/slot de tropa — um Resource só (2026-09-10),
## ver TroopVisualTuning.
const VISUAL_TUNING: TroopVisualTuning = preload("res://tuning/troop_visual_tuning.tres")
const TroopPullVisualScript := preload("res://scripts/troops/troop_pull_visual.gd")

## Cor da corrupção do Núcleo de Runas (ver "rune_corrupted" abaixo e
## vampire_tower._rune_core_capture) — vermelho-brasa que MULTIPLICA em cima da
## arte (self_modulate), então só esquenta/escurece, não pinta chapado.
const RUNE_CORRUPT_COLOR := Color(1.0, 0.30, 0.22)

## Tremida do corpo enquanto o tentáculo segura ("rune_captured"). Termo aditivo
## no offset local (não escrita absoluta).
func _rune_capture_shake(troop: Dictionary) -> Vector2:
	if str(troop.get("outro", "")) != "rune_captured":
		return Vector2.ZERO
	var p: float = float(game.animation_clock) * 37.0
	return Vector2(sin(p), cos(p * 1.7)) * 1.4

func _update_troop_visual_node(node: Node2D, troop: Dictionary, bob_offset: Vector2 = Vector2.ZERO, visual_state_arg: Variant = null) -> void:
	var visual_state: Dictionary
	if visual_state_arg is Dictionary:
		visual_state = visual_state_arg
	else:
		visual_state = _build_visual_state(troop)
	var status_entries: Dictionary = visual_state["status_entries"]
	var fury_stacks: int = int(visual_state["fury_stacks"])
	var attack_anim_speed: float = float(visual_state["attack_anim_speed"])
	var attacking: bool = bool(visual_state["attacking"])
	var visual_offset: Vector2 = troop.get("visual_offset", Vector2.ZERO)
	var giant_lift := Vector2(0.0, float(GIANT_BODY_LIFT.get(str(troop.type), 0.0)))
	# Cabeça-drone da Decapitação do Vampiro: sobe do chão e flutua (bob leve).
	var decap_lift := Vector2.ZERO
	if str(troop.get("type", "")) == "vampire_head":
		decap_lift = Vector2(0.0, -15.0 + 2.0 * sin(float(game.animation_clock) * 4.0))
	var sort_anchor := Vector2(game.ORIGIN.x + troop.x * game.CELL, game.ORIGIN.y + game._troop_visual_row(troop) * game.CELL) + _group_formation_offset(troop)
	var pos := sort_anchor + visual_offset + bob_offset + _hit_hop_offset(troop) + TroopHitJolt.offset(troop, float(game.animation_clock)) + _hunter_charge_offset(troop) + _imp_flight_offset(troop) + giant_lift + _rune_capture_shake(troop) + decap_lift
	var sort_wrapper := node.get_parent() as Node2D
	if sort_wrapper != null and sort_wrapper.has_meta(&"troop_y_sort_anchor"):
		sort_wrapper.position = sort_anchor
		node.position = pos - sort_anchor
	else:
		# Efeitos temporários sem invólucro mantêm a posição visual direta.
		node.position = pos
	# O corredor da lane extra passa por fora do tabuleiro, onde o adorno das
	# bordas fica em z absoluto 1. A camada de corpos é relativa ao mapa (e acaba
	# abaixo desse adorno), então o corpo desaparecia enquanto a barra de HP,
	# desenhada em outra camada, continuava visível. Só o corredor precisa subir
	# para um z absoluto próprio; o resto da formação mantém o Y-sort original.
	if TroopRunnerRoute.is_runner(troop):
		node.z_as_relative = false
		node.z_index = 2
	# Durante o puxão do tentáculo, o inimigo atravessa a face do cliff e precisa
	# ficar acima dela. Ao sair dos estados de puxão, restaura o z relativo
	# normal da camada de tropas para não mudar a ordem do restante da partida.
	elif str(troop.get("outro", "")) in ["rune_captured", "entering_cave"]:
		node.z_as_relative = false
		node.z_index = 1
	else:
		node.z_as_relative = true
		node.z_index = 0
	# Tamanho do nó — dois fatores independentes multiplicados em cima da escala BASE…
	# ver docs/notas/troops__troop_visuals.md#especial-scale
	var especial_scale: float
	if ts._troop_slot_of_type(str(troop.type)) == "especial":
		especial_scale = VISUAL_TUNING.especial_scale
	elif int(troop.get("visual_level", 1)) >= 3:
		# Tropa comum nível 3 (upgrade máximo) — pedido do usuário 2026-09-01,
		# ver TroopVisualTuning.level_3_base_scale.
		especial_scale = VISUAL_TUNING.level_3_base_scale
	elif int(troop.get("visual_level", 1)) >= 2:
		# 2026-09-10: nível 2 ganhou knob próprio (antes caía no default geral
		# game.TROOP_VISUAL_SCALE junto com o nível 1 — pedido do usuário
		# testando escala maior de tropa, ver TroopVisualTuning).
		especial_scale = VISUAL_TUNING.level_2_base_scale
	else:
		especial_scale = VISUAL_TUNING.level_1_base_scale
	# Tropa cuja arte já vem no tamanho final, uma folha por nível (ver
	# TroopVisualTuning.tipos_escala_propria): o multiplicador do .tres não vale
	# pra ela, senão o degrau de nível conta duas vezes.
	if VISUAL_TUNING.tipos_escala_propria.has(str(troop.type)):
		especial_scale = 1.0
	var imp_scale := lerpf(1.0, IMP_FLIGHT_SCALE_MULT, _imp_flight_fraction(troop))
	# 3) Filhote da Divisão do Slime (ver TroopAbilities._resolve_slime_split,
	#    "slime_generation") sai em metade do tamanho — é o único jeito de o
	#    jogador ler "isto é fruto de uma divisão" sem efeito novo nenhum.
	var split_scale := SLIME_SPLIT_VISUAL_SCALE if int(troop.get("slime_generation", 0)) > 0 else 1.0
	# 4) Gigante de pedra: Gnoll de Pedra desenhado maior ainda que a especial
	#    (ver GIANT_BODY_SCALE). 1.0 pra todo o resto.
	var giant_scale := float(GIANT_BODY_SCALE.get(str(troop.type), 1.0))
	# 5) Chefe Slime de bochecha cheia (ver SlimeBossSuction._swallow…
	# ver docs/notas/troops__troop_visuals.md#bulge-scale
	var bulge_scale := 1.18 if float(troop.get("devour_bulge_until", 0.0)) > game.animation_clock else 1.0
	var pull_scale: float = TroopPullVisualScript.scale_factor(troop, game.animation_clock)
	# 6) Fusão do Slime: cresce a cada irmã absorvida (ver slime_fusion.gd).
	var fusion_scale := float(troop.get(SlimeFusion.SCALE_KEY, 1.0))
	node.scale = Vector2.ONE * especial_scale * imp_scale * split_scale * giant_scale * bulge_scale * pull_scale * fusion_scale
	# "reanim" (Reanimação dos Ossos, ver skeleton_reanimate.gd) toca a morte
	# ao contrário igual "reviving" — só não tem a marcha "walking_in" depois.
	# A DECISÃO DE ANIMAÇÃO roda a `decisao_animacao_hz` (2026-09-17, pedido do
	# usuário: "isso roda 60 vezes por segundo... reduz pra 10x por segundo").
	# A posição continua por quadro — só a pergunta "qual clipe e pra que lado"
	# é que espaça. ver docs/notas/troops__troop_visuals.md#decisao-de-animacao
	var sprite := node.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return
	var plan: Dictionary = _animation_plan(troop, sprite, attacking)
	var animation: String = str(plan["animation"])
	var facing: String = str(plan["facing"])
	var wanted_animation: String = str(plan["wanted_animation"])
	var reviving: bool = bool(plan["reviving"])
	if sprite.animation != wanted_animation:
		sprite.animation = wanted_animation
		if reviving:
			sprite.play_backwards(wanted_animation)
		else:
			sprite.play()
	elif not sprite.is_playing() and not reviving:
		# "reviving" some sozinho ao fim da animação reversa (Godot para de
		# tocar sem loop) — deixar quieto no frame final até ts._move_troops
		# trocar pra "walking_in" no próximo frame, sem reiniciar do zero.
		sprite.play()
	# Congelado de verdade (status "preso", ver ts._apply_lich_knockback) — a animação…
	# ver docs/notas/troops__troop_visuals.md#bloco-29
	if status_entries.has("preso") or TroopHitStop.frozen(troop, float(game.animation_clock)):
		sprite.pause()
	# Fúria do Orc acelera o PRÓPRIO sprite (ver FURY_ANIM_SPEED_PER_STACK em…
	# ver docs/notas/troops__troop_visuals.md#bloco-30
	sprite.speed_scale = attack_anim_speed if animation in ["attack", "run_attack"] else ts._troop_animation_speed(troop)
	# A BOCA do Slime Chefe (depois do play/speed_scale acima, porque ela é uma
	# PAUSA em cima do clipe que aqueles dois acabaram de ligar).
	_slime_suction_frame(sprite, troop)
	sprite.flip_h = facing == "side" and _should_flip_side_sprite(str(troop.type), str(troop.team))
	# Balanceamento visual 2026-08-21: sem tingir mais de azul/vermelho por time — o…
	# ver docs/notas/troops__troop_visuals.md#draw-color
	var draw_color := Color.WHITE
	var placeholder_tint = ts._troop_stats(troop).get("tint")
	if placeholder_tint != null:
		draw_color = draw_color.lerp(placeholder_tint, 0.55)
	# Espectro do Fantasma assombrando por trás da linha (ver "haunting" em
	# ts._move_troops) — 50% de alpha enquanto atravessa, pedido do usuário
	# 2026-08-22.
	if bool(troop.get("haunting", false)):
		draw_color.a = 0.5
	# SOMBRA: enquanto estiver furtiva contra torres, o corpo fica 50%
	# transparente para comunicar visualmente a janela de evasão.
	if TowerVariantEffects.is_hidden_from_towers(troop, game.animation_clock):
		draw_color.a *= 0.5
	if float(troop.get("cross_lane_attack_speed_until", 0.0)) > game.animation_clock:
		draw_color = draw_color.lerp(Color(0.35, 0.9, 1.0), 0.22)
	# "rune_corrupted": inimigo virado pelo Núcleo de Runas (ver
	# vampire_tower._rune_core_capture) fica com uma tinta vermelho-brasa
	# PERMANENTE — enquanto o tentáculo segura ("rune_captured") pulsa forte.
	if bool(troop.get("rune_corrupted", false)):
		var corrupt_amount := 0.4
		if str(troop.get("outro", "")) == "rune_captured":
			corrupt_amount = 0.55 + 0.35 * (0.5 + 0.5 * sin(float(game.animation_clock) * 20.0))
		draw_color = draw_color.lerp(RUNE_CORRUPT_COLOR, corrupt_amount)
	# Penitência do Monge (ver monk_penance.gd): doura conforme apanha.
	draw_color = MonkPenance.tint(troop, draw_color)
	# Flash discreto garantido em todo dano aplicado; decai sem depender de
	# timer node, e se soma aos outros tintes do sprite.
	var flash_remaining := clampf(
		(float(troop.get("damage_flash_until", -1.0)) - float(game.animation_clock)) / TroopCombat.DAMAGE_FLASH_DURATION,
		0.0, 1.0
	)
	if flash_remaining > 0.0:
		draw_color = draw_color.lerp(TroopCombat.DAMAGE_FLASH_COLOR, 0.42 * flash_remaining)
	var heal_remaining := clampf(
		(float(troop.get("heal_flash_until", -1.0)) - float(game.animation_clock)) / TroopCombatDamage.HEAL_FLASH_DURATION,
		0.0, 1.0
	)
	if heal_remaining > 0.0:
		draw_color = draw_color.lerp(TroopCombatDamage.HEAL_FLASH_COLOR, 0.5 * heal_remaining)
	# MATERIALIZANDO: a tropa que ainda não cruzou a própria borda entra ganhando corpo…
	# ver docs/notas/troops__troop_visuals.md#bloco-33
	draw_color.a *= TroopEntryFade.alpha(game, troop)
	sprite.self_modulate = draw_color
	# Efeitos que FICAM pendurados no corpo enquanto um status durar.
	# ver docs/notas/troops__troop_visuals.md#bloco-34
	# SAÍDA RÁPIDA DOS STATUS (2026-09-17). As 11 sincronizações abaixo são
	# ~7,8 dos 24,9 µs deste corpo (~30%), e a maioria das tropas NUNCA recebe
	# status nenhum — cada uma delas fazia uma busca de nó por nome, por corpo,
	# por quadro, pra descobrir que não havia nada a fazer.
	#
	# O carimbo `teve_efeito` nunca é apagado de propósito: quem já teve status
	# uma vez volta a pagar as 11 pra sempre. É conservador porque `extinguish()`
	# some com o nó DEPOIS (desbotando), então um contador derivaria e deixaria
	# efeito presa no corpo.
	# ver docs/notas/troops__troop_visuals.md#saida-rapida-dos-status
	if not status_entries.is_empty():
		node.set_meta(META_TEVE_EFEITO, true)
	if not status_entries.is_empty() or node.has_meta(META_TEVE_EFEITO):
		_sync_status_effect(node, status_entries, TroopCombat.BURN_STATUS, game.BURNING_EFFECT_SCENE, "EfeitoQueimando", -1)
		_sync_burn_stack(node, status_entries)
		_sync_status_effect(node, status_entries, "amaldicoado", game.MARCA_INFERNAL_SCENE, "MarcaInfernal", 1)
		# z_index 1: por cima do corpo (z=1 absoluto + 1), pra ler como uma
		# barreira envolvendo a tropa em vez de brilho escondido atrás dela.
		_sync_status_effect(node, status_entries, "shield", game.SHIELD_AURA_SCENE, "EfeitoEscudo", 1)
		# Bolha do guarda-costas do Totem do Orc: mesma arte do escudo.
		_sync_status_effect(node, status_entries, "guard", game.SHIELD_AURA_SCENE, "EfeitoGuarda", 1)
		# Fúria do Orc em -1, junto do fogo e pelo mesmo motivo: ela sai do corpo
		# pros lados (vapor e faíscas), e por cima ela cobriria as tropas
		# VIZINHAS, não só o furioso.
		_sync_status_effect(node, status_entries, TroopCombat.FURY_STATUS, game.ORC_FURY_AURA_SCENE, "EfeitoFuria", -1)
		_sync_fury_stack(node, status_entries)
		# Os dois do Slime (2026-08-30).
		# ver docs/notas/troops__troop_visuals.md#bloco-35
		_sync_status_effect(node, status_entries, TroopCombat.GOO_STATUS, game.SLIME_GOO_EFFECT_SCENE, "EfeitoGrudado", -1)
		_sync_status_effect(node, status_entries, TroopCombat.ACID_STATUS, game.SLIME_ACID_EFFECT_SCENE, "EfeitoCorroido", 1)
	_sync_fury_echo(node, troop, sprite, fury_stacks, attacking)
	_sync_pull_trail(node, troop)
	# z_index 1 (por cima do corpo, igual ao escudo): a corrente de ar tem que
	# aparecer NA FRENTE do Chefe, senão fica escondida atrás do corpo dele, que
	# é o maior sprite de tropa do jogo.
	_sync_slime_suction(node, troop)
	_sync_cave_tether(node, troop)
	_sync_lich_ember_aura(node, troop)
	_sync_blood_bond(node, troop)
	_sync_phalanx_line(node, troop)
	ReligiousConsecrationMark.sync(node, troop)


## O ELO da FALANGE: um pulso ligando a falange ao aliado cujo golpe ela acabou
## de engolir (ver TroopPhalanxAura.absorb, que carimba de onde veio). Antes
## disto a função varria game.troops TODO FRAME atrás do par na outra faixa —
## agora só lê dois campos da própria tropa e some sozinha quando o prazo passa.
func _sync_phalanx_line(node: Node2D, troop: Dictionary) -> void:
	var nodes: Array = troop.get("visual_nodes", [])
	if nodes.is_empty() or nodes[0] != node:
		return
	var line: Line2D = troop.get("phalanx_line", null)
	var until := float(troop.get("phalanx_bond_until", 0.0))
	var left := until - float(game.animation_clock)
	if left <= 0.0:
		if line != null and is_instance_valid(line):
			line.queue_free()
		troop.erase("phalanx_line")
		return
	if line == null or not is_instance_valid(line):
		line = Line2D.new()
		line.name = "EloFalange"
		line.z_index = 2
		line.width = 2.0
		node.add_child(line)
		troop["phalanx_line"] = line
	# Acende cheio no golpe e apaga junto com o prazo — o elo é a leitura de
	# "a vida DELA pagou isso", então tem que casar com o número que sobe da
	# cabeça dela no mesmo instante.
	var fade := clampf(left / TroopPhalanxAura.BOND_FLASH_SECONDS, 0.0, 1.0)
	line.default_color = Color(0.3, 0.85, 1.0, 0.25 + 0.55 * fade)
	line.width = 1.0 + 2.0 * fade
	var from: Vector2 = troop.get("phalanx_bond_from", Vector2.ZERO)
	var from_local := node.to_local(game.to_global(from)) if troop.has("phalanx_bond_from") else Vector2.ZERO
	line.points = PackedVector2Array([Vector2.ZERO, from_local])


## Pendura (ou tira) a cena de um status no corpo da tropa. Toda cena usada
## aqui precisa ter um extinguish() que some desbotando e se libera sozinha
## — ver burning_effect.gd e marca_infernal.gd.
## Carimbo de "este corpo já teve algum status" (ver a saída rápida em
## _update_troop_visual_node).
const META_TEVE_EFEITO := "teve_efeito"

## Plano de animação guardado por tropa (fora do retrato: cada máquina decide o
## visual dela). ver #decisao-de-animacao
const ANIM_PLAN_KEY := "_anim_plan"
const ANIM_PLAN_NEXT_KEY := "_anim_plan_next_at"
const ANIM_PLAN_ATTACKING_KEY := "_anim_plan_attacking"
const ANIM_PLAN_HURT_KEY := "_anim_plan_hurt"
const ANIM_PLAN_MARCHING_KEY := "_anim_plan_marching"


func _sync_status_effect(node: Node2D, status_entries: Dictionary, status: String, scene: PackedScene, node_name: String, effect_z_index: int) -> void:
	var active := status_entries.has(status)
	var effect := node.get_node_or_null(node_name) as Node2D
	if active:
		if effect == null:
			var new_effect := scene.instantiate() as Node2D
			if new_effect == null:
				return
			new_effect.name = node_name
			new_effect.z_index = effect_z_index
			node.add_child(new_effect)
		return
	if effect == null:
		return
	# Renomear ANTES de apagar: extinguish() ainda leva um tempo pra terminar
	# de desbotar, e sem isso um status novo aplicado nesse meio-tempo
	# encontraria o nó velho pelo nome e acharia que o efeito já está de pé.
	effect.name = node_name + "Apagando"
	effect.extinguish()


## Poeira grudada em quem a Caverna do Orc está arrastando pra dentro — pedido do…
## ver docs/notas/troops__troop_visuals.md#sync-pull-trail
func _sync_pull_trail(node: Node2D, troop: Dictionary) -> void:
	var active := str(troop.get("outro", "")) == "entering_cave"
	var effect := node.get_node_or_null("RastroCaverna") as Node2D
	if active:
		if effect == null:
			var new_effect := game.ORC_CAVE_PULL_TRAIL_SCENE.instantiate() as Node2D
			if new_effect == null:
				return
			new_effect.name = "RastroCaverna"
			new_effect.z_index = -1
			node.add_child(new_effect)
		return
	if effect == null:
		return
	effect.name = "RastroCavernaApagando"
	effect.extinguish()


## Corrente de ar entrando na boca do Slime Chefe enquanto a sucção dura (ver…
## ver docs/notas/troops__troop_visuals.md#slime-suction-node
const SLIME_SUCTION_NODE := "SoproSuccao"
const SLIME_SUCTION_FADE := 0.6

func _sync_slime_suction(node: Node2D, troop: Dictionary) -> void:
	var active := SlimeBossSuction.is_sucking(troop, float(game.animation_clock))
	var effect := node.get_node_or_null(SLIME_SUCTION_NODE) as Node2D
	if active:
		if effect == null:
			var new_effect := game.SLIME_SUCTION_BREATH_SCENE.instantiate() as Node2D
			if new_effect == null:
				return
			new_effect.name = SLIME_SUCTION_NODE
			new_effect.z_index = 1
			node.add_child(new_effect)
			effect = new_effect
		# Lado + posição da boca, reescritos TODO frame: `scale.x` negativo espelha a…
		# ver docs/notas/troops__troop_visuals.md#direction
		var direction := 1.0 if str(troop.get("team", "")) == "blue" else -1.0
		var offset: Vector2 = SlimeBossSuction.TUNING.mouth_offset
		effect.position = Vector2(offset.x * direction, offset.y)
		effect.scale = Vector2(direction, 1.0)
		return
	if effect == null:
		return
	# Renomeia antes de apagar pelo mesmo motivo de _sync_status_effect: uma
	# sucção nova nesse meio-tempo acharia o nó velho pelo nome e concluiria
	# que o efeito já está de pé.
	effect.name = SLIME_SUCTION_NODE + "Apagando"
	for child in effect.get_children():
		var particles := child as CPUParticles2D
		if particles != null:
			particles.emitting = false
	var fade := effect.create_tween()
	fade.tween_interval(SLIME_SUCTION_FADE)
	fade.tween_callback(effect.queue_free)


## A BOCA ABERTA (pedido do usuário 2026-09-05: "quando ele for atacar, bater no…
## ver docs/notas/troops__troop_visuals.md#slime-suction-frame
func _slime_suction_frame(sprite: AnimatedSprite2D, troop: Dictionary) -> void:
	if not SlimeBossSuction.is_sucking(troop, float(game.animation_clock)):
		return
	var tuning := SlimeBossSuction.TUNING
	sprite.pause()
	var step := int(float(game.animation_clock) / maxf(tuning.mouth_flap_interval, 0.01))
	var wanted := tuning.mouth_frame_b if step % 2 == 1 else tuning.mouth_frame_a
	# A animação pode ter menos quadros que o configurado (arte trocada) — sem
	# o teto, o frame ficaria fora do clipe e o sprite sumiria.
	var frame_count := sprite.sprite_frames.get_frame_count(sprite.animation)
	sprite.frame = clampi(wanted, 0, maxi(frame_count - 1, 0))


## Irmão do _sync_pull_trail acima, mesmo gatilho (troop.outro == "entering_cave")…
## ver docs/notas/troops__troop_visuals.md#sync-cave-tether
func _sync_cave_tether(node: Node2D, troop: Dictionary) -> void:
	# Se sobrou uma corrente pendurada de antes de desligar, tira ela.
	var effect := node.get_node_or_null("TetherCaverna") as Node2D
	if effect != null:
		effect.name = "TetherCavernaApagando"
		effect.call("extinguish")

## Aura de Brasa do Lich (ver "ember_aura_level" em troop_registry.gd): a LichFireAura…
## ver docs/notas/troops__troop_visuals.md#sync-lich-ember-aura
func _sync_lich_ember_aura(node: Node2D, troop: Dictionary) -> void:
	var aura := node.get_node_or_null("LichFireAura") as CanvasItem
	if aura == null:
		return
	var min_level := int(ts._troop_stats(troop).get("ember_aura_level", 99))
	var on := int(troop.get("visual_level", 1)) >= min_level
	aura.visible = on
	if on:
		# Sobe o alpha do valor decorativo de cena (~0.24) pra ler como "isto
		# QUEIMA quem encostar", sem estourar de vez.
		aura.modulate.a = 0.6


## Fio do Vínculo de Sangue do Vampiro (ver "blood_bond_level" em troop_registry.gd)…
## ver docs/notas/troops__troop_visuals.md#blood-bond-color
const BLOOD_BOND_COLOR := Color(0.72, 0.09, 0.13, 0.85)
func _sync_blood_bond(node: Node2D, troop: Dictionary) -> void:
	var ally: Variant = troop.get("blood_bond_ally")
	var line: Variant = troop.get("blood_bond_line")
	var has_line: bool = line != null and is_instance_valid(line)
	if ally == null or not (ally is Dictionary) or ts._group_count(ally) <= 0:
		if has_line:
			line.queue_free()
		troop.erase("blood_bond_line")
		return
	if not has_line:
		line = Line2D.new()
		line.width = 1.5
		line.default_color = BLOOD_BOND_COLOR
		line.z_index = 1
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		game.add_child(line)
		troop["blood_bond_line"] = line
	var from := ts._troop_world_position(troop)
	var to := ts._troop_world_position(ally)
	line.points = PackedVector2Array([from, from.lerp(to, 0.5) + Vector2(0.0, -3.0), to])


## Repassa o STACK atual da queimadura (1-3, ver BURN_MAX_STACKS em troop_combat.gd)…
## ver docs/notas/troops__troop_visuals.md#sync-burn-stack
func _sync_burn_stack(node: Node2D, status_entries: Dictionary) -> void:
	var effect := node.get_node_or_null("EfeitoQueimando")
	if effect == null or not effect.has_method("set_stack"):
		return
	var entry: Dictionary = status_entries.get(TroopCombat.BURN_STATUS, {})
	if entry.is_empty():
		return
	effect.call("set_stack", int(entry.get("stacks", 1)))


## --- Eco da fúria ------------------------------------------------------- Ver…
## ver docs/notas/troops__troop_visuals.md#fury-echo-script
const FURY_ECHO_SCRIPT := preload("res://scenes/effects/fury_echo.gd")
## Só a partir daqui o eco liga.
## ver docs/notas/troops__troop_visuals.md#fury-echo-min-stacks
const FURY_ECHO_MIN_STACKS := 3
## Espaçamento entre um eco e o seguinte. Perto do intervalo de um frame de
## sprite (1/12s): mais junto vira mancha sólida, mais espaçado vira
## piscada em vez de rastro.
const FURY_ECHO_INTERVAL := 0.075


func _sync_fury_echo(node: Node2D, troop: Dictionary, sprite: AnimatedSprite2D, fury_stacks: int, attacking: bool) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if fury_stacks < FURY_ECHO_MIN_STACKS:
		return
	# Só durante o golpe. Um orc furioso parado cuspindo eco em cima de si
	# mesmo lê como bug de renderização, não como velocidade — o rastro só
	# significa alguma coisa quando existe movimento pra ele deixar pra trás.
	if not attacking:
		return
	var now: float = game.animation_clock
	if now < float(troop.get("fury_echo_at", 0.0)):
		return
	troop["fury_echo_at"] = now + FURY_ECHO_INTERVAL
	_spawn_fury_echo(node, troop, sprite)


## Copia o frame que o corpo está mostrando AGORA num Sprite2D solto e solta ele no…
## ver docs/notas/troops__troop_visuals.md#spawn-fury-echo
func _spawn_fury_echo(node: Node2D, troop: Dictionary, sprite: AnimatedSprite2D) -> void:
	if not sprite.sprite_frames.has_animation(sprite.animation):
		return
	var frame_index: int = mini(sprite.frame, sprite.sprite_frames.get_frame_count(sprite.animation) - 1)
	if frame_index < 0:
		return
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, frame_index)
	if texture == null:
		return
	var echo := Sprite2D.new()
	echo.set_script(FURY_ECHO_SCRIPT)
	echo.texture = texture
	echo.flip_h = sprite.flip_h
	echo.centered = sprite.centered
	echo.offset = sprite.offset
	# Atrás do corpo (que é z=1): o eco é passado, tem que ficar por baixo do
	# presente, senão ele borra o sprite que o jogador está tentando olhar.
	echo.z_index = 0
	game.add_child(echo)
	# global_transform DEPOIS do add_child (antes disso o nó não tem pai e a
	# global não existe), e copiada inteira: pega posição, escala e o flip da
	# tropa de uma vez, sem recalcular nada à mão.
	echo.global_transform = sprite.global_transform
	# Recua no sentido contrário ao avanço do time — azul marcha pro +x,
	# então o rastro dele fica pra esquerda, e o vermelho o espelho disso.
	echo.call("start", -1.0 if str(troop.get("team", "")) == "blue" else 1.0)


## Repassa o stack de FÚRIA (1-6, ver FURY_MAX_STACKS em troop_combat.gd) pro efeito…
## ver docs/notas/troops__troop_visuals.md#sync-fury-stack
func _sync_fury_stack(node: Node2D, status_entries: Dictionary) -> void:
	var effect := node.get_node_or_null("EfeitoFuria")
	if effect == null or not effect.has_method("set_stack"):
		return
	var entry: Dictionary = status_entries.get(TroopCombat.FURY_STATUS, {})
	if entry.is_empty():
		return
	var stacks := int(entry.get("stacks", 1))
	effect.call("set_stack", clampi((stacks + 1) / 2, 1, 3))


## Quadro do spritesheet pra tropa desenhada por _draw (tipo sem cena
## própria, ver render_troops.gd). Era por membro do pelotão; hoje é um só.
func _troop_frame(troop: Dictionary, animation: String) -> int:
	var character_type := str(troop.type)
	var frame_count := _animation_frame_count(character_type, animation)
	if animation == "walk" or animation == "run":
		# Calculado direto do relógio (2026-09-02, era um contador…
		# ver docs/notas/troops__troop_visuals.md#base-frame
		var base_frame := int(floor(float(game.animation_clock) * game.SPRITE_FPS * ts._troop_animation_speed(troop))) + int(troop.get("visual_phase", 0))
		return int(posmod(float(base_frame), float(frame_count)))
	if animation == "attack" or animation == "run_attack":
		var elapsed := maxf(game.animation_clock - float(troop.get("attack_started", game.animation_clock)), 0.0)
		# Mesma aceleração da fúria que o corpo de cena aplica no speed_scale (ver…
		# ver docs/notas/troops__troop_visuals.md#bloco-52
		return mini(int(floor(elapsed * game.SPRITE_FPS * ts._troop_attack_anim_speed(troop))), frame_count - 1)
	if animation == "idle":
		var elapsed: float = game.animation_clock + float(troop.get("visual_phase", 0)) / game.SPRITE_FPS
		return int(posmod(floor(elapsed * game.SPRITE_FPS * ts._troop_animation_speed(troop)), float(frame_count)))
	return -1


## Fica AQUI, e não no MatchRenderer, porque quem pergunta isso não é só o
## desenho: ts._update_troop_visual_node (nó de cena de verdade, logo acima)
## também usa pra escolher a animação do sprite.

func _troop_is_attacking(troop: Dictionary) -> bool:
	var started := float(troop.get("attack_started", -1.0))
	# Dividido pela velocidade da fúria pelo mesmo motivo de…
	# ver docs/notas/troops__troop_visuals.md#bloco-53
	return started >= 0.0 and game.animation_clock - started < _animation_duration(str(troop.type), "attack") / ts._troop_attack_anim_speed(troop)


## Reação de hurt em golpes diretos grandes — duração curta e fixa…
## ver docs/notas/troops__troop_visuals.md#troop-is-hurt
func _troop_is_hurt(troop: Dictionary) -> bool:
	var started := float(troop.get("hurt_started", -1.0))
	if started < 0.0:
		return false
	return game.animation_clock - started < 0.28


func _should_flip_side_sprite(_character_type: String, team: String) -> bool:
	# A linha lateral usada pelos espadachins também olha para a esquerda.
	# Azul avança para a direita; vermelho usa a orientação original do pack.
	return team == "blue"


func _animation_frame_count(raw_character_type: String, animation: String) -> int:
	var character_type := _troop_render_alias(raw_character_type)
	if game.HERO_AVATAR_ART.has(character_type):
		return int(game.HERO_AVATAR_ART[character_type]["frames"].get(animation, 1))
	if character_type == "swordsman":
		return 12 if animation == "idle" else 6 if animation == "walk" else 8 if animation == "run" or animation == "attack" or animation == "run_attack" else 7 if animation == "death" else 1
	if animation == "idle":
		return 12 if character_type == "beholder" or character_type == "arcane_beholder" else 4
	if animation == "walk":
		return 8 if character_type == "beholder" or character_type == "arcane_beholder" else 6
	if animation == "run":
		return 8
	if animation == "attack" or animation == "run_attack":
		return 12 if character_type == "vampire" or character_type == "beholder" or character_type == "arcane_beholder" else 8 if character_type == "orc" else 9
	if animation == "death":
		return 11 if character_type == "vampire" else 9 if character_type == "beholder" or character_type == "arcane_beholder" else 8 if character_type == "orc" else 6
	return 1


func _animation_duration(character_type: String, animation: String) -> float:
	return float(_animation_frame_count(character_type, animation)) / game.SPRITE_FPS


## Recuo de FILEIRA por nível de pelotão (2026-08-25, pedido do usuário: "nv1 na…
## ver docs/notas/troops__troop_visuals.md#level-rank-setback
const LEVEL_RANK_SETBACK := {
	1: 0.0,
	2: 7.0,
	3: 14.0,
}
## Um pingo pra cima junto com o recuo: só o afastamento horizontal ainda
## deixava o pelotão de trás exatamente na linha de pé do da frente, e os
## sprites se cobriam de novo quando o combate empurrava os dois pro mesmo x.
const LEVEL_RANK_LIFT := 3.0

## Recuo do pelotão pela sua fileira (ver LEVEL_RANK_SETBACK): "atrás" é
## sempre na direção do PRÓPRIO núcleo — azul marcha pro +x, então o azul
## recua pro -x, e o vermelho pro lado oposto.
func _level_rank_offset(troop: Dictionary) -> Vector2:
	var setback := float(LEVEL_RANK_SETBACK.get(int(troop.get("visual_level", 1)), 0.0))
	if is_zero_approx(setback):
		return Vector2.ZERO
	var back_direction := -1.0 if str(troop.get("team", "blue")) == "blue" else 1.0
	var rank := float(int(troop.get("visual_level", 1)) - 1)
	return Vector2(setback * back_direction, -rank * LEVEL_RANK_LIFT)

## Recuo por ARQUÉTIPO, somado ao recuo por nível (LEVEL_RANK_SETBACK acima).
## ver docs/notas/troops__troop_visuals.md#slot-rank-setback
const SLOT_RANK_SETBACK := {
	"melee_base": 0.0,
	"melee_especial": 6.0,
}

func _slot_rank_offset(troop: Dictionary) -> Vector2:
	var setback := float(SLOT_RANK_SETBACK.get(ts._troop_slot_of_type(str(troop.get("type", ""))), 0.0))
	if is_zero_approx(setback):
		return Vector2.ZERO
	var back_direction := -1.0 if str(troop.get("team", "blue")) == "blue" else 1.0
	return Vector2(setback * back_direction, -2.0)

func _group_formation_offset(troop: Dictionary) -> Vector2:
	# A separação visual é fixa por tipo, nunca recalculada pela composição do
	# combate. Esqueleto e Espadachim podem ocupar a mesma célula lógica sem se
	# sobrepor, mas também sem saltar de posição durante a marcha.
	var rank := _level_rank_offset(troop) + _slot_rank_offset(troop)
	match troop.get("type", "skeleton"):
		"skeleton":
			return Vector2(0.0, -5.0) + rank
		"swordsman":
			return Vector2(0.0, 5.0) + rank
		_:
			return rank


func _troop_render_alias(character_type: String) -> String:
	return str(game.TROOP_TYPES.get(character_type, {}).get("render_as", character_type))


## Quanto a tropa precisa ter andado no frame pra contar como MARCHANDO.
## ver docs/notas/troops__troop_visuals.md#march-still-epsilon
const MARCH_STILL_EPSILON := 0.0015

## Quantos quadros PARADOS seguidos pra realmente contar como idle (ver…
## ver docs/notas/troops__troop_visuals.md#march-still-frames
const MARCH_STILL_FRAMES := 4

## Andou desde o ultimo frame?
## ver docs/notas/troops__troop_visuals.md#refresh-marching
func _refresh_marching(troop: Dictionary) -> bool:
	# CLIENTE ONLINE: quem responde isto é o HOST (ver NetMatch._reconcile_troops /…
	# ver docs/notas/troops__troop_visuals.md#bloco-60
	if troop.has("_net_marching"):
		return bool(troop["_net_marching"])
	# CORREDOR da faixa (ver TroopRunnerRoute): a subida e a descida dele são
	# VERTICAIS com x parado, e a altura não mora em wide_offset — sem isto a
	# perna do flanco inteira leria como "parou" e ele subiria em idle.
	var vertical: float = float(troop[TroopRunnerRoute.ROW]) if troop.has(TroopRunnerRoute.ROW) \
			else float(troop.get("wide_offset", 0.5))
	var current := Vector2(float(troop.x), vertical)
	var had_previous: bool = troop.has("march_last_x")
	var previous := Vector2(float(troop.get("march_last_x", current.x)), float(troop.get("march_last_offset", current.y)))
	troop["march_last_x"] = current.x
	troop["march_last_offset"] = current.y
	if not had_previous:
		troop["march_still_frames"] = 0
		return true
	var moved := current.distance_squared_to(previous) > MARCH_STILL_EPSILON * MARCH_STILL_EPSILON
	if moved:
		troop["march_still_frames"] = 0
		return true
	# So conta como idle depois de MARCH_STILL_FRAMES quadros parados SEGUIDOS
	# (ver a constante acima) — um unico quadro de jitter nao derruba a walk.
	var still_frames: int = int(troop.get("march_still_frames", 0)) + 1
	troop["march_still_frames"] = still_frames
	return still_frames < MARCH_STILL_FRAMES

## Quantos quadros o resultado de ts._troop_is_blocked precisa DISCORDAR do estado…
## ver docs/notas/troops__troop_visuals.md#blocked-visual-confirm-frames
const BLOCKED_VISUAL_CONFIRM_FRAMES := 2
## A decisão de bloqueio é só visual (não controla movimento/combate) e procura
## entre as tropas. Dez leituras/s são suficientes para trocar a pose sem
## repetir a varredura quadrática em todos os quadros.
const BLOCKED_VISUAL_REFRESH_SECONDS := 0.1

## 2026-09-02 (achado pelo usuário: "os heróis piscam idle/attack virado pra baixo por…
## ver docs/notas/troops__troop_visuals.md#refresh-blocked-visual
func _refresh_blocked_visual(troop: Dictionary) -> bool:
	var now := float(game.animation_clock)
	if now < float(troop.get("blocked_visual_next_refresh", -1.0)):
		return bool(troop.get("blocked_visual_confirmed", troop.get("blocked_visual", false)))
	# Fase estável por tropa: espalha as consultas pelos 100 ms em vez de
	# concentrar o exército inteiro no mesmo quadro.
	troop["blocked_visual_next_refresh"] = TroopAttackStagger.next_scan_at(now, troop, BLOCKED_VISUAL_REFRESH_SECONDS, "blocked_visual")
	var raw := ts._troop_is_blocked(troop)
	var confirmed: bool = bool(troop.get("blocked_visual_confirmed", raw))
	if raw == confirmed:
		troop["blocked_visual_pending"] = 0
		return confirmed
	var pending: int = int(troop.get("blocked_visual_pending", 0)) + 1
	if pending >= BLOCKED_VISUAL_CONFIRM_FRAMES:
		confirmed = raw
		pending = 0
	troop["blocked_visual_pending"] = pending
	troop["blocked_visual_confirmed"] = confirmed
	return confirmed


func _blocked_visual_cached(troop: Dictionary) -> bool:
	# `Dictionary.get(key, fallback)` avalia o fallback antes da chamada. Não
	# usar ts._troop_is_blocked como segundo argumento: ele varre as tropas e
	# seria executado para cada sprite mesmo quando blocked_visual já existe.
	if troop.has("blocked_visual"):
		return bool(troop["blocked_visual"])
	return ts._troop_is_blocked(troop)



## O PLANO DE ANIMAÇÃO do grupo: qual clipe, pra que lado, e se é de trás pra
## frente. É a conta mais caras deste arquivo e a resposta só muda quando a
## tropa TROCA DE ESTADO — por isso ela é espaçada em vez de refeita por
## quadro, por corpo. O `next_scan_at` do TroopAttackStagger espalha as tropas
## entre os quadros, então o custo não volta todo de uma vez.
##
## DUAS EXCEÇÕES refazem NA HORA, sem esperar o prazo: começar a bater e
## tomar dano. São elas que dão peso na porrada — um clipe de golpe entrando
## 100 ms atrasado é exatamente o que o jogador sente.
## ver docs/notas/troops__troop_visuals.md#decisao-de-animacao
func _animation_plan(troop: Dictionary, sprite: AnimatedSprite2D, attacking: bool) -> Dictionary:
	var hurt: bool = _troop_is_hurt(troop)
	var marching: bool = bool(troop.get("marching", true))
	var cached: Variant = troop.get(ANIM_PLAN_KEY, null)
	var hz: float = float(VISUAL_TUNING.decisao_animacao_hz)
	if cached is Dictionary and hz > 0.0 \
			and bool(troop.get(ANIM_PLAN_ATTACKING_KEY, false)) == attacking \
			and bool(troop.get(ANIM_PLAN_HURT_KEY, false)) == hurt \
			and bool(troop.get(ANIM_PLAN_MARCHING_KEY, false)) == marching \
			and float(game.animation_clock) < float(troop.get(ANIM_PLAN_NEXT_KEY, -1.0)):
		return cached
	var plan: Dictionary = _decide_animation(troop, sprite, attacking)
	troop[ANIM_PLAN_KEY] = plan
	troop[ANIM_PLAN_ATTACKING_KEY] = attacking
	troop[ANIM_PLAN_HURT_KEY] = hurt
	troop[ANIM_PLAN_MARCHING_KEY] = marching
	if hz > 0.0:
		troop[ANIM_PLAN_NEXT_KEY] = TroopAttackStagger.next_scan_at(
			float(game.animation_clock), troop, 1.0 / hz, "anim_plan")
	return plan


## A cadeia inteira que decide o clipe. Só é chamada por `_animation_plan`.
func _decide_animation(troop: Dictionary, sprite: AnimatedSprite2D, attacking: bool) -> Dictionary:
	var reviving := str(troop.get("intro", "")) in ["reviving", "reanim"]
	# Andou de verdade neste frame? Calculado uma vez por tropa la em
	# _sync_troop_visuals (ver _refresh_marching / MARCH_STILL_EPSILON).
	var marching: bool = bool(troop.get("marching", true))
	var animation := "run" if str(troop.get("variant_animation_mode", "")) == "run_attack" and marching else "walk"
	var facing := "side"
	if str(troop.get("outro", "")) == "charging":
		# Esqueleto do Caixão elite do vampiro correndo até o alvo (ver…
		# ver docs/notas/troops__troop_visuals.md#bloco-16
		animation = "run"
		# Direção do rumo teleguiado deste quadro (outro_from_*/outro_target_*, ver…
		# ver docs/notas/troops__troop_visuals.md#charge-dx
		var charge_dx := float(troop.get("outro_target_x", troop.x)) - float(troop.get("outro_from_x", troop.x))
		var charge_dy := float(troop.get("outro_target_lane", troop.lane)) - float(troop.get("outro_from_lane", troop.lane))
		if absf(charge_dy) > absf(charge_dx):
			facing = "down" if charge_dy > 0.0 else "up"
	elif str(troop.get("outro", "")) == "entering_cave":
		# Puxão da Entrada da Caverna (ver _orc_cave_pull_one em orc_tower.gd) —
		# mesma ideia do ramo "charging" acima: caminha de verdade, virada pela
		# rota de origem->boca, em vez de cair em "hurt"/"idle" parado.
		# ver docs/notas/troops__troop_visuals.md#entering-cave
		animation = "walk"
		var pull_dx := float(troop.get("outro_target_x", troop.x)) - float(troop.get("outro_from_x", troop.x))
		var pull_dy := float(troop.get("outro_target_lane", troop.lane)) - float(troop.get("outro_from_lane", troop.lane))
		if absf(pull_dy) > absf(pull_dx):
			facing = "down" if pull_dy > 0.0 else "up"
	elif reviving:
		# Chamado dos Mortos (ver game.tower_system._vampire_grave_fire): "reviver" é a
		# animação de morte tocando DE TRÁS PRA FRENTE (sprite.play_backwards
		# logo abaixo), sempre de frente pro tabuleiro.
		animation = "death"
		facing = "down"
	elif str(troop.get("intro", "")) == "walking_in":
		# Zumbi da lápide subindo/descendo até a lane (ver ts._move_troops): usa walk_up…
		# ver docs/notas/troops__troop_visuals.md#bloco-18
		animation = "walk"
		var from_lane := float(troop.get("intro_walk_from_lane", troop.lane))
		var to_lane := float(troop.get("intro_target_lane", troop.lane))
		facing = "up" if to_lane < from_lane - 0.01 else "down"
	elif bool(troop.get("casting", false)):
		# Lich conjurando (ver "cast_duration" em troop_registry.gd) — toca
		# casting_*_lvl* em vez de idle/attack até o golpe sair de verdade
		# (ver ts._resolve_pending_casts). Pedido do usuário 2026-08-22.
		animation = "casting"
		facing = str(troop.get("attack_facing", "side"))
	elif bool(troop.get("imp_flying", false)):
		# Diabrete nível 3 voando pro ataque (ver "imp_flying" em troop_combat.gd) — toca…
		# ver docs/notas/troops__troop_visuals.md#bloco-19
		animation = "voando"
		facing = str(troop.get("attack_facing", "side"))
	elif str(troop.get("type", "")) == "orc_hunter" and ts._hunter_is_recovering(troop):
		# Caçador Orc voltando da investida pro lugar de origem (2026-09-04, ver…
		# ver docs/notas/troops__troop_visuals.md#bloco-20
		animation = "walk"
		facing = str(troop.get("attack_facing", "side"))
	elif SlimeBossSuction.is_sucking(troop, float(game.animation_clock)):
		# Slime Chefe sugando (ver slime_boss_suction.gd): usa o clipe de ATAQUE, mas ele não…
		# ver docs/notas/troops__troop_visuals.md#bloco-21
		animation = "attack"
		facing = str(troop.get("attack_facing", "side"))
	elif TroopHitStop.frozen(troop, float(game.animation_clock)):
		# HIT STOP (2026-09-11): a pose de dor vence até o golpe em andamento —
		# o congelamento só lê como PANCADA se o sprite parar nela (o pause vem
		# junto do "preso", mais abaixo).
		animation = "hurt"
	elif _troop_is_hurt(troop) and not marching:
		# Golpes pesados mostram hurt quando a tropa está parada. Marchando,
		# mantém walk/run para a reação visual não esconder que ela segue andando.
		animation = "hurt"
	elif bool(troop.get("cross_lane_support_casting", false)):
		# O Vigia aponta para a faixa vizinha durante todo o gesto de disparo.
		# Caçador Orc usa o ataque parado aqui, não a animação run_attack.
		animation = "attack"
		facing = str(troop.get("support_attack_facing", troop.get("attack_facing", "side")))
	elif attacking:
		# O Caçador Orc usa o clipe parado ao disparar com Ricochete.
		# ver docs/notas/troops__troop_visuals.md#ricochet-stationary-shot
		var default_attack_animation := "run_attack" if str(troop.get("type", "")) == "orc_hunter" and not bool(troop.get("variant_ricochet", false)) else "attack"
		animation = str(troop.get("variant_animation_mode", "")) if str(troop.get("variant_animation_mode", "")) != "" else default_attack_animation
		# Penitência cheia (ver monk_penance.gd): o soco gigante tem clipe próprio.
		if animation == "attack" and MonkPenance.big_swing(troop):
			animation = "attack_big"
		facing = str(troop.get("attack_facing", "side"))
	elif _blocked_visual_cached(troop):
		# Parada encarando o inimigo: o idle olha pra ELE, não pro rumo da marcha…
		# ver docs/notas/troops__troop_visuals.md#bloco-24
		animation = "idle"
		var facing_enemy := ts._blocking_enemy(troop)
		if not facing_enemy.is_empty():
			facing = ts._troop_attack_facing(troop, facing_enemy)
	elif not marching:
		# PAROU, mas nao por briga: o caso classico e o elite esperando o porrada abrir a…
		# ver docs/notas/troops__troop_visuals.md#bloco-25
		animation = "idle"
	elif TroopRunnerRoute.is_runner(troop):
		# CORREDOR da faixa de virada (2026-09-13, ver TroopRunnerRoute): 1,5x a
		# marcha, e o clipe tem que dizer isso. Fica no FIM da cadeia de
		# propósito — brigar, apanhar e parar continuam vencendo a corrida.
		animation = "run"
		facing = TroopRunnerRoute.facing(game, troop)
	# Decapitação do Vampiro (ver TroopAbilities._decapitate_vampire): a cabeça- drone e…
	# ver docs/notas/troops__troop_visuals.md#decap-part
	var decap_part := ""
	match str(troop.get("type", "")):
		"vampire_head":
			decap_part = "head"
		"vampire_body":
			decap_part = "body"
	# As cenas registram hurt_<direção>_lvl<nível> no SpriteFrames. Garante esses
	# clipes também em cenas antigas antes da busca, sem deixar o resolver cair
	# por acidente na primeira animação cadastrada.
	TroopHurtArtScript.ensure(sprite.sprite_frames, str(troop.type))
	var wanted_animation: String
	if decap_part != "":
		wanted_animation = "%s_%s_lvl3" % [decap_part, facing]
		if not sprite.sprite_frames.has_animation(wanted_animation):
			wanted_animation = "%s_side_lvl3" % decap_part
		if not sprite.sprite_frames.has_animation(wanted_animation):
			wanted_animation = "default" if sprite.sprite_frames.has_animation("default") else sprite.sprite_frames.get_animation_names()[0]
	elif animation == "voando":
		# Voo do Diabrete (ver IMP_VOANDO_ANIMATION_BY_FACING abaixo, pedido do usuário…
		# ver docs/notas/troops__troop_visuals.md#bloco-27
		wanted_animation = str(IMP_VOANDO_ANIMATION_BY_FACING.get(facing, "voando_side"))
		if not sprite.sprite_frames.has_animation(wanted_animation):
			wanted_animation = "default" if sprite.sprite_frames.has_animation("default") else sprite.sprite_frames.get_animation_names()[0]
	else:
		# As 8 cenas de TroopArt.TROOP_TYPE_BODY_PATHS têm nível dentro…
		# ver docs/notas/troops__troop_visuals.md#base-animation
		var base_animation := "%s_%s" % [animation, facing]
		var level := clampi(int(troop.get("visual_level", 1)), 1, 3)
		var leveled_animation := "%s_lvl%d" % [base_animation, level]
		wanted_animation = base_animation
		if sprite.sprite_frames.has_animation(leveled_animation):
			wanted_animation = leveled_animation
		elif not sprite.sprite_frames.has_animation(base_animation):
			if animation == "attack_big":
				# Nível sem o soco gigante desenhado cai no soco comum.
				for fallback in ["attack_%s_lvl%d" % [facing, level], "attack_%s" % facing, "attack_side"]:
					if sprite.sprite_frames.has_animation(fallback):
						wanted_animation = fallback
						break
			if animation == "run" or animation == "run_attack":
				# Nem toda cena de tropa traz sheet de corrida. Cair no
				# "default" aqui escolheria um ATAQUE por ordem de cadastro —
				# melhor o corredor andar rápido no clipe de marcha.
				var fallbacks := ["walk_%s" % facing, "walk_side"]
				if animation == "run_attack":
					fallbacks = ["attack_%s" % facing, "attack_side", "run_%s" % facing, "run_side"]
				for fallback in fallbacks:
					if sprite.sprite_frames.has_animation(fallback):
						wanted_animation = fallback
						break
			if animation == "hurt":
				# A Cria de Slime não tem sheet Hurt no pacote original. Para ela,
				# manter idle é seguro; nunca deixar
				# um fallback de dano escolher um ataque por ordem de cadastro.
				var hurt_fallbacks := ["idle_%s" % facing, "idle_side", "idle_down"]
				wanted_animation = ""
				for fallback in hurt_fallbacks:
					if sprite.sprite_frames.has_animation(fallback):
						wanted_animation = fallback
						break
			if wanted_animation.is_empty():
				# Cenas mais simples caem aqui — toca o que tiver em vez de
				# travar sem animação nenhuma.
				wanted_animation = "default" if sprite.sprite_frames.has_animation("default") else sprite.sprite_frames.get_animation_names()[0]
	return {
		"animation": animation,
		"facing": facing,
		"wanted_animation": wanted_animation,
		"reviving": reviving,
	}
