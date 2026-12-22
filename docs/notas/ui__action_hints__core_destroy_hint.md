# DESTRUA — `scripts/ui/action_hints/core_destroy_hint.gd` (2026-09-29)

<a id="cabecalho"></a>
## cabecalho

```
Pedido do usuário, depois que a janela preta do filminho saiu da abertura:
"como podemos indicar que é pra destruir a vida ali? ... um DESTRUA e uma
seta?". Escolheu a opção A (o -1 no núcleo já tem padrão no jogo).

O QUE É: [DESTRUA] ➜ núcleo. A caixa é a MESMA das dicas de ação
(ActionHintCard, sem custo), na cor do ATAQUE, colada no cabo de uma seta
grande que bate no hitbox do núcleo INIMIGO (CoreHitbox.rect, mesmo alvo
que a tropa persegue). A seta mora do lado do meio da tela, na mesma linha
do núcleo — em cima dele fica a placa NÚCLEO 30/30.

QUANDO: entra `delay_after_tower` (1 s) depois da 1ª torre ERGUIDA sua (a
placa azul da 1ª torre fala antes; uma mensagem por vez). Some de vez
quando o núcleo dele perde a 1ª vida (red/blue_core < CORE_MAX_HP) ou no
fim da partida; `max_seconds` é teto opcional (0 = sem teto). Some por
baixo com anel aberto ou mira armada, igual às dicas.

ONDE NÃO NASCE: aula/TUTORIAL, partida de ensino, plateia.
Online: só desenho local (`_local_build_team`); lê towers e *_core, que já
vêm no retrato. Varredura a cada 0,5 s, redesenho a 20 Hz (UiRefresh).

Knobs: tuning/core_destroy_hint_tuning.tres. EN: "DESTROY" (lang_en.gd).
Nasce em MatchUI logo depois das dicas de ação. Entregue sem rodar.
```
