# Notas de `scripts/ui/card_hand/card_lane_pick.gd`

<a id="cabecalho"></a>
## `cabecalho`

2026-09-29, pedido dele: *"vamos fazer um teste escolhendo a lane... mas tem que
ser melhor feito isso... tava muito ruim de entender que o jogo tava tentando me
dizer que lane era pra ele entrar... é jogo pra cel, tem que ser bem intuitivo"*.

A 1ª tentativa (2026-09-18, `hero_ultimate_aim.gd`, apagada no mesmo dia e hoje
guardada em `../backups/ult-escolhe-lane-2026-09-29/`) errava em quatro pontos:

1. **Uma lane já vinha escolhida** (a mais ameaçada, forte) e a outra fraca. Lia
   como AVISO ("o herói vai aqui"), não como pergunta.
2. **Halo branco** = o mesmo desenho da prévia de torre. Não dizia "toque aqui".
3. **Nada ligava o botão às lanes.**
4. **OK + X + frase** ("Toque pra trocar de faixa.") no rodapé: 3 toques e texto.

O que mudou, peça por peça:

| antes | agora |
| --- | --- |
| uma forte, outra fraca | as DUAS iguais, respirando juntas |
| halo branco | tinta + cantos do ATAQUE na cor da carta (dourado) |
| nada | setas da carta até cada lane (a trilha do ATAQUE) |
| nada | PINO com o rosto do herói onde ele pousa |
| tela normal | resto da tela escurece (véu) |
| lane → OK | UM toque na lane solta; fora dela guarda a carta |
| frase no status | nenhum texto |

É o mesmo gesto do ATAQUE (toca a carta, toca o alvo), que ele já joga.

<a id="quando"></a>
## `wanted`

A carta só pergunta quando há escolha de verdade:

- `lane_pick_enabled` no `card_hand_tuning.tres` (false = solta na hora, na lane
  com mais inimigos, o jeito de 09-18);
- campo largo com 2+ lanes (`HeroUltimateBand.choices`);
- **nenhum show no ar**. A FILA (responder durante o show do rival) solta direto
  na mais ameaçada: a câmera está no zoom do rival e o `OrderPlanning` bloqueia o
  toque no chão com `freeze_kind == "ultimate"`. Do 2º ULT em diante não tem mais
  tela parada (`hero_ultimate_repeat.gd`), então isso quase nunca acontece.

<a id="alvo"></a>
## `_measure`

Uma caixa por lane, de núcleo a núcleo (todas as colunas), nas fileiras que
`MarchBand.rows_for_band` dá pra ela (norte 2-3, sul 4-5). Refeita por quadro
enquanto a carta está escolhida: a câmera pode andar.

O toque aceita a caixa + `lane_pick_hit_margin` células pra FORA (a zona de
torre vizinha: quem mira a lane norte e encosta na fileira 1 ainda escolheu a
norte). Pro MEIO não há perdão: o limite entre as duas é o risco que se vê.

Custo: 2 caixas e 2 transformações por quadro, sem laço em tropa. Só existe
enquanto a carta está escolhida (1-2 s), como a trilha do ATAQUE.

<a id="toque"></a>
## `_lane_tap` (em card_hand.gd)

Com o ULTIMATE escolhido, `BoardRing._handle_board_press` pergunta primeiro a
`card_hand.board_tap`: dentro de uma lane = `_try_ultimate(band)`; fora = guarda
a carta. Tocar a carta de novo também guarda. A lane vai no pedido do cliente
online (`client_send_hero_ultimate(band)`, já existia).

<a id="pino"></a>
## `_draw_pin`

Pino de mapa: placa dourada com a arte da carta (a mesma do ULTIMATE), ponta
pra baixo encostando onde ele pousa (`HeroLaneUnit.landing_col`, a mesma conta
do `deploy`), sombra parada no chão e a placa pulando. É o que responde "o que
vai pra lá?" sem texto.

## Skill — 2026-10-01

`open(art, for_skill, details)` compartilha a seleção. A skill usa sua cor,
não o modo de entrada do ULT; uma placa com texto 18 mostra regra atual e
TOQUE NA LANE. Consulta sem alterar combate; host valida a faixa escolhida.

## Correção do pedido — 2026-10-01

O pedido de um toque se referia à SKILL. Desligar o ULT junto foi um erro.
As chaves agora são independentes no `.tres` e nos defaults:

- `lane_pick_enabled = true`: ULT usa carta → lane, com pinos e setas.
- `skill_lane_pick_enabled = false`: SKILL sai com um toque; o herói decide
  o alvo/lane. A seleção manual da skill fica dormente para reativação futura.

`wanted(host, team, for_skill)` usa a chave correspondente. Ausência do
terceiro argumento continua identificando ULT. As condições de mapa/show
e o protocolo `band` permanecem os mesmos.
