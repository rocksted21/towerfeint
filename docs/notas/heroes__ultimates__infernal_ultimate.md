# Notas de `scripts/heroes/ultimates/infernal_ultimate.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
infernal_ultimate.gd — "CHUVA DE FOGO". Uma das 4 receitas de ultimate de
herói (registro em scripts/data/hero_ultimates.gd, contrato documentado em
scripts/heroes/hero_ultimate_system.gd).

Pedido do usuário 2026-08-31: "o infernal vai ali pro meio e fica soltando
rajada de fogo ou meteoro na lane". Faz os DOIS — e é o contraste
deliberado com o Orc (a queixa da 1ª versão foi "infernal, mesma coisa que
o orc"):
 - o Orc anda 4 células empurrando todo mundo; o Infernal quase NÃO ANDA
   (ADVANCE_CELLS 1). Ele é conjurador: fica plantado e o castigo é que
   viaja;
 - o Orc bate onde o braço alcança (1,9 célula); o Infernal ALCANÇA LONGE
   (3 células) porque o fogo cai de cima;
 - o Orc mata na hora; o Infernal ACENDE. Cada rajada empilha queimadura
   INFERNAL, e no 4º stack a tropa ESTOURA sozinha, acendendo os vizinhos
   (ver BURN_EXPLOSION_RADIUS/_explode_burn_stack em troop_combat_fire.gd —
   o sistema já existia, o ultimate só é a primeira coisa no jogo capaz de
   empilhar 4 stacks num pelotão só). A lane não fica limpa no fim do
   golpe: ela continua queimando e morrendo sozinha por vários segundos.

Sem arte nova: sopro de dragão do Diabrete + pilar/onda de fogo do Lich +
a bola de fogo do Altar do Demônio caindo como meteoro (ver
infernal_meteor.gd).
```

<a id="breath-ticks"></a>
## `BREATH_TICKS`

```
─────────────── O GOLPE EM TRÊS ATOS (2026-09-07) ───────────────
Antes TODA batida fazia TUDO: sopro + meteoros + pilar em cada alvo, cinco
vezes. Dava 15 meteoros, 5 sopros e um pilar por alvo por batida — e o
usuário resumiu certo: "sinceramente eu só vejo um monte de bagunça".

O problema não era a quantidade, era a AUSÊNCIA DE FORMA: cinco batidas
idênticas não fazem clímax, fazem ruído. Agora cada ato tem UMA imagem, e
eles crescem (o desenho é do usuário: "primeiro o sopro de dragão, depois
pilar de fogo e por último cair 5 meteoros apenas"):

  batidas 0-1  SOPRO      — o cone varrendo a lane, duas vezes.
  batidas 2-3  PILARES    — o chão irrompendo debaixo de quem está lá.
  batida  4    METEOROS   — cinco, em cascata, e só aqui.

O DANO e a QUEIMADURA continuam em todas as cinco batidas (é o que empilha
os 4 stacks que fazem a tropa ESTOURAR — ver o cabeçalho; com menos de 4
batidas a assinatura dele simplesmente não acontece). O que mudou foi só o
que se VÊ em cada uma.
```

<a id="meteor-stagger"></a>
## `METEOR_STAGGER`

```
Atraso entre um meteoro e o próximo da MESMA leva. Subiu de 0,16 pra 0,3
junto com o pedido de CASCATA: com eles caindo quase juntos os três
estouros liam como um só. Agora dá pra ver a fileira de fogo avançando
pela lane — o de perto explode, depois o do meio, depois o de longe.
```

<a id="meteor-spread-rows"></a>
## `METEOR_SPREAD_ROWS`

```
─────────────── ONDE O TEMPORAL CAI (2026-09-07) ───────────────
Meia-altura do temporal, em FILEIRAS. Antes os meteoros que não tinham
tropa pra mirar caíam todos na fileira DELE, em colunas +1, +2, +3 — ou
seja, os 15 do golpe inteiro (5 levas x 3) desenhavam a MESMA linha reta,
leva após leva. Relato do usuário: "muitos estão sendo projetados no mesmo
lugar, vamos espalhar eles, vamos dar um show visual".

Agora eles se espalham pelas duas dimensões da faixa, e a distribuição é uma
SEQUÊNCIA DE BAIXA DISCREPÂNCIA (as duas constantes douradas abaixo) em vez
de sorteio: número aleatório amontoa — é fama dele, dois pontos vizinhos por
acaso acontecem o tempo todo —, e esta sequência garante que cada meteoro
novo cai no maior buraco que sobrou. Como o índice cresce leva após leva, a
segunda leva preenche os vãos da primeira, a terceira os vãos das duas, e o
temporal vai FECHANDO a área em vez de repetir.

Determinístico de propósito: mesma conta no host e no cliente, sem semente
viajando na rede.
```

<a id="bloco-5"></a>
## `bloco-5`

```
A PANCADA NO CHÃO, em toda batida. A animação dele é o braço girando e
batendo algo em chamas no chão (folha nova, contato no 7º quadro — ver
impact_frames.gd), e o motor dispara isto exatamente nesse quadro: o fogo
nasce ONDE a arma encosta. É o único elemento que se repete, de propósito
— é ele que amarra os três atos ao mesmo gesto.
```

<a id="bloco-6"></a>
## `bloco-6`

```
ATO 3 — a chuva. Os pontos já vêm ordenados do mais perto do herói pro
mais longe (ver _landing_spots) e o atraso cresce com o índice: a chuva
CAMINHA lane afora a partir do ponto onde ele bateu, em vez de estourar
tudo no mesmo instante.
```

<a id="bloco-7"></a>
## `bloco-7`

```
"direction_x" é o SENTIDO da onda: `state.dir` já é +1 (azul, pro lado
vermelho) ou -1 (vermelho, pro lado azul) — mesma convenção de
fire_pillar_wave_effect.gd. spawn_ex() já entra com isso ANTES do
add_child (o _ready dela dispara os passos) e registra o efeito pro
cliente (ver hero_ultimate_fx.gd).
```

<a id="breathe"></a>
## `_breathe`

```
O sopro sai do peito dele apontado pro inimigo mais DISTANTE ao alcance —
assim o cone atravessa o pelotão inteiro em vez de morrer no primeiro
corpo. Sem ninguém ao alcance, cospe reto lane afora (o golpe nunca fica
sem imagem só porque a lane esvaziou no meio do show).
```

<a id="bloco-9"></a>
## `bloco-9`

```
Mesma cena/evento do sopro da TORRE Infernal (record_cone, ver
infernal_tower._infernal_imp_fire) — sem isto o sopro do ULTIMATE ficava
tão invisível no cliente quanto o da torre ficava antes daquela correção.
size/z aqui são OPCIONAIS em record_cone (ver o comentário lá): o sopro
da torre nunca passa esses dois, então nada muda pra ele.
```

<a id="landing-spots"></a>
## `_landing_spots`

```
Onde os meteoros desta leva caem. Duas forças, de propósito:

 • ESPALHAR — o grosso da leva cai espalhado pela área de castigo (largura
   RADIUS_CELLS à frente dele, altura METEOR_SPREAD_ROWS pra cada lado),
   pela sequência dourada descrita lá em cima. É o "show visual": chove
   fogo num PEDAÇO DE CAMPO, não numa linha.
 • ACERTAR — UM deles por leva cai na cabeça de um inimigo de verdade, e o
   escolhido gira com a leva (tick 0 pega o primeiro alvo, tick 1 o
   segundo...). Sem isso o temporal viraria cenário; com todos mirados, ele
   virava três estouros em cima do mesmo pelotão, que era metade da queixa.

A lista sai ORDENADA pela distância até o herói, e é isso que transforma a
leva numa CASCATA em vez de três estouros no mesmo instante: quem chama casa
o atraso de cada um com essa ordem (ver run_tick e METEOR_STAGGER). Com o
estouro no pé dele abrindo a leva, a leitura vira "ele bateu no chão e o
fogo correu lane afora".
```
