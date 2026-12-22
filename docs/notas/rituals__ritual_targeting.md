# Notas de `scripts/rituals/ritual_targeting.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="interrupt-target-for-cell"></a>
## `interrupt_target_for_cell`

```
Traduz a célula CLICADA no alvo real de um INTERROMPER, ou (-1,-1) se não
dá pra interromper nada por ali. Duas formas de dizer a mesma coisa:
clicar na célula do ritual, ou clicar no PRÓPRIO HERÓI inimigo. O alvo
devolvido é SEMPRE o do ritual, mesmo clicando no herói: o que se cancela
é o ritual, e é pra perto dele que a investida leva o herói.
```

<a id="interrupt-default-target"></a>
## `interrupt_default_target`

```
O ÚNICO ritual do inimigo que dá pra cancelar agora — (-1,-1) quando não
há nenhum. Cada time tem no máximo um projeto ativo (game.blue_project /
red_project são dicionários únicos), então o clique no alvo nunca foi uma
escolha de verdade. Consequência boa de graça: o botão INTERROMPER só
acende quando isto devolve uma célula — ensina a mecânica sem tutorial
nenhum, sem vazar se é blefe (o blefe também cria um projeto visível, ver
_project_action_word).
```

<a id="hero-near"></a>
## `_hero_near`

```
`target` normalmente é a célula-âncora (topo-esquerda) do footprint. Com
footprints de 2 linhas o herói fica fisicamente "perto" só de uma delas
por vez, então checar distância só contra a âncora falhava sempre que ele
parava do lado da linha de baixo. Confere perto de QUALQUER célula do
footprint. `reach` = 1 é o padrão histórico (colado); o INTERROMPER passa
reach = 2 pra quando os dois flancos da torre estão ocupados e o resto é
borda do mapa.
```

<a id="find-interrupt-duel-cell"></a>
## `_find_interrupt_duel_cell`

```
Onde o herói para pra INTERROMPER quando dá pra ficar UM DO LADO DO
OUTRO com o inimigo (não empilhados na vertical, cobrindo a placa um do
outro). A mira é o HERÓI INIMIGO, não a torre: a célula livre mais perto
dele na MESMA FILEIRA, andando pro lado de onde EU venho (azul busca x
menor, vermelho x maior). O filtro duro é o alcance 2 do ritual: de nada
adianta um enquadramento bonito se o INTERROMPER não resolve.
```

<a id="order-footprint-cells"></a>
## `_order_footprint_cells`

```
Todas as células que compõem a torre daquela ordem: pra uma construção
nova, o footprint inteiro do arquétipo escolhido (order.slot) ancorado em
order.target; pra uma ordem sobre uma torre existente, todas as células
registradas em game.tower_footprint_owner que apontam pra essa âncora —
cai numa célula só se a torre nunca teve footprint registrado.
```

<a id="bloco-6"></a>
## `bloco-6`

```
INTERROMPER: o corpo que importa é o do RITUAL DA VÍTIMA, não o da
ordem — ela só carrega a célula-âncora. A torre em CONSTRUÇÃO ainda não
está em tower_footprint_owner, então sem este caso a busca caía numa
célula só (a âncora, a fileira de baixo) e o herói do INTERROMPER se
posicionava meia célula abaixo do alvo, com o projétil subindo torto.
```

<a id="stand-cell-for-order"></a>
## `_stand_cell_for_order`

```
A CÉLULA DE ONDE ELE SAIU (ver `stand_cell` em ritual_orders.start_project).
Só vale pra ordem de RETOMAR: o herói largou um ritual pra responder a
alguma coisa e agora está voltando. Devolve (-1,-1) quando não há célula
guardada ou ela não serve mais (torre nova em cima, outro herói indo pra
lá); aí o chamador cai no _find_free_adjacent_cell de sempre.
```

<a id="footprint"></a>
## `footprint`

```
O ritual acontece ao lado da torre, nunca embaixo dela. Pra torres com
footprint maior que 1 célula, "ao lado" vale pra qualquer face do
retângulo. Critério: célula livre mais CENTRADA na frente da torre,
com a distância pro herói só desempatando — mais estável entre viradas
do que "mais perto do herói" (que parava num canto e saía torto).
─────────── O FLANCO NA ZONA NORTE ───────────
"Centrado na frente" só vale onde CABE. Numa torre da zona norte a
única face livre é a de BAIXO — e é lá que mora o bloco palavra+barra
(ver RitualColumn.block_below), porque pra cima não há tabuleiro. Quem
cobra isso é RitualColumn.stand_cost, por MEDIDA (tapa o bloco? sai do
quadro da câmera?), não por lista de zonas.
```

<a id="find-interrupt-side-cell"></a>
## `_find_interrupt_side_cell`

```
Célula no FLANCO da torre, preferindo o lado de onde o herói vem —
assim a investida não atravessa a torre e ele para de perfil, sem tapar a
barra nem a palavra logo acima.

2026-09-17: dois passos pro lado em vez de um, e célula de torre vizinha
entra como candidata (RitualColumn.stand_cost cobra tower_cell_cost por
ela). A ordem que sai da conta: livre a 1 passo < livre a 2 passos
(duel_step_cost) < torre vizinha a 1 passo (tower_cell_cost) < lane
(lane_cell_cost, nunca acontece num flanco porque dy = 0). O passo 2 cabe
no reach 2 de _resolve_interrupt_order.
RitualColumn.stand_cost também cobra por PIXEL que ficaria fora do quadro de
repouso, então a fileira que cabe ganha sozinha — inclusive nos flancos
das bordas do mapa (fileira 0 na zona norte, fileira 7 na zona sul).
```

<a id="find-interrupt-stand-cell"></a>
## `_find_interrupt_stand_cell`

```
SEMPRE DE LADO (pedido de 2026-09-17: "não quero interromper de cima pra
baixo ou de baixo pra cima, é sempre pros lados"). A cadeia ficou em dois
degraus: duelo (mesma fileira do inimigo plantado) → flanco da torre (até 2
passos, torre vizinha como reserva). Saíram o degrau "_find_free_adjacent_
cell" (tinha UP/DOWN) e a varredura 5×5 ao redor do footprint, que era o
caminho que jogava o herói por cima ou por baixo da torre.

Sem célula lateral válida, devolve (-1,-1) e a ordem não é aceita —
order_planning (botão apagado) e ai_brain (IA pula) já perguntam isso antes
de mandar.
```
