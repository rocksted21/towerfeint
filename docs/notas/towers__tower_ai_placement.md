# Notas de `scripts/towers/tower_ai_placement.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_ai_placement.gd — pedaço de tower_system.gd (quebra de 2026-09-09):
ONDE a IA constrói e QUAL torre ela evolui. Mede a pressão de cada metade
do campo e de cada lane, escolhe a fileira do pé da torre (com o caso
especial do campo largo da cena2), acha a âncora livre mais barata, conta
torres e escolhe o slot/arquétipo da vez.

Nada aqui MUTA a partida — são só consultas que devolvem célula/slot pro
ai_brain.gd decidir. Quem constrói de verdade é tower_build.gd.
```

<a id="find-ai-tower-anchor"></a>
## `_find_ai_tower_anchor`

```
A IA também escolhe livremente entre os 4 arquétipos — em vez de um menu,
ela roda entre eles pra manter o exército variado (1ª torre = melee_base,
2ª = melee_especial, etc).
Mesma lógica de footprint do jogador (2026-08-20), só que a IA varre um
pequeno conjunto de âncoras candidatas do lado vermelho (colunas 6-10, as
duas zonas de construção) e usa a primeira que couber inteira pro
arquétipo sorteado — antes disso a IA tinha uma única célula fixa
(Vector2i(7,1)), que quebrava com footprint de 2 de altura (linha 1 sozinha
não é o topo de uma zona; caía dentro da rota de tropa).
```

<a id="rows"></a>
## `rows`

```
Linhas coladas nas rotas (2 e 5); pra torre que já nasce com 2 células de
altura, _tower_anchor_row empurra o pé pra linha de baixo da mesma zona.
`forced_rows` (2026-08-26): a abertura fixa da IA (ver
ritual_system._choose_enemy_order) quer a torre elite PLANTADA na zona
de baixo, não na primeira zona livre — passa [_ai_south_foot_row()] pra
pular a busca normal e mirar só ali.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Deixado pra quem chamou ler logo em seguida (ver
game.ai_tower_feeder_row) — é a linha que este loop mirou
ANTES de _tower_anchor_row ajustar, igual ao clique do
jogador guarda em queued_order.feeder_row.
```

<a id="ai-south-foot-row"></a>
## `_ai_south_foot_row`

```
Linha de baixo da zona de construção vermelha, no mapa em uso (ver
_find_ai_tower_anchor com forced_rows). Não usa _ai_tower_foot_rows()/
_wide_ai_tower_foot_rows() diretamente porque o Muito Difícil pode
reordenar as duas pra responder ao flanco mais pressionado — a linha de
baixo continua sendo a mesma independente da ordem em que a IA tenta as
zonas.
```

<a id="ai-tower-foot-rows"></a>
## `_ai_tower_foot_rows`

```
Ordem em que a IA tenta as duas zonas de construção.

Mapa clássico: de cima pra baixo, como sempre foi.

Mapa de 2 lanes: se o jogador já tem MAIS torre na zona de baixo do que ela,
a IA responde plantando embaixo primeiro. Sem isso o rodapé viraria rota de
graça pro jogador — a IA não compra WAVE (ver
ritual_system._choose_enemy_order) e só desceria pra zona de baixo depois de
lotar a de cima, ou seja, quase nunca.
Ordem em que a IA tenta as duas zonas de construção — o VALOR pedido aqui é
a linha que ela mira dentro da zona (ver _find_ai_tower_anchor), que por sua
vez decide se a torre acaba alimentando um flanco ou uma rota central (ver
_tower_reinforcement_lane_pool). As duas zonas viraram simétricas em
2026-08-24: mirar a linha colada ao flanco (1 em cima, 6 embaixo) alimenta
o flanco quando ele existe; mirar a linha colada ao centro (2 em cima, 5
embaixo) sempre alimenta a rota central.

Padrão (nenhum flanco sob pressão): mira as duas linhas coladas ao centro,
como sempre foi.

Se o jogador tem mais torre mirando um flanco do que a IA, ela passa a
mirar a linha DAQUELE flanco primeiro pra responder plantando ali (uma
melee ancora exatamente nela; alcance/especial cairia lá de qualquer forma,
ver TOP_FEEDER_ROW/FOOTER_FEEDER_ROW). Sem isso o flanco ficaria de graça
pro jogador — a IA não compra WAVE (ver ritual_system._choose_enemy_order)
e só desceria/subiria pra zona certa depois de lotar a outra. Checa o
rodapé primeiro só por ordem de prioridade (não há como responder aos dois
flancos na mesma tentativa de construção).
```

<a id="ai-field-half-pressure"></a>
## `_ai_field_half_pressure`

```
Zonas de construção no mapa de lanes largas, na ordem em que a IA tenta.
Aqui a escolha da ZONA é a escolha da LANE (norte alimenta a de cima, sul a
de baixo, ver _tower_reinforcement_lane_pool) — e como lane A só briga com A
(ver TroopCombat._same_lane), tropa sobrando numa lane não socorre a outra.
Por isso a IA planta na zona que alimenta a lane MAIS AMEAÇADA, em vez de
encher uma zona e só então descer pra outra. Antes isso só valia no Muito
Difícil (ver MatchConfig.Difficulty, removido 2026-08-28 — a IA agora é
uma só, e este era o comportamento mais forte que existia).
Quantos corpos estao na metade de cima (top=true) ou de baixo do campo.
Conta os dois times de proposito: o que interessa pra escolher onde
construir e ONDE ESTA A BRIGA, nao de quem sao os corpos.
```

<a id="bloco-8"></a>
## `bloco-8`

```
Campo unico (ver FIELD_LANE): nao existem mais duas lanes pra comparar a
pressao. A decisao virou por METADE do campo — a IA constroi primeiro na
zona colada na metade que esta mais quente, que e o mesmo instinto de
antes traduzido pra geometria nova.
```

<a id="ai-lane-pressure"></a>
## `_ai_lane_pressure`

```
Quantos corpos o JOGADOR tem a mais que a IA nesta lane. Positivo = a lane
está sendo perdida pela IA e pede reforço; negativo = ela já domina ali.
Conta MEMBRO, não pelotão: um grupo de 6 pressiona seis vezes mais que um
soldado sozinho, e é isso que decide onde a próxima torre faz diferença.
```

<a id="row-tower-count"></a>
## `_row_tower_count`

```
Quantas torres de `team` MIRAM a linha `row` (ver game.tower_feeder_row) —
não quantas ANCORAM nela: alcance/especial sempre ancoram na linha de
baixo da zona, então contar por âncora esconderia uma torre de alcance que
o jogador mirou na linha de cima (não alimenta o rodapé) igual a uma que
ele mirou embaixo (alimenta).
```

<a id="pick-ai-upgradable-tower"></a>
## `_pick_ai_upgradable_tower`

```
Qual torre "red" a IA evolui agora (ver ritual_system._choose_enemy_order),
ou Vector2i(-1,-1) se todas já estão no nível 3.

Era "a primeira da ordem de `game.towers` abaixo do nível 3", o que fazia a
IA levar SEMPRE a mesma torre até o 3 antes de olhar pras outras — o
usuário pediu (2026-08-28) que ela "upe ALGUMAS", então a escolha agora é
a torre de MENOR nível (empate resolvido pelo upgrade mais barato). Isso
sobe o tabuleiro inteiro de nível junto, em vez de deixar uma torre nível 3
cercada de nível 1.
```

<a id="ai-tower-count"></a>
## `_ai_tower_count`

```
Quantas torres a IA já tem no chão (ver ritual_system.AI_MIN_TOWERS): é o
que decide se construir vem antes ou depois de evoluir na cadeia de
prioridade dela. Conta torre "red" de qualquer nível, inclusive as neutras
que ela capturou.
```
