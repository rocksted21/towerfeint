# Notas de `scripts/heroes/ultimates/vampire_ultimate.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
vampire_ultimate.gd — "NOITE DE SANGUE". Uma das 4 receitas de ultimate de
herói (registro em scripts/data/hero_ultimates.gd, contrato documentado em
scripts/heroes/hero_ultimate_system.gd).

O usuário detalhou Orc e Infernal e pediu "algo à altura" pros outros dois
(2026-08-31: "cada herói tem a sua skill própria... PENSE EM ALGO FODA").
A ASSINATURA escolhida pro Vampiro, e o que a separa das outras três:
 - ele é o ÚNICO que DEVOLVE: cada golpe é um DRENO. O sangue sai do
   pelotão em fio e volta pra ele, e o NÚCLEO AZUL se recompõe junto (ver
   CORE_HEAL_PER_TICK). Nos outros três o núcleo só para de tomar dano;
   aqui ele sobe na tela enquanto o golpe acontece — e isso vale mais ainda
   agora que o golpe pode sair a qualquer momento da partida (um uso, sem
   carga, ver BUTTON_TITLE no motor): guardar o dele pro núcleo apanhando é
   escolha do jogador, não regra do jogo;
 - o campo continua trabalhando sozinho depois: os caixões caem, abrem e
   ficam batendo/prendendo a lane por conta própria (ver
   projectile_caixao_vampire.gd) — o Orc limpa na hora, o Vampiro deixa
   armadilha plantada.

Sem arte nova: os caixões da Torre_Vampire_Alcance (que já são
autossuficientes: pousam, abrem e batem em área sozinhos), o pulso de
dreno vermelho/roxo que o roubo de vida do Vampiro já usa, e o estouro
espectral do Fantasma como sopro de morcegos da chegada.

ATENÇÃO HISTÓRICA: esta é a receita que "não fazia absolutamente nada" na
1ª versão (relatado pelo usuário em 2026-08-31 — "ele só anda pro norte e
volta pra posição base"). A causa não estava aqui: o motor marcava o fim do
golpe num instante ABSOLUTO no disparo, e como esta receita era a mais
curta das quatro (1,2s), ela vencia inteira DENTRO do 1,4s de congelamento
da entrada — o estado era limpo antes do primeiro golpe rodar. Hoje o
relógio do motor anda em delta (ver HeroUltimateSystem._process_ticks), e
duração de receita não tem mais como esbarrar na duração da cena.
```

<a id="coffin-scene-lvl3"></a>
## `COFFIN_SCENE_LVL3`

```
O caixão do MEIO do X (slot 2, ver COFFIN_SLOTS) usa a arte de NÍVEL 3 da
torre — pedido do usuário, é só estética: o dano de todos os seis continua
saindo de COFFIN_DAMAGE_PER_TICK/COFFIN_TICK_COUNT abaixo, o nível só troca o
desenho e o "clac" de abrir (ver projectile_caixao_vampire._open_coffin).
```

<a id="tick-count"></a>
## `TICK_COUNT`

```
Mais lento e mais pesado por golpe que o Orc: são 4 dentadas grandes, não
5 cacetadas. Ele anda 3 (não 4): avança pela lane drenando, mas sem a
sanha de empurrão do Orc.
SEIS empurrões, um por caixão (2026-09-07, pedido do usuário: "aumentar o
attack speed dela no ult"). Eram 4 empurrões pra 6 caixões, com dois deles
saindo em par; agora é um gesto por caixão, e a barricada sobe na cadência
da música — a batida dela caiu de dois tempos pra UM (0,465s a 129 BPM, ver
HeroUltimateBeatTuning), então os seis saem em menos tempo do que os quatro
antigos levavam.

O TICK_INTERVAL abaixo só vale se alguém desligar a sincronia de música dela
(downbeat 0): com ela ligada, quem manda na cadência é a batida.
```

<a id="advance-cells"></a>
## `ADVANCE_CELLS`

```
ELA NÃO ANDA (era 3 até 2026-09-07). O usuário, vendo a versão que anda:
"ela não deveria andar em cima desses caixões, fica estranho". Estava certo,
e o motivo é a animação: o golpe dela é um EMPURRÃO com as duas mãos — quem
empurra fica plantado, quem avança é o Orc com o machado. Andando, ela
atravessava por cima dos caixões que ela mesma acabou de plantar (eles vivem
no chão muito depois do show, ver projectile_caixao_vampire.gd).

O golpe dela agora é o oposto do Orc, e é isso que separa os dois: ele
VARRE a lane andando; ela FECHA a lane de onde está, empurrando uma parede
de caixões pra frente.
```

<a id="core-heal-per-tick"></a>
## `CORE_HEAL_PER_TICK`

```
Vida que volta pro núcleo por golpe que ACERTOU alguém. Teto baixo de
propósito (4 golpes = até 8 de vida): é o suficiente pra sentir o núcleo
respirando de novo sem transformar um golpe defensivo em cura infinita.
1 por golpe desde que ela passou a dar 6 (era 2 em 4 golpes = até 8; agora
são 6). O teto baixo é o ponto: dá pra SENTIR o núcleo respirando sem o
golpe defensivo virar cura infinita.
```

<a id="coffin-slots"></a>
## `COFFIN_SLOTS`

```
Caixões: um por golpe, nos 3 primeiros. Cada um cai, espera 1s fechado,
abre e passa a bater em 3 colunas por 4 tiques sozinho (ver
projectile_caixao_vampire.gd) — o estrago deles acontece DEPOIS do show
terminar, é essa a graça.
ONDE cada um cai, em colunas RELATIVAS ao herói no instante da queda. Eles
não vão mais todos "2 à frente": com o caixão 3x maior (ver COFFIN_SCALE) e
o herói andando menos de uma célula entre um golpe e outro, os três nasciam
praticamente empilhados (2026-08-31, pedido do usuário: "os caixões do
vampire ficaram em cima um do outro, faça eles nascerem 1 grid a mais
afastados").

O primeiro cai ATRÁS dele de propósito — é a tampa da porta, na direção do
núcleo azul, o mesmo espírito defensivo do herói entrar na coluna 1. O
segundo aos pés dele e o terceiro à frente: os três selam a lane em vez de
amontoar no mesmo ponto.

Os números são MENORES do que parecem porque o herói também anda entre um
caixão e o outro (~0,75 coluna por golpe, ver HeroUltimateSystem._advance):
o afastamento real é a soma dos dois, ~1,75 coluna. A 1ª tentativa somava
1,6 de offset com o passo dele e dava ~2,5 — os três acabavam espalhados
pelo tabuleiro inteiro em vez de selando um trecho (2026-09-01, pedido do
usuário: "o espaçamento que você deu acho que foi muito").
TODOS PRA FRENTE desde 2026-09-07. O primeiro caía ATRÁS dela (a "tampa da
porta"), o que fazia sentido quando o caixão despencava do céu — mas agora
ele SAI DA MÃO DELA no empurrão (ver _hurl_coffin, e a animação de ataque
nova, que é um empurrão com as duas mãos): arremessar pra trás com um gesto
que empurra pra frente leria como bug. Ela sela a lane à frente, que é por
onde o inimigo vem.
ONDE cada caixão cai: [coluna, fileira] RELATIVAS a ela. A fileira é o que
faz a coisa funcionar — a lane de cena2 tem QUATRO fileiras de largura (ver
FIELD_SPAN), e uma fila horizontal de caixões não sela nada: a tropa passa
por cima ou por baixo e segue.

O caminho até aqui, rodando o jogo e fotografando:
 1. quatro na mesma fileira, uma coluna à frente da outra → viraram um
    TRONCO só (o caixão é desenhado 3x maior que o da torre, ver
    COFFIN_SCALE, e quatro colados na mesma altura viram uma barra marrom);
 2. quatro em DIAGONAL cruzando a faixa → leu como barricada de verdade;
 3. e agora SEIS, fechando um X (pedido do usuário: "solta mais 2 caixões
    formando um X, e faça 1 grid pra trás, pra ser um ult defensivo, pra
    salvar o núcleo").

O X são as duas diagonais: a "\" inteira (slots 0-3) mais os dois cantos que
faltavam da "/" (slots 4 e 5) — o meio da "/" já está coberto, porque é
exatamente onde as duas se cruzam. Seis corpos, duas linhas, uma porta
fechada.

E UM GRID PRA TRÁS: o conjunto começa meia coluna à frente dela em vez de
uma coluna e meia. Ela entra na coluna 1 (ENTRY_COLUMN), ou seja, na porta
do próprio núcleo — o X agora fecha ESSA porta, que é o que o golpe existe
pra fazer. As duas colunas de recuo saíram justamente da diferença entre
"barricada no meio do caminho" e "barricada na frente da minha base".
```

<a id="coffin-by-tick"></a>
## `COFFIN_BY_TICK`

```
Qual slot voa em cada empurrão — um por gesto, seis gestos. A ORDEM é o
desenho do X sendo traçado: começa pela dupla de PERTO (a parede na cara
dela, que é a urgência de um golpe defensivo), fecha o meio, e termina nas
duas pontas de LONGE.
```

<a id="coffin-scale"></a>
## `COFFIN_SCALE`

```
O caixão da torre pousa em escala 0,5 (metadata/travel_end_scale na cena,
ver tower_projectile_flight.gd). Aqui ele cai TRÊS VEZES maior que aquilo
(2026-08-31, pedido do usuário: "os efeitos, como os caixões, acho q
deveriam ser maiores, aumente em 3x") — é o golpe único da partida, não o
tiro de rotina de uma torre, e um caixão do tamanho de uma tropinha não
sustentava a cena.
```

<a id="coffin-flight-seconds"></a>
## `COFFIN_FLIGHT_SECONDS`

```
Tempo de VOO do caixão, da mão dela até o chão, e a altura do arco no meio
do caminho. Um pouco mais lento que a queda antiga (0,34) de propósito: é o
tempo que a marca no chão (ver CoffinLandingMark) precisa pra ser lida.
METADE do que era (0,42 -> 0,21, pedido do usuário: "os caixões caírem no
dobro da velocidade atual"). Com ela empurrando um por batida, um voo de
quase meio segundo ainda estava no ar quando o próximo saía.
```

<a id="coffin-linger-seconds"></a>
## `COFFIN_LINGER_SECONDS`

```
Quanto cada caixão FICA no chão depois de parar de bater (ver
projectile_caixao_vampire.setup_coffin). O ciclo de dano dele dura
1s + 4 x 0,5s = 3s; o show inteiro, do primeiro empurrão até a câmera voltar,
dá ~4,7s. Estes 4,5s garantem que o X esteja INTEIRO na tela do primeiro ao
último quadro da cena — era exatamente isso que faltava ("os primeiros
caixões estão sumindo conforme os novos são colocados").
```

<a id="bloco-11"></a>
## `bloco-11`

```
play_tower_impact (e não play_troop_attack): a "voz de combate" das
tropas às vezes fica MUDA de propósito pra não virar metralhadora de som
(ver AudioManager._tocar_voz_de_combate) — num golpe que acontece 1x na
partida inteira nenhum estalo pode faltar.
```

<a id="on-finish"></a>
## `on_finish`

```
Último gole, com o que sobrou: mais um sopro em cima dele e o anel de novo,
fechando a cena no mesmo tom em que abriu.
Fecha no mesmo tom em que abriu. NÃO toca mais o som de caixão abrindo aqui
(2026-09-01): são três caixões, mas esse quarto "clac" sem caixão nenhum na
tela fazia parecer que um deles tinha nascido em cima do outro — o usuário
contou quatro. O som de caixão agora só existe onde existe caixão.
```

<a id="hurl-coffin"></a>
## `_hurl_coffin`

```
UM CAIXÃO ARREMESSADO. Ele sai das MÃOS dela no quadro do empurrão, voa em
arco e crava no chão à frente — em vez de despencar do céu como até
2026-09-07 ("esses caixões estão aparecendo do nada, tá estranho").

A troca não é só estética: a animação de ataque nova dela é um EMPURRÃO com
as duas mãos (PixelLab, contato no 4º quadro, ver impact_frames.gd), e o
motor agora dispara o efeito exatamente nesse quadro. Ou seja, o gesto e o
caixão viraram a MESMA ação — é ela que joga, não o céu que entrega.

setup_coffin() entra ANTES de play_impact() (é ele que guarda time/dano/
coluna/tiques, ver projectile_caixao_vampire.gd), e play_impact() é o gancho
de "pousou" — a partir dali o caixão toca sozinho: 1s fechado, abre, bate 4
tiques em 3 colunas e se apaga.
```

<a id="column"></a>
## `column`

```
SEM O TETO DE MEIO-CAMPO desde 2026-09-07 (pedido do usuário: "acho que
podemos tirar essa limitação"). Era ele o "último caixão bugado, caindo
em cima do terceiro": os offsets são relativos ao herói, e quando ela
terminava o avanço perto da metade do mapa, o clampf grudava os últimos
na MESMA coluna limite — quanto mais fundo ela chegava, mais empilhados
eles ficavam. Agora o único limite é a borda do tabuleiro, e o
espaçamento que os offsets prometem é o que aparece na tela.

O teto de meio-campo continua valendo pro que importa: o HERÓI não anda
além dele e os golpes DELE não alcançam além dele (ver MAX_STRIKE_COLUMN).
O caixão é uma armadilha plantada, não o braço dela.
```

<a id="bloco-15"></a>
## `bloco-15`

```
Só o VOO (puramente decorativo — ver o comentário grande em
NetMatch.record_ultimate_travel): o caixão do cliente NUNCA recebe
setup_coffin()/play_impact() — ele é um nó de GAMEPLAY de verdade aqui
(abre e bate sozinho por tiques depois de pousar), e replicar isso
rodaria simulação no cliente. Ele só voa e fica fechado do outro lado; o
dano da área já chega pela vida sincronizada. (O cliente vê o trajeto em
linha reta, sem o arco — é o que o protocolo de trajeto sabe fazer, e a
diferença de meia parábola não vale um campo novo no retrato.)
```

<a id="fly"></a>
## `fly`

```
O ARCO. `tween_method` e não `tween_property` porque o caminho não é uma
reta: é a reta MAIS um seno que sobe e desce — o mesmo truque do pulo de
impacto das tropas, só que percorrendo distância. O giro segue a mesma
curva (0 -> torto -> 0), então ele POUSA DE PÉ: o caixão vive muito depois
do show (abre e bate sozinho, ver projectile_caixao_vampire.gd) e ficaria
torto no chão pelo resto da partida.
```
