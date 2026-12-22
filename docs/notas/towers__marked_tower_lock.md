# towers__marked_tower_lock.gd — TORRE MARCADA CONGELA

Criado em 2026-09-30 depois de uma partida com amigo: o rival mandou VENDER a
torre no meio do CARREGAR do ataque, a venda perdeu a corrida (herói andando +
obra de 5 s contra aviso 1,5 s + carga ~6 s) e sumiu quando a torre caiu
(`TowerHealth._forget_orders_on`). Pra ele pareceu bug: "não consegui vender".

## cabecalho

Regra de uma frase: **do aviso do ATAQUE até a pancada, o dono não VENDE, não
ENVIA e não EVOLUI a torre atacada. A resposta é a DEFESA.**

Por que travar em vez de deixar a corrida:
- VENDER devolve 75% do investido com a torre condenada → vira uma defesa que
  não gasta mana e ainda PAGA. O ataque de 2 mana perde o sentido.
- EVOLUIR mantém a % e sobe a vida por nível (1 / 1,5 / 2) → a 50% no nv1
  (0,5) evolui pra 0,75 e sobrevive à pancada de 0,5. Seria uma 2ª DEFESA
  paga em ouro.
- ENVIAR tira a torre do tabuleiro → mesma fuga da venda.

"Marcada" = `TowerAssault.engaged(rival, torre)` (vindo, avisando ou
carregando) e ainda sem `struck`. É a MESMA conta que acende a carta DEFESA:
DEFESA acesa ⇔ torre travada. Depois da pancada a trava solta.

## onde morde

- `TowerSell.can_sell` → vender e enviar (o ENVIAR pergunta a mesma coisa).
- `OrderPlanning.is_valid_target("upgrade")` → evoluir apagado no anel.
- `BoardRing`: tocar na própria torre marcada (com a carta DEFESA na mão) não
  abre o anel — sai o aviso **SOB ATAQUE** em cima dela.
- `RitualOrders.begin_order`: porta final pra todo mundo (azul, IA, cliente
  online no host). Ordem barrada limpa a ativa; o ouro já cobrado volta pelo
  caminho de sempre (`beat_cycle`).
- `RitualProgress._complete_project`: venda/envio/evolução já iniciados antes
  do aviso também esperam a pancada. A barra fica cheia e o projeto continua
  no slot, sem pagar ouro, remover, enviar ou evoluir a torre. Após o impacto,
  se a torre sobreviver, o timer ou a virada conclui o projeto normalmente.
  Se cair, `TowerHealth._forget_orders_on` limpa a obra junto com a torre.

Construir torre nova em outro lugar continua permitido. VENDER/MENTIR VENDA
do próprio atacante também são recusados enquanto ele ataca ou sabota,
sem fila (`TowerSell.refuse_order_during_attack`, ver `match__action_locks.md`).

Correção de 2026-10-03: a conclusão antes ignorava a marca. Uma venda em curso
podia sumir com o alvo durante o pré-aviso, depois da cobrança de mana.
Regressão: `tests/marked_tower_completion_runtime_probe.tscn`, com venda,
evolução e envio nos dois times, durante aviso/caminho/carga e após impacto.

## chave

`tower_assault_tuning.tres` → grupo "Torre marcada (09-30)" →
`marked_tower_lock` (true). Desligado = volta a corrida de antes.

Texto: "SOB ATAQUE" / EN "UNDER FIRE" (lang_en.gd). Entregue sem rodar.
