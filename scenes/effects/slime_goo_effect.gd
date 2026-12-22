extends Node2D

## GRUDADO — o status "grudado" do exército Slime (ver GOO_STATUS em
## troop_combat.gd) pendurado no corpo de quem pisou na gosma. Pedido do
## usuário 2026-08-30: "não to notando individualidade" no Slime. O
## diagnóstico foi o mesmo da fúria do Orc — a identidade inteira do
## exército mora em DOIS status (grudado e corroído) e nenhum dos dois
## tinha nada na tela. O Infernal tem fogo, o Orc tem vapor vermelho, o
## Vampiro tem o caixão; o Slime tinha só um número invisível caindo.
##
## Mesmo molde do BurningEffect/OrcFuryAura (ver burning_effect.gd): NÃO se
## autodestrói por tempo, fica ligado enquanto o status durar e só some
## quando quem o pendurou chamar extinguish() (ver _sync_status_effect em
## troop_visuals.gd).
##
## Sem stack, ao contrário do fogo e da fúria: gosma não empilha, só renova
## o prazo (ver _apply_goo). Então este arquivo é o mais simples dos três —
## nem set_stack ele tem.
##
## A LEITURA é "os pés estão presos", não "está tomando dano": a poça mora
## embaixo do corpo (z_index -1, quem pendura decide) e tudo nela é LENTO e
## pra BAIXO — bolha que sobe dois pixels e estoura, fio que escorre. Nada
## sobe alto, nada é rápido: qualquer partícula com energia por aqui leria
## como buff em vez de castigo.

func extinguish() -> void:
	var longest := 0.0
	for child in get_children():
		var particles := child as CPUParticles2D
		if particles == null:
			continue
		particles.emitting = false
		longest = maxf(longest, particles.lifetime)
	await get_tree().create_timer(longest + 0.05).timeout
	queue_free()
