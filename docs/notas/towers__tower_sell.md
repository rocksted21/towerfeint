# towers__tower_sell.gd — VENDER TORRE

Criado em 2026-09-14 a pedido do usuário ("cria um botão de vender torre").

## cabecalho

Vender **é um ritual**, não um botão de desfazer. Foi decisão explícita do
usuário: se a venda fosse instantânea ela seria só um caixa eletrônico. Sendo
ritual, ela:

- gasta a ação da virada e manda o herói até a torre;
- **aparece na revelação** pro adversário ("VENDER TORRE" em `REVEAL_VERBS`);
- pode ser **INTERROMPIDA** a tempo;
- pode ser **MENTIDA** (`feint_sell`) — e é aí que ela vira jogo.

O ciclo inteiro é o mesmo de EVOLUIR: `_plan_at` monta a ordem, `beat_cycle`
sela, `RitualOrders.begin_order_next_to_target` leva o herói, e
`RitualProgress` fecha.

## o troco

`EconomyTuning.sell_refund_pct` (em `tuning/economy_tuning.tres`) — **100** por
padrão. O usuário escolheu o troco cheio de propósito: quanto mais a venda
devolve, maior a ameaça que ela representa e mais o adversário PRECISA reagir.
Baixar pra 50 é mexer num número só, sem tocar em código.

A base do cálculo é o **investido**: preço de construção do arquétipo mais cada
degrau de upgrade já pago (`TowerSell.invested_gold`). Uma torre nv3 de alcance
devolve o que ela custou do começo ao fim, não o preço de tabela do nível 1.

## quando o ouro entra

Só quando o ritual **FECHA** (`RitualProgress._complete_project`), nunca ao
selar. Por isso a ordem tem `cost: 0`: não há nada a debitar na ida, e um
INTERROMPER bem colocado faz o vendedor não receber nada. Cancelar uma venda
não devolve ouro nenhum porque nenhum ouro saiu.

## quem pode ser vendida

`TowerSell.can_sell`: torre **construída pelo próprio time**, de pé. Ficam de
fora a Forja central e as neutras conquistadas — elas são peça do mapa, e quem
quiser tirá-las do rival continua tendo CAPTURAR. Torre ainda subindo também
não: ela nem existe em `game.towers` ainda.

## a coluna no menu

`TowerUpgradeIconRow` deixou de ser uma coluna e virou **até duas**:

```
EVOLUIR   VENDER
MENTIR    MENTIR
```

Cada ação real tem a sua própria mentira embaixo, ligada pela mesma flecha de
sempre (`FeintLinkArrow`). No **nível 3** não há o que evoluir e o VENDER
assume sozinho o lugar central (`can_upgrade: false`). O painel cresce pra
`row_width(true)` (≈240px) só quando as duas colunas existem.

O número dourado no chip do VENDER é o que **ENTRA** no cofre — é a única
leitura possível num botão com esse nome. O ícone é `ui/icones/moeda.png`;
quando houver arte própria (um saco de moedas), troca só `SELL_ICON_PATH`.

## a coluna saiu do menu (2026-09-18)

O botão REAL de VENDER **não mora mais aqui**: ele virou a moeda solta no canto
esquerdo da HUD (ver `docs/notas/ui__sell_mode_button.md`). O motivo foi o
usuário clicar VENDER querendo ENVIAR — as três colunas eram idênticas e a
venda ficava no meio. A fileira hoje é:

```
EVOLUIR   ENVIAR   (vazio)
MENTIR    MENTIR   MENTIR
```

Tudo que está escrito acima sobre o ritual, o troco e a mentira continua
valendo — só o caminho de INPUT da venda real mudou.

## a mentira

`feint_sell` não tem preço real pra espelhar (vender PAGA), então a aposta é o
piso `FEINT_COST` (ver `FeintStake`). O botão do menu manda o id `feint_sell`
direto, e não o `feint` genérico, porque na própria torre o resolvedor por alvo
já responderia `feint_upgrade`.

## o desmanche

`TowerSell.demolish` limpa, além de `game.towers`: o footprint inteiro em
`tower_footprint_owner` (senão o chão fica ocupado por uma torre que não
existe), nível, variante, arquétipo, feeder row e os carimbos de
calada/imunidade. O corpo da cena morre no varredor de órfãos de `TowerNodes`.

<a id="a-venda-para-a-leva"></a>
## a venda para a leva (2026-09-26)

2026-10-05: `TowerAssault.can_target` também recusa a torre marcada por
`TowerSell.being_sold`. Vale para venda real e blefe, durante o caminho
(`active`) e a conjuração (`project`), no clique, IA e online. ATAQUE e SABOTAR
revalidam antes de pagar mana, preservando a venda já iniciada. Cancelada ou
interrompida a venda, a torre pode voltar a ser atacada. A trava inversa,
que impede vender depois que o ataque começou, continua valendo.

Relato: "vendi a torre e ela continuou spawnando, até na noite". A torre só
sai do tabuleiro quando o ritual FECHA, e a leva da virada nasce no commit —
então a torre à venda despejava mais uma leva inteira depois do clique.

Agora `TowerSell.being_sold` (ordem `sell` OU `feint_sell` ativa/projeto
mirando a célula) corta a torre em dois pontos:
- `TowerReinforcements._spawn_tower_reinforcements` pula a torre;
- `TroopSpawn._pending_source_is_valid` derruba o que ela já tinha na fila.

A drenagem imediata da fila (`_process_troop_spawn_queue(0.0)`) saiu de
`spawn_beat_wave` e foi pro fim de `commit_orders`, depois das duas ordens
selarem — senão a primeira tropa nascia antes da venda existir.

A MENTIRA também para a leva, de propósito: se só a venda real calasse a
torre, o rival lia o blefe pelo silêncio dela. Interrompida a venda, a torre
volta a despejar na virada seguinte.
