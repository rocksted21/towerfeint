extends Node2D

## "Onda Gama" do Gnoll de Pedra (ver "splash" em troop_registry.gd,
## _resolve_splash_impact em troop_abilities.gd) — o TERREMOTO que ele solta
## batendo as duas mãos no chão. Referência do usuário (Marvel vs. Capcom,
## hiper do Hulk): uma FILEIRA de placas de terra irrompendo em sequência NUMA
## direção, cada degrau mais alto e mais largo que o anterior, varrendo as
## tropas pra cima uma a uma conforme a crista passa. NÃO é um anel se
## espalhando — a 1ª tentativa foi anel e o usuário rejeitou (guardada à parte
## em GroundSlamEffect_backup.tscn).
##
## Reescrita 2026-08-30 pras LANES LARGAS. Antes a onda só ia pra frente (eixo
## X) num alcance de 2 grids — no campo largo "pegava ninguém". Agora:
##  - viaja num vetor 2D (`direction`): o Gnoll pode mandar a onda pra
##    cima/baixo mirando um inimigo mais alto/baixo na faixa;
##  - alcança ~3.6 grids (cobre o alcance de ataque da tropa especial, 3.0 —
##    ver _troop_attack_reach), então a crista realmente chega em quem levou
##    dano;
##  - crista de 3 placas que abre em LEQUE conforme avança (estreita nos
##    punhos do Gnoll, larga no fim);
##  - cada placa sobe SEMPRE no -Y da tela (gravidade), só o "tombo" dela é
##    que se inclina no sentido da onda (ver `lean` em earth_pillar.gd);
##  - um anel de choque marca o ponto do soco.
##
## Sem dano (quem resolve dano é _resolve_splash_impact) e sem som (o baque já
## toca no início do golpe, ver AudioManager.play_gnoll_slam). Se autodestrói,
## quem instancia não precisa dar queue_free().

const EARTH_PILLAR_SCENE := preload("res://scenes/Projectiles/EarthPillar.tscn")

## ~3.6 grids (CELL = 32.0 em arcane_feint_match.gd). Passa de raspão o alcance
## de ATAQUE do Gnoll de Pedra (_troop_attack_reach = range 2.0 + bônus de
## especial 1.0 = 3.0) pra a crista visualmente ALCANÇAR quem levou dano — era
## 64.0 (2 grids), curto demais desde que as lanes ficaram largas.
const WAVE_MAX_DISTANCE := 116.0
## Mais degraus (era 8 em 64px) pra a crista ficar contínua no alcance maior.
const STEP_COUNT := 11
## Meia-largura da crista NO FIM da onda. Os primeiros degraus saem estreitos
## (leque partindo das mãos do Gnoll) e abrem até isto.
const FRONT_HALF_WIDTH := 20.0
## Intervalo entre o disparo de degraus consecutivos — a cascata "de dentro
## pra fora". _wave_hop_delay (troop_abilities.gd) lê esta const pra sincronizar
## o pulo de cada inimigo com a chegada da placa.
const STEP_STAGGER := 0.035

## Vetor unitário do sentido da onda. Setado por quem instancia ANTES do
## add_child (ver _spawn_gamma_wave_effect em troop_abilities.gd): aponta do
## Gnoll pro inimigo mirado, com o X sempre pro lado inimigo. Fallback pra
## frente do time azul se ninguém setar.
var direction := Vector2.RIGHT

func _ready() -> void:
	direction = direction.normalized()
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT
	add_child(_ShockRing.new())
	for step_index in STEP_COUNT:
		_spawn_step(step_index)
		if step_index < STEP_COUNT - 1:
			await get_tree().create_timer(STEP_STAGGER).timeout
	await get_tree().create_timer(0.7).timeout
	queue_free()

func _spawn_step(step_index: int) -> void:
	var progress := float(step_index + 1) / float(STEP_COUNT)
	var along: float = WAVE_MAX_DISTANCE * progress
	var perp := direction.orthogonal()
	# size_index (1..5, ver earth_pillar.gd) distribuído ao longo dos degraus:
	# a onda "cresce conforme avança", igual à foto de referência do usuário.
	var size_index := clampi(int(ceil(progress * 5.0)), 1, 5)
	# Leque: quase um ponto no começo, FRONT_HALF_WIDTH no fim.
	var half_width: float = FRONT_HALF_WIDTH * progress
	# Só a placa central nos 2 primeiros degraus (o leque ainda "fechado"),
	# trio a partir daí.
	var slots := [-1.0, 0.0, 1.0] if step_index > 1 else [0.0]
	for slot in slots:
		var pillar := EARTH_PILLAR_SCENE.instantiate() as Node2D
		# Placas das pontas um tamanho menores que a do meio.
		pillar.size_index = maxi(size_index - (1 if slot != 0.0 else 0), 1)
		# A placa tomba conforme a onda vai pra cima/baixo (só a componente
		# vertical — uma onda horizontal, indo pra qualquer lado, deixa as
		# placas em pé); as das pontas abrem um tico mais pra fora.
		pillar.lean = direction.y * 0.5 + slot * 0.14
		add_child(pillar)
		pillar.position = direction * along + perp * (half_width * slot)


## Anel de choque desenhado à mão no ponto do soco (mesma ideia do
## ground_slam_shockwave.gd do backup): um arco marrom que estica e some,
## ancora o "aqui começou" antes da crista sair andando. Se autodestrói.
class _ShockRing extends Node2D:
	const LIFETIME := 0.45
	var _t := 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFETIME:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := _t / LIFETIME
		var radius := lerpf(6.0, 36.0, ease(k, 0.35))
		var alpha := (1.0 - k) * 0.5
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(0.42, 0.34, 0.26, alpha), 1.0 + 4.0 * (1.0 - k), true)
