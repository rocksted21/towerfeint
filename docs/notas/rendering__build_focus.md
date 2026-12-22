# Notas de `scripts/rendering/build_focus.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
build_focus.gd — na FASE DE DECISÃO o campo apaga e a ZONA DE CONSTRUÇÃO
fica sendo a única coisa acesa (2026-09-08).

─── O PROBLEMA, EM CAMPO ───
Pedido do usuário depois de jogar com um amigo: "ele não entendeu direito
onde é que tinha que fazer as torres... e no terreno do vampiro a cor da
lane de combate e a da zona de construção é bem parecida, ficou difícil de
explicar. Reforçar o halo azul, talvez escurecer a lane de combate e as
tropas, igual temos no turno zero de preparação".

O grid azul já existia (BuildZoneRelightLayer), mas ele disputava a tela
com o terreno pintado à mão + tropas + torres. Num terreno cujo chão de
combate é quase da mesma cor da borda, "o azul marca onde dá pra
construir" simplesmente não se lê.

─── A SOLUÇÃO É A DA ABERTURA, REPETIDA ───
O Turno Zero já resolvia isto uma vez por partida: TurnZeroLaneDim manda o
chão de combate pra sombra e o que sobra aceso é exatamente onde se
constrói. Este módulo faz a MESMA coisa em TODA fase de decisão — que é
justamente a janela em que dá pra plantar torre — e leva junto as TROPAS,
que na abertura não existiam ainda e no meio da partida são o que mais
rouba o olho.

Reaproveita a busca das camadas de chão do próprio TurnZeroLaneDim
(collect_lane_layers): os nomes das camadas por terreno moram lá, e duas
listas iguais divergiriam no primeiro terreno novo.

─── POR QUE NÃO É TWEEN ───
A fase de decisão nasce de um congelamento com Engine.time_scale = 0. Ali
Tween não anda e `delta` chega ZERO em todo _process (mesma armadilha do
RelightWave e do BuildZoneRelightLayer). Então a transição é interpolada à
mão, com RELÓGIO DE PAREDE.

─── QUEM MEXE NO MODULATE, MEXE SOZINHO ───
O `modulate` original de cada nó é capturado na SUBIDA (quando o efeito sai
do zero) e devolvido quando ele volta ao zero. Capturar na subida, e não
uma vez na criação, é o que deixa o Turno Zero fazer o trabalho dele antes:
enquanto a sombra da abertura está de pé (turn_zero_system.lane_dim != null)
este módulo fica quieto, e quando ele finalmente acorda lê o valor limpo
que a abertura já devolveu.

─── DECISÃO SUPERADA: SOMBRA COMO PISO DE COMBATE (2026-09-12) ───
Fora da fase de decisão, o chão parava em combat_lane_tint (ver
rendering__build_focus_tuning.md#combat-tint). O usuário preferiu esse visual
mais escuro depois de comparar duas fotos. Essa decisão foi substituída em
2026-09-16.

─── SOMBRA SÓ NO TURNO DE CONSTRUÇÃO (2026-09-16) ───
O usuário pediu para remover o escurecimento da lane durante o combate e
mantê-lo somente na fase em que o jogador pode construir torres. Assim,
combat_lane_tint é neutro (ver rendering__build_focus_tuning.md#combat-tint)
e a transição original -> lane_tint ocorre apenas enquanto
turn_phase.planning_open() está aberto. Fora dele, o modulate original volta.

Nasce em match_bootstrap.
```

<a id="wants-focus"></a>
## `_wants_focus`

```
A janela em que dá pra construir está aberta? (Só o DEGRAU EXTRA da fase de
decisão — o efeito inteiro, com a sombra de combate junto, é
_effect_allowed.) É a MESMA pergunta que a
BuildZoneRelightLayer faz pro grid azul aparecer (turn_phase.planning_open)
— os dois são um efeito só, e se um entrasse antes do outro o jogador veria
a tela apagar sem nada acender no lugar.
```
