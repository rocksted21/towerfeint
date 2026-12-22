# Notas de `scripts/troops/troop_pathing.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_pathing.gd — POR ONDE a tropa anda (quebra de troop_movement.gd,
2026-09-09). Tudo que decide a POSIÇÃO alvo antes do passo: até onde
avançar (a nota de cada x possível), a deriva dentro da lane larga, o funil
que aperta a marcha perto do núcleo, a separação entre corpos que se
encostam, o recuo do slot, o desvio lateral quando o caminho fecha e a
quebra de formação.

As consts de deriva/separação/recuo vieram junto: elas só existem pra estas
funções e ninguém de fora lê `TroopMovement.<CONST>`.
```

<a id="score-goal-x"></a>
## `_score_goal_x`

```
Em que x esta tropa PONTUA — a linha de chegada da rota dela.

É A COLUNA DO PORTÃO INIMIGO: COLS-1 pro azul, 0 pro vermelho (ver
game.CORE_POS_* e scripts/rendering/core_gate.gd, que desenha a muralha
exatamente nessas duas colunas).

2026-09-06: era x >= COLS pro azul e x < -RED_SCORE_INSET pro vermelho —
as duas FORA do tabuleiro, atrás dos docks laterais. A tropa cruzava uma
linha imaginária num lugar que a câmera nem mostrava, e o jogador nunca via
acontecer a única coisa que ganha a partida (queixa de um jogador novo, que
terminou uma partida inteira sem descobrir qual era o objetivo). Agora ela
morre BATENDO na muralha, na tela.

De quebra some o RED_SCORE_INSET, que era a gambiarra de 2026-08-30 pra
igualar as marchas: com as linhas em 0 e COLS-1, os dois lados andam 10
células e a simetria sai de graça. E o campo passa a usar a MESMA regra que
a faixa de virada já usava (portal nas colunas 0 e COLS-1, logo abaixo).

Na FAIXA DE VIRADA a linha é o PORTAL do inimigo (ver
ComebackLaneSystem.portal_cell), não a borda: a faixa é uma rota fechada
entre os dois portais, e mandar a tropa continuar até a altura do núcleo
(que fica lá no meio do tabuleiro, fora da faixa) fazia ela sair andando pra
fora do chão desenhado antes de pontuar — queixa do usuário 2026-09-01.
Como os dois portais ficam nas colunas 0 e COLS-1, as duas marchas
continuam do mesmo tamanho.
2026-09-06 (segunda passada): faltava o MEIO CÉLULA. troop.x é contínuo e
vira pixel por ORIGIN.x + x * CELL, enquanto a coluna vira pixel por
ORIGIN.x + (col + 0.5) * CELL (ver game.CORE_POS_*). Devolver a coluna crua
deslocava a linha de chegada 16px pra ESQUERDA nos dois times — e como os
dois andam em sentidos opostos, o mesmo erro tinha sinais opostos na tela: o
azul sumia 16px ANTES de encostar no núcleo vermelho e o vermelho passava
16px ALÉM do núcleo azul, pontuando um pouco depois do alvo (queixa do
usuário: "parece que ela está andando um pouco a mais de onde o núcleo
está"). Com o +0.5 a tropa morre exatamente em cima do núcleo, dos dois
lados, e as duas marchas continuam do mesmo tamanho.
```

<a id="target-team"></a>
## `target_team`

```
2026-09-06 (3ª passada): a linha de chegada era COLS-1 + 0.5 pro azul e 0.5
pro vermelho — as colunas do PORTÃO, casadas com a posição do núcleo só por
coincidência. No dia em que o núcleo foi morar no vão da dock
(game.CORE_POS_*, x = -36 / 388, FORA do tabuleiro) as duas linhas ficaram
~1 célula curtas e cada uma pra um lado — "o dano é causado em outro grid"
(queixa do usuário). Agora a linha É a borda do nó "HitBox" que ele
desenhou dentro da arte do núcleo: azul vem da esquerda e para na borda
ESQUERDA do núcleo vermelho, vermelho o contrário. Sem hitbox (a arte só
nasce no 1º _process da camada) cai no palpite antigo.
```

<a id="wide-drift-speed"></a>
## `WIDE_DRIFT_SPEED`

```
Quanto da faixa (2 fileiras) a tropa atravessa por segundo. Baixo de
propósito: é um exército se acomodando na estrada, não gente correndo de um
lado pro outro.
SEM USO desde 2026-08-29 (o passeio aleatorio saiu da cadeia de prioridade
vertical, ver _drift_inside_wide_lane). Mantidos so pra quem quiser
ressuscitar o comportamento saber com que numeros ele rodava.
```

<a id="converge-max-rows"></a>
## `CONVERGE_MAX_ROWS`

```
Quantas fileiras de diferenca ainda contam como "encontro" para alcance e
especiais (ver o uso em _wide_converge_offset). Melee tem um raio próprio de
atração dentro do próprio grid: começa a alinhar até 2 grids na horizontal e
aceita até 1.6 fileiras de diferença, sem alterar seu alcance de ataque de 0.78.

1.2 -> 0.7 em 2026-08-29 (pedido do usuario: "tem uma cola no combate...
remova essas travas, deixe as tropas mais livres, com vida propria"). Para
alcance e especiais, 1.2 era MAIOR que o alcance que faz a tropa parar pra
brigar (TROOP_MELEE_RANGE 0.78), entao o alinhamento virava PERSEGUICAO.
Melee usa agora um raio separado, limitado ao grid de origem e a 2 grids no
eixo da marcha: ajusta a altura perto do encontro sem aumentar o alcance que
inicia golpe nem cruzar entre os grids norte e sul. A busca de alinhamento é
recalculada no máximo a cada 0,3s por tropa, com fases distribuídas para não
concentrar a varredura de uma leva inteira no mesmo quadro.
```

<a id="wide-drift-margin"></a>
## `_wide_drift_margin`

```
Quanto das bordas da faixa este pelotão precisa deixar livre: quanto mais
sprites, mais aberta é a formação dele (ver
Visuals._visible_group_member_offsets) e mais longe da borda o CENTRO tem
que ficar pra nada vazar pra fora da lane.
```

<a id="bloco-7"></a>
## `bloco-7`

```
Ninguem se alinha com quem esta FLANQUEANDO (ver
_advance_flank_maneuver). Era a "cola" que o usuario viu: o elite dava a
volta e o inimigo que ele estava rodeando escorregava junto, na mesma
altura, como se estivesse grudado — a manobra virava um empate andando
de lado. Quem esta sendo rodeado tem que FICAR, senao nao existe rodear.
```

<a id="bloco-8"></a>
## `bloco-8`

```
Campo unico (ver FIELD_LANE): sem esta trava, uma tropa no topo do campo
escorregaria as 4 fileiras inteiras pra colar na altura de um inimigo la
embaixo, e o exercito todo desabaria numa linha so — o mesmo amontoado de
antes, agora por atracao em vez de fila. O encontro so vale pra quem JA
esta quase na mesma altura: e ajuste fino de contato, nao busca de alvo.
```

<a id="core-funnel-cells"></a>
## `CORE_FUNNEL_CELLS`

```
Lane larga (cena2): em vez de nascer grudada numa das duas fileiras e andar
em linha reta a vida toda, a tropa mira uma altura qualquer dentro da faixa
e vai escorregando até lá; ao chegar (ou vencer o tempo), mira outra. É o
que faz as duas fileiras lerem como UMA estrada larga em vez de dois
trilhos paralelos. No mapa clássico não faz nada.
CADEIA DE PRIORIDADE VERTICAL (reescrita 2026-08-29, analise do usuario:
"qnd uma tropa ta brigando com outra ela decide andar rapidamente na
vertical e a tropa engajada acompanha o movimento").

O bug nao era de uma regra: eram TRES forcas verticais rodando ao mesmo
tempo, todo frame, inclusive no meio da luta — o passeio aleatorio
(WIDE_DRIFT), o encontro (_wide_converge_offset) e o empurrao entre aliados
(_apply_wide_separation). Uma tropa lutando sorteava uma altura nova e subia;
a inimiga, que estava convergindo pra altura DELA, ia junto; e as duas
deslizavam de lado ainda trocando golpes. Ninguem estava errado sozinho.

Agora e uma escolha so por frame, nesta ordem:
  1. LUTANDO -> altura CONGELADA. Quem esta em combate nao escorrega, ponto.
     E o que faz o confronto ficar parado no lugar onde comecou.
  2. Inimigo perto e quase na mesma altura -> alinha (ajuste fino de
     contato, ja limitado a CONVERGE_MAX_ROWS).
  3. Caso contrario -> so o empurrao entre aliados.

O passeio aleatorio foi REMOVIDO de vez. Ele existia pra 2 fileiras parecerem
uma estrada larga; num campo de 4 fileiras ele so produzia o zigue-zague sem
motivo que o usuario viu. O que da vida ao movimento agora e o desvio de
aliado (_sidestep_around), que tem causa visivel na tela.
Quantas células antes da linha de chegada a tropa começa a ser puxada pro
centro. Curto de propósito: o afunilamento é a última curva antes da boca do
núcleo, não uma correção que desmancha a formação no meio do campo.
```

<a id="core-funnel-offset"></a>
## `_core_funnel_offset`

```
Altura (em wide_offset) que esta tropa deve ter AGORA por causa do
afunilamento, ou -1 se ela ainda não chegou no trecho final.

0.5 é o centro da faixa, e não é número escolhido no olho: com FIELD_LANE=2 e
FIELD_SPAN=3, wide_offset 0.5 vira a fileira visual 3.5, que em pixel é
y = 112 — exatamente game.CORE_POS_*.y. Um lugar só decide onde o núcleo
está; isto aqui só concorda com ele.

A força cresce ao QUADRADO conforme a tropa se aproxima: longe quase não
puxa (a formação continua aberta), e no último instante puxa inteiro. Em
dist = 0 o fator é 1, então a tropa chega no núcleo centrada de verdade, sem
depender de quantos quadros ela levou pra percorrer o trecho.
```

<a id="lane"></a>
## `lane`

```
O CENTRO pra onde afunila também sai do hitbox agora, não do meio da faixa
(wide_offset 0.5). O núcleo mora ~0.7 fileira acima do centro do campo (ver
game.CORE_POS_*.y vs. a fileira 3.5), então puxar pro meio deixava a tropa
passando por baixo do alvo — a outra metade do "torto". Converte a fileira
visual do hitbox de volta pra wide_offset (visual_row = lane + off * span).
```

<a id="bloco-12"></a>
## `bloco-12`

```
O CORPO DO HERÓI (2026-09-07, ver scripts/heroes/hero_body.gd) entra
ANTES de tudo nesta cadeia, porque ele não negocia com as outras forças
verticais: um corpo passando por cima é a razão mais forte que existe pra
uma tropa mudar de altura. Andando ele EMPURRA (inclusive quem está
brigando); parado, quem contorna é só quem não está em combate — por isso
a segunda chamada fica lá embaixo, depois das travas.
```

<a id="bloco-13"></a>
## `bloco-13`

```
Quem esta flanqueando tem rota vertical PROPRIA (ver
_advance_flank_maneuver) e precisa sair fora daqui. Sem esta linha as duas
forcas se anulavam todo frame: o flanco empurrava o elite 0.9 fileira pra
longe do inimigo e o encontro (_wide_converge_offset, logo abaixo) puxava
ele de volta pra altura DESSE MESMO inimigo. O usuario descreveu como
"parece que tem uma barreira" — era exatamente isso, dois donos do mesmo
wide_offset no mesmo frame.
```

<a id="funnel"></a>
## `funnel`

```
AFUNILAMENTO NO NÚCLEO (2026-09-06). O núcleo é UM ponto no centro da
faixa, não uma parede das 4 fileiras — então quem se ajusta é a tropa: nas
últimas células ela é puxada pro centro e ENTRA nele. É o que faz um ponto
único ler como objetivo; sem isto, a tropa que marcha na fileira de baixo
passa ao lado do alvo e pontua no vazio, que foi exatamente a queixa que
matou a versão "muralha" deste mesmo dia.

Vem ANTES do encontro e da separação de propósito: nesse trecho final não
existe mais formação a manter: existe uma boca pra entrar.
```

<a id="separacao-2d"></a>
## `_apply_wide_separation` (2026-09-17)

```
Saiu daqui: a colisão entre corpos agora é 2D e mora em TroopSeparation
(scripts/troops/troop_separation.gd, ver troops__troop_separation.md). Tropa
brigando também passa por ela (âncora: só vertical). Esta função só repassa.
```

<a id="separation-range-x"></a>
## `SEPARATION_RANGE_X`

```
"Colisão" macia entre tropas ALIADAS (pedido do usuário 2026-08-26: "caso
uma tropa esbarre com outra, dá pra fazer elas não se esbarrarem ou andarem
um pouco pro outro lado? como se tivesse um collision").

NÃO é física de verdade, e isso é de propósito: nenhuma tropa aqui tem
CharacterBody nem colisor — o x delas é avançado na mão (ver _advance_troop)
e o y é o wide_offset. Botar corpo físico brigaria com os dois. O que esta
função faz é STEERING: quem está encavalado empurra o vizinho pra cima ou
pra baixo DENTRO da faixa da lane, que é justamente o eixo que sobra. Na
tela o efeito lido é o mesmo — dois pelotões que se cruzam abrem espaço um
pro outro em vez de passar por dentro.

Só entre ALIADOS. Contra o inimigo quem manda é o encontro
(_wide_converge_offset logo acima), que puxa as duas linhas pra MESMA
altura de propósito — empurrar ali desmancharia a linha de frente na hora
exata em que ela deve se formar.

Só vale na lane larga (a função que chama já sai fora se não for): no mapa
clássico a lane tem 1 fileira só e não existe "outro lado" pra onde desviar.
Quanto mais encavalados, mais forte o empurrão; a força satura em 1.0 pra
uma tropa cercada não ser catapultada pra fora da faixa.
```

<a id="separation-range-rows"></a>
## `SEPARATION_RANGE_ROWS`

```
2026-08-29 (campo unico): estes dois eram medidos em unidade de
wide_offset, que valia UMA fileira quando a faixa tinha 2. No campo de 4
fileiras o mesmo 0.5 viraria 1.5 fileira de raio e 5.4 fileiras/s de
velocidade — o exercito inteiro se catapultaria pras bordas e ficaria
tremendo. Agora sao FILEIRAS de verdade e a conversao pra wide_offset
acontece na hora de aplicar (dividindo por game.FIELD_SPAN), entao mexer no
tamanho do campo no futuro nao desregula o empurrao de novo.
```

<a id="row-span"></a>
## `_row_span`

```
Quantas fileiras vale 1.0 de wide_offset PRA ESTA TROPA. Passou a depender da
lane em 2026-09-01, com a FAIXA DE VIRADA (ver comeback_lane_system.gd): o
campo espalha por game.FIELD_SPAN fileiras, a faixa por bem menos, e as duas
existem ao mesmo tempo no mesmo mapa. Quem sabe a conta é game._lane_row_span
(fonte única, a mesma que _troop_visual_row usa pra desenhar) — o maxf(…, 1.0)
aqui é só o piso de divisor: fora de faixa larga nenhuma lane espalha, e o
span vira 1 fileira, exatamente como era antes.
```

<a id="bloco-18"></a>
## `bloco-18`

```
is_same, não ==: em GDScript o == de Dictionary compara CONTEÚDO, e
duas tropas iguais recém-nascidas (mesmo tipo, mesma vida, mesmo x)
passariam por "a mesma tropa" e nunca se empurrariam — que é
exatamente o caso que esta função existe pra resolver.
```

<a id="bloco-19"></a>
## `bloco-19`

```
Empatadas na mesma altura exata (o caso do spawn): sem desempate
as duas escolheriam o mesmo lado e ficariam grudadas pra sempre.
Quem está na frente na marcha sobe, quem está atrás desce — a
regra é a mesma pros dois lados da comparação, então elas sempre
escolhem sentidos opostos.
```

<a id="ally-follow-gap"></a>
## `ALLY_FOLLOW_GAP`

```
Espaço mínimo entre dois corpos ALIADOS na mesma lane, em células
(2026-08-29, junto com o desligamento do pelotão — ver
TroopCombat._can_join_groups). Com o agrupamento ligado isto não precisava
existir: 10 corpos ocupavam UMA posição só. Sem ele, cada corpo tem x
próprio e nada impedia dois de marcharem exatamente sobre o mesmo ponto.

A regra é só "não ande por cima de quem está na sua frente": quem alcança um
aliado à frente para e espera a vaga abrir. Isso já transforma a coluna em
fila sozinha, sem precisar de sistema de vaga/fileira — e o empurrão
vertical que já existe (_apply_wide_separation) continua abrindo os dois de
lado dentro da faixa larga, então o resultado é uma coluna de ~2 de largura,
não fila indiana.

0.7 célula = ~22px, um pouco mais largo que o sprite (32px *
TROOP_VISUAL_SCALE 0.625 = 20px): encosta sem sobrepor.
```

<a id="slot-standoff"></a>
## `SLOT_STANDOFF`

```
Velocidade do desvio lateral e quanto a tropa ainda avanca enquanto contorna.
O avanco nao vai a zero de proposito: parar de vez era exatamente o que
fazia a fila congelar. Ela anda devagar E abre pro lado ao mesmo tempo, entao
sai do caminho sozinha em vez de esperar o outro morrer.
FORMACAO POR SLOT (2026-08-29, ideia que estava anotada desde 2026-08-26 e
nunca tinha sido feita): quantos grids atras da propria LINHA DE FRENTE cada
tipo de tropa se segura.

Por que a referencia e a linha ALIADA e nao o inimigo: a tropa ja parava
sozinha quando um inimigo entrava no alcance dela (_troop_is_blocked). O
problema e ANTES do contato — todo mundo marcha na mesma velocidade, entao
quem nasceu primeiro fica na frente pra sempre. Um arqueiro que nasceu antes
do guerreiro liderava a carga e morria como guerreiro, e a torre DISTANCIA de
40 de ouro entregava uma tropa cujo alcance era enfeite.

"frente" = o aliado FRONTLINE mais avancado (ver "frontline" em
troop_registry.gd). Sem nenhum frontline vivo por perto, o limite nao existe e
a tropa avanca normal — um arqueiro desacompanhado luta em vez de ficar
parado esperando uma escolta que nao vem.
"melee_especial" entrou em 2026-08-29 (pedido do usuario: "o elite ta morrendo
facil pq coincide dos melee base morrerem... o legal seria os elites esperarem
os melee nascerem pra irem atras deles um pouco"). O numero e bem menor que o
do alcance de proposito: o elite briga no corpo a corpo, ele so nao pode ser
quem CHEGA primeiro. Meio grid ja basta pro melee_base tomar o primeiro contato.
```

<a id="formation-zone-cols"></a>
## `FORMATION_ZONE_COLS`

```
A formacao so vale PERTO DO PROPRIO SPAWN (2026-08-29, pedido do usuario:
"essa formacao de combate eu acho que deve ser feita apenas ali no comecinho o
spawn, no grid 1 e 2, depois deixa solto").

Isto SUBSTITUI a "trava de mao unica" (o sinalizador "standoff_released") que
existia aqui antes. O problema que aquela trava resolvia era real: o limite era
recalculado todo frame contra o frontline vivo mais avancado, entao quando o
melee da frente morria e um substituto nascia la no spawn, a referencia pulava
pra tras e a tropa que ja estava adiantada simplesmente PARAVA no meio do campo,
tomando dano de torre pra sempre. So que resolver aquilo com um sinalizador
permanente era remendo — a posicao ja dizia tudo. Quem passou do grid 2 esta em
campo aberto e nao tem mais formacao nenhuma, ponto: nao ha o que recalcular,
nao ha estado pra guardar, e nao ha como uma morte la atras congelar quem ja
avancou.
```

<a id="bloco-23"></a>
## `bloco-23`

```
FORMACAO DE COMBATE DESLIGADA (2026-08-30, pedido do usuario): as tropas
agora nascem uma por vez na ordem certa, entao a "trava" de segurar o
alcance/especial/elite atras da linha de frente nao e mais necessaria — e
quando o time nao tinha nenhum melee_base ela prendia todo mundo no grid 1
esperando uma escolta que nunca vinha. "Sem limite" TEM sinal (ver abaixo):
INF pro azul (testado com x < limite), -INF pro vermelho (x > limite).
```

<a id="no-limit"></a>
## `no_limit`

```
"Sem limite" tem SINAL: o azul avanca aumentando x e o vermelho diminuindo,
entao o vermelho e testado com `x > limite`. Devolver INF pros dois (bug de
2026-08-29) fazia `x > INF` ser sempre falso e CONGELAVA todo melee vermelho
no spawn — o time inteiro parado em coluna na borda direita.
```

<a id="bloco-25"></a>
## `bloco-25`

```
Nunca se segurar num ponto de onde nao da pra atirar: o recuo e limitado
pelo alcance da propria tropa, medido a partir do contato de melee. Assim
mexer no alcance de uma tropa reajusta a formacao dela sozinho, e nenhuma
fica parada olhando a briga de longe.
```

<a id="bloco-26"></a>
## `bloco-26`

```
Linha de frente com a formacao quebrada (ver
TroopCombat._formation_is_broken) nao serve mais de escudo: quem se
escondia atras dela sai da formacao e avanca exposto enquanto o prazo
corre. E ISTO que a manobra de flanco premia — nao "o alvo vira
fantasma", que era o efeito errado de antes.
```

<a id="post-win-charge-secs"></a>
## `POST_WIN_CHARGE_SECS`

```
INVESTIDA PÓS-VITÓRIA (2026-08-29, pedido do usuário: a linha de frente
empurrava 2 grids e o embate voltava pro meio — nada de vencer a briga
deixava a tropa em vantagem). Agora, quando um corpo de LINHA DE FRENTE
(melee_base / melee_especial) estava trocando golpe e o inimigo à sua
frente morre/some, ele ganha um tranco: corre `POST_WIN_CHARGE_SECS`
segundos a `POST_WIN_CHARGE_SPEED_MULT` da marcha, ignorando a formação,
antes do próximo reforço inimigo se formar. Vencer o duelo vira TERRENO.
Só conta se a briga durou pelo menos `POST_WIN_MIN_FIGHT_SECS` (um roçar de
alcance que não chegou a virar luta não dá investida).

REMOVIDA em 2026-09-25 (pedido do usuário): a disparada de ~1,6s depois
de vencer o 1x1 destoava do jogo atual. Quem vence volta a andar na
velocidade normal e respeitando a formação.
```

<a id="break-formation"></a>
## `_break_formation`

```
Quebra a formacao do grupo flanqueado: por FORMATION_BROKEN_DURATION segundos
ele deixa de contar como linha de frente pros proprios aliados (ver o uso de
ts._formation_is_broken em _standoff_limit), entao o alcance/especial que se
escondia atras dele avanca exposto. Ele continua brigando e bloqueando
normalmente — ver o comentario em TroopCombat._formation_is_broken pra por que
mexer em bloqueio aqui era errado.

Marcar so o alvo (e nao soltar "standoff_released" na lane inteira, como fazia
a primeira versao) mantem o efeito TEMPORARIO e local: a lane volta ao normal
sozinha quando o prazo vence, em vez de degradar a partida pra sempre.
```

<a id="ranged-congestion-threshold"></a>
## `RANGED_CONGESTION_THRESHOLD`

```
QUEBRA DE FILEIRA DO ALCANCE SOB LOTACAO (2026-09-02, pedido do usuario: "as
de nivel 1 quebram a regra qnd houver mtas tropas, ficam mais a frente mas
atras dos melee ainda, e as de nv2 no meio da nv1 e nv3"). O alcance para de
marchar assim que um inimigo entra no proprio alcance de tiro
(ts._troop_is_blocked/ts._troop_range) — como o alcance de tiro nao muda por
nivel, os tres niveis paravam sempre na MESMA celula e se empilhavam ali.

So dispara com lotacao de verdade na lane (RANGED_CONGESTION_THRESHOLD
corpos vivos do mesmo time): com poucas tropas em campo o alcance para no
lugar de sempre, exatamente como hoje. So NAO mexe no alcance de TIRO
(ts._troop_range, usado pra disparar de verdade) — so no ponto onde a marcha
para, entao a tropa so anda um pouco mais perto antes de travar, ela nao
passa a acertar de mais longe.
```

<a id="ranged-congestion-stop-fraction"></a>
## `RANGED_CONGESTION_STOP_FRACTION`

```
Fracao do alcance de tiro que cada nivel ainda respeita antes de parar.
Nivel 1 quebra mais a regra (para bem mais perto, avanca mais); nivel 3
quase nao quebra (para quase no alcance cheio, fica mais atras); nivel 2 no
meio dos dois — exatamente a leitura em 3 camadas que o usuario pediu.
```

<a id="movement-is-blocked"></a>
## `_movement_is_blocked`

```
Mesma regra de ts._troop_is_blocked, so que o alcance ("alcance" slot) para
mais PERTO do inimigo quando a lane esta lotada — ver bloco acima. A decisão
é atualizada a 10 Hz por tropa; o movimento em si segue por frame. Toda outra
tropa (melee, elite, especial) usa o alcance de tiro de sempre, sem mudança.

No campo largo, o vetor de separação entre aliados também é atualizado a
10 Hz, distribuído pela fase de cada tropa; a aplicação vertical do vetor segue
por frame para não virar movimento em degraus.
```

<a id="bloco-32"></a>
## `bloco-32`

```
ENTULHO (variante do Bastiao, 2026-09-02): corpo inimigo no chao segura a
marcha por poucos segundos. Fica DEPOIS do laco de tropas de proposito —
entulho e o caso raro, nao vale pagar a varredura antes do bloqueio
normal.
```

<a id="ally-ahead"></a>
## `_ally_ahead`

```
Devolve o aliado que esta na frente atrapalhando, ou {} se o caminho esta
livre. Devolvia um bool ate 2026-08-29 — quem chamava so sabia PARAR. Agora
quem chama recebe o corpo e pode contornar (ver _sidestep_around).

SO MELEE TRAVA MELEE (2026-09-02, pedido do usuario: "as tropas melee
precisam ter caminho livre atraves das tropas alcance e elite... esta
congestionando tudo"). Alcance e elite (slot "especial") avançam pouco e
ficam parados atirando/lutando no lugar — um melee que nasce atrás delas
não tem por que fazer fila esperando, ele so precisa passar por CIMA (ao
lado, na pratica) e seguir pra frente. Vale pros dois lados: um alcance ou
elite nunca segura ninguem, so melee segura melee.
```

<a id="bloco-34"></a>
## `bloco-34`

```
is_same, não ==: o == de Dictionary compara CONTEÚDO, e dois corpos
recém-nascidos idênticos passariam por "a mesma tropa" — exatamente
o caso que esta função existe pra resolver (mesma armadilha de
_apply_wide_separation).
```

<a id="bloco-35"></a>
## `bloco-35`

```
Na faixa larga, dois corpos em alturas bem diferentes não se
sobrepõem — um não precisa parar pelo outro, passa ao lado. Mesma
unidade e mesmo limiar do empurrão lateral (SEPARATION_RANGE_Y) pras
duas regras concordarem sobre o que conta como "encavalado".
BUG 2026-08-29 (o amontoado parado da foto do usuario): esta saida
estava presa a game.wide_central_lane, e a comparacao era em unidade de
wide_offset. Fora da faixa larga a altura NUNCA diferia, entao nenhuma
tropa jamais podia passar por outra — virava fila indiana permanente e o
exercito congelava atras do primeiro corpo. Eu tinha dado o freio sem
dar o desvio.

Agora a conta e em FILEIRAS de verdade (a mesma regua do resto do campo):
quem esta a mais de meia fileira na vertical passa ao lado, sempre, em
qualquer mapa. Com 4 fileiras de campo e a separacao empurrando de lado o
tempo todo (_apply_wide_separation), sempre existe pra onde escoar.
```

<a id="ima-de-alinhamento"></a>
## O ÍMÃ DE ALINHAMENTO ERA MAIOR QUE O CAMPO (2026-09-17)

─── O SINTOMA ───
Uma torre elite nível 3, 6 tropas, e no combate uma montoeira ilegível no meio
da lane — com o 1x1 ligado e funcionando. Ver
[[troops__troop_body_corridor]]#cabecalho pro pedido inteiro.

─── A CONTA ───
`_wide_converge_offset` alinha a tropa com a altura do inimigo mais próximo.
Pra PORRADA a régua era `MELEE_ATTRACTION_MAX_ROWS = 1.6` fileiras, dentro de
`MELEE_ATTRACTION_RANGE = 2.0` células à frente.

- 1.6 fileiras = **51 px**.
- A metade do campo onde a tropa anda tem **48 px** (`CELL` 32 × `FIELD_SPAN`
  3 = 96 px, partidos em duas).

Ou seja: o ímã cobria a metade INTEIRA. Toda melee com um inimigo a até 2
células à frente era puxada pra altura do MESMO inimigo — a vaga de briga é 1,
mas o ALINHAMENTO era coletivo e não pergunta nada sobre vaga. A folga por
corpo (`converge_jitter`, ±0.06 de `wide_offset`) é ±5,8 px, contra 16 px de
corpo e ~32 px de sprite: a leva inteira cabia numa fita de ~12 px de altura.

─── A REGRA ───
A régua caiu pra **0.5 fileira (16 px)** e saiu do código pro Inspector
(`TroopConvergeTuning`, `res://tuning/troop_converge_tuning.tres`). Com 0.5 só
se alinha quem já está praticamente na linha do inimigo; as outras seguem no
próprio sub-trilho, e é aí que os dois 1x1 paralelos por metade aparecem.

As consts `MELEE_ATTRACTION_*` / `CONVERGE_MAX_ROWS` / `WIDE_CONVERGE_RANGE`
continuam no arquivo como o padrão de quem põe `enabled = false` no .tres.

─── O RISCO A VIGIAR NO PLAYTEST ───
Os dois sub-trilhos de uma metade estão a 1 fileira (32 px) um do outro. Com o
ímã em 0.5, uma leva do sub-trilho de cima **não é mais atraída** por uma do de
baixo. Se os dois lados alimentarem sub-trilhos opostos da mesma metade, elas
podem se cruzar sem brigar e correr direto pro núcleo. Se isso aparecer, o
número a subir é este — `melee_attraction_max_rows`, entre 0.5 e 1.0 (a partir
de 1.0 o empilhamento volta).
