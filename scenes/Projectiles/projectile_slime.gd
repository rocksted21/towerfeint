extends Node2D
## projectile_slime.gd — script comum dos QUATRO projéteis das torres do
## Slime (Poça/Ácido/Catapulta/Núcleo, ver scripts/towers/slime_tower.gd).
##
## Existe por um motivo só: dar o gancho play_impact(). O
## tower_system._fire_tower_projectile chama play_impact() no lugar do
## queue_free() direto quando o projétil tem esse método — sem ele, a cena
## inteira do projétil some no frame exato em que a viagem termina, e o
## acerto não tem nenhum efeito na tela (foi a queixa do Altar do Demônio em
## 2026-08-23, ver projectile_altar_demonio.gd).
##
## Um script pros quatro, e não quatro scripts iguais: o que muda entre eles
## é a COR e o TAMANHO do respingo, e isso são dois @export preenchidos na
## cena de cada um.

const IMPACT_SCENE := preload("res://scenes/Projectiles/ImpactoSlime.tscn")

## Cor do splat no acerto. O padrão é o verde de lodo; cada cena sobrescreve
## com a cor do próprio projétil, pra o acerto ser da mesma gosma que voou.
@export var impact_tint: Color = Color(0.35, 0.75, 0.36, 0.9)
## Tamanho do splat. 1.0 é o hit comum (Poça/Ácido); Catapulta e Núcleo
## usam mais, que é o tamanho da bola deles.
@export var impact_scale: float = 1.0

## Sumico do PRÓPRIO projétil, não do splat (2026-08-30, pedido do usuário:
## "faça nos rastros dos projéteis também"). Poça/Catapulta/Núcleo carregam
## um Pingos/Rastro/Halo que solta partícula no espaço global (local_coords
## desligado) durante o voo inteiro — um queue_free() na chegada cortava
## esse rastro no ar no mesmo frame do impacto. Agora ele só para de NASCER
## partícula nova e desbota junto com o resto do nó.
const FADE_OUT_DURATION := 0.18

func play_impact() -> void:
	var impact := IMPACT_SCENE.instantiate() as Node2D
	if impact == null:
		_fade_and_free()
		return
	# Os dois campos precisam entrar ANTES do add_child: o _ready do splat é
	# quem lê tint/impact_scale pra pintar e redimensionar os emissores, e
	# ele roda no instante em que a cena entra na árvore.
	impact.set("tint", impact_tint)
	impact.set("impact_scale", impact_scale)
	# A POSIÇÃO também entra antes do add_child, e é local (mesmo pai do
	# projétil, então local == global). Os dois emissores do splat são de
	# espaço GLOBAL (local_coords desligado) e soltam tudo num sopro só
	# (one_shot + explosiveness ~1) já dentro do _ready: com o nó entrando na
	# árvore ainda em (0,0), parte do respingo nascia no canto do mapa e
	# parte no alvo — o "impacto instanciado duas vezes, um no inimigo e
	# outro no 0,0" (queixa do usuário 2026-08-26).
	impact.position = position
	get_parent().add_child(impact)
	# O splat (quem fica no chão, z_index próprio — ver impacto_slime.gd) já
	# nasceu acima; o projétil em si só desbota e some.
	_fade_and_free()

func _fade_and_free() -> void:
	for child in get_children():
		var particles := child as CPUParticles2D
		if particles != null:
			particles.emitting = false
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE_OUT_DURATION)
	fade.tween_callback(queue_free)
