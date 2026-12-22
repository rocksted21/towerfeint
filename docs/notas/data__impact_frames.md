# Notas de `scripts/data/impact_frames.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
impact_frames.gd — sétimo pedaço tirado do arcane_feint_match.gd
(2026-08-21, continuação do refactor pra desinchar o arquivo gigante).
Só DADO puro aqui — em qual frame do sprite de ataque o golpe (herói ou
tropa) acerta de verdade — nenhuma lógica de sincronização mora aqui,
isso continua todo em arcane_feint_match.gd. O arquivo grande
referencia isto com o MESMO nome de sempre.
```

<a id="hero-attack-impact-frames"></a>
## `HERO_ATTACK_IMPACT_FRAMES`

```
Frame do sprite de ataque em que o herói acerta o golpe — mesma convenção
do TROOP_ATTACK_IMPACT_FRAMES (contado como o jogador vê a folha, começa em
1). A animação corre do primeiro frame até ESTE durante a preparação e
congela aqui no instante do impacto, em vez de rodar inteira e cair na
pose neutra. Herói sem entrada aqui usa o meio da animação — chute
razoável até alguém conferir o sprite e anotar o número certo.
PADRÃO DA CASA (2026-09-05): 8 quadros, contato no 6º — ou seja, 3/4 da
folha. Herói SEM entrada aqui cai nessa proporção (ver
HERO_ATTACK_IMPACT_RATIO e MatchRenderer._hero_attack_impact_frame), então
uma folha nova que siga o padrão não precisa de linha nenhuma nesta tabela.
A tabela continua existindo pra arte que NÃO segue o padrão — e pra corrigir
na mão quando o gerador entregar o contato um quadro pra frente ou pra trás.

Os números abaixo valem pras folhas ATUAIS (9 quadros, PixelLab). Quando as
folhas novas de 8 quadros entrarem, apague a entrada do herói: o padrão
acerta sozinho.
```

<a id="bloco-3"></a>
## `bloco-3`

```
Lumali — CONFERIDO PELO USUÁRIO na folha nova (2026-09-07): 7. A leitura
antiga (6) era da arte antiga, um slime padrão em que o "golpe" era a
perna dianteira chicoteando. O boneco novo é um slime humanoide fofo e o
"ataque" dele nem é ataque: é ELE ANDANDO de um jeito bobo — o contato é o
passo assentando, no 7º.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Velara — CONFERIDO PELO USUÁRIO na folha nova (2026-09-07): "o atk hit
dela é no quarto frame". A animação é um EMPURRÃO com as duas mãos (feita
no PixelLab), e o empurrão chega na frente cedo, bem antes do meio da
folha — nada a ver com o 7 que ela herdou do padrão da casa enquanto
ninguém tinha olhado. É neste quadro que o caixão sai da mão dela (ver
vampire_ultimate._hurl_coffin).
```

<a id="hero-attack-impact-ratio"></a>
## `HERO_ATTACK_IMPACT_RATIO`

```
Onde o golpe acerta, em fração da folha, pra quem não está na tabela acima.
0.75 = o 6º de 8, o 7º de 9 — o ponto em que o gesto já chegou no alvo e
ainda sobra recuperação pra ele voltar à pose inicial (e a animação FECHAR o
laço: a mesma folha toca em loop enquanto o herói sustenta um ritual, ver
MatchRenderer._draw_hero/loop_animation).
```

<a id="troop-attack-impact-frames"></a>
## `TROOP_ATTACK_IMPACT_FRAMES`

```
Frame de impacto contado como o jogador vê no sprite sheet (começa em 1).
O dano melee só é resolvido ao ENTRAR neste frame, nunca ao começar a
animação. Assim, cada golpe fica sincronizado com a arma na tela.
Preenchido pro Orc/Vampiro em 2026-08-21: sem linha aqui a tropa caía no
padrão 1, ou seja, impacto no PRIMEIRO frame — o dano (e o som de acerto)
saíam junto com o começo do golpe, colados no som do swing. Era o que
deixava o combate embolado: swish e hit no mesmo instante. Os números
saem da animação "attack_side_lvl1" de cada tropa (8, 10, 10 e 12
quadros), mirando o quadro em que a arma encosta de verdade.
```

<a id="bloco-7"></a>
## `bloco-7`

```
Diabrete (níveis 1/2 — o 3 tem ataque próprio, ver "imp_flying" em
troop_combat.gd): o rojão só sai no 4º frame do arremesso, não junto
com o início do gesto. Vale também pra tropa À DISTÂNCIA, não só
melee — ver _resolve_pending_ranged_fires em troop_combat.gd, que lê
esta mesma tabela pra atrasar o disparo. Pedido do usuário 2026-08-25.
```

<a id="bloco-8"></a>
## `bloco-8`

```
Slimes (2026-08-26): o bote é o mesmo gesto nos quatro — a gosma só
encosta no inimigo na segunda metade do salto, não quando ele começa a
se esticar. attack_side_lvl1 tem 10 quadros nos três (a elite tem 8 no
nível 1), então o 6 cai no encosto e o 5 mantém a elite no mesmo ponto
proporcional.
```

<a id="bloco-9"></a>
## `bloco-9`

```
2026-08-30: os 3 níveis do Slime à Distância NÃO têm mais o mesmo
gesto — o usuário mandou o sprite sheet de cada um (gelo/elétrico/
sangue) e só o nível 1 (gelo) cospe no 5º quadro; 2 (elétrico) e 3
(sangue, que morde em vez de cuspir) soltam no 6º. Valor VIRA
Dictionary {nível: quadro} pra esta entrada — ver
_troop_attack_impact_delay em troop_combat.gd, que sabe ler os dois
formatos (int direto pro resto do jogo, Dictionary só aqui).
```

<a id="bloco-10"></a>
## `bloco-10`

```
Caçador Orc (2026-09-03): virou arremesso com recuo+investida
(run_attack_*_lvl*, ver troop_visuals.gd/_hunter_charge_offset) — a
lança só sai no 6º frame, quando a investida chega na frente, não no
início do gesto (o goblin não tinha NENHUMA entrada aqui antes disto,
então disparava no frame 0/instantâneo).
```
