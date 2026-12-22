extends Node2D

## Sopro de dragão do Diabrete (Torre_Infernal_Alcance) — terceira reescrita
## do visual dela no mesmo dia (2026-08-24): flash+impacto e depois um
## projétil em arco foram rejeitados ("não tem nada entre a torre e a
## tropa" / "não gostei"). Isto é um jato de partículas nascendo no "Tiro1"
## e apontado pro alvo (`aim_at`), não um corpo viajando — a "viagem" é o
## cone inteiro de partículas se afastando da origem de uma vez.
##
## Nivel1/2/3 são CPUParticles2D já calibrados (textura = fire_2.png, a
## mesma arte pixel-art usada no Altar — NUNCA usar CPUParticles2D sem
## textura neste projeto, vira um quadrado de 1px, ver
## feedback_godot_particles_need_texture na memória). `direction=(1,0)` local
## + a rotação deste nó (setada por `aim_at`) é o que mira o cone no alvo,
## `local_coords=true` (padrão) garante que o cone gira junto. Se autodestrói
## sozinho ao fim do tempo de vida.

## Tuning do alcance visual — ver res://tuning/infernal_dragon_breath_tuning.tres.
const REACH_TUNING: InfernalDragonBreathTuning = preload("res://tuning/infernal_dragon_breath_tuning.tres")

var level := 1
## Distância até o alvo, em unidades LOCAIS deste nó, guardada por aim_at.
## É o que _stretch_to_target usa pra esticar o jato até lá. Zero = ninguém
## chamou aim_at; nesse caso a cena fica exatamente como foi calibrada.
var _target_distance: float = 0.0

func _ready() -> void:
	var wanted := "Nivel%d" % clampi(level, 1, 3)
	var chosen: CPUParticles2D = null
	for child in get_children():
		var particles := child as CPUParticles2D
		if particles == null:
			continue
		if particles.name == wanted:
			chosen = particles
		else:
			particles.queue_free()
	if chosen == null:
		queue_free()
		return
	# ANTES do emitting: mexer em velocidade/amortecimento/amount depois que
	# o jato já saiu não recalcula as partículas que já existem.
	_stretch_to_target(chosen)
	chosen.emitting = true
	var longest_lifetime: float = chosen.lifetime
	# Efeitos extras pendurados no nó escolhido (ex.: "Smoke", fumaça residual
	# dentro de Nivel1) têm o PRÓPRIO "emitting" — setar só no pai não
	# cascateia, cada CPUParticles2D precisa ser ligado à mão. A fumaça vive
	# bem mais que o fogo (fica pairando depois), então quem manda no tempo
	# de espera abaixo é o MAIOR lifetime entre todos eles, não só o do fogo.
	for sub_child in chosen.get_children():
		var sub_particles := sub_child as CPUParticles2D
		if sub_particles != null:
			sub_particles.emitting = true
			longest_lifetime = maxf(longest_lifetime, sub_particles.lifetime)
	# Espera a vida INTEIRA de cada partícula, não só do disparo — como
	# explosiveness < 1, a última partícula nasce um pouco depois da
	# primeira, então o tempo total até a última sumir é maior que
	# `lifetime` sozinho. Sem essa folga o nó sumia com partículas ainda
	# visíveis no meio do fade (o alpha zero no fim do color_ramp é o que
	# as apaga de verdade — isto só espera esse fade terminar antes de
	# destruir o resto da cena).
	await get_tree().create_timer(longest_lifetime * 1.3 + 0.15).timeout
	queue_free()

## Gira o cone pra apontar pro alvo E anota a que distância ele está — chamar
## ANTES de add_child terminar o frame (rotação e distância só importam pro
## _ready, que já dispara o jato).
##
## A distância é dividida pela ESCALA do nó porque velocidade/amortecimento
## de CPUParticles2D são locais: o sopro do ULTIMATE do Infernal entra com
## scale = BREATH_SIZE (ver infernal_ultimate._spawn_breath, que seta a
## escala ANTES de chamar isto aqui, igual NetVfxReplay._replay_cone faz no
## cliente), e sem dividir ele passaria BREATH_SIZE vezes do alvo. O sopro da
## torre está sempre em escala 1 e não sente diferença.
func aim_at(target_position: Vector2) -> void:
	var offset: Vector2 = target_position - global_position
	rotation = offset.angle()
	_target_distance = offset.length() / maxf(0.001, absf(scale.x))

## Estica (ou encolhe) o jato pra ponta cair EM CIMA do alvo em vez de sempre
## na mesma distância calibrada na cena — ver o cabeçalho grande de
## InfernalDragonBreathTuning pro bug que isto conserta e pra matemática.
##
## Velocidade e amortecimento sobem/descem pelo MESMO fator: a distância
## (v²/2d) escala junto, o tempo até parar (v/d) não muda. `amount` só sobe,
## pra um jato mais comprido não ficar ralo.
##
## Antes de escalar, o jato FECHA proporcionalmente ao quanto vai esticar
## (ver jet_tighten_max): as partículas lentas são puxadas pra perto da mais
## rápida, e as muito amortecidas pra perto da menos amortecida. Sem isso, um
## sopro longo chega no alvo só com a ponta — o corpo da chama fica lá atrás
## e o que se vê é uma língua fina esticada, não uma labareda.
func _stretch_to_target(particles: CPUParticles2D) -> void:
	if _target_distance <= 0.0:
		return
	var natural := _natural_reach(particles)
	if natural <= 0.0:
		return
	var factor := clampf(
		(_target_distance * REACH_TUNING.reach_overshoot) / natural,
		REACH_TUNING.reach_scale_min,
		REACH_TUNING.reach_scale_max
	)
	# Fechamento do jato ANTES da escala: a interpolação é entre os valores
	# min e max do MESMO emissor, então tanto faz se eles já foram escalados
	# ou não — mas fazer antes deixa a leitura na ordem em que a coisa
	# acontece (primeiro decide que forma o jato tem, depois quão longe vai).
	var tighten: float = clampf(
		inverse_lerp(1.0, maxf(1.001, REACH_TUNING.jet_tighten_at_factor), factor), 0.0, 1.0
	) * clampf(REACH_TUNING.jet_tighten_max, 0.0, 1.0)
	if tighten > 0.0:
		particles.initial_velocity_min = lerpf(
			particles.initial_velocity_min, particles.initial_velocity_max, tighten
		)
		particles.damping_max = lerpf(particles.damping_max, particles.damping_min, tighten)
	if is_equal_approx(factor, 1.0):
		return
	particles.initial_velocity_min *= factor
	particles.initial_velocity_max *= factor
	particles.damping_min *= factor
	particles.damping_max *= factor
	var density := clampf(factor, 1.0, REACH_TUNING.density_scale_max)
	particles.amount = maxi(1, int(round(float(particles.amount) * density)))

## Até onde a partícula MAIS ADIANTADA deste emissor chega hoje, do jeito que
## a cena está calibrada: a mais rápida (velocity_MAX) e a menos amortecida
## (damping_MIN) ao mesmo tempo. É essa que define onde o fogo VISIVELMENTE
## termina, e é por isso que ela é a referência.
##
## CORREÇÃO 2026-09-05 (usuário: "quando o inimigo está longe, o projétil
## acaba passando demais"). A primeira versão media com damping_MAX, tentando
## representar o "corpo" da labareda em vez da ponta. Isso subestimava o
## alcance real em damping_max/damping_min (~24% com os números do Nivel1) e,
## como a conta é PROPORCIONAL à distância, o erro crescia junto: passava 8px
## num alvo colado e 40px num alvo no fim do alcance. Medindo pela ponta,
## nada ultrapassa o alvo; quem cuida de trazer o corpo da chama junto agora
## é o fechamento do jato (jet_tighten_max), não uma referência torta aqui.
##
## Amortecimento em CPUParticles2D é linear (perde `damping` de velocidade
## por segundo), então a partícula para sozinha em v/d segundos tendo andado
## v²/2d. Mas ela pode MORRER antes disso — daí os dois ramos.
func _natural_reach(particles: CPUParticles2D) -> float:
	var speed: float = particles.initial_velocity_max
	var damping: float = particles.damping_min
	var life: float = particles.lifetime
	if speed <= 0.0 or life <= 0.0:
		return 0.0
	if damping <= 0.0:
		return speed * life
	if speed / damping <= life:
		return speed * speed / (2.0 * damping)
	return speed * life - 0.5 * damping * life * life
