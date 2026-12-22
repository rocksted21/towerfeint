extends Sprite2D

## ECO da fúria — o corpo do orc "ficando pra trás" enquanto ele golpeia
## rápido, igual rastro de personagem de jogo de luta. Pedido do usuário
## 2026-08-30: ele queria um efeito visual pra fúria, considerou deixar o
## orc mais avermelhado e ele mesmo notou o problema — vermelho no corpo já
## é o flash de DANO recebido (ver "damage_flash_until" em
## TroopCombat._damage_group), então tingir de vermelho faria o jogador ler
## "esse aí está apanhando" na hora exata em que a leitura certa é "esse aí
## está atacando".
##
## O eco resolve isso porque ele não fala de cor, fala de MOVIMENTO: é o
## próprio sprite do orc, congelado no frame anterior do golpe, apagando
## pra trás. Não tem como confundir com dano — e é exatamente a informação
## que a fúria virou (ver FURY_ANIM_SPEED_PER_STACK): velocidade.
##
## Não é uma cena .tscn de propósito: o eco não tem nada desenhado próprio,
## ele COPIA a textura do frame que o corpo estava mostrando (ver
## TroopVisuals._spawn_fury_echo). Uma cena vazia só pra hospedar um script
## seria um arquivo a mais sem nada dentro.

## Quanto tempo o eco leva pra sumir. Curto: o objetivo é o borrão, não uma
## fila de fantasmas atrás do orc.
const FADE_DURATION := 0.22
## Opacidade em que ele NASCE. Baixa de propósito — três ou quatro ecos
## sobrepostos somam, e um valor alto vira uma mancha sólida que esconde o
## orc de verdade.
const START_ALPHA := 0.45
## Tom do eco: quente, mas puxado pro laranja-claro e não pro vermelho —
## mais uma vez, pra não brigar com o flash de dano.
const ECHO_TINT := Color(1.0, 0.62, 0.42)
## Quanto ele recua (em pixels) enquanto apaga, no sentido contrário ao
## avanço do time. É o que dá a sensação de "o corpo deixou isso pra trás"
## em vez de um clarão parado no lugar.
const DRIFT := 5.0
## E incha um tiquinho enquanto some — dissipa como fumaça, não pisca.
const GROW := 1.08

func start(drift_direction: float) -> void:
	modulate = Color(ECHO_TINT.r, ECHO_TINT.g, ECHO_TINT.b, START_ALPHA)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, FADE_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "position", position + Vector2(drift_direction * DRIFT, 0.0), FADE_DURATION) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# scale MULTIPLICADA em cima da que o eco já herdou do corpo, nunca
	# escrita absoluta — o sprite da tropa tem escala própria (ver
	# TROOP_VISUAL_SCALE) e sobrescrever aqui faria o eco nascer em tamanho
	# cheio, do tamanho de meia tela.
	tween.tween_property(self, "scale", scale * GROW, FADE_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)
