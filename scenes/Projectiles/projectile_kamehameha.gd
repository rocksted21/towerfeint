extends Node2D
## projectile_kamehameha.gd — visual do tiro da Torre Vampire Especial
## (a torre que gera Beholder). O projétil do Núcleo de Runas da especial
## Infernal fica em Projectile_Infernal_Especial.tscn.
##
## kamehameha1 = boca/origem, fica PRESA no ponto de disparo; kamehameha2 =
## corpo, estica pra preencher o vão entre a origem e a ponta; kamehameha3 =
## ponta/cabeça. tower_system._fire_tower_projectile tweena "position" da
## RAIZ desta cena de origem até o alvo — em vez de brigar com esse tween,
## a raiz nasce na origem e a ponta (kamehameha3) fica parada em (0,0)
## local, então ela "é" a raiz. Quem se move de verdade, visualmente, é a
## boca: todo frame sua posição local vira to_local(_source_position), que
## sempre aponta pro ponto fixo de origem dentro do referencial (girado)
## da raiz — o corpo fica esticado entre os dois.
##
## ORDEM DE EXECUÇÃO (bug 2026-08-24, "o feixe sai de um lugar nada a ver"):
## _fire_tower_projectile faz game.add_child(projectile) — que já roda o
## _ready() daqui — e SÓ DEPOIS atribui projectile.position/rotation. Ler
## global_position no _ready() pegava (0,0), o canto do tabuleiro, e o feixe
## esticava do mapa inteiro até o alvo. Por isso a origem é capturada num
## call_deferred: ele roda no fim do mesmo frame, quando position/rotation
## já foram atribuídos e o tween de voo ainda não deu o primeiro passo.
##
## FEIXE SUSTENTADO (2026-08-25, "ele encosta no alvo e some"): em vez de
## morrer na chegada, o feixe FICA no alvo por alguns ticks, estourando uma
## KamehamehaImpact.tscn (partículas) a cada tick. Quem manda nos números é
## infernal_tower.gd — ele chama sustain() logo depois do disparo e agenda os
## ticks de DANO com os mesmos tempos, então visual e dano andam juntos sem
## este script precisar saber nada de tropa/dano (a lógica de jogo continua
## no módulo da torre, aqui só mora o visual).

const FRAME_WIDTH := 16.0
const IMPACT_SCENE := preload("res://scenes/Projectiles/KamehamehaImpact.tscn")
const FADE_OUT_DURATION := 0.18
## Quão rápido a ponta corre atrás do alvo que anda (px/s). Alto de
## propósito: o feixe é um raio contínuo, não um projétil — ele deve GRUDAR
## no alvo, e não parecer que está perseguindo. Serve também pra emendar o
## pequeno vão acumulado durante o voo (o alvo andou enquanto o tiro vinha)
## sem dar um salto seco no frame da chegada.
const TRACK_SPEED := 420.0
## A captura reaplica a faixa comum de projéteis depois da configuração do
## lançamento, mantendo o feixe abaixo de tropas/heróis.
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")

## Preenchidos por sustain(); sem ele o feixe volta ao comportamento antigo
## (um estouro só e some), então a cena continua utilizável por qualquer
## outra torre que não saiba desse combinado.
var _tick_count := 1
var _tick_interval := 0.0
## Devolve a posição atual do alvo (Vector2) ou null quando ele morreu/saiu.
## Quem monta é infernal_tower.gd — assim o feixe segue a tropa que anda sem
## este script precisar conhecer troops/troop_system.
var _target_tracker := Callable()
var _impact_scale := 1.0
## Multiplicador em cima da escala desenhada na cena (mouth/body/tip nascem
## em scale 3.0 — ver Projectile_kamehameha.tscn), pra reusar a MESMA cena
## num feixe menor sem mexer no visual da torre (padrão default 1.0, ver
## sustain() abaixo). Pedido do usuário 2026-08-25: o Beholder Infernal
## (tropa) precisa do mesmo kamehameha, só que do tamanho de uma tropa, não
## do tamanho da torre.
var _beam_scale := 1.0
var _base_mouth_scale := Vector2.ONE
var _base_body_scale := Vector2.ONE
var _base_tip_scale := Vector2.ONE
## Só depois da chegada: durante o voo quem manda na posição é o tween de
## tower_system._fire_tower_projectile, e brigar com ele por "position" no
## mesmo frame daria tranco.
var _tracking := false

var mouth: AnimatedSprite2D
var body: AnimatedSprite2D
var tip: AnimatedSprite2D

var _source_position: Vector2

func _ready() -> void:
	mouth = get_node_or_null("kamehameha1")
	body = get_node_or_null("kamehameha2")
	tip = get_node_or_null("kamehameha3")
	if mouth == null or body == null or tip == null:
		push_warning("projectile_kamehameha.gd: kamehameha1/2/3 não encontrados sob %s — feixe não vai animar." % get_path())
		set_process(false)
		return
	_base_mouth_scale = mouth.scale
	_base_body_scale = body.scale
	_base_tip_scale = tip.scale
	tip.position = Vector2.ZERO
	# Colapsado em cima da ponta até a origem de verdade ser conhecida (ver
	# ORDEM DE EXECUÇÃO acima), pra não piscar um feixe gigante num frame.
	mouth.position = Vector2.ZERO
	body.position = Vector2.ZERO
	body.scale.x = 0.0
	mouth.play("default")
	body.play("default")
	tip.play("default")
	set_process(false)
	_capture_source.call_deferred()

func _capture_source() -> void:
	_source_position = global_position
	PROJECTILE_VISUAL_DEPTH.set_below_actors(self)
	set_process(true)

func _process(delta: float) -> void:
	if _tracking:
		_follow_target(delta)
	var origin_local := to_local(_source_position)
	mouth.position = origin_local
	body.position = origin_local * 0.5
	body.scale.x = origin_local.length() / FRAME_WIDTH

## Cola a ponta no alvo que anda. Além de mover, REGIRA a raiz pra que +X
## continue apontando da origem pra ponta: mouth/body são posicionados no
## eixo X local (ver _process), então sem atualizar a rotação o corpo do
## feixe sairia torto assim que o alvo saísse da linha do disparo.
func _follow_target(delta: float) -> void:
	if not _target_tracker.is_valid():
		return
	var tracked = _target_tracker.call()
	if typeof(tracked) != TYPE_VECTOR2:
		# Alvo morreu ou saiu: para de seguir e termina onde está, em vez de
		# voar de volta pra origem ou pular pra outra tropa.
		_tracking = false
		return
	global_position = global_position.move_toward(tracked, TRACK_SPEED * delta)
	var aim := global_position - _source_position
	if not aim.is_zero_approx():
		rotation = aim.angle()

## Chamado por infernal_tower.gd logo depois do disparo, ANTES do feixe
## chegar: quantos estouros dar no alvo, de quanto em quanto tempo, como
## perguntar onde o alvo está agora (target_tracker, opcional — sem ele o
## feixe fica parado no ponto de chegada, como era antes), e o tamanho dos
## estouros (impact_scale, pedido do usuário 2026-08-25 — a torre evoluída
## deixa a cena de impacto um pouco maior, ver
## VAMPIRE_BEHOLDER_IMPACT_SCALE_BY_LEVEL em infernal_tower.gd).
func sustain(tick_count: int, tick_interval: float, target_tracker := Callable(), impact_scale: float = 1.0, beam_scale: float = 1.0) -> void:
	_tick_count = maxi(tick_count, 1)
	_tick_interval = maxf(tick_interval, 0.0)
	_target_tracker = target_tracker
	_impact_scale = maxf(impact_scale, 0.01)
	_beam_scale = maxf(beam_scale, 0.01)
	if mouth != null:
		mouth.scale = _base_mouth_scale * _beam_scale
		tip.scale = _base_tip_scale * _beam_scale
		body.scale.y = _base_body_scale.y * _beam_scale

## Gancho opt-in que tower_system._fire_tower_projectile chama no lugar do
## queue_free quando o projétil tem este método — aqui ele segura o feixe
## aceso pelos ticks combinados em vez de deixar tudo sumir na chegada.
func play_impact() -> void:
	# A partir daqui o tween de voo acabou e a posição é nossa — pode grudar
	# no alvo (ver _follow_target).
	_tracking = _target_tracker.is_valid()
	_spawn_impact()
	if _tick_count <= 1:
		_fade_out()
		return
	var hold := create_tween()
	for tick in range(1, _tick_count):
		hold.tween_interval(_tick_interval)
		hold.tween_callback(_spawn_impact)
	hold.tween_callback(_fade_out)

func _spawn_impact() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var impact := IMPACT_SCENE.instantiate() as Node2D
	parent.add_child(impact)
	# global_position da RAIZ é a ponta do feixe (kamehameha3 mora em (0,0)).
	impact.global_position = global_position
	impact.scale = Vector2.ONE * _impact_scale

func _fade_out() -> void:
	# _process segue rodando de propósito: o feixe continua colado no alvo
	# enquanto apaga, senão ele se soltaria da tropa bem no último instante.
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE_OUT_DURATION)
	fade.tween_callback(queue_free)
