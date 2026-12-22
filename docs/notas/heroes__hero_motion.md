# Notas de `scripts/heroes/hero_motion.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_motion.gd — POSIÇÃO DE DESENHO do herói, interpolada entre a célula de
onde ele saiu e a que ele ocupa agora (2026-09-01, pedido do usuário:
"remover completamente o movimento de quadro a quadro do herói, isso tá
deixando a sombra feia — deixar o andar fluido, normal").

O herói SEMPRE se moveu de célula em célula, num salto seco a cada
HERO_STEP_TIME (ver ritual_system._move_heroes/_advance_hero). Isso passava
quase despercebido enquanto ele era só um sprite: a animação de caminhada
rodava e o olho preenchia o resto. Com a luz do herói pendurada nele a
fraude ficou óbvia — a sombra projetada dá um pulo de 32px de uma vez, e
salto de sombra o olho pega na hora.

IMPORTANTE — ISTO NÃO MUDA REGRA NENHUMA. `blue_cell`/`red_cell` continuam
sendo a verdade do jogo: alcance de ritual, chegada de ordem, adjacência de
relíquia, path, rede. Só a posição DESENHADA (e a luz que segue ela) é
interpolada. Fazer o contrário — mover o herói de verdade em pixels — mudaria
timing de ordem e teria que ser replicado bit a bit na rede.

INTERPOLAÇÃO LINEAR, de propósito. Os passos se encadeiam (um a cada
HERO_STEP_TIME, sem pausa entre eles enquanto há caminho), então caminhada
de velocidade constante é o que lê como andar. Ease-in-out por passo daria
um "pula-pula" a cada célula — o defeito que a gente está tirando, com outra
cara.

A rede vem de graça: `hero_animation` inteiro já é enviado no snapshot (ver
net_match.gd), e `animation_clock` também. `walk_from` entra no mesmo
dicionário, então o cliente online interpola igual, sem campo novo de
protocolo.
```

<a id="max-interpolated-cells"></a>
## `MAX_INTERPOLATED_CELLS`

```
Acima disto (em CÉLULAS) a interpolação é abandonada e a posição vira a da
célula atual. Passo normal é exatamente 1 célula; distância maior significa
TELEPORTE (ultimate de herói, ver hero_ultimate_system.gd, que escreve
blue_cell direto sem passar por _start_hero_walk). Sem esta guarda o herói
deslizaria por meio mapa vindo de um walk_from velho que ficou no estado.
```

<a id="home-drop"></a>
## `HOME_DROP`

```
O recuo em Y que match_renderer._draw_hero (e hero_nameplate_layer, e
interrupt_dash, e o anel de revelação) somam quando o herói está na
fileira-cantinho, pra ele não encostar na arte da torre da zona sul. O
número mora aqui e em cell_drop; se mudar lá, muda aqui junto (é literal nos
dois lados, como já era).
```

<a id="bloco-4"></a>
## `bloco-4`

```
INVESTIDA DO INTERROMPER (2026-09-05, ver scripts/rituals/interrupt_dash.gd):
o herói atravessa o mapa em linha reta com o mundo congelado. Tem que ser a
PRIMEIRA coisa aqui, porque durante ela a célula lógica (`_hero_cell`) ainda
é a de ORIGEM — ela só é escrita no pouso — e todo o resto desta função
devolveria o herói parado lá atrás. Quem lê isto não é só o sprite: a luz
pendurada nele, a placa de nome e o contorno saem todos daqui.
```

<a id="lift"></a>
## `lift`

```
─────────── O HERÓI SOBE (2026-09-08, HeroMovementTuning.draw_lift) ───────────
Um deslocamento em Y somado a TODA posição desenhada do herói — parado,
andando, construindo, evoluindo, estacionado e na investida do INTERROMPER.

Pedido do usuário, com as palavras dele: "vamos fazer um teste bruto em vez
de ficar mexendo coisinhas: move o herói 8 pixels acima, tanto na posição
base quanto quando ele estiver construindo ou evoluindo". O problema que ele
quer resolver é de EMPILHAMENTO: a faixa de ouro/cargas nasce embaixo dos pés
(hero_status_strip.gd) e a barra de progresso do ritual nasce acima da torre
— as duas disputam a mesma faixa de tabuleiro, e mexer nas duas de 2 em 2
pixels não abria vão nenhum. Subir o herói abre.

Público de propósito: HeroPlateMetrics.hero_center_y faz a MESMA conta sem
passar por aqui (é a régua que decide onde o herói PODE parar, e ela roda
antes de o nó de placa existir), então ela pergunta o levante pra esta
função em vez de repetir o número.

Isto é DESENHO. A célula lógica não muda — nem alcance, nem chegada de ordem,
nem rede. O corpo que empurra tropa (hero_body.gd) sobe junto de propósito:
ele sai da posição desenhada justamente porque é o corpo que o jogador vê.
```

<a id="bloco-6"></a>
## `bloco-6`

```
PASSO QUE AINDA NÃO COMEÇOU (elapsed < 0) — a posição é a de ORIGEM, não a
de destino. Isto NUNCA acontece no host (quem escreve walk_started é o
próprio relógio dele, ver ritual_system._start_hero_walk), mas acontece em
TODO passo no cliente online: _sync_animation_clock (net_match.gd) mantém
o relógio local de propósito ATRÁS do host, então o walk_started que chega
no retrato está no futuro. Devolver `target` aqui — como esta função fazia
até 2026-09-04 — fazia o herói PULAR pra célula nova assim que o retrato
chegava e VOLTAR pra walk_from alguns frames depois, quando o relógio
alcançava e a interpolação começava de verdade. É a queixa do usuário:
"movimentação do herói bem travada, andando e voltando", ~3x por segundo
(uma por célula, HERO_STEP_TIME 0.34).
```

<a id="parked"></a>
## `parked`

```
─────────────── ESTACIONADO NO CANTO DO DOCK (2026-09-08) ───────────────
Verdade quando o herói está assentado na casa dele (ver home_cell) — ou dando
o último passo pra entrar nela — sem nada mais acontecendo. É a deixa pra a
placa se recolher e mostrar só a plaquinha, ao lado (ver
hero_nameplate_layer).
```

<a id="park-ok"></a>
## `_park_ok`

```
Vale quando o herói está assentado em casa OU dando o último passo pra entrar
— a mesma pergunta que HeroHomecoming._going_home faz. O passo de chegada
entra pra a placa já ir se recolhendo enquanto ele chega, em vez de trocar de
forma no frame em que assenta.
```

<a id="park-blocked"></a>
## `_park_blocked`

```
CENAS EM QUE O HERÓI NÃO ESTACIONA, ponto: atordoado, comemorando ou no meio
do ultimate. Separado de _park_ok porque a SAÍDA do cantinho também precisa
da resposta — e lá o resto de _park_ok já é falso por definição (ele tem
ordem ativa). Sem esta separação, quem sai de casa no meio do ultimate
ganharia um deslize lateral que ninguém pediu.
```

<a id="home-cell"></a>
## `home_cell`

```
─────────── A CASA DO HERÓI É UMA CÉLULA DE VERDADE (2026-09-08) ───────────
O canto histórico (game.HERO_HOME_*, a fileira 7) fica DENTRO da zona de
construção sul — o herói ocioso ficava no meio dos fantasmas de torre e da
mira do jogador. Pedido do usuário: "tirar o herói da zona de construção,
deixar ele ao lado do botão de PORRADA / MENTIR".

─── A PRIMEIRA TENTATIVA ERA SÓ DESENHO, E FOI ISSO QUE DEU ERRADO ───
Até esta data o herói continuava MORANDO na fileira 7 e era só DESENHADO ao
lado do dock, com um deslocamento em pixels somado por cima. Toda linha que
sai dele nascia na casa crua (a queixa do print: "a linha tracejada acha que
ele está na posição anterior") e, pior, o caminho de volta era traçado até a
fileira 7 enquanto o desenho puxava pra outro lugar — o herói descia,
deslizava na diagonal e corrigia. Nas palavras do usuário: "ele tá voltando
subindo e descendo, tira esse movimento diagonal, tá horrível".

Não tem conserto por cima: enquanto a célula onde ele PARA for diferente da
que ele OCUPA, o caminho de Manhattan aponta pra uma e o desenho pra outra, e
a diferença tem que ser paga em algum lugar — sempre na diagonal.

Agora a casa É esta célula. O caminho de volta termina nela, o herói anda
reto pra cima e pros lados como qualquer outro trecho, e todo mundo que
pergunta "onde ele está" (rota tracejada, revelação, investida, placa, corpo,
rede) acerta de graça. `HERO_HOME_*` continua sendo o canto da fileira 7 — a
régua do recuo de desenho da zona sul (ver cell_drop), que não mudou.
```

<a id="ground-pos"></a>
## `ground_pos`

```
─────────── A POSIÇÃO DO HERÓI PRA QUEM DESENHA NO CHÃO ───────────
Os pés do herói na MESMA régua que `_cell_to_pos` devolve pras outras células,
já com o recuo da fileira-cantinho. É o ponto de partida de tudo que se
desenha NO CHÃO ligando o herói a um alvo: a rota tracejada da ordem agendada
e da ordem ativa, o anel e a linha da revelação.
```

<a id="park-row"></a>
## `_park_row`

```
A FILEIRA em que o herói estacionado é DESENHADO: a de CIMA da zona de
construção sul — `game.tower_rows[2]`. Nunca um número solto, porque o
layout muda as fileiras (ver map_layout.gd: [1,2,5,6] no tabuleiro clássico,
[0,1,6,7] nas lanes largas da cena2).

É a primeira fileira de CAMPO acima da zona sul. A altura foi decidida por
teste visual e não se mexe mais nela sem pedido explícito: a 3ª passada
desceu uma célula (`rows[2]`) por conta própria e o usuário mandou voltar —
"eu falei que ele tava mal posicionado no grid HORIZONTAL". O ajuste que ele
pediu foi de LADO, e mora em `park_cell_*` (1 grid pra fora do campo).
```
