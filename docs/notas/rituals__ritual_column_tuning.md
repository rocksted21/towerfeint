# Notas de `scripts/rituals/ritual_column_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
ritual_column_tuning.gd — os números da COLUNA DO RITUAL (ver
scripts/rituals/ritual_column.gd). Instância em
res://tuning/ritual_column_tuning.tres.

─────────────────────────── O PEDIDO ───────────────────────────
2026-09-07, quatro prints do usuário lado a lado: a mesma construção na zona
SUL e na zona NORTE, e o mesmo INTERROMPER nas duas. "veja como a construção
no sul fica bem mais limpa e bem mais visível, enquanto ao norte fica tudo
espremido... isso acabou culminando na bagunça visual quando temos a ação de
interromper".

─────────────────────── POR QUE O NORTE ESPREME ───────────────────────
Não era offset errado em lugar nenhum — é GEOMETRIA, e ela fecha na conta:

 • toda torre reserva as DUAS fileiras da zona (ver
   TowerGeometry._tower_footprint_cells): norte = 0 e 1, sul = 6 e 7;
 • o herói é desenhado com 48px de altura numa célula de 32 e ancorado pelos
   PÉS, então ele avança ~20px pra CIMA da própria célula;
 • a placa dele (nome + ouro + cargas) cresce PRA CIMA outros ~59px.

Somando: um herói reivindica ~95px acima do pé — três células, todas pra
cima. Na zona SUL ele para na fileira 5 e essas três células são campo
aberto: dá a pilha limpa placa → herói → palavra → barra → torre. Na zona
NORTE ele para na fileira 2 e essas três células SÃO a torre (0 e 1) e o que
está fora da tela. Não existe vão: a placa cobre a torre que ele está
erguendo, a palavra cai dentro da placa e a barra pousa na testa dele.

Por isso a correção não é empurrar pixel ([[feedback_rotulos_viram_icone]]):
no norte o herói SAI DA COLUNA e vai pro flanco da torre, que é exatamente o
que o INTERROMPER já fazia desde 2026-09-05 pelo mesmo motivo (ver
RitualSystem._find_interrupt_side_cell).
```

<a id="side-cell-cost"></a>
## `side_cell_cost`

```
──────────────── QUEM NÃO PODE FICAR NA FRENTE DE QUEM ────────────────
Custo de parar no flanco da torre (esquerda/direita) em vez de na frente
dela. Herda o 100 histórico de _find_free_adjacent_cell — a preferência
sempre foi "centrado na torre", e ela continua valendo onde cabe.
```

<a id="block-side-cost"></a>
## `block_side_cost`

```
Custo de parar do MESMO LADO em que o bloco palavra+barra mora, quando esse
lado é o de BAIXO da torre. Tem que ser maior que `side_cell_cost`, senão o
flanco nunca ganha — é este número que tira o herói da coluna no norte.

Só o lado de baixo pesa: a placa do herói cresce pra CIMA, então um herói
ACIMA da torre (zona sul) nunca esbarra num bloco que está abaixo dele. Foi
o que os prints mostraram e é o que faz o sul continuar como está.
```

<a id="duel-max-steps"></a>
## `duel_max_steps`

```
──────────── O DUELO DO INTERROMPER (2026-09-07) ────────────
"Faz animação um do lado do outro" — ver RitualSystem._find_interrupt_duel_
cell. Quantas células o herói do INTERROMPER aceita andar pro lado, na
fileira do inimigo, procurando lugar. 3 cobre a torre de 3 de largura
("especial") sem ele acabar longe demais pra cena caber num quadro só.
```

<a id="duel-wrong-side-cost"></a>
## `duel_wrong_side_cost`

```
Custo de contornar e aparecer do lado ERRADO do mapa (o lado do adversário).
Alto: é a última coisa que a cena deve fazer, mas continua melhor do que
desistir do enquadramento. Tem que passar de duel_max_steps * duel_step_cost
pra o lado certo ganhar mesmo quando ele exige andar até o fim.
```

<a id="off-frame-cost-per-pixel"></a>
## `off_frame_cost_per_pixel`

```
──────────────── FICAR DENTRO DO MAPA (2026-09-07) ────────────────
Pedido do usuário, na mesma mensagem: "caso o herói que estiver construindo
esteja no primeiro ou no último grid, o herói que for fazer o interromper
precisa se posicionar dentro do mapa ainda!!".

Ele está certo e o caso é real: os flancos de uma torre da zona norte são as
fileiras 0 e 1, e um herói parado na fileira 0 nasce com a PLACA inteira
acima da borda de cima da câmera. Cada pixel de placa que ficaria fora do
quadro de repouso vira custo — assim a escolha prefere sozinha a fileira que
cabe, sem lista de exceções por zona.

Só a borda de CIMA entra na conta; ver RitualColumn.off_frame pro porquê (a
de baixo corta pé de sprite, e a fileira 7 corta de propósito desde sempre).
```

<a id="plate-frame-margin"></a>
## `plate_frame_margin`

```
Folga da MESMA borda de cima, mas pra PLACA (ver RitualColumn.plate_pull).
Separada da de cima e ZERO por padrão: aqui a régua é "a plaquinha de ouro e
cargas não pode nascer cortada", e cada pixel a mais de folga é um pixel que
a placa desce em cima da cabeça do próprio herói — justo o que esta passada
existe pra desfazer.
```

<a id="plate-frame-guard"></a>
## `plate_frame_guard`

```
──────────────── A PLACA NÃO SAI DE QUADRO ────────────────
Com o herói no flanco de uma torre do norte ele para na fileira 1, e a placa
dele — que nasce ~60px acima do centro do sprite — encosta na borda de cima.
Em vez de empurrar a placa pra baixo (o que a jogaria na cara dele), ela
devolve o AR que carrega de enfeite: `status_pip_lift` e `gap_above_head`
(ver HeroNameplateTuning). No pior caso a placa fica colada na cabeça, nunca
por cima dela.
```

<a id="lane-cell-cost"></a>
## `lane_cell_cost`

```
LANE PROIBIDA (2026-09-17). Print do usuário: Vampiro castando em cima da
torre da zona sul, plantado NA LANE, tapando a briga inteira. Não era regra
— era conta: _find_free_adjacent_cell olhava as 4 vizinhas e a de cima
ganhava por ser a mais perto de onde ele vinha (side_cell_cost = 100 por
coluna, contra 0 da célula de cima).

Este knob cobra de qualquer célula FORA de tower_rows (a lane). Tem que ser
maior que tudo o que as buscas somam: side_cell_cost × 2 colunas (200) +
distância² máxima (~185) + off_frame (6/px × ~20px). 1000 sobra. Ordem
final: platô livre < platô com torre (tower_cell_cost) < lane. A lane só
entra se o platô inteiro estiver inválido (borda do mapa dos dois lados),
o que na prática não acontece.
```

<a id="tower-cell-cost"></a>
## `tower_cell_cost`

```
"De preferência num grid que não tem torre; se não tem espaço, em cima da
torre vizinha mesmo" (2026-09-17). Antes as três buscas de célula (adjacente,
flanco do INTERROMPER, duelo) EXCLUÍAM célula de torre. Agora entram como
candidatas e quem cobra é RitualColumn.stand_cost, com este valor. O herói
anda em linha de Manhattan sem desviar de nada (ver ritual_orders.set_path),
então parar em cima de torre é só desenho — nenhuma regra quebra.

Precisa ficar bem acima de duel_step_cost (10): no flanco do INTERROMPER, a
célula LIVRE a 2 passos ganha da torre vizinha a 1 passo (500 vs 10), e a
torre vizinha a 1 passo ganha da lane (500 vs 1000).
```
