extends Node2D

## Mordida do Fantasma (melee_especial) — mancha no chão que ele deixa ao
## morder, no instante do golpe (6º frame, ver "ghost" em impact_frames.gd).
## Usa a cena de ranhuras do usuário
## (scenes/Projectiles/Projectile_Ranhura_chao.tscn, 2026-08-22) — ela
## guarda várias variantes de rachadura como TileMapLayer irmãos
## ("Ranhuras".."Ranhuras5", mesma ideia de earth_pillar.gd com
## size_index): sorteia UMA e esconde as demais, pra cada mordida parecer
## um pouco diferente. Se autodestrói sozinha.

const RANHURA_SCENE := preload("res://scenes/Projectiles/Projectile_Ranhura_chao.tscn")
const VARIANT_NAMES: Array[String] = ["Ranhuras", "Ranhuras2", "Ranhuras3", "Ranhuras4", "Ranhuras5"]
## Tamanho de repouso da ranhura (pedido do usuário 2026-08-22, igual ao
## BASE_SCALE da pedra da Onda Gama em earth_pillar.gd) — a animação abaixo
## cresce de um pouco menor até este valor, não até 1.0.
const REST_SCALE := 0.25
const GROW_DURATION := 0.06
const HOLD_DURATION := 0.12
const FADE_DURATION := 0.35

## "Claws" (ver cena) — pedido do usuário 2026-08-26: a ranhura sozinha
## (decalque estático, cresce por só 0.06s) passava despercebida no meio da
## luta. Um estouro de partículas de verdade, no instante do golpe, é o que
## faz o efeito ser NOTADO — a ranhura continua no chão como resquício.
@onready var claws: CPUParticles2D = $Claws

func _ready() -> void:
	claws.emitting = true
	var ranhura := RANHURA_SCENE.instantiate() as Node2D
	add_child(ranhura)
	var chosen: String = VARIANT_NAMES[randi() % VARIANT_NAMES.size()]
	for child in ranhura.get_children():
		if child is TileMapLayer:
			var layer := child as TileMapLayer
			layer.visible = layer.name == chosen
			# A cena original grava z_index = -1 em cada camada (pensada pra
			# outro uso). Somado ao z relativo desta cena de efeito, isso
			# jogava a ranhura pra BAIXO do tabuleiro (também -1) — ficava
			# escondida atrás dele. Zerar aqui traz de volta pro mesmo nível
			# da Onda Gama (que não tem esse -1 embutido e por isso aparece).
			layer.z_index = 0
	ranhura.scale = Vector2(REST_SCALE, REST_SCALE) * 0.2
	ranhura.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(ranhura, "scale", Vector2(REST_SCALE, REST_SCALE), GROW_DURATION)
	tween.parallel().tween_property(ranhura, "modulate:a", 1.0, GROW_DURATION)
	tween.tween_interval(HOLD_DURATION)
	tween.tween_property(ranhura, "modulate:a", 0.0, FADE_DURATION)
	tween.tween_callback(queue_free)
