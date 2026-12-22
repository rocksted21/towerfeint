extends Node2D
## projectile_spear.gd — só o TEATRO da lança do Caçador Orc no ar (pedido do
## usuário 2026-08-31 original: "dar vida ao movimento"; refeito 2026-09-03
## depois da queixa "às vezes bate com o cabo em vez da ponta, parece
## fraco"); 2026-09-04, 2ª correção depois da queixa "a spear tá sendo
## atacada de lado... é pra ser reto": a versão de 2026-09-03 escrevia
## ver docs/notas/troops__projectile_spear.md#cabecalho
const TUNING: ProjectileSpearTuning = preload("res://tuning/projectile_spear_tuning.tres")
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")

## Fade rápido quando uma lança NOVA toma a vaga desta no mesmo alvo (ver
## retire_now() abaixo) — bem mais curto que embed_fade_duration porque
## aqui é só "sair da frente", não o desbotar natural de fim de vida.
const RETIRE_FADE_DURATION := 0.1

var _art: Node2D
var _art_tip_in_art_local := Vector2.ZERO
var _tip_marker_in_root_local := Vector2.ZERO
var _has_art_tip_marker := false
var _elapsed := 0.0
var _embedding := false
var _embed_target: Dictionary = {}
var _embed_ts: TroopSystem = null
## Vetor MUNDIAL fixo de root -> ponta, capturado no impacto — fixo porque a rotação…
## ver docs/notas/troops__projectile_spear.md#tip-offset-from-root
var _tip_offset_from_root := Vector2.ZERO
## Tween do gesto de impacto (esticada/cravada/travadinha/desbotar) — guardado
## só pra retire_now() poder cortá-lo antes de começar o fade próprio dele,
## senão os dois brigariam pelo mesmo "modulate:a".
var _impact_tween: Tween

func _ready() -> void:
	for child in get_children():
		if child is AnimatedSprite2D:
			_art = child
			break
	var tip := get_node_or_null("ponta") as Node2D
	if _art != null and tip != null:
		# Converte o Area2D marcado pelo usuário para o espaço local da arte.
		# Assim rotação e esticada acontecem EM TORNO da ponta, sem ela escapar.
		_art_tip_in_art_local = _art.to_local(tip.global_position)
		_tip_marker_in_root_local = tip.position
		_has_art_tip_marker = true
		_pin_art_tip_to_marker()

## Chamado por TroopAbilities._launch_beholder_projectile logo depois de instanciar a…
## ver docs/notas/troops__projectile_spear.md#embed-in-target
func embed_in_target(target_troop: Dictionary, troop_system: TroopSystem) -> void:
	_embed_target = target_troop
	_embed_ts = troop_system

## Posição GLOBAL do ponto que deve encostar no alvo — a "ponta" desenhada
## pelo usuário na cena, ou o pivô do nó raiz se ela não existir.
func _impact_anchor_global_position() -> Vector2:
	var tip := get_node_or_null("ponta") as Node2D
	return tip.global_position if tip != null else global_position

## Compensa a posição do sprite para manter a ponta desenhada sobre o Area2D
## "ponta" enquanto a arte gira ou estica.
func _pin_art_tip_to_marker() -> void:
	if _art == null or not _has_art_tip_marker:
		return
	var scaled_tip := Vector2(
		_art_tip_in_art_local.x * _art.scale.x,
		_art_tip_in_art_local.y * _art.scale.y,
	)
	_art.position = _tip_marker_in_root_local - scaled_tip.rotated(_art.rotation)

## O alvo do combate representa um pelotão; sua posição lógica pode não ser
## a origem de nenhum sprite. Para cravar na origem (0, 0) de um inimigo visível,
## usa o primeiro corpo visual disponível e cai na posição lógica se não houver corpo.
func _embed_target_global_position() -> Vector2:
	var visual_nodes: Array = _embed_target.get("visual_nodes", [])
	for visual in visual_nodes:
		if not is_instance_valid(visual):
			continue
		var body := visual as Node2D
		if body != null:
			return body.global_position
	return _embed_ts._troop_world_position(_embed_target)

func _process(delta: float) -> void:
	if _art == null:
		return
	_elapsed += delta
	if _embedding:
		_follow_embed_target()
		_pin_art_tip_to_marker()
		return
	# Ponta sempre pra frente (art_forward_offset_rad de base — a arte é desenhada com a…
	# ver docs/notas/troops__projectile_spear.md#bloco-4
	_art.rotation = TUNING.art_forward_offset_rad + TUNING.wobble_amplitude_rad * sin(_elapsed * TUNING.wobble_frequency_hz * TAU)
	_pin_art_tip_to_marker()

## Reaplica, TODO frame, a posição ATUAL do alvo — é isto que faz a lança "andar…
## ver docs/notas/troops__projectile_spear.md#follow-embed-target
func _follow_embed_target() -> void:
	if _embed_target.is_empty() or _embed_ts == null:
		return
	if _embed_ts.combat._group_count(_embed_target) <= 0:
		# Alvo morreu/sumiu depois de cravado: para de tentar seguir e fica
		# parada onde já estava (último lugar em que ele foi visto).
		_embed_target = {}
		return
	# O vetor foi medido em coordenadas globais; escrever global_position evita
	# misturar o espaço do pai com o ponto (0, 0) do corpo inimigo.
	global_position = _embed_target_global_position() - _tip_offset_from_root

## Chegada — TroopAbilities._launch_beholder_projectile chama isto no lugar do sumiço…
## ver docs/notas/troops__projectile_spear.md#embedded-z-index
const EMBEDDED_Z_INDEX := PROJECTILE_VISUAL_DEPTH.PROJECTILE_Z_INDEX

## z do VOO — permanece abaixo dos corpos e dos heróis, inclusive ao cravar.
## ver docs/notas/troops__projectile_spear.md#flight-z-index
var flight_z_index := EMBEDDED_Z_INDEX

func play_impact() -> void:
	_embedding = true
	PROJECTILE_VISUAL_DEPTH.set_below_actors(self)
	if not _embed_target.is_empty() and _embed_ts != null:
		# Vetor root->ponta AGORA — fixo dali pra frente, porque a rotação do nó raiz não…
		# ver docs/notas/troops__projectile_spear.md#bloco-7
		_tip_offset_from_root = _impact_anchor_global_position() - global_position
		# Corrige também o quadro de chegada: se o golpe matar o último membro,
		# a lança ainda termina cravada no corpo, só não continua seguindo-o.
		global_position = _embed_target_global_position() - _tip_offset_from_root
		# Só 1 lança cravada por alvo (ver TroopAbilities._claim_spear_slot):
		# se este alvo já tinha o teto de lanças cravadas, a mais antiga
		# aposenta (retire_now()) agora, antes desta aceitar a vaga.
		if _embed_ts.combat._group_count(_embed_target) > 0:
			_embed_ts.abilities._claim_spear_slot(_embed_target, self)
			# Trava a ponta no alvo JÁ NESTE FRAME (não espera o próximo _process) — sem isto o…
			# ver docs/notas/troops__projectile_spear.md#bloco-8
			_follow_embed_target()
		else:
			_embed_target = {}
	else:
		_embed_target = {}
	var trail := get_node_or_null("Trail") as CPUParticles2D
	if trail != null:
		trail.emitting = false
	var core := get_node_or_null("Core") as CPUParticles2D
	if core != null:
		core.emitting = true
		core.restart()

	_impact_tween = create_tween()
	var impact := _impact_tween
	# Esticada de impacto: a arte "bate com força" e desincha de volta ao
	# tamanho normal enquanto o resto do gesto (cravada/vibração) já começa.
	if _art != null:
		_art.scale = Vector2(TUNING.impact_stretch_scale, 1.0)
		_pin_art_tip_to_marker()
		impact.tween_method(_apply_embed_stretch, TUNING.impact_stretch_scale, 1.0, TUNING.impact_stretch_duration)
	# Cravada: a lança "finca" e vibra no lugar por um instante — decaindo até parar — em…
	# ver docs/notas/troops__projectile_spear.md#bloco-9
	impact.parallel().tween_method(_apply_embed_shake, 1.0, 0.0, TUNING.embed_hold_duration)
	impact.tween_callback(func() -> void:
		if _art != null:
			_art.rotation = TUNING.art_forward_offset_rad
			_pin_art_tip_to_marker()
	)
	# Fica ali PRESA (seguindo o alvo, ver _follow_embed_target acima) pelo tempo cheio…
	# ver docs/notas/troops__projectile_spear.md#bloco-10
	impact.tween_interval(TUNING.stuck_duration)
	impact.tween_property(self, "modulate:a", 0.0, TUNING.embed_fade_duration)
	impact.tween_callback(queue_free)

func _apply_embed_shake(decay: float) -> void:
	if _art == null:
		return
	_art.rotation = TUNING.art_forward_offset_rad + sin(_elapsed * TUNING.embed_shake_frequency) * TUNING.embed_shake_amplitude_rad * decay
	_elapsed += get_process_delta_time()
	_pin_art_tip_to_marker()

func _apply_embed_stretch(scale_x: float) -> void:
	if _art == null:
		return
	_art.scale = Vector2(scale_x, 1.0)
	_pin_art_tip_to_marker()

## Chamado por TroopAbilities._claim_spear_slot quando uma lança NOVA crava no MESMO…
## ver docs/notas/troops__projectile_spear.md#retire-now
func retire_now() -> void:
	if _impact_tween != null and _impact_tween.is_valid():
		_impact_tween.kill()
	_embedding = false
	_embed_target = {}
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, RETIRE_FADE_DURATION)
	fade.tween_callback(queue_free)
