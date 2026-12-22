extends Node2D
## Rojão do Diabrete (tropa "imp", ver troop_registry.gd) — pedido do
## usuário 2026-08-25: "projéteis: rojão". Não é a bola em arco que a TORRE
## Infernal cospe (Projectile_infernal_alcance.tscn, aquela sobe e cai); esta
## é rasante e SERPENTEIA até o alvo, pra ler como travessura e não como
## tiro certeiro.
##
## Quem chama é o disparo genérico de tropa à distância
## (troop_abilities._launch_beholder_projectile): ele reconhece o método
## `launch_serpentine` e entrega o voo pra cá em vez de tweenar em linha
## reta. Qualquer projétil futuro que queira voo próprio é só ter esse mesmo
## método — não precisa de mais nenhum caso especial lá.
##
## A amplitude do zigue-zague FECHA conforme se aproxima (amplitude *
## (1 - t)): sem isso o rojão chegava de lado no alvo e parecia ter errado.
## E a rotação segue a TANGENTE da curva (o passo real deste frame), não a
## reta origem->alvo — é o que faz o bicho parecer se contorcendo no ar.
##
## `level` é o nível do pelotão que atirou (ver TROOP_LEVEL_STATS em
## troop_registry.gd), entregue por _launch_beholder_projectile. Até agora o
## nível só mexia em vida/ataque — números, nada na tela. Aqui ele mexe no
## GOLPE: o rojão engorda a cada nível e o do nível 3 ganha núcleo branco e
## rastro de brasas, pedido do usuário 2026-08-25 ("queria algo visual que
## mostrasse no atk que o nível 3 é diferenciado").
##
## O nível 3 NÃO muda de cor por modulate: a arte do rojão é laranja, e
## modulate MULTIPLICA — laranja nunca vira branco/roxo por ali. A diferença
## vem de nós de partícula PRÓPRIOS ("Nucleo"/"Brasas", com textura e cor
## deles), que só o nível 3 acende.

## Velocidade do rojão (2026-08-25, dois pedidos em sequência): primeiro
## "metade da velocidade" (mult 2.0), depois mais 40% mais devagar em cima
## disso (÷0.6 = ×1.667). Multiplica o RANGED_PROJECTILE_TRAVEL_TIME que
## _launch_beholder_projectile passa (0.4s -> ~1.33s de voo), em vez de
## mexer naquela constante — ela é COMPARTILHADA por todos os projéteis do
## jogo (lança do orc, míssil do Lich, Beholder...), e o pedido é só pro
## rojão.
const HALF_SPEED_MULT := 2.0
const EXTRA_SLOWDOWN_MULT := 1.0 / 0.6
const TRAVEL_TIME_MULT := HALF_SPEED_MULT * EXTRA_SLOWDOWN_MULT

## Tamanho do rojão por nível do pelotão que atirou. É MULTIPLICADOR em cima
## da escala que a cena tiver no editor, nunca um valor absoluto: quem
## desenha o rojão é você no Inspector, o nível só engorda o que estiver lá.
const LEVEL_SCALE_MULT := {1: 1.0, 2: 1.3, 3: 1.75}

## Quanto o rastro engrossa por nível (multiplica o `amount` de cada emissor
## de rastro que a cena tiver — ver _apply_level).
const LEVEL_TRAIL_MULT := {1: 1.0, 2: 1.4, 3: 1.8}

const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")

## Quantas curvas completas o rojão faz no caminho inteiro. Era 2.5 (três
## "barrigas") com 26px de amplitude — pedido do usuário 2026-08-25: "esse
## zigue-zague tá subindo e descendo muito", baixado pra um serpenteio mais
## leve (menos curvas, e cada uma mais rasa).
const WAVE_COUNT := 1.5
## Quanto ele sai da linha reta, em pixels, no começo do voo (fecha até 0 na
## chegada).
const WAVE_AMPLITUDE := 12.0

## Os dois emissores exclusivos do nível 3. get_node_or_null, não $Nucleo:
## a cena é editada à mão no Godot (você desenha o rojão lá), e um nó
## renomeado ou apagado não pode quebrar o tiro inteiro — sem eles o rojão
## voa igual, só sem o brilho de elite.
@onready var nucleo: CPUParticles2D = get_node_or_null("Nucleo") as CPUParticles2D
@onready var brasas: CPUParticles2D = get_node_or_null("Brasas") as CPUParticles2D

## Escala autoral (a que está salva na cena) — guardada no _ready porque
## _apply_level multiplica em cima dela.
@onready var _base_scale: Vector2 = scale

func _ready() -> void:
	_apply_z_index.call_deferred()

func _apply_z_index() -> void:
	PROJECTILE_VISUAL_DEPTH.set_below_actors(self)

var level: int = 1

var _source: Vector2
var _target: Vector2
## Alvo de verdade pra PERSEGUIR (Dictionary por REFERÊNCIA, ver
## launch_serpentine abaixo) — vazio quando não há alvo vivo pra seguir
## (fallback pro Vector2 congelado de sempre).
var _target_troop: Dictionary = {}
var _troop_system: TroopSystem
var _elapsed := 0.0
var _duration := 0.0
## Distância (px) pra contar como "encostou" — ~0,6 célula (CELL=32px).
const CONTACT_RADIUS := 20.0
## true assim que encosta pela primeira vez — só liga o cronômetro de
## CONTACT_LAND_DELAY abaixo, NÃO mexe no voo: o serpenteio normal
## (_update_wiggle) continua rodando igual, sem grudar/congelar em cima do
## alvo (pedido do usuário 2026-08-25, 3ª rodada: a versão anterior que
## colava no alvo "ficou ruim").
var _contact_made := false
var _contact_timer := 0.0
## Tempo entre o encostão e a explosão de verdade disparar — só adia o
## `_land()`, o caminho da serpente segue o de sempre nesse meio-tempo.
const CONTACT_LAND_DELAY := 0.5

## Emitido no pouso (ver _land) — mesma API do arco de
## projectile_infernal_alcance.gd, pra que quem dispara possa pendurar o
## golpe na CHEGADA em vez de aplicá-lo no disparo.
signal landed

## Explosão de pouso (pedido do usuário 2026-08-25: "o local onde ele
## termina causa uma explosão mais forte, e ali sim é onde causa o maior
## dano") — reaproveita a MESMA cena que o Diabrete usa ao morrer
## (ImpDeathBlast.tscn): já é uma explosão de fogo "de verdade", maior que
## o ImpPierceBurst do meio do caminho, e evita duplicar arte. O dano em si
## entra JUNTO com este estouro desde 2026-08-26 (ver o sinal `landed`
## acima) — antes ele saía lá no arremesso
## (TroopCombat._fire_ranged_shot_now) e só o estouro esperava a CHEGADA de
## verdade do projétil.
const IMP_DEATH_BLAST_SCENE := preload("res://scenes/Tropas/Imp/ImpDeathBlast.tscn")
## Estouro pequeno que toca no ALVO PRINCIPAL antes da explosão grande. O
## nome "Pierce" é histórico: o rojão já teve uma mecânica de perfurar e
## acertar um segundo inimigo no caminho, removida de vez em 2026-08-25
## (três correções no mesmo dia, nenhuma convenceu — o pedido virou
## "explode no contato", não perfurar). Hoje isto só nasce aqui, no ponto
## de pouso, seguido da explosão grande.
const IMP_PIERCE_BURST_SCENE := preload("res://scenes/Tropas/Imp/ImpPierceBurst.tscn")

## Atraso entre o estouro pequeno (perfuração) e a explosão grande (pouso) —
## correção 2026-08-25 (usuário: "ImpPierceBurst não aparece"): antes os
## dois nasciam no MESMO frame, na MESMA posição, os dois com z_index=2; o
## blast (maior, entra depois na árvore = desenha por cima) engolia o
## pierce por completo. Agora o pierce tem um instante sozinho na tela
## antes do blast aparecer.
const IMP_LAND_BURST_STAGGER := 0.12

func launch_serpentine(target: Vector2, duration: float, target_troop: Dictionary = {}, troop_system: TroopSystem = null) -> void:
	_apply_level()
	_source = global_position
	_target = target
	_target_troop = target_troop
	_troop_system = troop_system
	_duration = duration * TRAVEL_TIME_MULT
	_elapsed = 0.0
	_contact_made = false
	_contact_timer = 0.0
	set_process(true)


## Substitui o tween.tween_method de antes: precisa rodar frame a frame pra
## poder (1) perseguir a posição ATUAL do alvo, não a congelada no disparo,
## e (2) marcar o encostão (CONTACT_RADIUS) sem parar o voo — só dispara o
## `_land()` de verdade CONTACT_LAND_DELAY depois do encostão (ou quando o
## voo normal termina em t=1.0, o que vier primeiro).
func _process(delta: float) -> void:
	_elapsed += delta
	if not _target_troop.is_empty() and _troop_system != null:
		_target = _troop_system._troop_world_position(_target_troop)
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0) if _duration > 0.0 else 1.0
	_update_wiggle(t)
	# t > 0.05 evita marcar "encostou" no próprio frame de saída, caso o
	# marcador de disparo (Tiro1) já nasça a menos de CONTACT_RADIUS do alvo.
	if not _contact_made and t > 0.05 and global_position.distance_to(_target) <= CONTACT_RADIUS:
		_contact_made = true
	if _contact_made:
		_contact_timer += delta
	if t >= 1.0 or (_contact_made and _contact_timer >= CONTACT_LAND_DELAY):
		set_process(false)
		_land()


func _land() -> void:
	# Avisa a chegada ANTES de qualquer coisa: desde 2026-08-26 é aqui que o
	# dano do disparo entra (ver `on_hit` em
	# TroopAbilities._fire_beholder_projectiles). Até então o golpe saía no
	# instante do arremesso e o rojão só levava o estouro — era o caso mais
	# visível do dano chegando antes do projétil.
	landed.emit()
	AudioManager.play_imp_rojao_impact()
	var parent := get_parent()
	if parent != null:
		# BUG 2026-08-25 (achado pelo usuário: "a explosão final também
		# está sendo instanciada na posição 0.0 do mapa, uma duplicata"):
		# a posição tem que ser escrita ANTES do add_child, não depois.
		# Partículas em coordenada GLOBAL (Fogo/Brasas, sem
		# local_coords=true) capturam a posição de emissão no instante em
		# que "emitting" liga, e isso acontece dentro do _ready() do
		# próprio nó, que o Godot já chama DURANTE o add_child(). Vale pro
		# estouro pequeno também, mesma regra.
		var landing_position := global_position
		var pierce := IMP_PIERCE_BURST_SCENE.instantiate() as Node2D
		if pierce != null:
			pierce.position = landing_position
			PROJECTILE_VISUAL_DEPTH.set_below_actors(pierce)
			parent.add_child(pierce)
		var stagger_timer := get_tree().create_timer(IMP_LAND_BURST_STAGGER)
		# A lambda não pode capturar o próprio Node: se a partida trocar de
		# cena durante o atraso, o Godot tenta invocá-la passando null antes
		# mesmo de entrar no corpo do callback. WeakRef sobrevive ao pai.
		var parent_ref: WeakRef = weakref(parent)
		stagger_timer.timeout.connect(func() -> void:
			var landing_parent := parent_ref.get_ref() as Node
			if landing_parent == null or not landing_parent.is_inside_tree():
				return
			var blast := IMP_DEATH_BLAST_SCENE.instantiate() as Node2D
			if blast == null:
				return
			blast.position = landing_position
			PROJECTILE_VISUAL_DEPTH.set_below_actors(blast)
			landing_parent.add_child(blast)
		)
	queue_free()


## Chamado no disparo, não no _ready: quem instancia só escreve `level`
## depois de o nó já estar na árvore (ver _launch_beholder_projectile).
func _apply_level() -> void:
	scale = _base_scale * float(LEVEL_SCALE_MULT.get(level, 1.0))
	# Rastro mais denso a cada nível. Vale pra QUALQUER emissor de rastro que
	# a cena tiver (Smoke, Trail, Trail2...), não pra um nó de nome fixo —
	# assim continua funcionando depois de você mexer na cena no editor. Os
	# dois de elite ficam de fora: eles são ligados/desligados abaixo.
	var trail_mult := float(LEVEL_TRAIL_MULT.get(level, 1.0))
	for child in get_children():
		var particles := child as CPUParticles2D
		if particles == null or particles == nucleo or particles == brasas:
			continue
		particles.amount = maxi(roundi(float(particles.amount) * trail_mult), 1)
	# Núcleo branco e brasas caindo: exclusivos do nível 3. `emitting` fica
	# false na cena, então nível 1 e 2 nem ligam esses emissores.
	var elite := level >= 3
	if nucleo != null:
		nucleo.emitting = elite
	if brasas != null:
		brasas.emitting = elite

func _update_wiggle(t: float) -> void:
	var forward := _target - _source
	if forward.is_zero_approx():
		forward = Vector2.RIGHT
	var offset := forward.normalized().orthogonal() * sin(t * PI * 2.0 * WAVE_COUNT) * WAVE_AMPLITUDE * (1.0 - t)
	var next_position := _source.lerp(_target, t) + offset
	var step := next_position - global_position
	if not step.is_zero_approx():
		rotation = step.angle()
	global_position = next_position
